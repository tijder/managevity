import 'package:auto_route/auto_route.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
// Material and Cupertino localizations now come from their own packages.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:managevity/l10n/l10n.dart';
import 'package:managevity/models/account.dart';
import 'package:managevity/models/customer.dart';
import 'package:managevity/models/gym_extras.dart';
import 'package:managevity/models/location.dart';
import 'package:managevity/models/session.dart';
import 'package:managevity/providers/services.dart';
import 'package:managevity/providers/session_provider.dart';
import 'package:managevity/providers/sync_provider.dart';
import 'package:managevity/router/app_router.dart';
import 'package:managevity/screens/about_screen.dart';
import 'package:managevity/screens/guests_screen.dart';
import 'package:managevity/screens/invoices_screen.dart';
import 'package:managevity/screens/lesson_detail_screen.dart';
import 'package:managevity/screens/location_screen.dart';
import 'package:managevity/screens/login_screen.dart';
import 'package:managevity/screens/main_screen.dart';
import 'package:managevity/screens/more_screen.dart';
import 'package:managevity/screens/my_lessons_screen.dart';
import 'package:managevity/screens/profile_screen.dart';
import 'package:managevity/services/calendar/sync_engine.dart';
import 'package:managevity/utils/dates.dart';

import 'fixtures/fixtures.dart';

// The whole app with its real router: what happens when someone opens a URL directly.
late ProviderContainer _container;

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final tomorrow = addDays(DateTime.now(), 1, hour: 19);

  Future<AppRouter> pumpApp(
    WidgetTester tester, {
    required String url,
    bool loggedIn = true,
    bool hasLocation = true,
    List<GymButton> buttons = const [],
    List<Uri>? opened,
    List<Account>? accounts,
    Set<String> signedIn = const {},

    /// The client of an account that needs one of its own; everyone else shares one.
    Map<String, FakeSportivityApi> apis = const {},
  }) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeSportivityApi(
      lessons: [lessonFixture(id: 5, description: 'Judo', start: tomorrow)],
    )..buttonList = buttons;
    final store = FakeCredentialStore(session: loggedIn ? const Session(token: 'fake') : null);
    for (final id in signedIn) {
      store.sessions[id] = const Session(token: 'fake');
    }
    api.session = store.session;
    final container = _container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        apiFactoryProvider.overrideWithValue((id) => apis[id] ?? api),
        credentialStoreProvider.overrideWithValue(store),
        settingsServiceProvider.overrideWithValue(
          accounts != null
              ? FakeSettingsService(accounts: accounts)
              : FakeSettingsService(location: hasLocation ? (7, 'Downtown') : null),
        ),
        cacheServiceProvider.overrideWithValue(FakeCacheService()),
        syncIndexStoreProvider.overrideWithValue(MemorySyncIndexStore()),
        syncTargetFactoryProvider.overrideWithValue((_, _) async => null),
        syncLockProvider.overrideWithValue(noSyncLock),
        openExternalProvider.overrideWithValue((uri) async {
          opened?.add(uri);
          return true;
        }),
      ],
    );
    final router = AppRouter(container);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: router.config(
            includePrefixMatches: true,
            deepLinkBuilder: (_) => DeepLink.path(url, includePrefixMatches: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Tidy up inside the test body: the schedule keeps a timer, and the framework counts
    // pending timers before tear-downs run.
    addTearDown(() {});
    _cleanup = () async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    };
    return router;
  }

  testWidgets('signed in: a lesson URL opens that lesson, with the main screen under it', (
    tester,
  ) async {
    final router = await pumpApp(tester, url: '/lesson/5');
    expect(find.byType(LessonDetailScreen), findsOneWidget);
    expect(find.text('Judo'), findsWidgets);
    expect(router.canPop(), isTrue, reason: 'there must be something to go back to');
    await _cleanup();
  });

  testWidgets('signed in: a tab and a settings page each have their own URL', (tester) async {
    await pumpApp(tester, url: '/mine');
    expect(find.byType(MyLessonsScreen), findsOneWidget);
    await _cleanup();

    await pumpApp(tester, url: '/invoices');
    expect(find.byType(InvoicesScreen), findsOneWidget);
    await _cleanup();

    await pumpApp(tester, url: '/guests');
    expect(find.byType(GuestsScreen), findsOneWidget);
    await _cleanup();

    await pumpApp(tester, url: '/offers?upgradeFrom=1');
    expect(find.text('Switch membership'), findsOneWidget);
    await _cleanup();
  });

  testWidgets('signing out asks first, and only then signs out', (tester) async {
    await pumpApp(tester, url: '/more');
    await tester.scrollUntilVisible(find.text('Sign out'), 300);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    await _cleanup();
  });

  testWidgets("the gym's own links are in More, and open outside the app", (tester) async {
    final opened = <Uri>[];
    final link = Uri.parse('https://example.org/timetable');
    await pumpApp(
      tester,
      url: '/more',
      buttons: [GymButton(label: 'Timetable', uri: link)],
      opened: opened,
    );
    await tester.tap(find.text('Timetable'));
    await tester.pumpAndSettle();
    expect(opened, [link]);
    await _cleanup();
  });

  testWidgets('signed out: the link leads to sign-in first, and to the lesson right after', (
    tester,
  ) async {
    await pumpApp(tester, url: '/lesson/5', loggedIn: false);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(LessonDetailScreen), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, 'robin@example.org');
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(LessonDetailScreen), findsOneWidget);
    await _cleanup();
  });

  testWidgets('signed in but no location yet: choose one, then on to the requested page', (
    tester,
  ) async {
    await pumpApp(tester, url: '/invoices', hasLocation: false);
    expect(find.byType(LocationScreen), findsOneWidget);

    await tester.tap(find.text('Downtown'));
    await tester.pumpAndSettle();
    expect(find.byType(InvoicesScreen), findsOneWidget);
    await _cleanup();
  });

  testWidgets('the about page is public and says what sets the app apart', (tester) async {
    await pumpApp(tester, url: '/about', loggedIn: false);
    expect(find.byType(AboutScreen), findsOneWidget);
    for (final text in ['Also on your computer', 'Privacy friendly', 'Syncs to your calendar']) {
      await tester.scrollUntilVisible(find.text(text), 300);
      expect(find.text(text), findsOneWidget);
    }
    // Further down the page than fits on screen.
    await tester.scrollUntilVisible(find.text('Open the demo'), 300);
    expect(find.text('Open the demo'), findsOneWidget);
    await _cleanup();
  });

  testWidgets('the sign-in screen links to the about page', (tester) async {
    await pumpApp(tester, url: '/', loggedIn: false);
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.ensureVisible(find.text('About this app'));
    await tester.tap(find.text('About this app'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
    await _cleanup();
  });

  group('several accounts', () {
    const downtown = Location(id: 7, name: 'Downtown');
    const robin = Account(id: 'a1', user: 'robin', name: 'Robin Example', location: downtown);
    const sam = Account(id: 'a2', user: 'sam', name: 'Sam Example', location: downtown);
    SessionState session() => _container.read(sessionProvider).value!;

    testWidgets('the More tab lists everyone; a tap picks whose pages to see', (tester) async {
      await pumpApp(
        tester,
        url: '/more',
        accounts: const [robin, sam],
        signedIn: {'a1', 'a2'},
        loggedIn: false,
      );
      expect(find.byType(MoreScreen), findsOneWidget);
      expect(find.text('Robin Example'), findsOneWidget);
      expect(find.text('Sam Example'), findsOneWidget);
      expect(session().selected?.id, 'a1');
      expect(find.textContaining('The pages below are about Robin Example'), findsOneWidget);

      await tester.tap(find.text('Sam Example'));
      await tester.pumpAndSettle();
      expect(session().selected?.id, 'a2');
      expect(find.textContaining('The pages below are about Sam Example'), findsOneWidget);

      // Signing one out asks first and leaves the other where they were.
      await tester.scrollUntilVisible(
        find.text('Sign out Sam Example'),
        300,
        scrollable: find
            .descendant(of: find.byType(MoreScreen), matching: find.byType(Scrollable))
            .first,
      );
      await tester.ensureVisible(find.text('Sign out Sam Example'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out Sam Example'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.text('Sam Example'), findsNothing);
      expect([for (final a in session().accounts) a.id], ['a1']);
      await _cleanup();
    });

    testWidgets('an account that is signed out can be signed in to or removed from the list', (
      tester,
    ) async {
      await pumpApp(
        tester,
        url: '/more',
        accounts: const [robin, sam],
        signedIn: {'a1'},
        loggedIn: false,
      );
      expect(find.text('Signed out. Sign in again'), findsOneWidget);
      // It cannot be chosen: a tap leads to signing in, not to its pages.
      await tester.tap(find.text('Sam Example'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign in again'), findsOneWidget);
      expect(session().selected?.id, 'a1');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Sign out Sam Example'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(MoreScreen), findsOneWidget);
      expect([for (final a in session().accounts) a.id], ['a1']);
      await _cleanup();
    });

    testWidgets('a personal page switches to someone else in place, and starts afresh', (
      tester,
    ) async {
      FakeSportivityApi of(String name, String address) => FakeSportivityApi()
        ..session = const Session(token: 'fake')
        ..customer = Customer(fullName: name, address: address, country: 'Netherlands');
      await pumpApp(
        tester,
        url: '/profile',
        accounts: const [robin, sam],
        signedIn: {'a1', 'a2'},
        loggedIn: false,
        apis: {'a1': of('Robin Example', 'Robin Road'), 'a2': of('Sam Example', 'Sam Street')},
      );
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Robin Road'), findsOneWidget);
      // Typed but not saved: this must not end up in the other member's form.
      await tester.enterText(find.widgetWithText(TextField, 'Robin Road'), 'Typed Lane');

      await tester.tap(find.byTooltip('Switch account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sam Example').last);
      await tester.pumpAndSettle();
      expect(session().selected?.id, 'a2');
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Sam Street'), findsOneWidget);
      expect(find.text('Typed Lane'), findsNothing);
      expect(find.text('Robin Road'), findsNothing);
      await _cleanup();
    });

    testWidgets('someone can be added next to whoever is signed in', (tester) async {
      await pumpApp(tester, url: '/more', accounts: const [robin], signedIn: {'a1'});
      await tester.tap(find.text('Add account'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      // There is a way back: this is not the first sign-in.
      expect(find.widgetWithText(AppBar, 'Add account'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'sam');
      await tester.enterText(find.byType(TextFormField).last, 'pw');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      // One location to choose from, so that is chosen; on to the lessons.
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect([for (final a in session().active) (a.id, a.user)], [('a1', 'robin'), ('a2', 'sam')]);
      expect(session().selected?.id, 'a1');
      await _cleanup();
    });

    testWidgets('an account whose session ran out is flagged, and signs in again in place', (
      tester,
    ) async {
      await pumpApp(
        tester,
        url: '/',
        accounts: const [robin, sam],
        signedIn: {'a1'},
        loggedIn: false,
      );
      // The others carry on: the lessons are there, with a strip about the one that is out.
      expect(find.byType(MainScreen), findsOneWidget);
      await tester.tap(find.text('Sam Example is signed out. Tap to sign in again.'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sign in again'), findsOneWidget);
      // The name is known; only the password is asked for.
      expect(find.widgetWithText(TextFormField, 'sam'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).last, 'pw');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(MainScreen), findsOneWidget);
      expect(find.textContaining('is signed out'), findsNothing);
      expect(session().active, hasLength(2));
      await _cleanup();
    });

    testWidgets('one account: no switcher and nobody marked', (tester) async {
      await pumpApp(tester, url: '/more');
      expect(find.byIcon(Icons.radio_button_checked), findsNothing);
      expect(find.textContaining('The pages below are about'), findsNothing);
      // The card is the member's own, and leads to their details.
      await tester.tap(find.text('Test Person'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byTooltip('Switch account'), findsNothing);
      await _cleanup();
    });
  });
}

Future<void> Function() _cleanup = () async {};
