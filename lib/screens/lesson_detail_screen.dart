import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../utils/dates.dart';
import '../utils/errors.dart';
import '../models/account.dart';
import '../models/lesson.dart';
import '../providers/lessons_provider.dart';
import '../providers/services.dart';
import '../providers/session_provider.dart';
import '../services/sportivity_api.dart';
import '../utils/color.dart';
import '../utils/html_text.dart';
import '../widgets/account_chip.dart';
import '../widgets/async_view.dart';
import '../widgets/confirm_action.dart';
import '../widgets/responsive.dart';
import '../widgets/placeholders.dart';

@RoutePage()
class LessonDetailScreen extends ConsumerStatefulWidget {
  const LessonDetailScreen({
    super.key,
    @PathParam('id') required this.lessonId,
    @QueryParam('location') this.location,
  });

  final int lessonId;

  /// Where the lesson is, when the accounts go to more than one location (lesson numbers
  /// are a gym's own). Without it: the selected account's location.
  final int? location;

  @override
  ConsumerState<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends ConsumerState<LessonDetailScreen> {
  bool _busy = false;

  /// What the heart shows while (and after) the server is told; null follows the lesson.
  bool? _liked;
  bool _liking = false;

  /// Runs a booking action and says how it went.
  Future<void> _run(Future<String> Function() action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      messenger.showSnackBar(SnackBar(content: Text(await action())));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _outcome(AppLocalizations l10n, BookingResult result) =>
      result.message ?? (result.success ? l10n.actionDone : l10n.actionFailed);

  /// Books [lesson] for [account]. [named]: several accounts are signed in, so every
  /// question says whose booking it is about.
  Future<BookingResult> _bookFor(Account account, Lesson lesson, {required bool named}) async {
    final booked = ref.read(bookedLessonsProvider(account.id).notifier);
    final result = await booked.book(lesson);
    // First without buying. Only if the API says payment is required, and only after an
    // explicit yes with the amount on screen, again with BuyLesson.
    if (result.success || !result.needsPayment || !mounted) return result;
    final amount = result.lesson?.amount ?? lesson.amount;
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: l10n.lessonBuyTitle,
      lines: [
        if (named) l10n.lessonForAccount(accountLabel(l10n, account)),
        _what(lesson),
        amount == null ? l10n.lessonBuyUnknownAmount : l10n.lessonBuyAmount(amount),
      ],
      confirmLabel: l10n.lessonBuyConfirm,
    );
    return confirmed ? booked.book(lesson, buy: true) : result;
  }

  Future<void> _book(Account account, Lesson lesson, {required bool named}) => _run(() async {
    final l10n = context.l10n;
    final outcome = _outcome(l10n, await _bookFor(account, lesson, named: named));
    return named ? l10n.accountResult(accountLabel(l10n, account), outcome) : outcome;
  });

  /// One after the other, each with its own answer: one account being refused (full, no
  /// credit) does not keep the next from booking, and a lesson that costs money is asked
  /// about per account.
  Future<void> _bookAll(List<(Account, Lesson)> bookable) => _run(() async {
    final l10n = context.l10n;
    final lines = <String>[];
    for (final (account, lesson) in bookable) {
      if (!mounted) break;
      String outcome;
      try {
        outcome = _outcome(l10n, await _bookFor(account, lesson, named: true));
      } catch (e) {
        outcome = describeError(l10n, e);
      }
      lines.add(l10n.accountResult(accountLabel(l10n, account), outcome));
    }
    return lines.join('\n');
  });

  /// The lesson in one line, for a question about it: which one, and when.
  String _what(Lesson lesson) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final time = DateFormat.Hm(locale);
    return '${lesson.description}\n${DateFormat.MMMMEEEEd(locale).format(lesson.start)}  ·  '
        '${time.format(lesson.start)} – ${time.format(lesson.end)}';
  }

  Future<void> _cancel(Account account, Lesson lesson, {required bool named}) async {
    final l10n = context.l10n;
    final confirmed = await confirmAction(
      context,
      title: l10n.lessonCancelConfirm,
      lines: [if (named) l10n.lessonForAccount(accountLabel(l10n, account)), _what(lesson)],
      confirmLabel: l10n.lessonCancel,
    );
    if (confirmed && mounted) {
      await _run(() async {
        final result = await ref.read(bookedLessonsProvider(account.id).notifier).cancel(lesson);
        final outcome = _outcome(l10n, result);
        return named ? l10n.accountResult(accountLabel(l10n, account), outcome) : outcome;
      });
    }
  }

  /// The favourites are personal: the heart is [account]'s.
  Future<void> _toggleLike(Account account, Lesson lesson) async {
    if (_liking) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final like = !(_liked ?? lesson.liked);
    // The heart turns at once; a second tap waits until the server has heard the first.
    setState(() {
      _liking = true;
      _liked = like;
    });
    try {
      await ref
          .read(accountApiProvider(account.id))
          .likeLesson(lesson.id, account.location!.id, like: like);
      ref.invalidate(lessonProvider((account.id, lesson.id)));
      ref.invalidate(likedLessonsProvider);
      // The schedule shows the heart too.
      final locationId = account.location!.id, day = dayOf(lesson.start);
      ref.invalidate(scheduleWeekProvider((locationId, weekOf(day))));
      ref.invalidate(scheduleProvider((locationId, day)));
    } catch (e) {
      if (mounted) setState(() => _liked = null);
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final session = ref.watch(sessionProvider).value;
    final locationId = widget.location ?? session?.location?.id;
    // Everyone who goes to this location can book the lesson. The selected account comes
    // first: its copy of the lesson is the one shown, and the heart is its favourite.
    final accounts = [
      for (final a in session?.active ?? const <Account>[])
        if (a.location!.id == locationId) a,
    ];
    final primary =
        accounts.where((a) => a.id == session?.selected?.id).firstOrNull ?? accounts.firstOrNull;
    if (primary == null || locationId == null) {
      return Scaffold(appBar: AppBar(), body: EmptyView(l10n.listEmpty));
    }
    final id = widget.lessonId;
    final loaded = ref.watch(lessonProvider((primary.id, id)));
    // What the list knew, until the full lesson is in: the page is there at once. Nothing
    // can be done with it yet (see the buttons below) — a status from a list may be old.
    final preview = ref.watch(lessonPreviewsProvider).of(locationId, id, primary.id);
    final value = loaded.hasValue || loaded.hasError || preview == null
        ? loaded
        : AsyncData(preview);
    final lesson = loaded.value;
    final shown = value.value;
    final liked = _liked ?? lesson?.liked ?? false;
    // With several accounts here: each as it sees the lesson itself, since whether it is
    // booked (and may book) differs per account.
    final named = session?.multiple ?? false;
    final several = accounts.length > 1;
    final views = [
      if (several)
        for (final a in accounts)
          (a, a.id == primary.id ? loaded : ref.watch(lessonProvider((a.id, id)))),
    ];
    final bookable = [
      for (final (account, view) in views)
        if (view.value case final l? when !l.bookingStatus.isMine && _canBook(l)) (account, l),
    ];

    Widget? bottom;
    if (shown != null && !several) {
      bottom = _action(l10n, primary, shown, enabled: lesson != null && !_busy, named: named);
    } else if (shown != null && shown.hasStarted) {
      bottom = _over(l10n, shown);
    } else if (bookable.length > 1) {
      bottom = FilledButton.icon(
        onPressed: _busy ? null : () => _bookAll(bookable),
        icon: const Icon(Icons.event_available),
        label: Text(l10n.lessonBookAll),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(shown?.description ?? ''),
        actions: [
          if (lesson != null)
            IconButton(
              tooltip: l10n.lessonLike,
              isSelected: liked,
              icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
              onPressed: () => _toggleLike(primary, lesson),
            ),
        ],
      ),
      // The button is pinned to the bottom: with a long description you do not have to
      // scroll to be able to book.
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(width: double.infinity, child: bottom),
                  ),
                ),
              ),
            ),
      body: AsyncView(
        value: value,
        placeholder: placeholderLesson,
        onRetry: () {
          for (final account in accounts) {
            ref.invalidate(lessonProvider((account.id, id)));
          }
        },
        builder: (lesson) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final time = DateFormat.Hm(locale);
          final accent = parseHexColor(lesson.color) ?? scheme.primary;
          // The band may have the raw lesson colour; text in that colour has to stay legible.
          final accentText = readableOn(accent, theme.brightness);
          final place = [lesson.room, lesson.locationName].nonNulls.join(', ');
          final info = lesson.additionalInformation;
          return ResponsiveListView(
            padding: 16,
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(height: 8, color: accent),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (lesson.activity != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                lesson.activity!.toUpperCase(),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: accentText,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                          Text(lesson.description, style: theme.textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat.yMMMMEEEEd(locale).format(lesson.start)}  ·  '
                            '${time.format(lesson.start)} – ${time.format(lesson.end)}',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (!several && lesson.bookingStatus.isMine) ...[
                            const SizedBox(height: 12),
                            Chip(
                              avatar: Icon(
                                lesson.bookingStatus.isBooked
                                    ? Icons.check
                                    : Icons.hourglass_bottom,
                                size: 18,
                              ),
                              label: Text(
                                lesson.bookingStatus.isBooked
                                    ? l10n.lessonBooked
                                    : l10n.lessonWaitingList,
                              ),
                              backgroundColor: scheme.primaryContainer,
                              side: BorderSide.none,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (several) ...[
                const SizedBox(height: 8),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Text(l10n.lessonWhoTitle, style: theme.textTheme.titleSmall),
                      ),
                      for (final (account, view) in views) _who(l10n, account, view),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    children: [
                      if (lesson.trainer != null)
                        InfoRow(
                          icon: Icons.person_outline,
                          label: l10n.lessonTrainer,
                          value: lesson.trainer!,
                        ),
                      if (place.isNotEmpty)
                        InfoRow(icon: Icons.place_outlined, label: l10n.lessonRoom, value: place),
                      if (lesson.participants != null)
                        InfoRow(
                          icon: Icons.groups_outlined,
                          label: l10n.lessonParticipants,
                          value: switch ((lesson.maximumParticipants, lesson.spotsLeft)) {
                            (final max?, final left?) => [
                              l10n.lessonGoingOfMax(lesson.participants!, max),
                              if (lesson.isFull) l10n.lessonFull else l10n.lessonSpotsFree(left),
                            ].join(' · '),
                            _ => l10n.lessonGoing(lesson.participants!),
                          },
                        ),
                    ],
                  ),
                ),
              ),
              if (info != null) ...[
                SectionTitle(l10n.lessonAbout),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SelectableText(htmlToText(info), style: theme.textTheme.bodyLarge),
                ),
              ],
              if (lesson.warning != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                  child: Text(lesson.warning!, style: TextStyle(color: scheme.error)),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Still open to someone who is not in it: not started, and either room or a waiting list.
  bool _canBook(Lesson lesson) =>
      !lesson.hasStarted && (!lesson.isFull || lesson.canUseWaitingList);

  Widget _over(AppLocalizations l10n, Lesson lesson) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(lesson.isPast ? l10n.lessonPast : l10n.lessonStarted, textAlign: TextAlign.center),
  );

  /// The one button of a lesson only one account can book.
  Widget _action(
    AppLocalizations l10n,
    Account account,
    Lesson lesson, {
    required bool enabled,
    required bool named,
  }) {
    if (lesson.hasStarted) return _over(l10n, lesson);
    if (lesson.bookingStatus.isMine) {
      return OutlinedButton.icon(
        onPressed: enabled ? () => _cancel(account, lesson, named: named) : null,
        icon: const Icon(Icons.event_busy),
        label: Text(l10n.lessonCancel),
      );
    }
    final full = lesson.isFull;
    if (full && !lesson.canUseWaitingList) {
      return FilledButton(onPressed: null, child: Text(l10n.lessonFull));
    }
    return FilledButton.icon(
      onPressed: enabled ? () => _book(account, lesson, named: named) : null,
      icon: const Icon(Icons.event_available),
      label: Text(full ? l10n.lessonJoinWaitingList : l10n.lessonBook),
    );
  }

  /// One account's line on a lesson several can book: where it stands, and its own button.
  /// The button only works once that account's own copy of the lesson is in — the status
  /// decides what the button does, and only the server knows it for sure.
  Widget _who(AppLocalizations l10n, Account account, AsyncValue<Lesson> view) {
    final scheme = Theme.of(context).colorScheme;
    final lesson = view.value;
    final String status;
    if (lesson == null) {
      status = view.hasError ? describeError(l10n, view.error!) : '…';
    } else if (lesson.bookingStatus.isBooked) {
      status = l10n.lessonBooked;
    } else if (lesson.bookingStatus.isWaitingList) {
      status = l10n.lessonWaitingList;
    } else {
      status = [l10n.lessonNotBooked, if (lesson.isFull) l10n.lessonFull].join(' · ');
    }
    Widget? button;
    if (lesson != null && !lesson.hasStarted) {
      if (lesson.bookingStatus.isMine) {
        button = OutlinedButton(
          onPressed: _busy ? null : () => _cancel(account, lesson, named: true),
          child: Text(l10n.lessonCancel),
        );
      } else if (_canBook(lesson)) {
        button = FilledButton.tonal(
          onPressed: _busy ? null : () => _book(account, lesson, named: true),
          child: Text(lesson.isFull ? l10n.lessonJoinWaitingList : l10n.lessonBook),
        );
      }
    }
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: AccountAvatar(account: account, radius: 16),
      title: Text(accountLabel(l10n, account)),
      subtitle: Text(
        status,
        style: lesson == null && view.hasError ? TextStyle(color: scheme.error) : null,
      ),
      trailing: button,
    );
  }
}
