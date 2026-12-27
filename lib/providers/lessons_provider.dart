import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/account.dart';
import '../models/lesson.dart';
import '../models/location.dart';
import '../services/cache_service.dart';
import '../services/calendar/sync_engine.dart';
import '../services/sportivity_api.dart';
import '../utils/dates.dart';
import 'services.dart';
import 'session_provider.dart';
import 'sync_provider.dart';

/// How many days ahead booked lessons are fetched and synchronised.
const kBookedDays = 56;

/// True while a list on screen came from the cache because the server could not be reached.
/// Reported from inside provider builds, hence the microtask: Riverpod does not allow one
/// provider to change another while it is still being built.
class OfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void report({required bool offline}) {
    Future.microtask(() {
      if (ref.mounted && state != offline) state = offline;
    });
  }
}

final offlineProvider = NotifierProvider<OfflineNotifier, bool>(OfflineNotifier.new);

/// Fetches through [fetch] and keeps a copy under [key]; when the server cannot be reached,
/// returns that copy and raises the offline notice. Only then: a refused token or a server
/// error stays an error, otherwise it would pass for "offline" with stale data.
Future<List<Lesson>> _fetchOrCached(
  Ref ref,
  String key,
  Future<List<Lesson>> Function() fetch, {
  List<Lesson> Function(List<Lesson>) select = _all,
}) async {
  final cache = ref.read(cacheServiceProvider);
  try {
    final lessons = await fetch();
    await cache.saveLessons(key, lessons);
    ref.read(offlineProvider.notifier).report(offline: false);
    return select(lessons);
  } on SportivityException catch (e) {
    if (!e.isUnreachable) rethrow;
    final cached = select(await cache.loadLessons(key));
    if (cached.isEmpty) rethrow;
    ref.read(offlineProvider.notifier).report(offline: true);
    return cached;
  }
}

List<Lesson> _all(List<Lesson> lessons) => lessons;

String _weekKey(int locationId, DateTime monday) =>
    'schedule:$locationId:${monday.toIso8601String().substring(0, 10)}';

/// The accounts that are signed in and go to [locationId], in the order they were added.
List<Account> _accountsAt(Ref ref, int locationId) => [
  for (final a in ref.watch(sessionProvider).value?.active ?? const <Account>[])
    if (a.location!.id == locationId) a,
];

/// The account a location's schedule is fetched through: the first one that goes there.
/// The schedule is the same for everyone at a location, so it is asked for once, not once
/// per account; who else is booked comes from their own lists ([bookingsAtProvider]).
final locationAccountProvider = Provider.family<String, int>((ref, locationId) {
  final accounts = _accountsAt(ref, locationId);
  if (accounts.isEmpty) throw StateError('Nobody is signed in at location $locationId');
  return accounts.first.id;
});

/// The location of [account]; throws when it has none (or is signed out).
final accountLocationProvider = Provider.family<int, String>((ref, account) {
  final location = ref.watch(
    sessionProvider.select((s) {
      final a = s.value?.account(account);
      return a != null && a.ready ? a.location!.id : null;
    }),
  );
  if (location == null) throw StateError('Account $account has no location');
  return location;
});

/// The locations the signed-in accounts go to, the selected account's first.
final locationsInUseProvider = Provider<List<Location>>((ref) {
  final session = ref.watch(sessionProvider).value;
  final byId = <int, Location>{};
  for (final a in [?session?.selected, ...?session?.active]) {
    if (a.location case final location?) byId.putIfAbsent(location.id, () => location);
  }
  return byId.values.toList();
});

/// A location and a day (or the Monday of a week) in it.
typedef LocationDay = (int locationId, DateTime day);

/// The schedule of a whole week in a single call, kept as stock: days that are in here cost
/// no further request and no waiting. Stays around for ten minutes after the last screen
/// looked at it; refreshing fetches it again.
final scheduleWeekProvider = FutureProvider.autoDispose.family<List<Lesson>, LocationDay>((
  ref,
  key,
) async {
  final (locationId, monday) = key;
  final api = ref.watch(accountApiProvider(ref.watch(locationAccountProvider(locationId))));
  ref.watch(cacheServiceProvider);

  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 10), link.close);
  ref.onDispose(timer.cancel);

  return _fetchOrCached(
    ref,
    _weekKey(locationId, monday),
    () => api.schedule(locationId, monday, addDays(monday, 7)),
  );
});

/// The schedule of a single day at a location, as the account it is fetched through sees
/// it ([locationAccountProvider]).
///
/// Requesting a whole week is noticeably heavier for the server than a single day, so
/// waiting for the week made the first screen slow. Hence: if the week is already there,
/// the day comes out of it (instantly). If not, only this day is fetched — and the week
/// only afterwards, in the background, so the *next* day you tap is there right away.
final scheduleProvider = FutureProvider.autoDispose.family<List<Lesson>, LocationDay>((
  ref,
  key,
) async {
  final (locationId, day) = key;
  final api = ref.watch(accountApiProvider(ref.watch(locationAccountProvider(locationId))));
  final monday = weekOf(day);
  List<Lesson> ofDay(List<Lesson> lessons) => lessons.where((l) => dayOf(l.start) == day).toList();

  // exists before read: merely reading would trigger the week fetch, which is exactly what
  // has to wait until this day is in. And read, not watch: when the week arrives later,
  // this day does not need to reload. The price of not watching is that whoever invalidates
  // the week has to invalidate the day as well (see [refreshSchedule]).
  final weekProvider = scheduleWeekProvider((locationId, monday));
  List<Lesson>? week;
  if (ref.read(weekProvider.exists)) {
    final state = ref.read(weekProvider);
    if (!state.isLoading) {
      week = state.value;
    } else {
      // On its way (the head start below, or a refresh): wait for it rather than ask for
      // the day next to it. A value it still carries is the one from before the refresh.
      try {
        week = await ref.read(weekProvider.future);
      } on Exception {
        // Falls through to the day on its own, which knows about offline.
      }
    }
  }
  if (week != null) {
    final lessons = ofDay(week);
    // An empty day in a filled week may be a rest day, but also a server that cuts the
    // range short; in that case simply ask for the day on its own below.
    if (lessons.isNotEmpty) return lessons;
  }

  final List<Lesson> lessons;
  try {
    lessons = ofDay(await api.schedule(locationId, day, addDays(day, 1)));
    ref.read(offlineProvider.notifier).report(offline: false);
  } on SportivityException catch (e) {
    if (!e.isUnreachable) rethrow;
    // No connection: the week that was saved last time still has this day in it. Straight
    // from the cache rather than through the week provider: that one would fail too, and an
    // auto-dispose provider that fails while nobody listens surfaces as a vague "disposed
    // during loading" instead of "no connection".
    final cached = ofDay(
      await ref.read(cacheServiceProvider).loadLessons(_weekKey(locationId, monday)),
    );
    if (cached.isEmpty) rethrow;
    ref.read(offlineProvider.notifier).report(offline: true);
    return cached;
  }
  if (week == null) {
    // Do not await and ignore errors: this is a head start, not a precondition.
    unawaited(ref.read(weekProvider.future).then((_) {}, onError: (_) {}));
  }
  return lessons;
});

/// Fetches the week of [day] at [locationId] again. The day does not watch the week, so it
/// is invalidated along with it — otherwise it would keep answering with what it had.
Future<void> refreshSchedule(WidgetRef ref, int locationId, DateTime day) async {
  ref.invalidate(scheduleWeekProvider((locationId, weekOf(day))));
  ref.invalidate(scheduleProvider((locationId, day)));
  await ref.read(scheduleProvider((locationId, day)).future);
}

/// Fetches the booked lessons of one account, with details, and keeps a copy for offline
/// use. Separate from [BookedLessonsNotifier] so that the background task can fetch and
/// sync without first running the notifier's build — which fetches too, and would double
/// every call.
class BookedLessonsFetcher {
  BookedLessonsFetcher(this._api, this._cache, this._account);

  final SportivityApi _api;
  final CacheService _cache;

  /// Whose lessons: the offline copy and the details are kept per account.
  final String _account;

  String cacheKey(int locationId) => CacheService.scoped(_account, 'booked:$locationId');
  String get _detailsKey => CacheService.scoped(_account, 'details');

  /// Fetches, stores and returns; throws if the list itself cannot be fetched.
  Future<List<Lesson>> fetch(int locationId) async {
    final from = dayOf(clock.now());
    final thin = await _api.bookedLessons(locationId, from, addDays(from, kBookedDays));
    final lessons = await _withDetails(thin);
    await _cache.saveLessons(cacheKey(locationId), lessons);
    return lessons;
  }

  /// How long fetched lesson details stay valid. Trainer, room and description rarely
  /// change; the times and the status always come fresh from the list.
  static const _detailsMaxAge = Duration(hours: 24);

  /// The list of booked lessons is the thin variant: no trainer, room or description. For
  /// a complete calendar event every lesson is fetched separately — but not every time:
  /// the sync runs after every booking and every three hours on Android, and that is
  /// somebody else's server. Details are kept for a day and only fetched again when the
  /// lesson has been rescheduled. If fetching fails, the thin version stays.
  Future<List<Lesson>> _withDetails(List<Lesson> thin) async {
    final known = await _cache.loadDetails(key: _detailsKey);
    final now = clock.now();

    bool fresh(Lesson lesson) {
      final hit = known[lesson.id];
      return hit != null &&
          now.difference(hit.fetchedAt) < _detailsMaxAge &&
          hit.lesson.startUtc == lesson.startUtc &&
          hit.lesson.endUtc == lesson.endUtc;
    }

    final missing = [
      for (final l in thin)
        if (!fresh(l)) l,
    ];
    const batch = 4;
    for (var i = 0; i < missing.length; i += batch) {
      await Future.wait([
        for (final lesson in missing.skip(i).take(batch))
          _api
              .lesson(lesson.id)
              .then<void>((full) => known[lesson.id] = (lesson: full, fetchedAt: now))
              .catchError((_) {}),
      ]);
    }
    // Only keep what is still booked; the rest is of no use any more.
    final ids = {for (final l in thin) l.id};
    known.removeWhere((id, _) => !ids.contains(id));
    await _cache.saveDetails(known, key: _detailsKey);

    return [
      for (final lesson in thin)
        known[lesson.id]?.lesson
                .copyWith(bookingStatus: lesson.bookingStatus)
                .keepingGymTimeOf(lesson) ??
            lesson,
    ];
  }
}

final bookedLessonsFetcherProvider = Provider.family<BookedLessonsFetcher, String>(
  (ref, account) => BookedLessonsFetcher(
    ref.watch(accountApiProvider(account)),
    ref.watch(cacheServiceProvider),
    account,
  ),
);

/// The booked lessons of one account. What the screens show is all accounts together:
/// [allBookedLessonsProvider].
class BookedLessonsNotifier extends AsyncNotifier<List<Lesson>> {
  BookedLessonsNotifier(this.account);

  final String account;

  @override
  Future<List<Lesson>> build() async {
    final locationId = ref.watch(accountLocationProvider(account));
    final fetcher = ref.watch(bookedLessonsFetcherProvider(account));
    final cache = ref.watch(cacheServiceProvider);
    try {
      final lessons = await fetcher.fetch(locationId);
      ref.read(offlineProvider.notifier).report(offline: false);
      return lessons;
    } on SportivityException catch (e) {
      if (!e.isUnreachable) rethrow;
      final cached = await cache.loadLessons(fetcher.cacheKey(locationId));
      if (cached.isEmpty) rethrow;
      ref.read(offlineProvider.notifier).report(offline: true);
      return cached;
    }
  }

  Future<List<Lesson>> _refresh() async {
    final lessons = await ref
        .read(bookedLessonsFetcherProvider(account))
        .fetch(ref.read(accountLocationProvider(account)));
    state = AsyncData(lessons);
    return lessons;
  }

  /// Fetches again and then updates the calendar. Only after a successful fetch: an empty
  /// list caused by a network error must never empty the calendar.
  Future<SyncResult?> refreshAndSync() async {
    final lessons = await _refresh();
    return ref.read(syncProvider(account).notifier).run(lessons);
  }

  Future<BookingResult> book(Lesson lesson, {bool buy = false}) async {
    final result = await ref
        .read(accountApiProvider(account))
        .joinLesson(lesson.id, ref.read(accountLocationProvider(account)), buy: buy);
    if (result.success) await _afterChange(lesson);
    return result;
  }

  Future<BookingResult> cancel(Lesson lesson) async {
    final result = await ref
        .read(accountApiProvider(account))
        .cancelLesson(lesson.id, ref.read(accountLocationProvider(account)));
    if (result.success) await _afterChange(lesson);
    return result;
  }

  /// The booking has gone through; nothing that follows may make it look as if it had not.
  /// A failed refresh is logged and the list simply catches up at the next fetch. The
  /// calendar is not waited for: the user gets their answer as soon as the list is fresh.
  Future<void> _afterChange(Lesson lesson) async {
    try {
      final locationId = ref.read(accountLocationProvider(account));
      final day = dayOf(lesson.start);
      ref.invalidate(scheduleWeekProvider((locationId, weekOf(day))));
      ref.invalidate(scheduleProvider((locationId, day)));
      // For everyone who can see this lesson: the number of people going has changed.
      for (final other in ref.read(sessionProvider).value?.active ?? const <Account>[]) {
        if (other.location!.id == locationId) ref.invalidate(lessonProvider((other.id, lesson.id)));
      }
      final lessons = await _refresh();
      unawaited(ref.read(syncProvider(account).notifier).run(lessons));
    } on Exception catch (e) {
      debugPrint('[booking] refresh after change failed: $e');
    }
  }
}

final bookedLessonsProvider =
    AsyncNotifierProvider.family<BookedLessonsNotifier, List<Lesson>, String>(
      BookedLessonsNotifier.new,
    );

/// Several accounts' lists as one. Loading until every account has answered once; after
/// that an account that is fetching again (or failing) keeps what it had. An error only
/// when nobody has anything to show — one that fails next to one that works is reported by
/// [failedAccountsOf] instead, so its lessons are not silently missing.
AsyncValue<List<SharedLesson>> _combine(
  Ref ref,
  AsyncValue<List<Lesson>> Function(String account) watch, {
  bool newestFirst = false,
}) {
  final accounts = ref.watch(sessionProvider).value?.active ?? const <Account>[];
  final merged = <(int, int), SharedLesson>{};
  Object? error;
  StackTrace? stack;
  var answered = 0, pending = false;
  for (final account in accounts) {
    final value = watch(account.id);
    final lessons = value.value;
    if (lessons == null) {
      if (value.hasError) {
        error ??= value.error;
        stack ??= value.stackTrace;
      } else {
        pending = true;
      }
      continue;
    }
    answered++;
    final locationId = account.location!.id;
    for (final lesson in lessons) {
      final known = merged[(locationId, lesson.id)];
      merged[(locationId, lesson.id)] = SharedLesson(
        // The first account's copy: the lesson is the same, only the status differs.
        lesson: known?.lesson ?? lesson,
        locationId: locationId,
        bookings: {...?known?.bookings, account.id: lesson.bookingStatus},
      );
    }
  }
  if (pending) return const AsyncLoading();
  if (answered == 0 && error != null) return AsyncError(error, stack ?? StackTrace.current);
  final all = merged.values.toList()
    ..sort(
      (a, b) => newestFirst
          ? b.lesson.startUtc.compareTo(a.lesson.startUtc)
          : a.lesson.startUtc.compareTo(b.lesson.startUtc),
    );
  return AsyncData(all);
}

/// The accounts whose list could not be fetched while others' could, with the error.
List<(Account, Object)> _failures(Ref ref, AsyncValue<List<Lesson>> Function(String) watch) => [
  for (final account in ref.watch(sessionProvider).value?.active ?? const <Account>[])
    if (watch(account.id) case AsyncValue(hasValue: false, :final error?)) (account, error),
];

/// Everyone's booked lessons together; a lesson two accounts are in appears once.
final allBookedLessonsProvider = Provider<AsyncValue<List<SharedLesson>>>(
  (ref) => _combine(ref, (id) => ref.watch(bookedLessonsProvider(id))),
);

final bookedFailuresProvider = Provider<List<(Account, Object)>>(
  (ref) => _failures(ref, (id) => ref.watch(bookedLessonsProvider(id))),
);

/// Who is booked for what at [locationId], by lesson id, from each account's own list.
/// The schedule only says it for the account it was fetched through.
final bookingsAtProvider = Provider.family<Map<int, Map<String, BookingStatus>>, int>((
  ref,
  locationId,
) {
  final result = <int, Map<String, BookingStatus>>{};
  for (final account in _accountsAt(ref, locationId)) {
    for (final lesson in ref.watch(bookedLessonsProvider(account.id)).value ?? const <Lesson>[]) {
      if (lesson.bookingStatus.isMine) {
        (result[lesson.id] ??= {})[account.id] = lesson.bookingStatus;
      }
    }
  }
  return result;
});

/// [lesson] from the schedule of [locationId] with everyone who is in it: the account the
/// schedule was fetched through says so itself (and knows about the waiting list), the
/// others by their booked lists.
SharedLesson shareLesson(
  Lesson lesson, {
  required int locationId,
  required String fetchedBy,
  required Map<int, Map<String, BookingStatus>> bookings,
}) => SharedLesson(
  lesson: lesson,
  locationId: locationId,
  bookings: {
    ...?bookings[lesson.id],
    if (lesson.bookingStatus.isMine) fetchedBy: lesson.bookingStatus,
  },
);

/// How many days back "History" looks.
const kHistoryDays = 365;

/// Past lessons of one account, newest first. Read-only: the calendar sync does not look
/// at these.
final lessonHistoryProvider = FutureProvider.autoDispose.family<List<Lesson>, String>((
  ref,
  account,
) async {
  final api = ref.watch(accountApiProvider(account));
  ref.watch(cacheServiceProvider);
  final locationId = ref.watch(accountLocationProvider(account));
  final today = dayOf(clock.now());
  return _fetchOrCached(
    ref,
    CacheService.scoped(account, 'history:$locationId'),
    () => api.bookedLessons(locationId, addDays(today, -kHistoryDays), today),
    select: (lessons) =>
        lessons.where((l) => l.isPast).toList()..sort((a, b) => b.startUtc.compareTo(a.startUtc)),
  );
});

/// Everyone's past lessons together, newest first.
final allHistoryProvider = Provider.autoDispose<AsyncValue<List<SharedLesson>>>(
  (ref) => _combine(ref, (id) => ref.watch(lessonHistoryProvider(id)), newestFirst: true),
);

final historyFailuresProvider = Provider.autoDispose<List<(Account, Object)>>(
  (ref) => _failures(ref, (id) => ref.watch(lessonHistoryProvider(id))),
);

/// The details of lessons that have taken place, stored permanently. The history list is
/// the thin variant (no trainer, no room); who taught the lesson comes from a separate call
/// per lesson. That call only happens for cards that scroll into view, exactly once per
/// lesson.
class PastLessonDetails {
  PastLessonDetails(this._api, this._cache, String account)
    : _key = CacheService.scoped(account, 'history-details');

  final SportivityApi _api;
  final CacheService _cache;

  final String _key;
  Future<Map<int, CachedLesson>>? _loaded;
  final _failed = <int>{};
  final _pending = <int, Future<Lesson?>>{};

  /// From the cache, otherwise from the server, once. Null if the server does not know the
  /// lesson (any more); that is not retried during this session.
  Future<Lesson?> load(int lessonId) async {
    final known = await (_loaded ??= _cache.loadDetails(key: _key));
    if (known[lessonId] case final hit?) return hit.lesson;
    if (_failed.contains(lessonId)) return null;
    // Mind the braces: `() => _pending.remove(id)` would return the removed future, and
    // whenComplete waits for whatever its callback returns — so for itself.
    return _pending[lessonId] ??= _fetch(known, lessonId).whenComplete(() {
      _pending.remove(lessonId);
    });
  }

  Future<Lesson?> _fetch(Map<int, CachedLesson> known, int lessonId) async {
    try {
      final lesson = await _api.lesson(lessonId);
      known[lessonId] = (lesson: lesson, fetchedAt: clock.now());
      await _cache.saveDetails(known, key: _key);
      return lesson;
    } on Exception {
      _failed.add(lessonId);
      return null;
    }
  }
}

final pastLessonDetailsProvider = Provider.family<PastLessonDetails, String>((ref, account) {
  // A new session starts with an empty memory; the persistent cache has already been wiped
  // on logout.
  ref.watch(sessionProvider.select((s) => s.value?.account(account)?.needsLogin));
  return PastLessonDetails(
    ref.watch(accountApiProvider(account)),
    ref.watch(cacheServiceProvider),
    account,
  );
});

/// An account and a lesson as that account sees it.
typedef AccountLesson = (String account, int lessonId);

/// A single lesson from the history, completed with trainer and room once they are known.
final pastLessonProvider = FutureProvider.autoDispose.family<Lesson?, AccountLesson>(
  (ref, key) => ref.watch(pastLessonDetailsProvider(key.$1)).load(key.$2),
);

/// Lessons as a list last showed them, by location and id. A card hands its lesson over
/// when it is tapped, so the detail screen has something to draw at once — and something to
/// fall back on without a connection — while every page keeps a plain URL.
class LessonPreviews {
  final _byId = <(int, int), SharedLesson>{};

  void remember(SharedLesson lesson) => _byId[(lesson.locationId, lesson.lesson.id)] = lesson;

  SharedLesson? find(int locationId, int id) => _byId[(locationId, id)];

  /// The lesson as [account] saw it in the list: with its own status, not someone else's.
  Lesson? of(int locationId, int id, String account) {
    final known = find(locationId, id);
    return known?.lesson.copyWith(
      bookingStatus: known.bookings[account] ?? const BookingStatus(''),
    );
  }
}

final lessonPreviewsProvider = Provider<LessonPreviews>((ref) {
  // Somebody else's lessons must not survive a sign-out.
  ref.watch(sessionProvider.select((s) => s.value?.accounts.map((a) => a.id).join(',')));
  return LessonPreviews();
});

/// A single lesson in full, as one account sees it (its own status, and whether it may
/// book). When the server cannot be reached: the lesson as the list showed it, or as it
/// was stored with the booked lessons, under the offline notice.
final lessonProvider = FutureProvider.autoDispose.family<Lesson, AccountLesson>((ref, key) async {
  final (account, id) = key;
  final api = ref.watch(accountApiProvider(account));
  final locationId = ref.watch(accountLocationProvider(account));
  try {
    final lesson = await api.lesson(id);
    ref.read(offlineProvider.notifier).report(offline: false);
    // A single lesson comes without the gym's clock times; the list it was tapped in had them.
    return lesson.keepingGymTimeOf(ref.read(lessonPreviewsProvider).find(locationId, id)?.lesson);
  } on SportivityException catch (e) {
    if (!e.isUnreachable) rethrow;
    final known =
        ref.read(lessonPreviewsProvider).of(locationId, id, account) ??
        (await ref
                .read(cacheServiceProvider)
                .loadDetails(key: CacheService.scoped(account, 'details')))[id]
            ?.lesson;
    if (known == null) rethrow;
    ref.read(offlineProvider.notifier).report(offline: true);
    return known;
  }
});

/// The favourites of the selected account that are still to come. A favourite is a whole
/// series, of which the server lists the lessons of about the coming week; one that is
/// over can no longer be booked and has no place here.
final likedLessonsProvider = FutureProvider.autoDispose<List<Lesson>>((ref) async {
  final api = ref.watch(apiProvider);
  final lessons = await api.likedLessons(ref.watch(locationIdProvider));
  return [
    for (final lesson in lessons)
      if (!lesson.isPast) lesson,
  ];
});
