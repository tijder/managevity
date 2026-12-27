import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/lesson.dart';
import '../providers/lessons_provider.dart';
import '../providers/session_provider.dart';
import '../router/app_router.dart';
import 'async_view.dart';
import 'lesson_card.dart';
import 'placeholders.dart';
import 'refreshable.dart';
import 'responsive.dart';

/// The favourites of the selected account: the third list under "My lessons". Unlike the
/// two next to it this one is personal — with several accounts the app bar there offers
/// the choice of whose.
class FavouritesList extends ConsumerWidget {
  const FavouritesList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Refreshable(
      onRefresh: () => ref.refresh(likedLessonsProvider.future),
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
            (lesson.bookingStatus.isMine || lesson.hasStarted || lesson.isFull ? rest : toBook).add(
              lesson,
            );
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
    );
  }
}
