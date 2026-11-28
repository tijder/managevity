import '../models/account.dart';
import '../models/location.dart';
import 'cache_service.dart';
import 'credential_store.dart';
import 'settings_service.dart';

/// Brings storage from before there were accounts (one login, one location, one calendar
/// sync, all under bare keys) to the layout per account: whoever was signed in becomes the
/// first account and keeps their location, sync settings, calendar index and offline copy.
///
/// Run once at start-up by the app, before anything reads storage. The background task
/// does not run it and waits for the app to have done so (`SettingsService.getSchema`), so
/// the two isolates never move the same keys at once. Safe to run again after being cut
/// short: every step moves what is still there and the schema is written last.
Future<void> migrateStorage({
  SettingsService? settings,
  SecureCredentialStore? credentials,
  CacheService? cache,
  HiveSyncIndexStore? index,
}) async {
  settings ??= SettingsService();
  if (await settings.getSchema() >= SettingsService.currentSchema) return;
  credentials ??= SecureCredentialStore();
  const id = Account.firstId;

  final adopted = await credentials.adoptLegacy(id);
  final location = await settings.adoptLegacy(id);
  await (cache ?? CacheService()).adoptLegacy(id);
  await (index ?? HiveSyncIndexStore()).adoptLegacy(id);

  if ((await settings.getAccounts()).isEmpty) {
    // Signed in, or signed out by an expired session with the location still there (that
    // one used to be picked up again at the next sign-in, and still is).
    final known =
        adopted.found ||
        location != null ||
        await credentials.readSession(id) != null ||
        await credentials.readLogin(id) != null;
    if (known) {
      final user = adopted.user ?? (await credentials.readLogin(id))?.user ?? '';
      // Takes the first id, so that the next account does not get it as well.
      await settings.reserveAccountNumber(1);
      await settings.setAccounts([
        Account(
          id: id,
          user: user,
          location: location == null ? null : Location(id: location.$1, name: location.$2),
        ),
      ]);
      await settings.setSelected(id);
    }
  }
  await settings.setSchema(SettingsService.currentSchema);
}
