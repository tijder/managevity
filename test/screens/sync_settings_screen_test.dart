import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:managevity/l10n/l10n.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/services/credential_store.dart';
import 'package:managevity/models/session.dart';
import 'package:managevity/models/sync_settings.dart';
import 'package:managevity/providers/services.dart';
import 'package:managevity/providers/session_provider.dart';
import 'package:managevity/providers/sync_provider.dart';
import 'package:managevity/screens/sync_settings_screen.dart';
import 'package:managevity/services/calendar/sync_engine.dart';
import 'package:managevity/services/calendar/calendar_sync_target.dart';
import 'package:managevity/utils/dates.dart';
import 'package:managevity/utils/errors.dart';

import '../fixtures/fixtures.dart';
import '../services/calendar/sync_engine_test.dart' show FakeCalendarTarget;

class _RefusingTarget extends FakeCalendarTarget {
  @override
  Future<List<CalendarInfo>> listCalendars() async =>
      throw const CalendarSyncException(AppError.calendarAuth, statusCode: 401);
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final tomorrow = addDays(DateTime.now(), 1, hour: 19);

  Future<(FakeSettingsService, FakeCredentialStore)> pump(
    WidgetTester tester,
    CalendarSyncTarget target, {
    FakeSettingsService? withSettings,
    FakeCredentialStore? withStore,
  }) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeSportivityApi(
      lessons: [lessonFixture(id: 5, start: tomorrow, status: 'Booked')],
    )..session = const Session(token: 'fake');
    final settings = withSettings ?? FakeSettingsService();
    final store = withStore ?? FakeCredentialStore(session: api.session);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiFactoryProvider.overrideWithValue((_) => api),
          credentialStoreProvider.overrideWithValue(store),
          settingsServiceProvider.overrideWithValue(settings),
          cacheServiceProvider.overrideWithValue(FakeCacheService()),
          syncIndexStoreProvider.overrideWithValue(MemorySyncIndexStore()),
          syncTargetFactoryProvider.overrideWithValue((_, _) async => target),
          syncLockProvider.overrideWithValue(noSyncLock),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          // In the app the router makes sure the session is loaded before this screen appears.
          home: _WithSession(child: SyncSettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (settings, store);
  }

  testWidgets('setting up CalDAV: store the credentials, choose a calendar, sync right away', (
    tester,
  ) async {
    final target = FakeCalendarTarget();
    final (settings, store) = await pump(tester, target);

    await tester.tap(find.text('CalDAV (Nextcloud)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Server URL'),
      'https://cloud.example.org',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Username'), 'test');
    await tester.enterText(find.widgetWithText(TextField, 'App password'), 'secret');
    await tester.tap(find.text('Find calendars'));
    await tester.pumpAndSettle();

    expect(store.calDav?.baseUrl, 'https://cloud.example.org');
    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();

    expect(settings.sync.kind, SyncTargetKind.calDav);
    expect(settings.sync.calendarId, 'cal');
    // The booked lesson is in there right away.
    expect(target.events.values.single.uid, lessonUid(5));
    expect(find.text('Current calendar'), findsOneWidget);
  });

  testWidgets("a second account can take over the first one's calendar sign-in, and syncs "
      'under its own name', (tester) async {
    const downtown = Location(id: 7, name: 'Downtown');
    final settings = FakeSettingsService(
      accounts: const [
        Account(id: 'a1', user: 'robin', name: 'Robin Example', location: downtown),
        Account(id: 'a2', user: 'sam', name: 'Sam Example', location: downtown),
      ],
    )..selected = 'a2';
    final store = FakeCredentialStore(session: const Session(token: 'fake'))
      ..sessions['a2'] = const Session(token: 'fake')
      ..calDav = const CalDavCredentials(
        baseUrl: 'https://cloud.example.org',
        username: 'family',
        password: 'secret',
      );
    final target = FakeCalendarTarget();
    await pump(tester, target, withSettings: settings, withStore: store);

    await tester.tap(find.text('CalDAV (Nextcloud)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use the calendar sign-in of Robin Example'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'family'), findsOneWidget);

    await tester.tap(find.text('Find calendars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();
    // Stored as Sam's own, and Sam's settings; Robin's are as they were.
    expect(store.calDavs['a2']?.username, 'family');
    expect(settings.syncs['a2']?.calendarId, 'cal');
    expect(settings.syncs['a1'], isNull);
    final event = target.events.values.single;
    expect((event.uid, event.title), (lessonUid(5, 'a2'), 'Yoga (Sam Example)'));
  });

  testWidgets('a rejected password gives a message in plain language', (tester) async {
    await pump(tester, _RefusingTarget());
    await tester.tap(find.text('CalDAV (Nextcloud)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find calendars'));
    await tester.pumpAndSettle();
    expect(find.text('The calendar server rejects the credentials.'), findsOneWidget);
  });
}

class _WithSession extends ConsumerWidget {
  const _WithSession({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(sessionProvider).value?.ready == true ? child : const SizedBox.shrink();
}
