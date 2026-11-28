import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/models/session.dart';
import 'package:managevity/models/sync_settings.dart';
import 'package:managevity/services/cache_service.dart';
import 'package:managevity/services/calendar/sync_engine.dart';
import 'package:managevity/services/credential_store.dart';
import 'package:managevity/services/migration.dart';
import 'package:managevity/services/settings_service.dart';
import 'package:managevity/services/storage.dart';
import 'package:managevity/services/sync_lock_io.dart';

import '../fixtures/fixtures.dart';

// The real storage (IsolatedHive on disk), not the fakes: this is the layer the app and
// the background task share.
/// Takes the lock in an isolate of its own and holds it until the test gives the signal.
Future<void> _holdLock(SendPort ready) async {
  await withSyncLock(() async {
    final release = ReceivePort();
    ready.send(release.sendPort);
    final done = await release.first as SendPort;
    release.close();
    // Report only after releasing: the lock is released when this function returns.
    scheduleMicrotask(
      () => Future<void>.delayed(const Duration(milliseconds: 50), () => done.send(true)),
    );
  });
}

void main() {
  late Directory dir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('managevity_test_');
    await initStorage(path: dir.path);
  });
  tearDownAll(() => dir.delete(recursive: true));

  test('storage from before there were accounts becomes the first account', () async {
    // What an install of the previous version left behind: everything under bare keys.
    FlutterSecureStorage.setMockInitialValues({
      'login_v1': jsonEncode({'user': 'robin@example.org', 'password': 'secret'}),
      'session_v1': jsonEncode(const Session(token: 't').toJson()),
      'caldav_v1': jsonEncode({'baseUrl': 'https://dav.example', 'username': 'r', 'password': 'p'}),
    });
    final settingsBox = await openStorageBox('settings_v1');
    await settingsBox.putAll({
      'locationId': 7,
      'locationName': 'Downtown',
      'syncKind': 'calDav',
      'syncCalendarId': 'cal',
      'syncReminderMinutes': 30,
    });
    final lesson = lessonFixture(id: 5, start: DateTime(2026, 9, 22, 19), status: 'Booked');
    final cache = CacheService();
    await cache.saveLessons('booked:7', [lesson]);
    await cache.saveLessons('schedule:7:2026-09-21', [lesson]);
    final index = HiveSyncIndexStore();
    final entry = SyncIndexEntry(lessonId: 5, ref: 'r', hash: 'h', startUtc: lesson.startUtc);
    await index.save('cal', {5: entry});

    final settings = SettingsService();
    final credentials = SecureCredentialStore();
    expect(await settings.getSchema(), 0);
    await migrateStorage(credentials: credentials);

    final account = (await settings.getAccounts()).single;
    expect((account.id, account.user, account.location?.id), ('a1', 'robin@example.org', 7));
    expect(await settings.getSelected(), 'a1');
    expect((await credentials.readSession('a1'))?.token, 't');
    expect((await credentials.readLogin('a1'))?.password, 'secret');
    expect((await credentials.readCalDav('a1'))?.baseUrl, 'https://dav.example');
    final sync = await settings.getSync('a1');
    expect((sync.kind, sync.calendarId, sync.reminderMinutes), (SyncTargetKind.calDav, 'cal', 30));
    // The offline copy and the calendar index are theirs; the schedule is the location's.
    expect(await cache.loadLessons(CacheService.scoped('a1', 'booked:7')), hasLength(1));
    expect(await cache.loadLessons('booked:7'), isEmpty);
    expect(await cache.loadLessons('schedule:7:2026-09-21'), hasLength(1));
    expect(await index.load(indexScope('a1', 'cal')), hasLength(1));
    expect(await index.load('cal'), isEmpty);
    // The next person to sign in does not get the same id.
    expect(await settings.accountIdFor('someone else'), 'a2');

    // A second run changes nothing.
    await migrateStorage(credentials: credentials);
    expect((await settings.getAccounts()).single.id, 'a1');
    expect((await credentials.readSession('a1'))?.token, 't');
    await cache.clear();
  });

  test('settings: accounts and their sync survive a round trip through storage', () async {
    final settings = SettingsService();
    await settings.setAccounts(const [
      Account(
        id: 'a1',
        user: 'robin',
        name: 'Robin',
        location: Location(id: 7, name: 'Downtown'),
      ),
      Account(id: 'a2', user: 'sam'),
    ]);
    final accounts = await settings.getAccounts();
    expect(
      [for (final a in accounts) (a.id, a.user, a.name, a.location?.name)],
      [('a1', 'robin', 'Robin', 'Downtown'), ('a2', 'sam', null, null)],
    );

    final lastRun = DateTime(2026, 9, 21, 14, 5);
    await settings.setSync(
      'a2',
      SyncSettings(
        kind: SyncTargetKind.calDav,
        calendarId: 'other',
        calendarName: 'Sport',
        reminderMinutes: 15,
        lastRun: lastRun,
      ),
    );
    final read = await settings.getSync('a2');
    expect(
      (read.kind, read.calendarId, read.reminderMinutes, read.lastRun),
      (SyncTargetKind.calDav, 'other', 15, lastRun),
    );
    // Each account its own: the first one's are untouched.
    expect((await settings.getSync('a1')).calendarId, 'cal');
  });

  test('someone who signs out and in again gets their account id back', () async {
    final settings = SettingsService();
    await settings.setSync(
      'a2',
      const SyncSettings(kind: SyncTargetKind.calDav, calendarId: 'c', leftovers: ['calDav:old']),
    );
    await settings.retireAccount('a2', 'Sam@Example.org');
    final sync = await settings.getSync('a2');
    expect(sync.enabled, isFalse);
    expect(sync.leftovers, ['calDav:old']);

    final fresh = await settings.accountIdFor('new@example.org');
    expect(fresh, isNot('a2'));
    expect(await settings.accountIdFor('sam@example.org'), 'a2');
    // Handed out once: a third person with that name is not there to take it over.
    expect(await settings.accountIdFor('sam@example.org'), isNot('a2'));
  });

  test('clearing one account leaves the other and the schedule', () async {
    final cache = CacheService();
    final lesson = lessonFixture(id: 5, start: DateTime(2026, 9, 22, 19));
    await cache.saveLessons(CacheService.scoped('a1', 'booked:7'), [lesson]);
    await cache.saveLessons(CacheService.scoped('a2', 'booked:7'), [lesson]);
    await cache.saveLessons('schedule:7:2026-09-21', [lesson]);
    await cache.clearAccount('a1');
    expect(await cache.loadLessons(CacheService.scoped('a1', 'booked:7')), isEmpty);
    expect(await cache.loadLessons(CacheService.scoped('a2', 'booked:7')), hasLength(1));
    expect(await cache.loadLessons('schedule:7:2026-09-21'), hasLength(1));
    await cache.clear();
  });

  test('lesson cache and sync index', () async {
    final cache = CacheService();
    final lesson = lessonFixture(id: 5, start: DateTime(2026, 9, 22, 19), status: 'Booked');
    await cache.saveLessons('booked:7', [lesson]);
    expect((await cache.loadLessons('booked:7')).single.toJson(), lesson.toJson());
    expect(await cache.loadLessons('does-not-exist'), isEmpty);

    final index = HiveSyncIndexStore();
    final entry = SyncIndexEntry(
      lessonId: 5,
      ref: 'https://x/5.ics',
      etag: '"1"',
      hash: 'h',
      startUtc: lesson.startUtc,
    );
    await index.save('calDav:cal', {5: entry});
    expect((await index.load('calDav:cal'))[5]!.toJson(), entry.toJson());
    expect(await index.load('other-target'), isEmpty);
  });

  test('the sync lock lets one through at a time and is free again afterwards', () async {
    final order = <String>[];
    final first = withSyncLock(() async {
      order.add('a starts');
      // While a holds the lock, b does not get it and skips its turn.
      final second = await withSyncLock(() async {
        order.add('b');
        return 'b';
      });
      expect(second, isNull);
      order.add('a done');
      return 'a';
    });
    expect(await first, 'a');
    expect(order, ['a starts', 'a done']);

    // Released: the next one simply gets in, also after an error in the action.
    await expectLater(withSyncLock<void>(() async => throw StateError('broken')), throwsStateError);
    expect(await withSyncLock(() async => 'c'), 'c');
  });

  test('a lock held by a dead isolate is taken over', () async {
    // A name with no living listener behind it: that is what a killed background task looks like.
    final dead = ReceivePort();
    IsolateNameServer.registerPortWithName(dead.sendPort, 'managevity.sync.lock');
    dead.close();
    expect(await withSyncLock(() async => 'taken over'), 'taken over');
  });

  test('a real second isolate holding the lock keeps us out', () async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(_holdLock, ready.sendPort);
    final release = await ready.first as SendPort;

    expect(await withSyncLock(() async => 'us'), isNull);

    final done = ReceivePort();
    release.send(done.sendPort);
    await done.first;
    isolate.kill();
    expect(await withSyncLock(() async => 'us'), 'us');
  });
}
