# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
make install       # flutter pub get
make gen           # code generation — run after model/table/provider changes
make gen-watch     # watch mode (regenerates continuously)
make analyze       # static analysis (must pass before commit)
make format        # dart format (fails if diff — run before commit)
make test          # flutter test all
make run           # dev flavor on emulator/device (--flavor dev -t lib/main.dart)
make run-ios       # dev on iOS, no --flavor (iOS schemes not configured)
make run-prod      # prod flavor, release
make build-apk     # release APK (prod flavor)
make build-apk-dev # debug APK (dev flavor)
make build-aab     # release AAB (Play Store)
make clean         # clear Flutter + dart_tool caches
```

**Before every commit:** `make format && make analyze`. CI (`.github/workflows/mobile-ci.yml`) runs `flutter analyze --fatal-infos`, so infos fail CI even though `make analyze` passes them. A pre-commit hook enforces Conventional Commits (`feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `build`, `ci`, `revert`).

**Single test:** `flutter test test/inventory_stock_adjustment_test.dart`, or by name: `flutter test --plain-name "rolls over"`

**Flutter version:** CI pins 3.44.x. Flutter 3.50 runs the tests but cannot build Android (requires Gradle ≥ 9.3.1 and a newer AGP than the project's Gradle 8.14 / AGP 8.11.1) and deprecates `package:flutter/material.dart` (~166 infos, fatal in CI). Until that migration, build with 3.44 (e.g. `~/fvm/versions/3.44.0/bin/flutter build apk --flavor dev -t lib/main.dart`). Prefer `adb install -r` over `flutter run` on a device holding real data: on a signature mismatch `flutter run` uninstalls the app, losing unsynced sales.

## App entry points and flavors

Two entry points, two flavors:
- `lib/main.dart` — `AppFlavor.dev`, application ID suffix `.dev`
- `lib/main_prod.dart` — `AppFlavor.prod`

`dev` points at staging (`https://macaisse-staging.duckdns.org`), `prod` at `https://macaisse-api.duckdns.org` (backend on a Contabo VPS, see ADR-0018 in `pos-mobile`).

iOS has no flavors: build with `-t lib/main_prod.dart`. Published on the App Store (bundle `ci.pos.macaisse`, team `3NRR8L4663`) — release steps in `docs/release-ios.md`.

Both call `AppConfig.setup(flavor:, apiUrl:)` before `runApp`. `AppConfig.isDev` gates debug features. Constants (timeout, PIN lockout, etc.) live in `AppConfig` — see `core/config.dart`.

## Architecture

Feature-first Clean Architecture. Full features have 3 layers; presentation-only features (home, onboarding, settings) have only `presentation/`:

```
lib/features/<feature>/
├── domain/       Pure business logic — entities (freezed), repository interfaces
├── data/         Concrete implementations — local/remote datasources, DTOs, repositories
├── providers/    DI only — wires data → domain (imported by presentation, never data directly)
└── presentation/ Flutter UI — pages, widgets, Riverpod state providers
```

Two provider locations:
- `<feature>/providers/<feature>_di_providers.dart` — DI: repos, datasources, usecases
- `<feature>/presentation/providers/` — UI state: notifiers, AsyncValue

**Dependency rules:** `presentation` → `domain` + `providers/` (never `data` directly). `data` → `domain` only. `domain` → nothing. Cross-feature: import other feature's `domain` and `providers/`, never `data`.

**Global structure:**
- `lib/core/` — `AppConfig`, theme ("Les touches" design system, `lib/app/theme/`), GoRouter, Dio/Retrofit network, secure storage, sync logic
- `lib/database/` — drift schema (Products, Categories, Sales, SaleItems, SyncQueue, SyncMetadata tables)
- `test/` — flat test files, no directory mirroring lib/

## Features status

| Feature | Status |
|---|---|
| `auth` | Implemented — phone+password registration, phone login, 6-digit PIN per member (ADR-0012: server-verified operator session of 12 h, local verifier offline, legacy 4-digit PIN until the owner migrates, « Plus tard » possible), session lock after 5 min of inactivity (PIN asked again, cart kept), role permissions (phase 5: `permissionsProvider`, `RequirePermission`, route guard `permissionRedirect`), token refresh, store setup, account deletion from Settings (ADR-0011: `DELETE /users/me` with password, then full local wipe) |
| `catalog` | Implemented — product form/import, barcode scanning, local sync (the product list lives in the Stock tab, `inventory`) |
| `sales` | Implemented — cart, payment, sale history, catalog as list or photo grid (header toggle, remembered on the device by `SaleCatalogLayoutStorage`; grid tiles in `sale_product_grid.dart`, no « − » on a tile: corrections go through the quantity sheet's « Retirer du panier »), receipts: printed (Bluetooth), PDF (server, needs network + synced sale) and WhatsApp text (`receipt_text.dart` + `whatsapp_receipt_sheet.dart`; optional customer number, possible before sync). Without a saved printer, « Envoyer par WhatsApp » is the primary action on the sale confirmation and sale detail |
| `inventory` | Implemented — Stock tab (summary, product list, filters), product detail page, manual adjustments, movement history per product or for all products. **Online-only**: movements are server-authoritative (no drift table); only `Products.currentStock` is refreshed locally. `StockMovement.isInitial` (`is_initial`, computed by the server, false on an older one) shows « Stock de départ » instead of « Modification du produit » |
| `returns` | Implemented (ADR-0010) — customer returns of a synced sale: per-line quantity and condition, refund computed from frozen sale amounts (`RefundCalculator`, identical to the backend), manual refund confirmed at the counter, return receipt. Offline: drift + `SyncQueue` (`sale_return`); a server rejection reverts the local restock |
| `cash_register` | Implemented (ADR-0015, billetterie ADR-0016 in the backend repo) — cash sessions: open with a counted float (counted per denomination — `CashCount`, `fcfaDenominations` (BCEAO, same list as the backend) — or « Total seulement », mode remembered on the device; the closing count is blind, expected balance shown at step 2), cash in/out with reason, live theoretical balance (`CashBalanceCalculator`: float + cash sales + cash part of mixed sales + cash in − cash out − cash refunds; mobile money is shown outside the drawer), close with counted amount and discrepancy (note required when non-zero), history of all store sessions and server detail (online). A sale requires an open session; sales and returns carry `cash_session_id`; an exit above the balance is refused. Logout is blocked while a session is open or cash operations are queued. Offline: drift (`CashSessions`, `CashMovements`, `CashCountLines`) + `SyncQueue` (`cash_session_open`, `cash_movement`, `cash_session_close`); `closed_at` is generated once and replayed identically on retry; the server closure (expected/discrepancy) overrides the local figures. Handover (TD-5, Business 8.6, never imposed; maquette V2 lot 3): « Changer d'utilisateur » (Settings › Compte and the home user menu, only with ≥ 2 active members) with an open session → « Passation de caisse » sheet for the outgoing operator (card `HandoverCashCard` with the opener, options `HandoverOption` « Clôturer et changer d'utilisateur » = blind close then `Auth.switchOperator()`, « Changer sans clôturer », « Annuler »); on unlock by a member other than the session's opener (`CashSession.openedByMemberId`), the keepAlive `CashHandover` (kept alive in `app.dart`, shown by `HandoverGate` around the shell) greets the incoming one (« Bonsoir Koffi, la caisse d'Abou est ouverte »: « Clôturer et ouvrir ma caisse » → `OpenCashSessionPage`, « Continuer dans sa caisse », « Ce n'est pas mon profil » = back to the profile choice). A skip is logged as `cash_handover_skipped` (author = the outgoing operator, or the session's opener at unlock; decisions kept in memory per session and member) |
| `subscription` | Implemented (ADR-0017 in the backend repo) — Découverte (free) / Starter / Business, paid manually by Wave transfer then validated by an admin in the backoffice (no payment API). Plans, prices and features come from `GET /subscriptions/plans` (the app keeps no copy, only `PlanFeature` keys); the Wave receiving number is set in the backoffice. « Mon abonnement » in Settings, payment page (amount, number to copy, steps, validation request with optional receipt capture). Rights: `entitlementsProvider` (`Entitlements`, computed from the last `/me` cached in `shared_preferences`, so it works offline; a period whose end has passed gives no rights) — screens call `requireFeature()` (`upgrade_sheet.dart`), never compare plans themselves. Gated: returns, cash in/out and session history, billetterie (free = « Total seulement »), sales history > 30 days. The server re-checks (403 `PLAN_REQUIRED`, synced return `rejected` / `plan_required`) |
| `members` | Implemented (Business phase 7a/8.5, maquette V2 lot 2) — « Équipe » in Settings › Compte (`members.manage`, `Routes.team`, `TeamPage`) groups employees, « Opérations à vérifier » (warning band, count of the first page), shortcuts « Activité » and « Appareils » as two side-by-side cards (each behind its own permission; a manager without `members.manage` keeps those tiles in Settings). Members list with status (Actif / En attente d'activation / Désactivé / Suspendu : formule Business expirée) and today's sales **recorded on this phone** (`memberTodayStatsProvider`, `sales.view_all`, labelled as such); from 6 members a search field and status pills (`MemberFilter`). A row opens the employee's page (`Routes.teamMember?id=`, `MemberDetailPage` / `MemberDetailView`; ≥ 600 dp: shown beside the list): today's figures, last sale from `GET /activity` (`memberLastSaleProvider`, online + `employeeActivity`, hidden otherwise), role, PIN state, « Voir son activité », rename / role, « Réinitialiser le code PIN », reactivate, and « Désactiver » behind `showDeactivateMemberDialog` (says that an offline phone may still accept the PIN until it reconnects). Members sit in a rounded card (`AppListGroup`); « Ajouter un employé » is pinned at the bottom of the screen, under the list column on tablets (maquette V2 lot 5). Add a manager or cashier (`requireFeature(PlanFeature.employees)`) → 8-digit activation code shown **once** (never stored). Every write needs step-up (`withStepUp` in `members/presentation/step_up.dart`, `StepUpSession`) and goes through the keepAlive `MemberActions`, via `member_flows.dart`. Writes are applied to the drift `Members` mirror. Shared device (maquette V2, lot 1): profile and code on one screen, `OperatorUnlockPage` at `Routes.pinLogin` for `AuthProfileSelection`, `AuthPinRequired` and `AuthActivationRequired` alike — when ≥ 2 members are active, a scrolling row of profiles (`ProfileStrip`; ≥ 600 dp: `ProfileGrid` beside the keypad) where tapping another avatar calls `Auth.selectProfile()` without changing route; offline, a member without a valid local verifier is greyed (« En ligne requis ») and, once chosen, the reason replaces the keypad (`ProfileChoice.offlineTooLong` for TD-9); an employee without PIN gets the activation panel (`ActivationPanel`, 8-digit code then PIN, `POST /auth/activate`, online). Code entry: `PinEntryPanel` / `CodeEntryPanel`, dots coloured by `PinTone`, shake + `heavyImpact` on refusal, keypad replaced by « Changer de profil » (employee) or « Code PIN oublié ? » (owner) when the code is blocked. An employee's forgotten/blocked PIN → « Demandez un nouveau code au propriétaire ». « Changer d'utilisateur » → `Auth.switchOperator()` (operator token forgotten, queue intact); when another member unlocks, the cart is cleared. Device events (phase 9, `ActivityLog` in `core/session/`): `operator_switched` (author = incoming, `from_member_id` = last operator kept in `DeviceState.lastOperatorMemberId`, absent at the first choice — so also logged after a restart), `cash_handover_skipped` (author = outgoing) and `pin_locked` (offline lockouts only, author = the locked member; online the server logs them) go through `SyncQueue` as `activity_event` with `device_seq` and `author` like an operation (`enqueueActivityEvent`), count as pending, and are pushed by `POST /sync/activity` after sales, returns and cash, in batches of 50; an event citing a cash session whose open is still queued waits; `rejected` → « Opérations refusées ». `details` only carries the server's whitelisted ids (never a PIN, name or free text). TD-9: beyond `AppConfig.maxOfflineDays` (7) without any server answer, an employee cannot open an offline session (`OfflineTooLong`, greyed in the picker); the owner always can — `OfflineDurationGuard` (`core/sync/`) keeps max(wall clock since last contact, cumulated monotonic time) in `DeviceState`, contact recorded by `DeviceContactInterceptor` on every response, checkpoint every 5 min and on background (`SessionLock`). Each member's profile (permissions) is cached at every online session (`member_profile:<id>`) so offline unlock keeps the right permissions. TD-6: `salesScopeProvider` (null with `sales.view_all`, else the member id) filters home (« Mes ventes du jour »), history (today only, no period choice) and sale detail; margin is `sales.view_all` only. Receipts: « Vendeur : » = employee author's name (`receiptSellerNameProvider`, shared by the printed ticket, WhatsApp and the printed return receipt — a return uses its own author, kept through pull), else the seller name from Settings. `UpgradeSheet` names a plan only if the catalog sells one with the feature (Business can be off sale), otherwise a neutral text |
| `activity` | Implemented (Business 8.6) — « Opérations à vérifier » (from « Équipe », or Settings for a member without `members.manage`; `activity.view`, shown when the plan has `employees`): `GET /operations/to-review`, paginated (« Voir plus »), online only; author names from the local `Members` mirror (deactivated included); a sale opens its local detail, a cash open/close its session. « Activité » (Business 9.2, `activity.view` + `requireFeature(PlanFeature.employeeActivity)`), from « Équipe » (or Settings) or « Voir son activité » on an employee's page (`Routes.activity?member=<id>`, member fixed): `GET /activity` filtered by period (default last 7 days, local days sent as UTC, `to` exclusive), member (« Toute l'équipe », local mirror, deactivated included) and kind chips (Tout, À vérifier, Ventes, Retours, Caisse, Stock, Événements); shown as a timeline grouped by local day (`groupByDay`, widgets in `activity_timeline.dart`). Labels and details in `activity_labels.dart` (event types → French, price old → new, close discrepancy, stock delta, `signedAmount`). Maquette V2 lot 4: « À vérifier · N » (R3) filters the **loaded** rows on `toReview` (`offline_window`) — `/activity` has no such server filter, so the count is « N+ » while pages remain; « Faite hors ligne à HH:MM » (R4) when `at − clientAt > offlineThreshold` (2 min, `offlineAt`); security events (R5, `isSecurityEvent`: `device_*`, `pin_*`, `member_*`, `members_*`, `owner_pin_initialized`, `attribution_anomaly`) get a dark node and « SÉCURITÉ ». Online only: offline → « Activité disponible en ligne » with « Réessayer » |
| `devices` | Implemented (Business phase 3, ADR-0019 in the backend repo) — « Appareils » in Settings: the store's enrolled devices, revocation with step-up (account password → `X-Step-Up-Token`, kept in memory by `StepUpSession`, forgotten on account switch), « Retirer cet appareil » (`POST /devices/me/unenroll`, cash closed and queue empty, then logout). Session renewal itself lives in `core/network/session_refresher.dart` (see Networking) |
| `printing` | Implemented — Bluetooth thermal printer (ESC/POS via `print_bluetooth_thermal`). Permission screen: Android reports « denied » even when nothing was asked and never reports a permanent refusal on a status read, so the last refusal is kept on the device (`BluetoothRefusalRepository`, forgotten once granted); never write « refusé » from the status alone |
| `sync` | Implemented in `core/sync/` (not a feature folder) — offline event queue, catalog dirty-flag sync, connectivity awareness |
| `app_update` | Implemented — forced update: `GET /health` returns `min_app_build` (backend env `MIN_APP_BUILD`, Android versionCode); below it, `UpdateRequiredGate` (in `MaterialApp.builder`, above the router) blocks every screen with a non-dismissible dialog opening the Play Store. The minimum is cached (`shared_preferences`) so the block holds offline. Checked at launch and on resume. Raise `MIN_APP_BUILD` only **after** the build is live on the Play Store |
| `home` | Implemented — dashboard shell (presentation only). App bar: `OperatorChip` (initials + name of `AuthAuthenticated.member`) opens the user menu: role · « depuis HH:MM » (`operatorSinceProvider`, keepAlive in `app.dart`, reset at each unlock), « Changer d'utilisateur » (≥ 2 profiles, through the handover), « Verrouiller » (`Auth.lock()`, cart kept); legacy PIN without member → only the switch icon. Cashier home (no `sales.view_all`): « N ventes · Dernière vente à HH:MM », « Session d'Abou · ouverte à 8:12 » when another member opened the drawer, « Nouvelle vente » (Vendre tab) only with an open session — the owner's home has no sell button; « Mes dernières ventes » |
| `onboarding` | Implemented — tutorial (presentation only) |
| `settings` | Implemented — settings (presentation only) |

## Auth flow (ADR-0006 — phone-first)

Identifier is phone number (E.164), not email. Email is optional (account recovery only).

```
Unauthenticated → [phone+password login] → StoreSetupRequired (first reg)
                                          → PinSetupRequired (no server PIN nor legacy PIN)
                                          → PinRequired (server PIN, or legacy 4-digit PIN)
                                          → Authenticated
```

`StoreSetupRequired` is reached after `register()`, and again on relaunch/re-login while the store step is unfinished: `register()` persists a per-user "store setup pending" flag (`SecureTokenStorage`, survives `clearTokens`) that `proceedToPinSetup()` clears. The backend already creates a default "Ma boutique" store at registration, so this cannot be derived from the server. During registration, PIN setup can go back to the store step (`Auth.returnToStoreSetup()`). Android Back on a step with no previous one (store step, or PIN step after a relaunch: `AuthPinSetupRequired.isFirstPin`) asks « Quitter l’inscription ? » (`registration_exit.dart`) instead of closing the app.

The redirect logic is the pure function `authRedirect()` in `app_router.dart` (tested in `test/router_auth_redirect_test.dart`). Forgotten PIN (« Code PIN oublié ? » on the PIN screen, `forgot_pin_sheet.dart`): `Auth.recoverPin(password)` gets a step-up token from the password (online) and goes to `PinSetupRequired` — same account, so store cache and cart are kept; the old PIN stays valid until the new one is saved; it also works while the PIN is locked or blocked. PIN failures are typed (`WrongPin` / `PinLocked` / `PinBlocked` / `PinNeedsNetwork` / `PinTooWeak`, `auth/domain/entities/pin_failure.dart`), bad credentials are `InvalidCredentials`, and a session expiry yields `AuthUnauthenticated(sessionExpired: true)` (the PIN is kept).

`AuthStatus` sealed class in `auth_providers.dart`. Router reads `AsyncValue<AuthStatus>` and redirects accordingly. `Routes.emailLogin` maps to `PhoneLoginPage` (name kept for backward compat).

Phone utilities: `core/utils/phone_formatter.dart` — `toE164Ci()` (local → E.164), `formatPhoneCiDisplay()` (display), `isValidLocalPhoneCi()`.

## Key conventions

**State management (Riverpod):** `@riverpod` with `riverpod_generator`. Complex state uses sealed classes (e.g., `AuthStatus`).

**Local database (drift):** Schema in `lib/database/app_database.dart`. Run `make gen` after any table/column change. Monetary amounts stored as `TextColumn`.

**Monetary amounts (FCFA):** Domain entities use `Decimal` (package `decimal`). API DTOs use `String`. Drift uses `TextColumn`. Mappers convert at boundaries — `Decimal.parse()` inbound, `.toString()` outbound. Never use `double` or `int.parse` for money.

**Networking:** Dio with auth/refresh interceptors (`core/network/`). Login sends the `device` object (`core/device/device_descriptor.dart`: installation id = `cash_device_id`, phone model, platform, build): the install becomes an enrolled device with a rotating `device_refresh` secret (access token 15 min). `SessionRefresher` is the **only** place that renews the session (interceptor on 401, `AuthRepository.refreshTokens`, launch-time upgrade of a legacy refresh token via `POST /devices/enroll`), one operation at a time; the new secret is written before anything else; a lost response is retried once with the same secret (2-minute server grace). `401 DEVICE_REVOKED` never triggers a refresh: `SessionEndReason.deviceRevoked` → tokens and secret cleared, PIN, drift data and sync queue kept, `AuthUnauthenticated(deviceRevoked: true)`. A refresh without server answer keeps the session. iOS: the Keychain survives uninstall, so `SecureTokenStorage.forgetPreviousInstallSecrets()` (called in both `main*.dart`) wipes tokens on a fresh install. Retrofit generates typed clients. Timeouts are the same in dev and prod (`AppConfig`: connect 12 s, receive 90 s for uploads on slow mobile networks). Any failure without a server answer is a `ConnectionException` whose message tells the cause: no network, server name not found (DNS), unreachable, timeout (`docs/error-mapping.md`).

**Secure storage:** JWTs (device, operator), device secret, member PIN verifiers (`pin:<member_id>`, PBKDF2, tied to `credential_version`) and the legacy 4-digit PIN in `flutter_secure_storage`.

**Member PIN (ADR-0012):** `AuthPinRequired.member` set → 6-digit PIN: `AuthRepository.openOperatorSession` asks the server (`POST /auth/operator` → operator token, which `getAccessToken()` returns first), and falls back offline to the local verifier and lockout schedule (`PinLockoutSchedule`, measured with `MonotonicClock`, native `elapsedRealtime`/`CLOCK_MONOTONIC`). `member == null` → legacy 4-digit PIN (5 attempts → 5 min); unlocked online with it, `AuthAuthenticated.pinMigrationDue` sends the router to the PIN setup page (« Plus tard » → `postponePinMigration`). First PIN = `Auth.setupPin` → `initialize`, authorized by `first_pin_token` (backend ADR-0022: given at login to an owner without PIN, 24 h, that route only, header `X-First-Pin-Token`, kept in secure storage, erased once a PIN exists, when refused, and by `clearTokens`); without it, step-up (password, `StepUpSession`). Replacing a PIN (`PUT /members/me/pin` after « Code PIN oublié ») always needs the step-up. Operator session ends after 12 h (`SessionLock`), on `401 OPERATOR_SESSION_EXPIRED` (no refresh) or `operator: null` at device refresh (`SessionEndReason.operatorEnded`) → PIN of the same member asked again. PIN rules: `pin_policy.dart`, exact copy of the backend's.

**Permissions (phase 5):** the server sends `member.permissions` (keys, `AppPermission` in `auth/domain/entities/permission.dart` — not `Permission`, which clashes with `permission_handler`); the app holds **no role → permission matrix**. Owner and a legacy token without member get everything (`OperatorPermissions.all`). Screens read `permissionsProvider` or wrap with `RequirePermission`; tabs stay (ShellBranch order) and show `NoAccessView`; protected pages are listed in `_routePermissions` (`app_router.dart`, `permissionRedirect` → home). Combines with `requireFeature()` (plan), never replaces it. `403 PERMISSION_DENIED` → `MemberAccessInterceptor` → `SessionEndReason.permissionsChanged` → `Auth.refreshMember()` (no logout); `403 OPERATOR_SESSION_REQUIRED` → PIN asked again, except on `/sync/*`. Screen tests add `allPermissionsOverride` (`test/permission_fixtures.dart`).

**Attribution (Business phase 6a, PR 8.4):** every sale, return and cash operation gets its author frozen at creation in `SyncQueueRepository._enqueue` (the single chokepoint, inside the caller's transaction): `author` envelope in the payload (`member_id`, `device_id`, `device_seq`, `auth_level`), `SyncQueue.deviceSeq`, and `performedByMemberId` / `openedByMemberId` / `closedByMemberId` on the local row. The operator comes from `currentOperatorProvider` (`core/session/`, written by `Auth.listenSelf`; `AuthAuthenticated.authLevel` = `server` with an operator token, `device` offline or legacy PIN). `DeviceSequence` (`core/sync/device_sequence.dart`, drift `DeviceState`) is never wiped. Queue pushes use the device token (`@Extra(deviceTokenExtra)`); `DeviceContactInterceptor` sends `X-Device-Seq-Head` / `X-Roster-Version` and applies `X-Min-Next-Seq`. Roster deltas (refresh + first pull page) go through `RosterStore` (core interface, `RosterStoreImpl` in auth data, overridden in `main*.dart`). Definitive refusals stay in the queue as `rejected` → « Opérations refusées » (owner, `Routes.rejectedOperations`).

**Sync:** Sales append-only via `SyncQueue` (UUID v4 client-side, idempotent). Catalog and categories (ADR-0008): `dirty=true` flag, push full state — push order (`PushService.pushPendingOperations`) is sales, returns and cash operations **in creation order** (queue id = `device_seq` order; cash stops at its first unsent entry, so a 2nd open never precedes the 1st close) → categories → products (a product is held while its category is not yet accepted by the server; a cash close is held while its session's open, sales, returns or movements are still queued). Pull on app start + connectivity restored; it merges a locally-created category into a server one with the same name, and stores pulled sale items. Cash sessions are not in `/sync/changes`: `CashSessionRestorer` (`core/sync/cash_session_restore.dart`) re-reads this device's open session (with movements) and its last closures once per launch and after each full pull — insert-or-ignore, a local open session wins.

**Theme ("Les touches", ADR-0013, redesign in progress — `docs/ux/redesign/`):** no ripple, no elevation on resting elements. What can be touched is a *key*: flat face, sharp bottom edge drawn by `KeyDecoration.of(context, state:, primary:, edge:)` (`rest`, `pressed`, `selected`, `disabled`), radius 12 (`AppSpacing.radiusKey`; filters and −/+ 10, banners 12, large status blocks 16, sheets and dialogs 24, iPhone 34 and 30). Never redraw a key in a screen: use the shared buttons, `SegmentedControl`, `FilterKeys`, `QuickChoiceButton`, `QuantityStepper`, all built on `KeySurface`. Bottom sheets go through `showAppSheet` (a test forbids `showModalBottomSheet` elsewhere), notices through `NoticeBanner`. Tokens live in the `AppColors` ThemeExtension (`AppColors.of(context)`): `action` is a **background only** (too dark for text or strokes in dark mode) — links use `actionText`, selected outlines/icons and the current tab use `selectedBorder`, a selected element is `actionSubtle` + `selectedBorder`, a focused field is outlined in `textPrimary`, an inactive control is `surfaceSunken` + `textSecondary`. `success` / `warning` / `error` only for a state, always with a word or icon, each with a `…Subtle` message background. `brand`, `performance*` and `compare*` are provisional (removed in P5/P10): don't use them in new code. One filled cacao key per screen, no gradient, no blurred shadow. In lists a status is a dot + word (`StatusIndicator`). Every text/background pair is checked by `test/core_dark_mode_contrast_test.dart`. Typography: `AppTypography`, Archivo **variable** font (axes `wght` and `wdth` set by `fontVariations`; full table in `app_typography.dart`), one name per role, no hand-written `fontSize`. **Never override `fontWeight`** (no effect, a test forbids it): use `AppTypography.weight(style, 700)`, or `AppTypography.strong` on a `TextSpan`. Icons: `AppIcons` (`lib/core/icons/`, embedded Phosphor fonts, `const` so unused glyphs are stripped; `…Fill` for the open tab only); screens still on Material `Icons` / `StrokeIcon` move with their phase. Motion: durations in `AppAnimations`, always through `AppMotion.of(context, …)` (zero when the system reduces animations). Inline spinners: `AppLoadingIndicator.small()`. Golden images: `test/goldens/`, helpers in `test/golden_harness.dart`, compared on macOS only (`flutter test --update-goldens <file>` after an intended visual change).

**Code generation:** `make gen` covers `drift_dev`, `freezed`, `json_serializable`, `riverpod_generator`, `retrofit_generator`.

**Linter:** single quotes, trailing commas, `const` constructors, `prefer_final_*`, no `dynamic`/`print`, `public_member_api_docs` on all public API.

**Testing:** Flat under `test/`, named `<feature>_<concept>_test.dart`. Mock with `mocktail`. `test/flutter_test_config.dart` installs in-memory `SharedPreferencesAsync`; screen tests of paid features add `allFeaturesOverride` (`test/subscription_fixtures.dart`).

## Cross-cutting invariants (easy to break)

- **Riverpod writes and auto-dispose:** never perform a write through an auto-dispose provider that the calling screen does not `watch` — it is disposed mid-`await` and throws after the server call succeeded (the user retries → duplicate write). Use a `keepAlive` controller, e.g. `StockAdjustment` in `inventory_providers.dart`, `StoreConfig` in `auth/providers/store_provider.dart`.
- **Member PIN verifiers** are cleared on logout (`MemberPinVerifierStorage.clearAll`), kept on device revocation and session expiry. The legacy PIN is erased as soon as the server reports `pin_set`.
- **Device sequence:** `DeviceState` (next `device_seq`, applied `roster_version`, offline duration of TD-9, last operator, per `store_devices.id`) is **never** wiped — not by `wipeBusinessData`, not on logout. The `Members` mirror is wiped with the business data.
- **Account switch:** `Auth` clears the cached store config (`StoreRepository.clearLocal()` + invalidate `storeConfigProvider`) on login/register/logout; `SyncOrchestrator.syncNow()` wipes drift business data (and the image caches: logo in `ImageFileCache`, product photos in `imageCacheManagerProvider` — `cached_network_image`) when the token's `store_id` differs from the last active store; the seller name (`SellerProfile`) and the cached subscription (`SubscriptionRepository.clearLocal()` + invalidate `currentSubscriptionProvider`) are cleared with the store config. Anything new cached per-account must follow the same path.
- **Session lock:** `SessionLock` (`auth/presentation/providers/session_lock_provider.dart`) calls `Auth.lock()` (`Authenticated → PinRequired`) after `AppConfig.sessionLockMinutes` without a touch (pointer `Listener` in `app.dart`; background time is checked on resume). The cart (`Cart`) is `keepAlive` so it survives the lock, and is cleared in `Auth._resetStoreCache()` on account switch.
- **Protected screens:** a new protected page goes into `_routePermissions` (`app_router.dart`) **and** its entry point is hidden (`RequirePermission` / `permissionsProvider`). The server refuses anyway; hiding only avoids offering the action.
- **Tabs:** `ShellBranch` enum (`core/router/main_shell.dart`) must stay in the same order as the `StatefulShellRoute` branches in `app_router.dart` and `_destinations` in the same file. The navigation's shape comes from `navigationLayoutFor` (bar < 600, rail, side menu ≥ 1200; real `UITabBar` on iPhone through `NativeTabBar` / `ios/Runner/NativeTabBar.swift`, `useNativeTabBar = false` falls back to the Flutter bar). iPhone pages extend under the bar: a tab page adds `MediaQuery.paddingOf(context).bottom` at the end of its content (`expectEndsAboveTabBar` in `test/under_bar_harness.dart` checks it). List + detail screens use `SplitView`. Use `goBranch(ShellBranch.x.index)`, never a literal index. Tabs stay built: a page that must reset when left reads `ActiveShellBranch.maybeOf(context)` (History clears its search); a route pushed above the tabs does not change it.
- **Receipt content** exists twice: the printed ticket (`printing/data/receipt_formatter.dart`) and the WhatsApp text (`sales/presentation/receipt_text.dart`). Change both together (header, numbering, discounts, VAT, footer).
- **Low-stock rule** exists twice: `Product.stockLevel` (Dart) and the SQL in `CatalogRepositoryImpl.watchLowStockProducts()`. Change both together.
- **"Today"-scoped providers** must watch `todayProvider` (`home_providers.dart`), which rebuilds at local midnight; `watchTodayStats()` fixes the day at subscription.
- **Known inversion:** `core/sync/sync_orchestrator.dart` imports `features/auth` (sync waits for `AuthAuthenticated`). Don't add more core → feature imports.
- **Testing `SyncOrchestrator`:** `syncNow()` is a no-op unless `authProvider` is `AuthAuthenticated`, and it reads `tokenStorageProvider` + `databaseProvider` — override all three (see `test/sync_orchestrator_test.dart`). Tests use `package:clock` + `fake_async` for time.

## App initialization

`main.dart` → `AppConfig.setup()` → `initializeDateFormatting('fr_FR')` → `ProviderScope` (overrides `tokenStorageProvider` with `secureTokenStorageProvider`) → `PosMobileApp` (GoRouter + theme).

## Key files by responsibility

- `core/config.dart` — `AppConfig`, `AppFlavor`, all thresholds/constants
- `core/router/app_router.dart` — GoRouter config, `Routes` constants, auth-redirect logic
- `core/network/dio_client.dart` — Dio with auth/refresh interceptors
- `core/network/token_storage.dart` — JWT persistence interface
- `core/storage/pin_storage.dart` — PBKDF2-HMAC-SHA256 PIN hashing
- `core/sync/` — `SyncOrchestrator`, offline queue, push/pull services, sync API client, DI (`sync_providers.dart`)
- `database/database_provider.dart` — `databaseProvider` (app-wide drift singleton)
- `core/utils/phone_formatter.dart` — Ivorian phone number formatting/validation
- `features/auth/presentation/providers/auth_providers.dart` — `AuthStatus` sealed class + `Auth` notifier
- `features/sales/data/models/sale_mappers.dart` — domain `Sale` ↔ API/database (includes Decimal handling)

## Global rules

- No hardcoded secrets — everything via secure storage or build config, never committed.
- Never `git push --force` on main.
- Always plan mode before non-trivial tasks (Shift+Tab × 2).
- Before any architectural change, read ADRs in `docs/adr/` (0001–0006 in order). If your decision differs, propose a new ADR that supersedes the old one.

## See also

- Architecture details: `docs/architecture.md`; layer rules: `lib/features/README.md`
- Data model: `docs/data-model.md`; API: `docs/api.md`; error mapping: `docs/error-mapping.md`; flavors: `docs/flavors.md`
- ADRs: `docs/adr/`
- Conventions (path-scoped): `.claude/rules/mobile-conventions.md`
