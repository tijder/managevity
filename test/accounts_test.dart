import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/lesson.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/models/session.dart';
import 'package:managevity/models/sync_settings.dart';
import 'package:managevity/providers/lessons_provider.dart';
import 'package:managevity/providers/services.dart';
import 'package:managevity/providers/session_provider.dart';
import 'package:managevity/providers/sync_provider.dart';
import 'package:managevity/services/calendar/calendar_sync_target.dart';
import 'package:managevity/services/calendar/sync_engine.dart';
import 'package:managevity/services/credential_store.dart';
import 'package:managevity/services/sportivity_api.dart';
import 'package:managevity/utils/dates.dart';
import 'package:managevity/utils/errors.dart';

import 'fixtures/fixtures.dart';
import 'services/calendar/sync_engine_test.dart' show FakeCalendarTarget;

/// The server cannot be reached and nothing was stored: an error, not an empty list.
class _FailingApi extends FakeSportivityApi {
  @override
  Future<List<Lesson>> bookedLessons(int locationId, DateTime from, DateTime to) =>
      throw const SportivityException(AppError.network);
}

/// Several accounts side by side: each test gets a client per account id.
void main() {
  const downtown = Location(id: 7, name: 'Downtown');

  late Map<String, FakeSportivityApi> apis;
  late FakeCredentialStore store;
  late FakeSettingsService settings;
  late FakeCacheService cache;

  ProviderContainer build({
    List<Account> accounts = const [],
    Set<String> signedIn = const {},
    CalendarSyncTarget? target,
  }) {
    apis = {};
    store = FakeCredentialStore();
    for (final id in signedIn) {
      store.sessions[id] = Session(token: 'token-$id');
    }
    settings = FakeSettingsService(accounts: accounts);
    cache = FakeCacheService();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        apiFactoryProvider.overrideWithValue((id) => apis.putIfAbsent(id, FakeSportivityApi.new)),
        credentialStoreProvider.overrideWithValue(store),
        settingsServiceProvider.overrideWithValue(settings),
        cacheServiceProvider.overrideWithValue(cache),
        syncIndexStoreProvider.overrideWithValue(MemorySyncIndexStore()),
        syncTargetFactoryProvider.overrideWithValue((_, _) async => target),
        syncLockProvider.overrideWithValue(noSyncLock),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  const robin = Account(id: 'a1', user: 'robin', location: downtown);
  const sam = Account(id: 'a2', user: 'sam', location: downtown);

  test('a second person signing in is added next to the first', () async {
    final container = build(accounts: const [robin], signedIn: {'a1'});
    final notifier = container.read(sessionProvider.notifier);
    await container.read(sessionProvider.future);

    final added = await notifier.login('sam', 'pw', remember: true);
    expect(added.id, 'a2');
    var session = container.read(sessionProvider).value!;
    expect([for (final a in session.accounts) a.id], ['a1', 'a2']);
    // Each has their own session and password; the first one's are untouched.
    expect(store.sessions.keys, {'a1', 'a2'});
    expect(store.logins['a2']?.password, 'pw');
    expect(store.logins['a1'], isNull);
    // The newcomer still has to choose a location; the personal pages stay with the first.
    expect((session.pending?.id, session.selected?.id), ('a2', 'a1'));

    await notifier.chooseLocation(downtown);
    session = container.read(sessionProvider).value!;
    expect((session.pending, session.active.length, session.selected?.id), (null, 2, 'a1'));
    expect([for (final a in settings.accounts) a.location?.id], [7, 7]);
  });

  test('signing in again as someone who is already here does not add them twice', () async {
    final container = build(accounts: const [robin, sam], signedIn: {'a2'});
    final notifier = container.read(sessionProvider.notifier);
    expect((await container.read(sessionProvider.future)).account('a1')!.needsLogin, isTrue);

    final account = await notifier.login('Robin', 'pw', remember: false);
    expect((account.id, account.location?.id), ('a1', 7));
    final session = container.read(sessionProvider).value!;
    expect(session.accounts, hasLength(2));
    expect(session.account('a1')!.needsLogin, isFalse);
  });

  test('a wrong password for an account that is signed in does not sign it out', () async {
    final container = build(accounts: const [robin], signedIn: {'a1'});
    await container.read(sessionProvider.future);
    apis['a1'] = FakeSportivityApi(loginError: const SportivityException(AppError.loginFailed))
      ..session = store.sessions['a1'];
    container.invalidate(accountApiProvider('a1'));

    await expectLater(
      container.read(sessionProvider.notifier).login('robin', 'wrong', remember: true),
      throwsA(isA<SportivityException>()),
    );
    expect(apis['a1']!.session?.token, 'token-a1');
    expect(store.sessions['a1']?.token, 'token-a1');
    expect(store.logins, isEmpty);
  });

  test('a refused token without a stored password marks only that account', () async {
    final container = build(accounts: const [robin, sam], signedIn: {'a1', 'a2'});
    await container.read(sessionProvider.future);
    // Robin has a stored password, Sam does not.
    store.logins['a1'] = const SportivityCredentials('robin', 'pw');

    expect(await apis['a2']!.onSessionExpired!(), isNull);
    var session = container.read(sessionProvider).value!;
    expect((session.account('a1')!.needsLogin, session.account('a2')!.needsLogin), (false, true));
    expect(store.sessions.keys, {'a1'});
    expect(session.active.single.id, 'a1');

    // Robin's is renewed silently.
    expect((await apis['a1']!.onSessionExpired!())?.token, 'fake');
    session = container.read(sessionProvider).value!;
    expect(session.account('a1')!.needsLogin, isFalse);
    expect(store.sessions['a1']?.token, 'fake');
  });

  test('signing one account out leaves the other, its cache and its calendar', () async {
    final container = build(accounts: const [robin, sam], signedIn: {'a1', 'a2'});
    for (final id in ['a1', 'a2']) {
      store.calDavs[id] = CalDavCredentials(baseUrl: 'https://d', username: id, password: 'p');
      settings.syncs[id] = const SyncSettings(kind: SyncTargetKind.calDav, calendarId: 'cal');
      await cache.saveLessons('$id/booked:7', [lessonFixture(start: DateTime(2026, 9, 22, 19))]);
    }
    await cache.saveLessons('schedule:7:2026-09-21', [lessonFixture(start: DateTime(2026, 9, 22))]);
    final notifier = container.read(sessionProvider.notifier);
    await container.read(sessionProvider.future);
    await notifier.select('a2');
    expect((await container.read(syncProvider('a1').future)).enabled, isTrue);

    await notifier.logout();
    final session = container.read(sessionProvider).value!;
    expect((session.accounts.single.id, session.selected?.id), ('a1', 'a1'));
    expect(store.sessions.keys, {'a1'});
    expect(store.calDavs.keys, {'a1'});
    expect((settings.syncs['a1']!.enabled, settings.syncs['a2']!.enabled), (true, false));
    expect(await cache.loadLessons('a2/booked:7'), isEmpty);
    expect(await cache.loadLessons('a1/booked:7'), hasLength(1));
    expect(await cache.loadLessons('schedule:7:2026-09-21'), hasLength(1));
    expect(apis['a2']!.session, isNull);
    // The sync shown is now the remaining account's.
    expect((await container.read(syncProvider('a1').future)).enabled, isTrue);

    // Sam comes back: same id, so the calendar index is found again.
    expect((await notifier.login('sam', 'pw', remember: false)).id, 'a2');
  });

  test('the demo can sit next to a real account and is told apart', () async {
    final container = build(accounts: const [robin], signedIn: {'a1'});
    apis['a2'] = FakeSportivityApi();
    await container.read(sessionProvider.future);
    // The real client decides by the session; the fake never is the demo.
    final added = await container
        .read(sessionProvider.notifier)
        .login('demo', 'demo', remember: false);
    expect((added.id, added.demo), ('a2', false));
    expect(container.read(sessionProvider).value!.demo, isFalse);
  });

  group('lessons of several accounts together', () {
    final tomorrow = addDays(DateTime.now(), 1, hour: 19);
    Lesson yoga({String? status}) => lessonFixture(id: 5, start: tomorrow, status: status);
    Lesson judo({String? status}) =>
        lessonFixture(id: 6, description: 'Judo', start: tomorrow, status: status);

    ProviderContainer both(FakeSportivityApi first, FakeSportivityApi second) {
      final container = build(accounts: const [robin, sam], signedIn: {'a1', 'a2'});
      apis['a1'] = first;
      apis['a2'] = second;
      return container;
    }

    test('a lesson two of them are in appears once, with both', () async {
      final container = both(
        FakeSportivityApi(
          lessons: [
            yoga(status: 'Booked'),
            judo(),
          ],
        ),
        FakeSportivityApi(
          lessons: [
            yoga(status: 'Booked'),
            judo(status: 'Booked'),
          ],
        ),
      );
      await container.read(sessionProvider.future);
      await container.read(bookedLessonsProvider('a1').future);
      await container.read(bookedLessonsProvider('a2').future);

      final all = container.read(allBookedLessonsProvider).value!;
      expect({for (final l in all) l.lesson.id: l.bookings.keys.join('+')}, {5: 'a1+a2', 6: 'a2'});
      expect(container.read(bookedFailuresProvider), isEmpty);
    });

    test('the schedule is asked for once per location, not once per account', () async {
      final first = FakeSportivityApi(lessons: [yoga(), judo()]);
      final second = FakeSportivityApi(
        lessons: [
          yoga(),
          judo(status: 'Booked'),
        ],
      );
      final container = both(first, second);
      await container.read(sessionProvider.future);
      final day = dayOf(tomorrow);
      final lessons = await container.read(scheduleProvider((7, day)).future);
      await container.read(bookedLessonsProvider('a2').future);

      // (The day, and the week it belongs to as a head start: both through the first.)
      expect(first.scheduleCalls, isNotEmpty);
      expect(second.scheduleCalls, isEmpty);
      // Whose booking it is comes from the other account's own list.
      final bookings = container.read(bookingsAtProvider(7));
      final shared = [
        for (final l in lessons) shareLesson(l, locationId: 7, fetchedBy: 'a1', bookings: bookings),
      ];
      expect({for (final l in shared) l.lesson.id: l.bookings.keys.join('+')}, {5: '', 6: 'a2'});
      expect(shared.last.shown.bookingStatus.isBooked, isTrue);
    });

    test('one account failing does not hide the other, and is reported', () async {
      final container = both(FakeSportivityApi(lessons: [yoga(status: 'Booked')]), _FailingApi());
      await container.read(sessionProvider.future);
      await container.read(bookedLessonsProvider('a1').future);
      await expectLater(
        container.read(bookedLessonsProvider('a2').future),
        throwsA(isA<SportivityException>()),
      );

      expect(container.read(allBookedLessonsProvider).value, hasLength(1));
      final failure = container.read(bookedFailuresProvider).single;
      expect(failure.$1.id, 'a2');
      expect(failure.$2, isA<SportivityException>());
    });

    test('accounts at different locations each get their own schedule', () async {
      const uptown = Location(id: 9, name: 'Uptown');
      final container = build(
        accounts: [
          robin,
          Account(id: 'a2', user: 'sam', location: uptown),
        ],
        signedIn: {'a1', 'a2'},
      );
      apis['a1'] = FakeSportivityApi(lessons: [yoga()]);
      apis['a2'] = FakeSportivityApi(lessons: [judo()]);
      await container.read(sessionProvider.future);
      expect([for (final l in container.read(locationsInUseProvider)) l.id], [7, 9]);

      final day = dayOf(tomorrow);
      expect((await container.read(scheduleProvider((7, day)).future)).single.id, 5);
      expect((await container.read(scheduleProvider((9, day)).future)).single.id, 6);
      expect(apis['a1']!.scheduleCalls, isNotEmpty);
      expect(apis['a2']!.scheduleCalls, isNotEmpty);
    });
  });

  group('calendar sync per account', () {
    final tomorrow = addDays(DateTime.now(), 1, hour: 19);

    test('two accounts in one calendar keep their own events', () async {
      final target = FakeCalendarTarget();
      final container = build(accounts: const [robin, sam], signedIn: {'a1', 'a2'}, target: target);
      apis['a1'] = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      final second = apis['a2'] = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      for (final id in ['a1', 'a2']) {
        settings.syncs[id] = const SyncSettings(kind: SyncTargetKind.calDav, calendarId: 'cal');
      }
      await container.read(sessionProvider.future);

      await container.read(bookedLessonsProvider('a1').notifier).refreshAndSync();
      await container.read(bookedLessonsProvider('a2').notifier).refreshAndSync();
      // The same lesson twice, told apart by UID and by name. The first account keeps the
      // UID from before there were accounts.
      expect(
        {for (final e in target.events.values) e.uid: e.title},
        {
          'lesson-5@managevity.g4d.nl': 'Yoga (robin)',
          'lesson-5-a2@managevity.g4d.nl': 'Yoga (sam)',
        },
      );

      // Sam cancels: Sam's event goes, Robin's stays.
      await container.read(bookedLessonsProvider('a2').notifier).cancel(second.lessons.single);
      await container.read(syncProvider('a2').notifier).idle;
      expect([for (final e in target.events.values) e.uid], ['lesson-5@managevity.g4d.nl']);
      expect(settings.syncs['a1']!.lastError, isNull);
    });

    test('one account syncing does not touch a calendar only the other chose', () async {
      final target = FakeCalendarTarget();
      final container = build(accounts: const [robin, sam], signedIn: {'a1', 'a2'}, target: target);
      apis['a1'] = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      apis['a2'] = FakeSportivityApi(
        lessons: [lessonFixture(id: 6, start: tomorrow, status: 'Booked')],
      );
      settings.syncs['a1'] = const SyncSettings(kind: SyncTargetKind.calDav, calendarId: 'cal');
      await container.read(sessionProvider.future);

      await container.read(bookedLessonsProvider('a1').notifier).refreshAndSync();
      expect(await container.read(bookedLessonsProvider('a2').notifier).refreshAndSync(), isNull);
      expect([for (final e in target.events.values) e.uid], ['lesson-5@managevity.g4d.nl']);
    });
  });
}
