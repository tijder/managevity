import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/session.dart';
import 'session_storage.dart';
import 'web_vault.dart';

class SportivityCredentials {
  const SportivityCredentials(this.user, this.password);
  final String user;
  final String password;
}

class CalDavCredentials {
  const CalDavCredentials({required this.baseUrl, required this.username, required this.password});
  final String baseUrl;
  final String username;
  final String password;
}

/// Everything that is secret, in the platform's keychain (Keystore, libsecret).
///
/// The web has no keychain. There the session token lives in sessionStorage (survives a
/// page reload, gone with the tab) and nothing else is kept — unless the user ticks
/// "remember" at sign-in: then the password, the session and the calendar password of
/// that account are kept encrypted (`web_vault_web.dart`, which also says what that does
/// and does not protect against).
abstract interface class CredentialStore {
  Future<SportivityCredentials?> readLogin(String account);
  Future<void> writeLogin(String account, SportivityCredentials credentials);
  Future<Session?> readSession(String account);
  Future<void> writeSession(String account, Session session);

  /// Only the session: the stored password, if any, stays for the next renewal.
  Future<void> clearSession(String account);
  Future<CalDavCredentials?> readCalDav(String account);
  Future<void> writeCalDav(String account, CalDavCredentials credentials);
  Future<void> clearCalDav(String account);

  /// Signing out: login and session are removed. (The session notifier removes the CalDAV
  /// credentials as well, through [clearCalDav].)
  Future<void> clearLogin(String account);
}

class SecureCredentialStore implements CredentialStore {
  SecureCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final _memory = <String, String>{};

  static const _keyLogin = 'login_v1';
  static const _keySession = 'session_v1';
  static const _keyCalDav = 'caldav_v1';

  static String _key(String kind, String account) => '$kind:$account';

  bool _isSession(String key) => key.startsWith(_keySession);

  /// On web: whether [account] asked to be remembered, which is what decides whether its
  /// session and calendar password are kept as well.
  bool _remembered(String account) => vaultHas(_key(_keyLogin, account));

  Future<String?> _readRaw(String key) async {
    if (!kIsWeb) return _storage.read(key: key);
    return (_isSession(key) ? readSessionStorage(key) : _memory[key]) ?? await vaultRead(key);
  }

  /// [keep] (web only): also in the encrypted vault, so it outlives the tab.
  Future<void> _writeRaw(String key, String raw, {bool keep = false}) async {
    if (!kIsWeb) return _storage.write(key: key, value: raw);
    _isSession(key) ? writeSessionStorage(key, raw) : _memory[key] = raw;
    if (!keep) return;
    try {
      await vaultWrite(key, raw);
    } catch (e) {
      // No IndexedDB or WebCrypto (a private window, an old browser): not remembered then.
      // Signing in has succeeded and must not fail over this.
      debugPrint('[credentials] not kept: $e');
    }
  }

  Future<Map<String, dynamic>?> _read(String key) async {
    final raw = await _readRaw(key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map ? decoded.cast<String, dynamic>() : null;
  }

  Future<void> _write(String key, Map<String, Object?> value, {bool keep = false}) =>
      _writeRaw(key, jsonEncode(value), keep: keep);

  Future<void> _delete(String key) async {
    _memory.remove(key);
    if (kIsWeb) {
      removeSessionStorage(key);
      vaultDelete(key);
    } else {
      await _storage.delete(key: key);
    }
  }

  /// Moves what was stored before there were accounts (one login, one session, one calendar
  /// password, under bare keys) to [account]. Returns whether there was a session or a
  /// login, and the user name if the login was stored. Safe to run again: the bare keys are
  /// gone after the first time.
  Future<({bool found, String? user})> adoptLegacy(String account) async {
    var found = false;
    String? user;
    for (final kind in const [_keyLogin, _keySession, _keyCalDav]) {
      final raw = await _readRaw(kind);
      if (raw == null) continue;
      await _writeRaw(_key(kind, account), raw);
      await _delete(kind);
      if (kind != _keyCalDav) found = true;
      if (kind == _keyLogin) user = (await readLogin(account))?.user;
    }
    return (found: found, user: user);
  }

  @override
  Future<SportivityCredentials?> readLogin(String account) async {
    final json = await _read(_key(_keyLogin, account));
    if (json == null) return null;
    return SportivityCredentials(json['user'] as String, json['password'] as String);
  }

  @override
  Future<void> writeLogin(String account, SportivityCredentials c) async {
    // Only ever called when the user asked for the password to be remembered.
    await _write(_key(_keyLogin, account), {'user': c.user, 'password': c.password}, keep: true);
    if (!kIsWeb) return;
    // The session was written just before this, and a calendar password may be there
    // already: both follow the choice, so a new tab does not have to sign in again.
    for (final kind in const [_keySession, _keyCalDav]) {
      final raw = await _readRaw(_key(kind, account));
      if (raw != null) await _writeRaw(_key(kind, account), raw, keep: true);
    }
  }

  @override
  Future<Session?> readSession(String account) async {
    final json = await _read(_key(_keySession, account));
    return json == null ? null : Session.tryFromJson(json);
  }

  @override
  Future<void> writeSession(String account, Session session) =>
      _write(_key(_keySession, account), session.toJson(), keep: _remembered(account));

  @override
  Future<void> clearSession(String account) => _delete(_key(_keySession, account));

  @override
  Future<CalDavCredentials?> readCalDav(String account) async {
    final json = await _read(_key(_keyCalDav, account));
    if (json == null) return null;
    return CalDavCredentials(
      baseUrl: json['baseUrl'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
    );
  }

  @override
  Future<void> writeCalDav(String account, CalDavCredentials c) => _write(
    _key(_keyCalDav, account),
    {'baseUrl': c.baseUrl, 'username': c.username, 'password': c.password},
    keep: _remembered(account),
  );

  @override
  Future<void> clearCalDav(String account) => _delete(_key(_keyCalDav, account));

  @override
  Future<void> clearLogin(String account) async {
    await _delete(_key(_keyLogin, account));
    await _delete(_key(_keySession, account));
  }
}
