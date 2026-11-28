import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../providers/lessons_provider.dart';
import '../providers/session_provider.dart';
import '../providers/sync_provider.dart';
import '../providers/services.dart';
import 'settings_service.dart';
import 'storage.dart';

const _taskName = 'managevity.sync';

/// Android only: there a lesson may also have been booked in the official app while this
/// app is closed. On Linux and web the sync simply runs along with use of the app.
Future<void> registerBackgroundSync() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  await Workmanager().initialize(backgroundSyncDispatcher);
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(hours: 3),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, _) async {
    await initStorage();
    final container = ProviderContainer(retry: (_, _) => null);
    try {
      // Storage from before there were accounts is moved by the app, when it is next
      // opened; until then there is nothing here to read.
      if (await container.read(settingsServiceProvider).getSchema() <
          SettingsService.currentSchema) {
        return true;
      }
      final session = await container.read(sessionProvider.future);
      // Every account that syncs, one after the other; one that fails (no connection, a
      // refused token) does not keep the next from its turn.
      for (final account in session.active) {
        try {
          if (account.demo) continue;
          final settings = await container.read(syncProvider(account.id).future);
          if (!settings.enabled) continue;
          // Straight through the fetcher, not the notifier: reading the notifier runs its
          // build, which fetches as well. Throws on a network error, so that we never sync
          // against an empty list.
          final lessons = await container
              .read(bookedLessonsFetcherProvider(account.id))
              .fetch(account.location!.id);
          await container.read(syncProvider(account.id).notifier).run(lessons);
        } on Exception catch (e) {
          debugPrint('[BackgroundSync] ${account.id}: $e');
        }
      }
      return true;
    } on Exception catch (e) {
      debugPrint('[BackgroundSync] $e');
      // true: the next periodic run simply tries again, without a backoff storm.
      return true;
    } finally {
      container.dispose();
    }
  });
}
