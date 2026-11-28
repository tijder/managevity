import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

// A browser has no keychain. What the user asks to be remembered is kept encrypted in
// localStorage (AES-GCM), under a key that lives in IndexedDB as a CryptoKey that cannot be
// exported: the browser will use it for this origin, but never hands out its bytes.
//
// What that buys: nothing readable in storage, in a backup of the profile or in a
// storage dump, and no key to copy. What it does not: script that runs in this page (an
// XSS) can ask the browser to decrypt just as this code does. The Content-Security-Policy
// of the image is the defence there, which is why this is opt-in and says so.

const _database = 'managevity-vault';
const _store = 'keys';
const _keyName = 'k1';
const _prefix = 'vault:';

/// The `AesGcmParams` dictionary; package:web has no type for it.
JSObject _aesGcm(JSUint8Array iv) => JSObject()
  ..['name'] = 'AES-GCM'.toJS
  ..['iv'] = iv;

Future<JSAny?> _done(web.IDBRequest request) {
  final completer = Completer<JSAny?>();
  request.onsuccess = ((web.Event _) => completer.complete(request.result)).toJS;
  request.onerror = ((web.Event _) => completer.completeError(StateError('IndexedDB failed'))).toJS;
  return completer.future;
}

Future<web.IDBDatabase> _open() async {
  final request = web.window.indexedDB.open(_database, 1);
  request.onupgradeneeded = ((web.Event _) {
    (request.result as web.IDBDatabase).createObjectStore(_store);
  }).toJS;
  return await _done(request) as web.IDBDatabase;
}

/// The key, made on first use. One future for everyone: two writes at once must not each
/// make a key and leave one of them unreadable.
Future<web.CryptoKey?>? _key;

Future<web.CryptoKey?> _loadKey({required bool create}) async {
  final db = await _open();
  try {
    final existing = await _done(
      db.transaction(_store.toJS, 'readonly').objectStore(_store).get(_keyName.toJS),
    );
    if (existing != null) return existing as web.CryptoKey;
    if (!create) return null;
    final key =
        await web.window.crypto.subtle
                .generateKey(
                  JSObject()
                    ..['name'] = 'AES-GCM'.toJS
                    ..['length'] = 256.toJS,
                  false, // not extractable
                  ['encrypt'.toJS, 'decrypt'.toJS].toJS,
                )
                .toDart
            as web.CryptoKey;
    await _done(
      db.transaction(_store.toJS, 'readwrite').objectStore(_store).put(key, _keyName.toJS),
    );
    return key;
  } finally {
    db.close();
  }
}

Future<web.CryptoKey?> _getKey({required bool create}) async {
  final known = await (_key ??= _loadKey(create: create));
  if (known != null || !create) return known;
  // Asked for before there was one, and now one is wanted.
  return _key = _loadKey(create: true);
}

/// Whether something is kept under [name]; without decrypting it.
bool vaultHas(String name) => web.window.localStorage.getItem('$_prefix$name') != null;

/// Null when there is nothing, or when it can no longer be read (the key is gone: site
/// data cleared in part). What cannot be read is dropped.
Future<String?> vaultRead(String name) async {
  final stored = web.window.localStorage.getItem('$_prefix$name');
  if (stored == null) return null;
  try {
    final parts = stored.split('.');
    final key = await _getKey(create: false);
    if (key == null || parts.length != 2) throw const FormatException('unreadable');
    final plain =
        await web.window.crypto.subtle
                .decrypt(_aesGcm(base64Decode(parts[0]).toJS), key, base64Decode(parts[1]).toJS)
                .toDart
            as JSArrayBuffer;
    return utf8.decode(plain.toDart.asUint8List());
  } catch (_) {
    vaultDelete(name);
    return null;
  }
}

Future<void> vaultWrite(String name, String value) async {
  final key = (await _getKey(create: true))!;
  // A fresh nonce for every write: AES-GCM must never see the same one twice under a key.
  final iv = Uint8List(12).toJS;
  web.window.crypto.getRandomValues(iv);
  final encrypted =
      await web.window.crypto.subtle
              .encrypt(_aesGcm(iv), key, Uint8List.fromList(utf8.encode(value)).toJS)
              .toDart
          as JSArrayBuffer;
  web.window.localStorage.setItem(
    '$_prefix$name',
    '${base64Encode(iv.toDart)}.${base64Encode(encrypted.toDart.asUint8List())}',
  );
}

void vaultDelete(String name) => web.window.localStorage.removeItem('$_prefix$name');
