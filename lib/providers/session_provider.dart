import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/account.dart';
import '../models/location.dart';
import '../models/session.dart';
import '../services/credential_store.dart';
import '../services/sportivity_api.dart';
import 'services.dart';
import 'sync_provider.dart';

/// Who is signed in. Several accounts can be at once; lessons are shown for all of them
/// together, and the personal pages (profile, invoices, …) for the [selected] one.
class SessionState {
  const SessionState({this.accounts = const [], this.selectedId});

  /// In the order they were added.
  final List<Account> accounts;
  final String? selectedId;

  /// Signed in and with a location: the accounts whose lessons are shown.
  List<Account> get active => [
    for (final a in accounts)
      if (a.ready) a,
  ];

  bool get loggedIn => accounts.any((a) => !a.needsLogin);

  /// There is something to show: at least one account that is signed in and has a location.
  bool get ready => accounts.any((a) => a.ready);

  /// More than one account: only then are lessons marked with whose they are.
  bool get multiple => accounts.length > 1;

  /// The account the personal pages are about: the chosen one if it can be used, otherwise
  /// the first that can. One that is signed in but has no location yet counts only when
  /// nothing better exists (that is the moment its location is being chosen).
  Account? get selected {
    Account? pick(bool Function(Account) usable) {
      for (final a in accounts) {
        if (a.id == selectedId && usable(a)) return a;
      }
      for (final a in accounts) {
        if (usable(a)) return a;
      }
      return null;
    }

    return pick((a) => a.ready) ?? pick((a) => !a.needsLogin);
  }

  /// Signed in but without a location yet: the next stop is the location screen.
  Account? get pending {
    for (final a in accounts) {
      if (!a.needsLogin && a.location == null) return a;
    }
    return null;
  }

  Account? account(String? id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// The selected account is the demo.
  bool get demo => selected?.demo ?? false;

  /// Some of the lessons on screen are the demo's: made up, next to real ones or not.
  bool get showsDemo => accounts.any((a) => a.demo && a.ready);
  Location? get location => selected?.location;

  /// The account someone signing in as [user] already has here: by name, or else the one
  /// from before names were kept, if that is waiting to be signed in to again — so that it
  /// keeps its location and its calendar rather than starting over next to itself.
  Account? _match(String user) {
    final wanted = user.trim().toLowerCase();
    for (final a in accounts) {
      if (a.user.isNotEmpty && a.user.toLowerCase() == wanted) return a;
    }
    for (final a in accounts) {
      if (a.user.isEmpty && a.needsLogin) return a;
    }
    return null;
  }

  SessionState _with(Account account) {
    final known = accounts.any((a) => a.id == account.id);
    return SessionState(
      accounts: known
          ? [for (final a in accounts) a.id == account.id ? account : a]
          : [...accounts, account],
      // Whoever the personal pages were about stays that; a newcomer does not take over.
      selectedId: selectedId ?? selected?.id ?? account.id,
    );
  }

  SessionState _without(String id) => SessionState(
    accounts: [
      for (final a in accounts)
        if (a.id != id) a,
    ],
    selectedId: selectedId == id ? null : selectedId,
  );
}

class SessionNotifier extends AsyncNotifier<SessionState> {
  @override
  Future<SessionState> build() async {
    final store = ref.watch(credentialStoreProvider);
    final settings = ref.watch(settingsServiceProvider);
    ref.watch(apiFactoryProvider);

    final stored = await settings.getAccounts();
    final accounts = <Account>[];
    for (final account in stored) {
      final session = await store.readSession(account.id);
      // A demo without its session (a tab that was closed) is nothing to sign in to again.
      if (session == null && account.demo) continue;
      final api = _wire(account.id)..session = session;
      accounts.add(account.copyWith(needsLogin: session == null, demo: api.isDemo));
    }
    if (accounts.length != stored.length) await settings.setAccounts(accounts);
    return SessionState(accounts: accounts, selectedId: await settings.getSelected());
  }

  /// The client of [id], renewing its own session: when the token is refused it signs in
  /// again with the stored password, silently. Without one, or when that is refused too,
  /// this account (and only this one) is marked as needing to sign in.
  SportivityApi _wire(String id) {
    final api = ref.read(accountApiProvider(id));
    final store = ref.read(credentialStoreProvider);
    api.onSessionExpired = () async {
      final login = await store.readLogin(id);
      if (login != null) {
        try {
          final fresh = await api.login(login.user, login.password);
          await store.writeSession(id, fresh);
          return fresh;
        } on Exception {
          // Falls through: this account has to sign in again.
        }
      }
      await _expire(id, hasLogin: login != null);
      return null;
    };
    return api;
  }

  Future<void> _expire(String id, {required bool hasLogin}) async {
    // With a stored password the next start simply tries again; without one the refused
    // token is of no use to anyone.
    if (!hasLogin) await ref.read(credentialStoreProvider).clearSession(id);
    final account = state.value?.account(id);
    if (account == null) return;
    state = AsyncData(state.value!._with(account.copyWith(needsLogin: true)));
  }

  Future<void> _save(SessionState next) async {
    state = AsyncData(next);
    final settings = ref.read(settingsServiceProvider);
    await settings.setAccounts(next.accounts);
    await settings.setSelected(next.selectedId);
  }

  /// Signs in. Someone who already has an account here signs in to that one again (it
  /// keeps its location and calendar); anyone else is added next to those already there.
  /// [account] names the account when the screen knows which one it is about.
  ///
  /// Throws a SportivityException carrying the server's message if it fails; nothing is
  /// stored then.
  Future<Account> login(
    String user,
    String password, {
    required bool remember,
    String? account,
  }) async {
    final store = ref.read(credentialStoreProvider);
    final current = await future;
    final existing = current.account(account) ?? current._match(user);
    final id = existing?.id ?? await ref.read(settingsServiceProvider).accountIdFor(user);
    final api = _wire(id);
    final before = api.session;
    final Session session;
    try {
      session = await api.login(user, password);
    } catch (_) {
      // A wrong password for an account that is signed in must not sign it out.
      api.session = before;
      rethrow;
    }
    await store.writeSession(id, session);
    if (remember) await store.writeLogin(id, SportivityCredentials(user, password));

    // The name the gym has for this member, to tell the accounts apart on screen. Nice to
    // have: signing in has succeeded and nothing after it may make it look otherwise.
    var name = existing?.name;
    try {
      final fetched = (await api.userContent()).customer.fullName.trim();
      if (fetched.isNotEmpty) name = fetched;
    } catch (_) {}

    final updated = Account(
      id: id,
      user: user,
      name: name,
      location: existing?.location,
      demo: api.isDemo,
    );
    await _save((state.value ?? current)._with(updated));
    return updated;
  }

  /// Sets the location of [account]; without one, of the account that still lacks a
  /// location, or else of the selected one.
  Future<void> chooseLocation(Location location, {String? account}) async {
    final current = await future;
    final target = current.account(account) ?? current.pending ?? current.selected;
    if (target == null) return;
    await _save(current._with(target.copyWith(location: location)));
  }

  /// The personal pages are about [account] from now on.
  Future<void> select(String account) async {
    final current = await future;
    if (current.account(account) == null) return;
    await _save(SessionState(accounts: current.accounts, selectedId: account));
  }

  /// Signs [account] out (the selected one by default) and forgets it; the others stay.
  Future<void> logout({String? account}) async {
    final current = await future;
    final target = current.account(account) ?? current.selected;
    if (target == null) return;
    final id = target.id;
    ref.read(accountApiProvider(id))
      ..onSessionExpired = null
      ..session = null;
    final store = ref.read(credentialStoreProvider);
    final cache = ref.read(cacheServiceProvider);
    await store.clearLogin(id);
    final next = (state.value ?? current)._without(id);
    // The schedules are shared by everyone at a location; with nobody left they go too.
    next.accounts.isEmpty ? await cache.clear() : await cache.clearAccount(id);
    // The calendar sync belongs to whoever set it up: switched off, and the calendar
    // password gone, so that the next person to sign in here does not write into it (or
    // have their lessons mistaken for cancelled ones). Events already written stay; so
    // does the index, in case the same person comes back to the same calendar.
    await ref.read(settingsServiceProvider).retireAccount(id, target.user);
    await store.clearCalDav(id);
    ref.invalidate(syncProvider(id));
    await _save(next);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);

/// The id of the account the personal pages are about; null while nobody is signed in.
final selectedAccountIdProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.value?.selected?.id)),
);

/// The same, for what only exists behind the guard; throws if there is none.
final accountIdProvider = Provider<String>((ref) {
  final id = ref.watch(selectedAccountIdProvider);
  if (id == null) throw StateError('Nobody is signed in');
  return id;
});

/// The URL a visitor asked for before they were sent to sign in. Read once, then forgotten.
class PendingPath extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String path) => state = path;

  String? take() {
    final path = state;
    state = null;
    return path;
  }
}

final pendingPathProvider = NotifierProvider<PendingPath, String?>(PendingPath.new);

/// The location of the selected account; throws if there is none — screens behind the
/// guard may rely on it.
final locationIdProvider = Provider<int>((ref) {
  final location = ref.watch(sessionProvider.select((s) => s.value?.location?.id));
  if (location == null) throw StateError('No location chosen');
  return location;
});

/// The locations [account] may choose from.
final locationsProvider = FutureProvider.autoDispose.family<List<Location>, String>(
  (ref, account) => ref.watch(accountApiProvider(account)).locations(),
);
