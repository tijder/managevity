# CLAUDE.md

Managevity: unofficial Flutter client for the Sportivity API (Android, Linux, web) with
one-way calendar sync. **The repo is public** — see "Public" at the bottom.

Code, comments, tests and docs are English, and the localization template is
`lib/l10n/app_en.arb` (`app_nl.arb` is the Dutch translation).

## Commands

```sh
flutter pub get                                           # CI's exact Flutter: .flutter-version
flutter gen-l10n                                          # after every change in lib/l10n/*.arb
dart run build_runner build --delete-conflicting-outputs  # after a change in routes/@RoutePage
flutter analyze
flutter test                                              # --plain-name '…' for a single test
flutter run -d linux
tool/build-image.sh                                       # web build + podman build
dart run tool/probe.dart                                  # real API, GETs only; see its header
# Render every screen (phone + desktop, fake data) to doc/screenshots/ — look at these
# for every change to the design, instead of guessing:
flutter test --tags golden --update-goldens test/screenshots/screenshots_test.dart
```

Material widgets are imported from `package:material_ui/material_ui.dart` (and
`cupertino_ui`), not `package:flutter/material.dart`: that one is deprecated since Flutter 3.50.

Generated files (`app_localizations*.dart`, `app_router.gr.dart`) are committed;
the CI job `test` fails when they are out of date.

## Architecture

Layer-first: `lib/{models,services,providers,router,screens,widgets,utils,l10n}`.

- **`services/sportivity_api.dart`** — the only place that knows the API. Things that
  are not in the Swagger spec and were established here (21/22-09-2026):
  - without `Accept: application/json` the server answers in **XML**;
  - errors arrive as **HTTP 200** with the outcome in the body: `HttpStatusCode` for
    `Login`, `Response: "Wrong token"` for everything else. `_send` translates that into a
    `SportivityException` and, when a token is refused, tries to log in again once
    (`onSessionExpired`). Requests refused at the same time share one renewal, and requests
    that start during it wait for it;
  - the API sends **no CORS headers**, hence `API_BASE` (dart-define) and the proxy;
  - `SpotsInt` is the number of people **going**, not the spots free (22-09-2026, 231
    lessons: `Full` exactly when it equals `MaximumParticipants`). `Lesson.participants`
    holds it, `spotsLeft`/`isFull` are derived. Dates go as `yyyy-MM-dd`.
  - `GetLikedLessons` (27-12-2026) answers with an empty body without `LocationId`, and its
    rows have **no UTC times**: only `LessonStartTime`/`LessonEndTime` on the gym's clock,
    and zeros for both counts. `Lesson.tryFromJson` treats a maximum of zero as "no counts"
    and reads that clock as the device's, corrected by the difference the schedule or the
    booked lessons showed (`_learnClock`); the demo answers in the same shape. A favourite
    is the **whole series** (every week's lesson has `LikedLesson: true` in the schedule,
    the booked list and `LessonById`), but the list only holds the lessons of about the
    coming week and ignores `StartDate`/`EndDate`: a favourite that is not held this week
    is not in it. The favourites are the third list under "My lessons" (`FavouritesList`,
    `/mine?tab=favourites`; the old `/favourites` redirects there) — the one personal list
    there, so the app bar offers `AccountAction` while it is shown. It puts those that can be booked and are not first,
    marked "Not booked"; the schedule shows a heart (`LessonCard.showLiked`) — the heart
    of the account the schedule is fetched through, so with several accounts at a location
    only when that is also whose heart the lesson page shows;
  - **an answer that cannot be read is an error, never "nothing"** (`_items`): an empty or
    non-JSON body, or rows of which none parses, throws `AppError.unexpectedAnswer`; rows
    dropped next to ones that parse are logged by field name. A list that is simply absent
    is empty — that is how the server says "none";
  `BookingStatus` in real data: `Gereserveerd` / `Reservering_vast` (booked), `Aangemeld`
  (past lessons: attended), absent (not booked); see `models/lesson.dart`. Still open: the
  waiting-list value (recognised by keyword). `Authorization`: login tries `Bearer` first
  (what the probe found) and the bare token only as a fallback.
- **Accounts** (`models/account.dart`, `providers/session_provider.dart`): several members
  can be signed in at once. `SessionState` holds the list; `active` are those signed in with
  a location. Each account has its own client (`accountApiProvider(id)`, with its own
  renewal — a refused token marks only that account `needsLogin`), cache
  (`CacheService.scoped`), sync settings, calendar password and calendar index. Ids are
  local and never reused (`a1`, `a2`, …); someone who signs out and in again gets their id
  back (`SettingsService.accountIdFor`, by a hash of the name), so their calendar index is
  found again.
  - **Lessons are shown for all accounts together**: `allBookedLessonsProvider` /
    `allHistoryProvider` merge the per-account lists into `SharedLesson`s (keyed by location
    *and* id — lesson numbers are a gym's own). A location's schedule is fetched **once**,
    through the first account there (`locationAccountProvider`), never once per account;
    who else is booked comes from their own booked lists (`bookingsAtProvider`). An account
    whose list fails next to one that works is reported (`bookedFailuresProvider`), never
    silently missing.
  - **Personal pages** (profile, membership, invoices, guests, news, busyness,
    sync settings) are about the *selected* account: `apiProvider`, `locationIdProvider` and
    `accountIdProvider` point at it, so `content_providers.dart` knows nothing of accounts.
    Anything that combines accounts must use the `…(accountId)` families instead.
  - **Choosing who** happens in two places and nowhere else: the card at the top of "More"
    (`widgets/account_picker.dart`: everyone signed in, a tap selects, "Add account" under
    them; one that is signed out or has no location leads to the screen that fixes it) and
    the menu in the app bar of every personal page (`AccountAction`), which shows the same
    page for someone else in place. Such a page implements `AutoRouteWrapper` and wraps
    itself in `AccountScope`, which rebuilds it from scratch on a switch — a form's text or
    an id read in `initState` must not move to another member. There is no accounts page.
  - **After a switch Riverpod still holds the previous account's value** while the new one
    loads (`isReloading`). `AsyncView` treats that as loading; where a personal page reads
    a provider directly it uses `.fresh` (`widgets/async_view.dart`), never `.value`.
  - **Tests**: override `apiFactoryProvider` (id → client), never `apiProvider`. The fakes
    keep everything per account; `store.session`, `settings.sync` etc. are the first one's.
  - Storage from before accounts is moved to `a1` at start-up (`services/migration.dart`);
    the background task waits for the app to have done that. `a1` keeps the calendar UIDs
    from before (`lessonUid`), other accounts get the account in theirs.
- **Demo mode**: `services/demo_server.dart` is a Dio `HttpClientAdapter` that answers like
  the real server; `SportivityApi.login('demo','demo')` and the `session` setter route to it
  (a restored demo session must go back to the demo, never to the network with a made-up
  token). It is a transport-level mock on purpose, so a demo session exercises the real
  client, parsing and error handling. Never write a test that logs in with demo + a wrong
  password: that is not the demo and hits the real server.
- **Models** are immutable, with a hand-written `tryFromJson` that never throws
  (`utils/json.dart`): the API sometimes delivers numbers as strings and `UTC…` times
  without a zone. `BookingStatus` is an extension type around a **non-nullable** String —
  around a nullable one it drops out in a `??`.
- **Calendar sync** (`services/calendar/`, one `syncProvider(accountId)` per account):
  `SyncEngine` compares the booked lessons with its own index (per account and target
  calendar, `indexScope` — two accounts may write to one calendar and must not remove each
  other's events; with several accounts the event title says whose it is) and does
  upsert/delete through a `CalendarSyncTarget` (`CalDavTarget`, `DeviceCalendarTarget`). It only touches events that are in the index,
  and saves the index after every write (the OS may stop the background task halfway);
  lessons that are *in the past* stay where they are. It is only called after a successful
  fetch — an empty list caused by a network error, or the offline copy, must never reach the
  calendar (`BookedLessonsNotifier.refreshAndSync`). On Android it also runs every three hours
  via workmanager (`services/background_sync.dart`), which goes through
  `BookedLessonsFetcher` directly (reading the notifier would run its build and fetch twice)
  for every account that syncs, one after the other.
  `SyncNotifier.run` never drops a list: one that arrives mid-sync is synced right after,
  and a lock held by the other isolate is waited for. Status is written onto the settings
  as they are in storage *now* (`_update`), not as they were when the sync started.
- **Booking**: once `joinLesson` succeeds, nothing after it may throw — a failed refresh is
  logged, and the calendar sync is not awaited.
- **Storage** goes through `services/storage.dart` on **IsolatedHive**, never on plain Hive:
  the background sync is a second isolate that opens the same boxes. Every read and write is
  therefore async.
- **One sync at a time, across isolates**: `services/sync_lock.dart` uses the
  `IsolateNameServer` as the lock. Not a file lock — that holds per process, and the app and
  the background task *are* one process (tried out with a real second isolate in
  `test/services/storage_test.dart`). A lock held by an isolate that died is taken over
  after an unanswered ping.
- **Go easy on someone else's server**: the schedule is fetched per week
  (`scheduleWeekProvider`, kept for ten minutes; an empty day is asked for once more on its
  own in case the server shortens the range). Details of booked lessons stay in the cache
  for a day, details of past lessons permanently (`PastLessonDetails`, fetched per card as
  it comes into view).
- **The schedule day does not watch its week** (`scheduleProvider` reads
  `scheduleWeekProvider` with `ref.read`, so a week arriving later does not reload the day).
  Whoever invalidates the week must invalidate the day too (`refreshSchedule`,
  `_afterChange`), or the screen keeps the old list. A day waits for a week that is already
  on its way instead of fetching next to it.
- **Coming back to the app** (`widgets/resume_refresh.dart`, around the main screen): after
  ten minutes away the schedule, the busyness charts and the booked lessons (with the
  calendar) are fetched again. Not on every return.
- **Lesson page**: a tapped card goes through `openLesson`, which leaves the lesson in
  `lessonPreviewsProvider`; the page draws that at once and `lessonProvider((account, id))`
  falls back on it (or on the stored booked details) when the server is unreachable. The
  URL stays just the id, plus `?location=` only when the accounts go to more than one
  location. With several accounts at the location every account gets its own line, status
  and button (each from its *own* copy of the lesson) and there is "Book for everyone",
  which goes through them one by one. A button is disabled until that account's full lesson
  is in: a status from a list may be old. A lesson that `hasStarted` can be neither booked
  nor cancelled.
- **Errors** carry an `AppError` code, not a sentence; `describeError` in `utils/errors.dart`
  turns it into text in the user's language. What the server itself says takes precedence.
  Never show `'$e'`.
- **Errors on screen**: nothing shows `'$e'`. `describeError` turns an `AppError` code into
  localized text, unexpected errors become one plain sentence (the raw text is logged), a
  failed refresh is reported by `Refreshable`/`RefreshAction` in a snackbar while the old
  content stays, and `PlatformDispatcher.onError` in `main.dart` is the last resort.
- **Offline**: when a list comes from the cache because the server was unreachable, the
  provider reports it to `offlineProvider` and `MainScreen` shows a strip ("Offline: showing
  what was loaded earlier"). A successful fetch clears it. Offline with nothing cached is an
  error ("no connection"), never an empty list. The report goes through a microtask because
  Riverpod forbids changing one provider while another is being built. Only
  `SportivityException.isUnreachable` (no connection, or 502/503/504 from the proxy) counts
  as offline; a server error or a refused token stays an error.
- **Time**: the current time is always `clock.now()` (`package:clock`), never
  `DateTime.now()`, so tests and the screenshots can run at a fixed moment (`withClock`).
  `Lesson.start`/`end` are on the **gym's clock** when the list said what that reads
  (`LessonStartTime`), otherwise on the device's; a single lesson (`LessonById`) lacks it
  and takes it over from the list (`keepingGymTimeOf`). "Is it over" and the calendar use
  the UTC instants.
- **Sync, who and where**: the demo never syncs. Signing out switches the sync off and
  removes the CalDAV password (events stay, the index too). A calendar the sync moved away
  from but could not empty is kept in `SyncSettings.leftovers` and emptied after a later
  sync. The last error is stored as data (`SyncError`) and worded by `describeSyncError`.
- **Dates**: a day further is `addDays` (calendar arithmetic), never
  `.add(Duration(days: n))` — across the end of summer time that lands on 23:00 the same
  day. CI runs the tests with `TZ=Europe/Amsterdam` for this reason.
- **Every page has a URL** (path strategy on the web, nginx falls back to `index.html`, and
  `router.config(includePrefixMatches: true)` puts the main screen under a deep page so "back"
  works). `SessionGuard` remembers the requested URL in `pendingPathProvider` — taken from
  `resolver.pendingRoutes.last`, because for a deep link the guard that runs belongs to the
  main screen, not to the destination. `continueAfterSession` (login, location choice, demo
  button) consumes it only once the session is ready, and skips the location screen when
  there is just one location. `/login` and `/location` are never a destination.
- **Public pages and SEO**: `/about` (`screens/about_screen.dart`) has no guard and is linked
  from the login screen. Flutter paints to a canvas that crawlers cannot read, so
  `web/index.html` carries the description, Open Graph/Twitter tags, JSON-LD
  (`SoftwareApplication`) and a static text block (`#static-content`) that is removed on
  `flutter-first-frame`. With JavaScript, `web/loading.js` shrinks it to a plain loading
  screen (name + "Loading…"), so the text does not flash by like an About page before the
  login screen; without JavaScript it is shown in full. Keep its claims in step with the
  About screen and with reality (no tracking, no own server). URLs in the head are relative:
  the app does not know its host, so there is no canonical link or sitemap.
- **No automatic retries**: the `ProviderContainer` in `main.dart` and in the background task
  is created with `retry: (_, _) => null`. Riverpod 3 otherwise re-runs a failed provider up to
  ten times: that hammers someone else's server and keeps `.future` pending, so the real error
  shows up late or as "disposed during loading". Tests that expect a failure need the same.
- **Sync failures** are `SyncFailure` objects carrying the error, not sentences; the engine does
  not know the user's language. `sync_provider.dart` turns the first one into "lastError" via
  `describeError`.
- Pitfall: `future.whenComplete(() => map.remove(key))` returns the removed future and
  whenComplete waits for it — so for itself. Use braces.
- **Secrets** live in `CredentialStore` (keyring), per account. On web there is no keyring:
  the session token is in `sessionStorage` (survives a reload, gone with the tab) and
  nothing else is kept, unless "stay signed in" is ticked (off by default there). Then
  password, session and calendar password go into `services/web_vault_web.dart`: AES-GCM in
  `localStorage` under a non-extractable WebCrypto key in IndexedDB. That keeps them out of
  storage dumps, not away from script running in the page — the CSP is the defence there,
  and the About page, `web/index.html` and the README say it as it is.
- **Router**: auto_route with `SessionGuard` (not logged in → login, no location →
  location picker). `main.dart` creates the `ProviderContainer` itself so the guard can
  reach it.
- **Money and the membership**: nothing that changes the account or costs money goes out
  without `confirmAction` (`widgets/confirm_action.dart`) showing what, from when and for
  how much; `irreversible: true` (cancel, withdraw) asks a second time.
  - `joinLesson` sends `BuyLesson: false`; only after `ShowFinancialPopup` *and* a
    confirmation that shows the amount does it go again with `true` — per account, with
    the account's name in the question, also when booking for everyone.
  - Add-ons: our question first, then `AddOn/TurnOnOff` returns the gym's terms and the
    user is asked again before `TurnOnOffConfirmation` (in case step one already acts).
  - Paying: `Payment/*` only returns a Sisow page (`DeviceType: Web`), opened in the browser
    via `openExternalProvider`; the app never pays. The demo refuses every payment.
  - Freeze/cancel/withdraw are offered only where the membership says so (`AllowFreeze`,
    `AllowCancel`, `CoolingOff`); the answer (`EmailResponse`) is shown as is.
  - Write actions report refusal as HTTP 200 with `Succes: false` or `Warning: true`;
    `SportivityApi._outcome` turns that into a `SportivityException` with the server text.
  - Deliberately **not** in the app: `MembershipDefinition/Membership` and `/Convert`
    (taking out or converting needs a signature and an IBAN). The offer is read-only.
  - Harmless, reversible settings (opt-in, the gym's language) apply at once with Undo.
- **Tests never touch the network**: `FakeSportivityApi` runs on a transport that throws,
  so a method it does not override fails loudly instead of reaching the real server.
- **Design**: content does not stretch on wide screens — `widgets/responsive.dart`
  (`ResponsiveListView` caps the width, `CardGrid` puts cards side by side). Loading goes
  through `AsyncView` with a `placeholder` from `widgets/placeholders.dart` (Skeletonizer);
  while refreshing, the old content stays in place.
- **Tests**: hand-written fakes in `test/fixtures/fixtures.dart`, wired in with Riverpod
  overrides (`test/screens/helpers.dart`); HTTP with a fake `HttpClientAdapter`.

## Docker and CI

`Dockerfile` only copies `build/web` into nginx-unprivileged; it does not build Flutter.
`docker/default.conf.template` + `docker/18-dav-proxy.sh` make up the proxy: `/api/` →
Sportivity, and `/remote.php/dav/` → `NEXTCLOUD_UPSTREAM` when that is set (same path as
Nextcloud, so DAV hrefs stay correct). `/api/` is rate-limited per client address (`API_RATE`/`API_BURST`, 429 rather than 503: the
app reads 503 as "offline"). A Content-Security-Policy allows only this origin plus
`fonts.gstatic.com` (Flutter's fallback fonts); that is why `web/index.html` has no inline
script (`web/first_frame.js`, `web/loading.js`) and the web build gets `--csp`. `.mjs` needs its own
`location`: nginx's mime.types does not know it, and the wasm build starts from
`main.dart.mjs`. Check a change here in a real Chromium with WebGL — without it the browser
quietly takes the JavaScript build and the wasm path goes untested.
Watch out with nginx: an `add_header` in a
`location` switches off all `add_header`s of the server block — hence the `map` for
`Cache-Control`.

`.github/workflows/build.yml` is reusable and is called by `workflow.yml` (push/PR) and
`release.yml` (nightly, semver from conventional commits). The version is passed in as
`--build-name/--build-number`; there is no bump commit. Android signing via
`android/key.properties`, written from secrets in CI; without secrets, debug signing.

## Public

No real account data, gym names, private hostnames or tokens in code, tests, examples or
commit messages. `probe-out/` and `.env` stay out of git. "Sportivity" does not appear in
the app name, package name, applicationId or icon — only descriptively.
