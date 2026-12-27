import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/lesson.dart';
import '../providers/lessons_provider.dart';
import '../providers/session_provider.dart';
import '../router/app_router.dart';
import '../widgets/account_chip.dart';
import '../widgets/async_view.dart';
import '../widgets/placeholders.dart';
import '../widgets/lesson_card.dart';
import '../widgets/responsive.dart';
import '../widgets/refreshable.dart';

@RoutePage()
class FavouritesScreen extends ConsumerWidget implements AutoRouteWrapper {
  const FavouritesScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => AccountScope(child: this);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    Future<void> refresh() => ref.refresh(likedLessonsProvider.future);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moreFavourites),
        actions: [
          const AccountAction(),
          RefreshAction(onRefresh: refresh),
        ],
      ),
      body: Refreshable(
        onRefresh: refresh,
        child: AsyncView(
          value: ref.watch(likedLessonsProvider),
          placeholder: placeholderLessons,
          onRetry: () => ref.invalidate(likedLessonsProvider),
          builder: (lessons) {
            if (lessons.isEmpty) return EmptyView(l10n.listEmpty);
            // What still asks for something comes first: a favourite that can be booked
            // and is not. A favourite is there to go to, so that one is the news here.
            final toBook = <Lesson>[], rest = <Lesson>[];
            for (final lesson in lessons) {
              (lesson.bookingStatus.isMine || lesson.hasStarted || lesson.isFull ? rest : toBook)
                  .add(lesson);
            }
            Widget cards(List<Lesson> lessons) => CardGrid(
              children: [
                for (final lesson in lessons)
                  LessonCard(
                    lesson: lesson,
                    showDate: true,
                    flagUnbooked: true,
                    onTap: () => openLesson(
                      context,
                      ref,
                      // The favourites are the selected account's.
                      SharedLesson(
                        lesson: lesson,
                        locationId: ref.read(locationIdProvider),
                        bookings: {
                          if (lesson.bookingStatus.isMine)
                            ref.read(accountIdProvider): lesson.bookingStatus,
                        },
                      ),
                    ),
                  ),
              ],
            );
            return ResponsiveListView(
              maxWidth: 1200,
              children: [
                if (toBook.isNotEmpty) ...[SectionTitle(l10n.favouritesToBook), cards(toBook)],
                if (rest.isNotEmpty) ...[
                  // Without anything to book there is one list and nothing to tell apart.
                  if (toBook.isNotEmpty) SectionTitle(l10n.favouritesBooked),
                  cards(rest),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
