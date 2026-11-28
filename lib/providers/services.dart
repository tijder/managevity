import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/cache_service.dart';
import '../services/calendar/sync_engine.dart';
import '../services/credential_store.dart';
import '../services/settings_service.dart';
import '../services/sportivity_api.dart';
import 'session_provider.dart';

// The services as providers, so tests can override them with a fake.

/// Makes the client for one account. Every account has its own: its own session, its own
/// renewal when the token is refused, and its own demo server when it is the demo.
typedef ApiFactory = SportivityApi Function(String account);

final apiFactoryProvider = Provider<ApiFactory>(
  (ref) =>
      (_) => SportivityApi(),
);

/// The client of [account]. The empty id is nobody's: for what needs no session (asking
/// for a new password) while no one is signed in.
final accountApiProvider = Provider.family<SportivityApi, String>(
  (ref, account) => ref.watch(apiFactoryProvider)(account),
);

/// The client of the account the personal pages are about (see [SessionState.selected]).
/// Lists that combine accounts go through [accountApiProvider] instead.
final apiProvider = Provider<SportivityApi>(
  (ref) => ref.watch(accountApiProvider(ref.watch(selectedAccountIdProvider) ?? '')),
);

final credentialStoreProvider = Provider<CredentialStore>((ref) => SecureCredentialStore());
final settingsServiceProvider = Provider<SettingsService>((ref) => SettingsService());
final cacheServiceProvider = Provider<CacheService>((ref) => CacheService());
final syncIndexStoreProvider = Provider<SyncIndexStore>((ref) => HiveSyncIndexStore());

/// Opens a page outside the app (the gym's payment page). A provider so tests can see what
/// would have been opened instead of opening it.
typedef OpenExternal = Future<bool> Function(Uri uri);
final openExternalProvider = Provider<OpenExternal>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
