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
          builder: (lessons) => lessons.isEmpty
              ? EmptyView(l10n.listEmpty)
              : ResponsiveListView(
                  maxWidth: 1200,
                  children: [
                    CardGrid(
                      children: [
                        for (final lesson in lessons)
                          LessonCard(
                            lesson: lesson,
                            showDate: true,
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
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
