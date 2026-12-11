# KILLZONE Owner

Flutter client for the **Owner** role of the KILLZONE API. The Owner is the
single top-level staff account of a KILLZONE installation: it manages admin
accounts and roles, platform settings and modules, security (IP blocks and
device sessions), competition configuration (rank tiers, seasons) and support
ticket categories, and sees a platform-wide dashboard.

The user interface is entirely **Persian (fa-IR), right-to-left**, set in the
**Vazirmatn** typeface, with **Jalali (Solar Hijri) dates**, Persian digits and
Toman money formatting. Code, identifiers and this README are in English.

The client follows the backend contract in `api.md` (KillZoneBackEnd) strictly:
it calls only documented endpoints and never invents one.

## Requirements

- Flutter **3.x** with Dart SDK **^3.14** (developed against the stable
  channel; ARM64 and x64 hosts both work).
- A running KILLZONE backend reachable from the device/browser, with an Owner
  account (created by the backend installer).
- Platform toolchains as usual for the targets you build: Chrome for web,
  Android SDK for Android, Xcode for iOS.

Main packages: `cupertino_ui` + `cupertino_icons` (iOS widgets and SF-style glyphs), `go_router`, `flutter_riverpod` 3, `dio`,
`flutter_secure_storage`, `shamsi_date`, `uuid`, `intl`, and `file_picker`, `archive`, `crypto` for reading release APKs. Tests use
`flutter_test` (and `mocktail` is available).

## Design

The console follows iOS (dark mode) conventions on every platform:

- **Navigation** — a translucent tab bar on phones and tablets, an iPadOS-style
  sidebar from 900 px; translucent navigation bars with large titles that
  collapse on scroll (kept large in landscape on tablets/desktop).
- **Content** — inset-grouped sections and rows (`AppSection` / `AppTile`),
  segmented controls for tabs, capsule filters, action sheets instead of
  drop-downs, Cupertino alerts, iOS switches, bottom sheets on phones and
  centred form sheets on wide screens.
- **Responsive** — size classes (compact / regular / wide), wider margins on
  tablets, two-column layouts and adaptive grids for dashboards, detail and
  config pages; content is width-capped so forms stay readable on desktop.
- **Keyboard** — handled in exactly one place per screen (`AppPage`, the sheet
  frame, `AuthScaffold`): the layout shrinks once by the keyboard height, the
  tab bar hides while the keyboard is up, sheets rise above it, scroll views
  dismiss it on drag and tapping outside a field closes it.

Building blocks live in `lib/core/widgets/` (`kit.dart`, `app_page.dart`,
`sheet.dart`, `feedback.dart`, `common.dart`) and `lib/core/theme/`
(`app_theme.dart` colours/type ramp, `app_icons.dart`).

Icons are SF Symbols–style glyphs subset from the Cupertino icon font and
embedded in `lib/core/theme/app_icon_font.dart` (registered in `main()` before
the first frame), so they never depend on asset paths, the font manifest or
icon tree-shaking. To add an icon, add a line to `tool/app_icons.txt`, run
`python3 tool/gen_icon_font.py` (needs `pip install fonttools`) and expose it in
`AppIcons`. Screenshots of every
screen (phone, tablet, keyboard open) can be rendered with fake data:

```bash
flutter test tool/shots_test.dart   # → build/shots/*.png
```

## Setup

```bash
git clone https://github.com/Ho3einX/KillZoneOwner.git
cd KillZoneOwner
flutter pub get
```

The Vazirmatn font files are bundled under `assets/fonts/` and declared in
`pubspec.yaml`; no network font loading is needed.

## Run

The API base URL (including the `/api/v1` prefix) is a compile-time define.
It defaults to `http://localhost:8000/api/v1`.

```bash
# Web
flutter run -d chrome --dart-define=API_BASE_URL=https://api.example.com/api/v1

# Android / iOS device or emulator
flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

On the Android emulator the host machine is `10.0.2.2`, e.g.
`--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`. For a web build the
backend must allow the app's origin via CORS.

## Build

```bash
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
flutter build ipa --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The web output lands in `build/web/` and can be served by any static host.

## Test and lint

```bash
flutter test          # unit + widget tests
flutter analyze       # must report "No issues found!"
dart format lib test  # formatting
```

Test suites (`test/`):

| File | Covers |
| --- | --- |
| `api_client_test.dart` | Envelope parsing, error mapping (validation field errors, `Retry-After`, non-envelope 5xx, `success:false`), device/digits headers, `401 token_expired` → refresh → single retry, single-flight refresh with token rotation (two concurrent 401s → one refresh), proactive refresh before expiry, refresh failure ending the session, `session_revoked`, unauthenticated requests |
| `auth_redirect_test.dart` | `authRedirect` rules (booting, unauthenticated, `must_change_password`, signed-in owner, admin-not-owner) and `AuthController` restore/login behaviour, including rejecting admin accounts |
| `persian_format_test.dart` | Persian digits, `٬` thousands separator, `تومان`, basis points, Jalali dates/times in UTC+03:30, durations |
| `widget_test.dart` | Login form validation (local and server errors) and dashboard rendering with Persian figures |

Tests use `MemoryTokenStore` and an in-memory Dio `HttpClientAdapter`
(`test/helpers/fake_adapter.dart`); no network access is needed. Widget tests
load the bundled Vazirmatn font for realistic text metrics.

## Architecture

```
lib/
  main.dart, app.dart        Entry point; MaterialApp.router forced to fa-IR + RTL, ForUI theme
  core/
    api/                     ApiClient (Dio), envelope + ApiException, JSON helpers, session events
    auth/token_store.dart    AuthTokens, SecureTokenStore (keystore), MemoryTokenStore (tests)
    config/app_config.dart   API_BASE_URL define, timeouts, refresh skew
    format/persian_format.dart  Digits, numbers, Toman, basis points, Jalali dates
    l10n/                    All Persian UI strings (S) and enum labels
    router/                  GoRouter, auth redirect rules, adaptive shell (bottom bar / sidebar)
    theme/                   Dark ForUI theme with Vazirmatn
    widgets/                 Shared page, state, form-error and sheet widgets
  features/
    auth/                    Login, forced/voluntary password change, session controller
    dashboard/               Owner dashboard
    staff/                   Admin accounts, roles and permissions
    security/                IP blocks and device sessions
    settings/                Settings groups, modules, SMTP/push tools
    competition/             Rank tiers, seasons, ticket categories
    more/                    Profile, navigation to secondary screens, logout
```

Each feature has a `data/` layer (repository + models, exposed through Riverpod
providers) and a `presentation/` layer (screens).

**HTTP layer.** Every response is the uniform envelope
`{success, message, data, errors, code, request_id}`. `ApiClient` unwraps
`data` on success and throws an `ApiException` otherwise, carrying the server's
Persian `message`, the machine `code`, per-field `errors` and `Retry-After`.
Network failures and timeouts map to Persian messages too. Every request sends
`X-Device-Id` (a stable per-install id) and `X-Digits: fa`; idempotent POSTs
(e.g. season rollover) send an `Idempotency-Key`.

**Sessions.** Tokens are stored with `flutter_secure_storage`. The access token
is refreshed proactively shortly before it expires and reactively on
`401 token_expired`, after which the failed request is replayed once. Refresh
is *single-flight*: concurrent callers share one `POST /admin/auth/refresh`, so
the single-use refresh token is never sent twice (the backend revokes the
session on reuse). A failed refresh, `session_revoked` or a blocked account
clears the tokens and emits `SessionEnded`; `403 must_change_password` emits
`PasswordChangeRequired`.

**Routing.** `authRedirect` is a pure function (unit-tested): booting → splash;
signed out → login; `must_change_password` → force-password page; signed-in
owner on a public page → dashboard. Only accounts of type `owner` can sign in:
an admin's successful login is logged out again immediately and the user is
shown a Persian "owner only" message.

## Localization notes

- Locale is fixed to `fa-IR` and the whole tree is wrapped in
  `TextDirection.rtl`; directional icons (back/forward chevrons) flip
  accordingly. Usernames, emails, IPs and machine codes are shown LTR.
- All strings live in `lib/core/l10n/fa.dart` (`S`) and
  `lib/core/l10n/labels.dart` (enum → label); there are no hard-coded English
  UI strings.
- The API returns Latin digits, integer Toman amounts and ISO-8601 UTC
  timestamps. `PersianFormat` renders:
  - digits as `۰۱۲۳۴۵۶۷۸۹`; numeric input accepts Persian, Arabic-Indic or
    Latin digits and separators;
  - numbers with the Arabic thousands separator `٬` (U+066C), e.g. `۱٬۲۳۴٬۵۶۷`;
  - money as `۱۲٬۰۰۰ تومان`;
  - basis points as percentages with the Persian decimal separator, e.g.
    `250` → `۲٫۵٪`;
  - dates in the Jalali calendar in `Asia/Tehran` (fixed UTC+03:30, no DST),
    e.g. `۱۶ آذر ۱۴۰۵، ساعت ۱۳:۳۰`.
- The app asks the server for Persian digits inside messages with
  `X-Digits: fa`.

## Screens and endpoints

All paths are relative to `API_BASE_URL` (`…/api/v1`).

### Authentication and profile

| Screen | Endpoint(s) |
| --- | --- |
| Login | `POST /admin/auth/login` |
| (background) token refresh | `POST /admin/auth/refresh` |
| Splash / session restore, Profile | `GET /admin/me` |
| Change password (forced and voluntary) | `POST /admin/auth/change-password` |
| Logout (More) | `POST /admin/auth/logout` |

### Owner routes (all 33 `/owner/*` routes documented in `api.md`)

| Screen | Endpoint |
| --- | --- |
| Dashboard | `GET /owner/dashboard` |
| Staff › Admins list | `GET /owner/admins` |
| Staff › Create admin sheet | `POST /owner/admins` |
| Staff › Admin detail | `GET /owner/admins/{id}` |
| Staff › Admin detail (change role) | `PATCH /owner/admins/{id}` |
| Staff › Admin detail (disable) | `POST /owner/admins/{id}/disable` |
| Staff › Admin detail (enable) | `POST /owner/admins/{id}/enable` |
| Staff › Admin detail (reset password) | `POST /owner/admins/{id}/reset-password` |
| Staff › Permissions / Role editor | `GET /owner/permissions` |
| Staff › Roles list, role pickers | `GET /owner/roles` |
| Staff › Role editor (create) | `POST /owner/roles` |
| Staff › Role editor (update) | `PATCH /owner/roles/{id}` |
| Staff › Role editor (delete) | `DELETE /owner/roles/{id}` |
| Security › IP blocks | `GET /owner/ip-blocks` |
| Security › IP blocks (block) | `POST /owner/ip-blocks` |
| Security › IP blocks (unblock) | `DELETE /owner/ip-blocks/{id}` |
| Security › Sessions | `GET /owner/sessions` |
| Security › Sessions (revoke one) | `DELETE /owner/sessions/{id}` |
| Security › Sessions (revoke all for an account) | `POST /owner/sessions/revoke-account` |
| Settings home | `GET /owner/settings` |
| Settings › Group editor | `GET /owner/settings/{group}` |
| Settings › Group editor (save) | `PUT /owner/settings/{group}` |
| Settings › Modules | `GET /owner/modules` |
| Settings › Modules (save, password-confirmed) | `PUT /owner/modules` |
| Settings › Tools (SMTP test) | `POST /owner/smtp/test` |
| Settings › Tools (push test) | `POST /owner/push/test` |
| More › Rank tiers (save) | `PUT /owner/rank-tiers` |
| More › Seasons | `GET /owner/seasons/config` |
| More › Seasons (save) | `PUT /owner/seasons/config` |
| More › Seasons (rollover, idempotent) | `POST /owner/seasons/rollover` |
| More › Ticket categories | `GET /owner/ticket-categories` |
| More › Ticket categories (create) | `POST /owner/ticket-categories` |
| More › Ticket categories (update) | `PATCH /owner/ticket-categories/{id}` |

### Player app releases (in-app update)

| Screen | Endpoint |
| --- | --- |
| More › App update (list, platform filter, pages) | `GET /admin/app-releases` |
| More › App update › New release | `POST /admin/app-releases` |
| More › App update › Edit / publish / unpublish / make mandatory | `PATCH /admin/app-releases/{id}` |
| More › App update › Archive | `DELETE /admin/app-releases/{id}` |

These are the releases the player app's updater reads from
`GET /app/update`. To ship an update:

1. Build the player APK with a higher `versionCode`, signed with the same
   keystore as the installed app.
2. Upload the APK to your host or CDN (https).
3. In **More › App update › +**, pick the same APK on this device. The console
   reads its `package`, `versionCode` and `versionName` from the manifest and
   computes `file_size` and `sha256`; the file itself is not sent anywhere.
   An APK whose package is not `PLAYER_APP_ID` (default
   `ir.killzone.killzone`, override with
   `--dart-define=PLAYER_APP_ID=...`) is refused, because Android would not
   install it over the player app.
4. Paste the https link, write the release notes, choose **Mandatory** (every
   older build must update) and/or a **minimum supported build** (only builds
   below it must update), and publish, or save it as a draft.

Without an APK (for example on iOS), every field can be filled by hand.

**Rank tiers prefill.** There is no `GET /owner/rank-tiers`; the Rank tiers
editor prefills from the public read endpoint `GET /rankings/tiers` and saves
the whole configuration with `PUT /owner/rank-tiers`.

### Intentionally not used

| Endpoint | Reason |
| --- | --- |
| `POST /admin/auth/forgot-password` | The Owner account has no self-service recovery; the login screen explains this. |
| `POST /admin/auth/logout-all` | Out of scope for the Owner console; per-session and per-account revocation is available under Security. |
| `/admin/sessions*` | Staff self-session routes; the Owner manages sessions through `/owner/sessions*`. |
| `/auth/*` | Player (end-user) authentication, not staff. |
| `/admin/settings*` | Admin-level settings; the Owner uses `/owner/settings*`. |
| `/install` | One-time backend installer. |
| `/cron/run` | Server-side scheduler trigger. |
