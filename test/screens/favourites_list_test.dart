import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:managevity/models/lesson.dart';
import 'package:managevity/providers/session_provider.dart';
import 'package:managevity/screens/my_lessons_screen.dart';
import 'package:managevity/utils/dates.dart';
import 'package:managevity/utils/errors.dart';
import 'package:managevity/services/sportivity_api.dart';

import '../fixtures/fixtures.dart';
import 'helpers.dart';

class _LikedApi extends FakeSportivityApi {
  _LikedApi(this.liked);
  final List<Lesson>? liked;

  @override
  Future<List<Lesson>> likedLessons(int locationId) async =>
      liked ?? (throw const SportivityException(AppError.unexpectedAnswer));
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  Future<void> pump(WidgetTester tester, FakeSportivityApi api) async {
    await tester.pumpWidget(
      testApp(
        const _WithSession(child: MyLessonsScreen(tab: 'favourites')),
        api: api,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('favourites still to come are listed; one that is over is not', (tester) async {
    final now = DateTime.now();
    await pump(
      tester,
      _LikedApi([
        lessonFixture(id: 1, description: 'Last week', start: addDays(now, -7, hour: 19)),
        lessonFixture(id: 2, description: 'Circuit', start: addDays(now, 1, hour: 19)),
      ]),
    );
    expect(find.text('Circuit'), findsOneWidget);
    expect(find.text('Last week'), findsNothing);
  });

  testWidgets('a favourite that can be booked and is not comes first and says so', (tester) async {
    final now = DateTime.now();
    await pump(
      tester,
      _LikedApi([
        lessonFixture(
          id: 1,
          description: 'Yoga',
          start: addDays(now, 1, hour: 9),
          status: 'Booked',
        ),
        lessonFixture(id: 2, description: 'Circuit', start: addDays(now, 2, hour: 19)),
        lessonFixture(id: 3, description: 'Spinning', start: addDays(now, 3, hour: 19), spots: 0),
      ]),
    );
    expect(find.text('Not booked yet'), findsOneWidget);
    expect(find.text('Not booked'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
    // Circuit is later than Yoga, and still on top.
    expect(
      tester.getTopLeft(find.text('Circuit')).dy,
      lessThan(tester.getTopLeft(find.text('Yoga')).dy),
    );
  });

  testWidgets('with everything booked there is one list without headings', (tester) async {
    final now = DateTime.now();
    await pump(
      tester,
      _LikedApi([
        lessonFixture(
          id: 1,
          description: 'Yoga',
          start: addDays(now, 1, hour: 9),
          status: 'Booked',
        ),
      ]),
    );
    expect(find.text('Yoga'), findsOneWidget);
    expect(find.text('Not booked yet'), findsNothing);
    expect(find.text('Not booked'), findsNothing);
  });

  testWidgets('an answer that cannot be read is an error, not an empty list', (tester) async {
    await pump(tester, _LikedApi(null));
    expect(find.text('The server gave an answer this app does not understand.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}

/// The page is only there once the session is: like the router's guard.
class _WithSession extends ConsumerWidget {
  const _WithSession({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(sessionProvider).value?.ready == true ? child : const SizedBox.shrink();
}
