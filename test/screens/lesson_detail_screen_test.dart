import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/lesson.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/providers/lessons_provider.dart';
import 'package:managevity/providers/session_provider.dart';
import 'package:managevity/screens/lesson_detail_screen.dart';
import 'package:managevity/services/sportivity_api.dart';
import 'package:managevity/utils/dates.dart';
import 'package:managevity/utils/errors.dart';

import '../fixtures/fixtures.dart';
import 'helpers.dart';

/// A lesson that is not covered by the membership: without BuyLesson the server refuses
/// and asks for a payment confirmation.
class _PaidLessonApi extends FakeSportivityApi {
  _PaidLessonApi({super.lessons});

  @override
  Future<BookingResult> joinLesson(int lessonId, int locationId, {bool buy = false}) async {
    if (buy) return super.joinLesson(lessonId, locationId, buy: true);
    joined.add((lessonId, false));
    return BookingResult(
      success: false,
      needsPayment: true,
      lesson: lessons.first.copyWith(),
      message: 'Payment required',
    );
  }
}

/// Refuses every booking, the way the server does: HTTP 200 and a reason.
class _RefusingApi extends FakeSportivityApi {
  _RefusingApi({super.lessons});

  @override
  Future<BookingResult> joinLesson(int lessonId, int locationId, {bool buy = false}) async =>
      const BookingResult(success: false, message: 'No credit left');
}

/// Remembers what the server was told about the heart, and answers when the test says so.
class _LikingApi extends FakeSportivityApi {
  _LikingApi({super.lessons});

  final likes = <bool>[];
  var gate = Completer<void>();

  @override
  Future<bool> likeLesson(int lessonId, int locationId, {required bool like}) async {
    likes.add(like);
    await gate.future;
    lessons = [for (final l in lessons) l.id == lessonId ? l.copyWith(liked: like) : l];
    return true;
  }
}

/// No connection for the lesson itself.
class _UnreachableLessonApi extends FakeSportivityApi {
  @override
  Future<Lesson> lesson(int lessonId) async => throw const SportivityException(AppError.network);
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final tomorrow = addDays(DateTime.now(), 1, hour: 19);

  Future<void> pump(WidgetTester tester, FakeSportivityApi api) async {
    await tester.pumpWidget(
      testApp(const _WithSession(child: LessonDetailScreen(lessonId: 5)), api: api),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('booking: one tap, without BuyLesson, and the button becomes Cancel booking', (
    tester,
  ) async {
    final api = FakeSportivityApi(lessons: [lessonFixture(id: 5, start: tomorrow)]);
    await pump(tester, api);

    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();

    expect(api.joined, [(5, false)]);
    expect(find.text('Cancel booking'), findsOneWidget);
    expect(find.text('Booked'), findsWidgets);
  });

  testWidgets('a paid lesson is only bought after a confirmation that shows the amount', (
    tester,
  ) async {
    final lesson = Lesson(
      id: 5,
      description: 'Workshop',
      startUtc: tomorrow.toUtc(),
      endUtc: tomorrow.add(const Duration(hours: 1)).toUtc(),
      bookingStatus: const BookingStatus(''),
      amount: '€ 7,50',
      participants: 4,
      maximumParticipants: 10,
    );
    final api = _PaidLessonApi(lessons: [lesson]);
    await pump(tester, api);
    // Both numbers, each saying what it counts.
    expect(find.text('4 of 10 going · 6 spots free'), findsOneWidget);

    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(find.textContaining('€ 7,50'), findsOneWidget);
    expect(api.joined, [(5, false)]);

    // Back: nothing has been bought.
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(api.joined, [(5, false)]);
    expect(find.text('Book'), findsOneWidget);

    // Now do confirm.
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy and book'));
    await tester.pumpAndSettle();
    expect(api.joined.last, (5, true));
    expect(find.text('Cancel booking'), findsOneWidget);
  });

  testWidgets('cancelling asks for confirmation first', (tester) async {
    final api = FakeSportivityApi(
      lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
    );
    await pump(tester, api);

    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this booking?'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(api.cancelled, isEmpty);

    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
    await tester.pumpAndSettle();
    expect(api.cancelled, [5]);
    expect(find.text('Book'), findsOneWidget);
  });

  testWidgets('the cancel question says which lesson, and when', (tester) async {
    final api = FakeSportivityApi(
      lessons: [lessonFixture(id: 5, description: 'Yin yoga', start: tomorrow, status: 'Booked')],
    );
    await pump(tester, api);
    await tester.tap(find.text('Cancel booking'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.textContaining('Yin yoga')), findsOneWidget);
    expect(find.descendant(of: dialog, matching: find.textContaining('19:00')), findsOneWidget);
  });

  testWidgets('a lesson that is under way can no longer be booked', (tester) async {
    final api = FakeSportivityApi(
      lessons: [lessonFixture(id: 5, start: DateTime.now().subtract(const Duration(minutes: 10)))],
    );
    await pump(tester, api);
    expect(find.text('This lesson has already started.'), findsOneWidget);
    expect(find.text('Book'), findsNothing);
  });

  testWidgets('the heart turns at once and a second tap waits for the first', (tester) async {
    final api = _LikingApi(lessons: [lessonFixture(id: 5, start: tomorrow)]);
    await pump(tester, api);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    expect(api.likes, [true]);

    api.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    api.gate = Completer<void>()..complete();
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();
    expect(api.likes, [true, false]);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('without a connection the lesson from the list is shown', (tester) async {
    final lesson = lessonFixture(id: 5, description: 'Yin yoga', start: tomorrow);
    await tester.pumpWidget(
      testApp(
        _WithSession(
          child: _Remembered(lesson: lesson, child: const LessonDetailScreen(lessonId: 5)),
        ),
        api: _UnreachableLessonApi(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Yin yoga'), findsWidgets);
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('without a connection and never seen: an error with a retry', (tester) async {
    await pump(tester, _UnreachableLessonApi());
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('full lesson without a waiting list: the button is disabled', (tester) async {
    final api = FakeSportivityApi(lessons: [lessonFixture(id: 5, start: tomorrow, spots: 0)]);
    await pump(tester, api);
    final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Full'));
    expect(button.onPressed, isNull);
  });

  group('several accounts at the same location', () {
    const downtown = Location(id: 7, name: 'Downtown');
    const robin = Account(id: 'a1', user: 'robin', name: 'Robin Example', location: downtown);
    const sam = Account(id: 'a2', user: 'sam', name: 'Sam Example', location: downtown);

    Future<void> pumpBoth(
      WidgetTester tester,
      FakeSportivityApi first,
      FakeSportivityApi second,
    ) async {
      tester.view.physicalSize = const Size(500, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          const _WithSession(child: LessonDetailScreen(lessonId: 5)),
          api: first,
          apis: {'a1': first, 'a2': second},
          settings: FakeSettingsService(accounts: const [robin, sam]),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder row(String name) => find.widgetWithText(ListTile, name);

    testWidgets('each has their own line, status and button', (tester) async {
      final first = FakeSportivityApi(lessons: [lessonFixture(id: 5, start: tomorrow)]);
      final second = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      await pumpBoth(tester, first, second);

      expect(find.text('Who is going'), findsOneWidget);
      expect(
        find.descendant(of: row('Robin Example'), matching: find.text('Not booked')),
        findsOne,
      );
      expect(find.descendant(of: row('Sam Example'), matching: find.text('Booked')), findsOne);
      // Only one of them can still book: no "everyone" button for a single person.
      expect(find.text('Book for everyone'), findsNothing);

      await tester.tap(find.descendant(of: row('Robin Example'), matching: find.text('Book')));
      await tester.pumpAndSettle();
      expect(first.joined, [(5, false)]);
      expect(second.joined, isEmpty);
      expect(find.text('Robin Example: Booked'), findsOneWidget);
      expect(find.text('Cancel booking'), findsNWidgets(2));
    });

    testWidgets('cancelling says whose booking, and touches only that one', (tester) async {
      final first = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      final second = FakeSportivityApi(
        lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
      );
      await pumpBoth(tester, first, second);

      await tester.tap(
        find.descendant(of: row('Sam Example'), matching: find.text('Cancel booking')),
      );
      await tester.pumpAndSettle();
      expect(find.text('For Sam Example'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel booking'));
      await tester.pumpAndSettle();
      expect(second.cancelled, [5]);
      expect(first.cancelled, isEmpty);
      expect(find.descendant(of: row('Sam Example'), matching: find.text('Not booked')), findsOne);
      expect(find.descendant(of: row('Robin Example'), matching: find.text('Booked')), findsOne);
    });

    testWidgets('book for everyone: each gets an answer, a refusal does not stop the next', (
      tester,
    ) async {
      final first = _RefusingApi(lessons: [lessonFixture(id: 5, start: tomorrow)]);
      final second = FakeSportivityApi(lessons: [lessonFixture(id: 5, start: tomorrow)]);
      await pumpBoth(tester, first, second);

      await tester.tap(find.text('Book for everyone'));
      await tester.pumpAndSettle();
      expect(second.joined, [(5, false)]);
      expect(find.textContaining('Robin Example: No credit left'), findsOneWidget);
      expect(find.textContaining('Sam Example: Booked'), findsOneWidget);
      expect(
        find.descendant(of: row('Robin Example'), matching: find.text('Not booked')),
        findsOne,
      );
      expect(find.descendant(of: row('Sam Example'), matching: find.text('Booked')), findsOne);
    });

    testWidgets('a lesson that costs money is asked about per account, with the name', (
      tester,
    ) async {
      final lesson = Lesson(
        id: 5,
        description: 'Workshop',
        startUtc: tomorrow.toUtc(),
        endUtc: tomorrow.add(const Duration(hours: 1)).toUtc(),
        bookingStatus: const BookingStatus(''),
        amount: '€ 7.50',
      );
      final first = _PaidLessonApi(lessons: [lesson]);
      final second = _PaidLessonApi(lessons: [lesson]);
      await pumpBoth(tester, first, second);

      await tester.tap(find.text('Book for everyone'));
      await tester.pumpAndSettle();
      // Robin first: nothing has been bought for anyone yet.
      expect(find.text('For Robin Example'), findsOneWidget);
      expect(first.joined, [(5, false)]);
      expect(second.joined, isEmpty);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      // Then Sam, who says yes: only Sam's is bought.
      expect(find.text('For Sam Example'), findsOneWidget);
      await tester.tap(find.text('Buy and book'));
      await tester.pumpAndSettle();
      expect(first.joined, [(5, false)]);
      expect(second.joined, [(5, false), (5, true)]);
    });
  });
}

class _WithSession extends ConsumerWidget {
  const _WithSession({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(sessionProvider).value?.ready == true ? child : const SizedBox.shrink();
}

/// As if the lesson was tapped in a list: that is where the detail screen gets its preview.
class _Remembered extends ConsumerWidget {
  const _Remembered({required this.lesson, required this.child});
  final Lesson lesson;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
        .read(lessonPreviewsProvider)
        .remember(
          SharedLesson(
            lesson: lesson,
            locationId: 7,
            bookings: {if (lesson.bookingStatus.isMine) 'a1': lesson.bookingStatus},
          ),
        );
    return child;
  }
}
