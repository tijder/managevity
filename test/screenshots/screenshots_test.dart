// Renders every screen with made-up data, at phone and desktop size, so the design can
// be judged without starting the app.
//
//   flutter test --tags golden --update-goldens test/screenshots/screenshots_test.dart
//
// Output goes to doc/screenshots/ (gitignored). Excluded in CI: see dart_test.yaml.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
// Material and Cupertino localizations now come from their own packages.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:managevity/l10n/l10n.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/lesson.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/models/session.dart';
import 'package:managevity/models/sync_settings.dart';
import 'package:managevity/providers/services.dart';
import 'package:managevity/providers/sync_provider.dart';
import 'package:managevity/router/app_router.dart';
import 'package:managevity/services/calendar/sync_engine.dart';
import 'package:managevity/theme.dart';

import '../fixtures/fixtures.dart';
import 'demo_api.dart';

Future<void> _loadFonts() async {
  final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.view(File('$fonts/$name').readAsBytesSync().buffer);
  final roboto = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(read('MaterialIcons-Regular.otf'))).load();
}

// 'phone-dark' renders the same screens in the dark theme.
const _sizes = {'phone': Size(400, 860), 'desktop': Size(1400, 900), 'phone-dark': Size(400, 860)};

/// A fixed Wednesday afternoon: the same picture whenever the screenshots are made, with
/// lessons of today both behind and ahead.
final _now = Clock.fixed(DateTime(2026, 10, 14, 13, 30));

const _pages = {
  'schedule': '/',
  'my-lessons': '/mine',
  'busy': '/busy',
  'more': '/more',
  'lesson': '/lesson/11',
  'lesson-booked': '/lesson/7',
  'invoices': '/invoices',
  'memberships': '/memberships',
  'profile': '/profile',
  'guests': '/guests',
  'offers': '/offers',
  'news': '/news',
  'rules': '/info?rules=true',
  'favourites': '/mine?tab=favourites',
  'sync': '/sync',
  'location': '/location',
  'about': '/about',
};

/// The same screens with a second member signed in: whose booking is whose.
const _sharedPages = {
  'two-schedule': '/',
  'two-my-lessons': '/mine',
  'two-more': '/more',
  'two-lesson': '/lesson/11',
  'two-lesson-booked': '/lesson/7',
  'two-invoices': '/invoices',
};

const _downtown = Location(id: 7, name: 'Downtown');
const _two = [
  Account(id: 'a1', user: 'robin', name: 'Robin Example', location: _downtown),
  Account(id: 'a2', user: 'sam', name: 'Sam de Vries', location: _downtown),
];

/// The second member: in the lesson the first one is not in, and in one they share.
DemoApi _secondApi() {
  final api = DemoApi();
  api.lessons = [
    for (final l in api.lessons)
      l.copyWith(bookingStatus: BookingStatus(const {7, 11}.contains(l.id) ? 'Booked' : '')),
  ];
  return api;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting('en');
  });

  for (final MapEntry(key: sizeName, value: size) in _sizes.entries) {
    for (final MapEntry(key: name, value: path) in {
      ..._pages,
      'login': '/login',
      ..._sharedPages,
    }.entries) {
      // Only with --update-goldens: the images depend on the machine's fonts and renderer,
      // so comparing with an earlier run would turn `flutter test` red for no reason.
      testWidgets(
        '$name ($sizeName)',
        skip: !autoUpdateGoldenFiles,
        (tester) => withClock(_now, () async {
          // Tests draw shadows as black borders by default; here we want the real picture.
          debugDisableShadows = false;
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final brightness = sizeName.endsWith('dark') ? Brightness.dark : Brightness.light;
          final loggedIn = name != 'login';
          final two = _sharedPages.containsKey(name);
          final api = DemoApi();
          final second = _secondApi();
          final store = FakeCredentialStore(
            session: loggedIn ? const Session(token: 'demo') : null,
          );
          api.session = store.session;
          if (two) second.session = store.sessions['a2'] = const Session(token: 'demo');
          final settings = FakeSettingsService(accounts: two ? _two : null)
            ..sync = SyncSettings(
              kind: SyncTargetKind.calDav,
              calendarId: 'cal',
              calendarName: 'Sport',
              reminderMinutes: 30,
              lastRun: DateTime(2026, 9, 21, 14, 5),
            );
          final container = ProviderContainer(
            overrides: [
              apiFactoryProvider.overrideWithValue((id) => id == 'a2' ? second : api),
              credentialStoreProvider.overrideWithValue(store),
              settingsServiceProvider.overrideWithValue(settings),
              cacheServiceProvider.overrideWithValue(FakeCacheService()),
              syncIndexStoreProvider.overrideWithValue(MemorySyncIndexStore()),
              syncTargetFactoryProvider.overrideWithValue((_, _) async => null),
              syncLockProvider.overrideWithValue(noSyncLock),
            ],
          );
          final router = AppRouter(container);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('en'),
                theme: buildTheme(
                  brightness,
                ).copyWith(textTheme: buildTheme(brightness).textTheme.apply(fontFamily: 'Roboto')),
                routerConfig: router.config(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (path != '/' && loggedIn) {
            if (const ['/mine', '/busy', '/more'].contains(path)) {
              router.navigatePath(path);
            } else {
              router.pushPath(path);
            }
            await tester.pumpAndSettle();
          }

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../../doc/screenshots/$sizeName-$name.png'),
          );
          // Reset before the end of the test: the framework checks this before the
          // tearDowns run.
          debugDisableShadows = true;
          // Dispose the container here as well: the week schedule keeps a timer, and the
          // framework counts pending timers before the tearDowns run.
          await tester.pumpWidget(const SizedBox());
          container.dispose();
        }),
      );
    }
  }
}
