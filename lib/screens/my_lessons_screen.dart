import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../utils/errors.dart';
import '../models/account.dart';
import '../models/lesson.dart';
import '../providers/lessons_provider.dart';
import '../providers/session_provider.dart';
import '../router/app_router.dart';
import '../widgets/account_chip.dart';
import '../widgets/async_view.dart';
import '../widgets/favourites_list.dart';
import '../widgets/placeholders.dart';
import '../widgets/lesson_card.dart';
import '../widgets/responsive.dart';
import '../widgets/refreshable.dart';

@RoutePage()
class MyLessonsScreen extends ConsumerStatefulWidget {
  const MyLessonsScreen({super.key, @QueryParam('tab') this.tab});

  /// Which list to open on: `favourites` or `history`; anything else is the upcoming lessons.
  final String? tab;

  @override
  ConsumerState<MyLessonsScreen> createState() => _MyLessonsScreenState();
}

class _MyLessonsScreenState extends ConsumerState<MyLessonsScreen> {
  late _Tab _tab = _Tab.values.asNameMap()[widget.tab] ?? _Tab.upcoming;
  bool get _history => _tab == _Tab.history;

  @override
  void didUpdateWidget(MyLessonsScreen old) {
    super.didUpdateWidget(old);
    // A link to another list while this screen is already there.
    if (widget.tab != old.tab) _tab = _Tab.values.asNameMap()[widget.tab] ?? _Tab.upcoming;
  }

  List<Account> get _accounts => ref.read(sessionProvider).value?.active ?? const [];

  /// Everyone's list again. One account failing does not stop the others; what went wrong
  /// is said once.
  Future<void> _refresh() async {
    try {
      if (_tab == _Tab.favourites) return await ref.refresh(likedLessonsProvider.future);
      await Future.wait([
        for (final account in _accounts)
          if (_history)
            ref.refresh(lessonHistoryProvider(account.id).future)
          else
            ref.read(bookedLessonsProvider(account.id).notifier).refreshAndSync(),
      ]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(describeError(context.l10n, e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final AsyncValue<List<SharedLesson>> lessons = _history
        ? ref.watch(allHistoryProvider)
        : ref.watch(allBookedLessonsProvider);
    // An account whose list could not be fetched while another's could: say so, or its
    // lessons would simply be missing.
    final failures = _history
        ? ref.watch(historyFailuresProvider)
        : ref.watch(bookedFailuresProvider);
    final session = ref.watch(sessionProvider).value;
    final multiple = session?.multiple ?? false;
    List<Account> owners(SharedLesson lesson) => [
      if (multiple)
        for (final a in session!.accounts)
          if (lesson.bookings.containsKey(a.id)) a,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabMyLessons),
        actions: [
          // The favourites are one member's; the other two lists are everyone's together.
          if (_tab == _Tab.favourites) const AccountAction(),
          RefreshAction(onRefresh: _refresh),
        ],
      ),
      body: Column(
        children: [
          // In the same column as the cards below, and no wider than it needs to be: across
          // a desktop window two segments of 600 pixels each are not a switch any more.
          LayoutBuilder(
            builder: (context, constraints) {
              final side = ((constraints.maxWidth - 1200) / 2).clamp(12.0, double.infinity) + 4;
              return Padding(
                padding: EdgeInsets.fromLTRB(side, 8, side, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<_Tab>(
                        segments: [
                          ButtonSegment(value: _Tab.upcoming, label: Text(l10n.myLessonsUpcoming)),
                          ButtonSegment(
                            value: _Tab.favourites,
                            label: Text(l10n.myLessonsFavourites),
                          ),
                          ButtonSegment(value: _Tab.history, label: Text(l10n.myLessonsHistory)),
                        ],
                        selected: {_tab},
                        showSelectedIcon: false,
                        onSelectionChanged: (s) => setState(() => _tab = s.single),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (_tab == _Tab.favourites)
            const Expanded(child: FavouritesList())
          else ...[
            for (final (account, error) in failures)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  l10n.accountResult(accountLabel(l10n, account), describeError(l10n, error)),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: Refreshable(
                onRefresh: _refresh,
                child: AsyncView(
                  value: lessons,
                  placeholder: [
                    for (final l in placeholderLessons) SharedLesson(lesson: l, locationId: 0),
                  ],
                  onRetry: () {
                    for (final account in _accounts) {
                      ref.invalidate(
                        _history
                            ? lessonHistoryProvider(account.id)
                            : bookedLessonsProvider(account.id),
                      );
                    }
                  },
                  builder: (all) {
                    // The booked list starts at midnight (the calendar sync wants the whole
                    // day), but this morning's lesson is not "upcoming" tonight: it is in the
                    // history.
                    final lessons = _history
                        ? all
                        : [
                            for (final l in all)
                              if (!l.lesson.isPast) l,
                          ];
                    return lessons.isEmpty
                        ? EmptyView(_history ? l10n.myLessonsHistoryEmpty : l10n.myLessonsEmpty)
                        // Lazy: in the history every card fetches who taught the lesson itself,
                        // and that should only happen for what is in view.
                        : LazyCardGrid(
                            itemCount: lessons.length,
                            itemBuilder: (context, i) => _history
                                ? _PastLessonCard(lesson: lessons[i], owners: owners(lessons[i]))
                                : LessonCard(
                                    lesson: lessons[i].shown,
                                    owners: owners(lessons[i]),
                                    showDate: true,
                                    onTap: () => openLesson(context, ref, lessons[i]),
                                  ),
                          );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _Tab { upcoming, favourites, history }

/// A lesson from the history. The list itself only knows name and time; trainer and room
/// are fetched once the card comes into view, and then appear by themselves.
class _PastLessonCard extends ConsumerWidget {
  const _PastLessonCard({required this.lesson, required this.owners});

  final SharedLesson lesson;
  final List<Account> owners;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fetched through whoever took part first: the lesson is the same for everyone in it.
    // (Nobody at all in the placeholder that stands in while the list loads.)
    final owner = lesson.bookings.keys.firstOrNull;
    final details = owner == null
        ? const AsyncData<Lesson?>(null)
        : ref.watch(pastLessonProvider((owner, lesson.lesson.id)));
    // The times and the status remain those from the list; the details only fill in.
    final listed = lesson.shown;
    final shown =
        details.value?.copyWith(bookingStatus: listed.bookingStatus).keepingGymTimeOf(listed) ??
        listed;
    return LessonCard(
      lesson: shown,
      owners: owners,
      showDate: true,
      onTap: () => openLesson(
        context,
        ref,
        SharedLesson(lesson: shown, locationId: lesson.locationId, bookings: lesson.bookings),
      ),
    );
  }
}
