import 'dart:convert';

import '../models/account.dart';
import '../models/sync_settings.dart';
import 'storage.dart';

class SettingsService {
  static const _boxName = 'settings_v1';

  /// What the storage looks like: 1 once everything is kept per account (see
  /// `services/migration.dart`). Absent on a fresh install and on one from before accounts.
  static const _keySchema = 'schema';
  static const _keyAccounts = 'accounts';
  static const _keySelected = 'selectedAccount';
  static const _keyCounter = 'accountCounter';
  static const _keyRetired = 'retiredAccounts';
  static const _keySyncKind = 'syncKind';
  static const _keySyncCalendarId = 'syncCalendarId';
  static const _keySyncCalendarName = 'syncCalendarName';
  static const _keySyncReminder = 'syncReminderMinutes';
  static const _keySyncLastRun = 'syncLastRun';
  static const _keySyncLastError = 'syncLastError';
  static const _keySyncLeftovers = 'syncLeftovers';

  static const currentSchema = 1;

  Future<IsolatedBox<dynamic>> _openBox() => openStorageBox(_boxName);

  static String _of(String account, String key) => '$account/$key';

  Future<int> getSchema() async => await (await _openBox()).get(_keySchema) as int? ?? 0;

  Future<void> setSchema(int schema) async => (await _openBox()).put(_keySchema, schema);

  /// In the order they were added.
  Future<List<Account>> getAccounts() async {
    final raw = await (await _openBox()).get(_keyAccounts);
    if (raw is! String) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) ?Account.tryFromJson(item.cast<String, dynamic>()),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> setAccounts(List<Account> accounts) async =>
      (await _openBox()).put(_keyAccounts, jsonEncode([for (final a in accounts) a.toJson()]));

  /// The account the personal pages (profile, invoices, …) are about.
  Future<String?> getSelected() async => await (await _openBox()).get(_keySelected) as String?;

  Future<void> setSelected(String? account) async => (await _openBox()).put(_keySelected, account);

  /// The id for someone signing in as [user]: the one they had before signing out, so their
  /// calendar index is found again and their events are not written a second time under a
  /// new UID; otherwise a new one. Remembered by a hash, not by the name itself: after
  /// signing out nothing readable about the member stays behind.
  Future<String> accountIdFor(String user) async {
    final box = await _openBox();
    final retired = await _retired(box);
    final known = retired.remove(_fingerprint(user));
    if (known != null) {
      await box.put(_keyRetired, jsonEncode(retired));
      return known;
    }
    final next = (await box.get(_keyCounter) as int? ?? 0) + 1;
    await box.put(_keyCounter, next);
    return 'a$next';
  }

  /// Marks the ids up to `a[number]` as taken.
  Future<void> reserveAccountNumber(int number) async {
    final box = await _openBox();
    if ((await box.get(_keyCounter) as int? ?? 0) < number) await box.put(_keyCounter, number);
  }

  /// Remembers that [user] had [account], and drops that account's sync choice: the
  /// calendar sync belongs to whoever set it up. Calendars still to be emptied stay listed.
  Future<void> retireAccount(String account, String user) async {
    final box = await _openBox();
    if (user.isNotEmpty) {
      final retired = await _retired(box)
        ..[_fingerprint(user)] = account;
      await box.put(_keyRetired, jsonEncode(retired));
    }
    final sync = await getSync(account);
    await setSync(account, SyncSettings(leftovers: sync.leftovers));
  }

  Future<Map<String, String>> _retired(IsolatedBox<dynamic> box) async {
    final raw = await box.get(_keyRetired);
    if (raw is! String) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map
          ? {
              for (final e in decoded.entries)
                if (e.value is String) '${e.key}': e.value as String,
            }
          : {};
    } on FormatException {
      return {};
    }
  }

  /// FNV-1a over the lower-cased name: stable across runs, which `hashCode` is not.
  static String _fingerprint(String user) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(user.trim().toLowerCase())) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }

  Future<SyncSettings> getSync(String account) async {
    final box = await _openBox();
    Future<Object?> get(String key) async => await box.get(_of(account, key));
    final lastRun = await get(_keySyncLastRun) as String?;
    return SyncSettings(
      kind: SyncTargetKind.values.asNameMap()[await get(_keySyncKind)] ?? SyncTargetKind.off,
      calendarId: await get(_keySyncCalendarId) as String?,
      calendarName: await get(_keySyncCalendarName) as String?,
      reminderMinutes: await get(_keySyncReminder) as int?,
      lastRun: lastRun == null ? null : DateTime.tryParse(lastRun),
      lastError: SyncError.decode(await get(_keySyncLastError)),
      leftovers: switch (await get(_keySyncLeftovers)) {
        final List<Object?> list => list.whereType<String>().toList(),
        _ => const [],
      },
    );
  }

  Future<void> setSync(String account, SyncSettings settings) async {
    final box = await _openBox();
    await box.putAll({
      _of(account, _keySyncKind): settings.kind.name,
      _of(account, _keySyncCalendarId): settings.calendarId,
      _of(account, _keySyncCalendarName): settings.calendarName,
      _of(account, _keySyncReminder): settings.reminderMinutes,
      _of(account, _keySyncLastRun): settings.lastRun?.toIso8601String(),
      _of(account, _keySyncLastError): settings.lastError?.encode(),
      _of(account, _keySyncLeftovers): settings.leftovers,
    });
  }

  /// From before there were accounts: the one location and the one set of sync settings,
  /// under bare keys. Moves them to [account] and returns the location, if there was one.
  Future<(int, String)?> adoptLegacy(String account) async {
    final box = await _openBox();
    const syncKeys = [
      _keySyncKind,
      _keySyncCalendarId,
      _keySyncCalendarName,
      _keySyncReminder,
      _keySyncLastRun,
      _keySyncLastError,
      _keySyncLeftovers,
    ];
    for (final key in syncKeys) {
      if (!await box.containsKey(key)) continue;
      await box.put(_of(account, key), await box.get(key));
      await box.delete(key);
    }
    final id = await box.get('locationId') as int?;
    final name = await box.get('locationName', defaultValue: '$id') as String;
    return id == null ? null : (id, name);
  }
}
