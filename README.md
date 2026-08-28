# SACDIA Admin iOS

Native iOS administration client for SACDIA, built with SwiftUI.

## Requirements

- Xcode 26 or newer
- Swift 6
- iOS 18 or newer

## Getting started

Open `SACDIAAdmin.xcodeproj` and select the shared `SACDIAAdmin` scheme.

## Architecture

```text
SACDIAAdmin/
├── App/                 # Application lifecycle and composition root
├── Core/                # Shared, domain-independent infrastructure
├── Features/            # Feature-oriented screens and behavior
└── Resources/           # Asset catalogs and localized resources
```

The project intentionally uses no third-party dependencies. API contracts and authentication behavior are validated against the canonical documentation and runtime code in the parent SACDIA workspace.

## API configuration

Debug builds default to `http://localhost:3000/api/v1` so the simulator can use a backend running on the development Mac. You can override it with the `SACDIA_API_BASE_URL` launch environment variable; plain HTTP is accepted only for loopback hosts.

Release builds have no fallback. They require a bundled `SACDIA_API_BASE_URL` HTTPS value ending exactly in `/api/v1`; absent or invalid production configuration fails closed.

## Shared authentication contract

The iOS client uses the same published contract as the web admin and Flutter app:

- `POST /auth/login`
- `POST /auth/mfa/verify` when the access token carries `mfa_pending`
- `GET /auth/me` to load canonical `authorization.grants` and `authorization.effective.permissions`
- `POST /auth/refresh`
- `POST /auth/logout`
- `POST /auth/password/reset-request`

Access tokens remain in memory. The opaque refresh credential is stored only in Keychain and restores the session through refresh plus `/auth/me` on launch. A refresh that returns an AAL1 `mfa_pending` token is rejected and clears the stored session instead of silently downgrading assurance. Administrative eligibility uses the same allowed-role policy as the web panel, while feature actions remain governed by effective backend permissions.

## Current scope

- Native SwiftUI shell adapted for iPhone and iPad
- Semantic SACDIA visual system with light/dark assets for coral, green, yellow, navy, surfaces, text, borders, and actions
- Native iOS 26 navigation chrome through SwiftUI, with iOS 18-compatible content surfaces and controls
- Shared sign-in, MFA, refresh, logout, and password-recovery contract
- Typed networking, session coordination, authorization, and operation states
- Countries CRUD with validation, offline protected reads, and explicit destructive confirmation
- Unions CRUD with country/division filters, parent lookups, permission-aware forms, and safe deactivation
- Local Fields CRUD with union filters, canonical permissions, and active-district conflict handling
- Districts CRUD with local-field filters, canonical permissions, and active-church conflict handling
- Churches CRUD with district filters, canonical permissions, and online-only soft deactivation
- Club Types CRUD with catalog RBAC, super-admin-only create/deactivation, validation, and online-only mutations
- Administrative reference catalogs for club ideals, relationship types, allergies, diseases, medicines, activity types, finance and inventory categories, camporee event types, and honor categories; each is permission-gated and available only to global `admin`/`super-admin` roles.
- Evidence Review queue, detail, history, approval, and rejection flows
- Swift Testing unit/integration coverage and deterministic XCUITest accessibility scenarios

## Visual system

The iOS client uses the same verified SACDIA identity as the Flutter app:

- Coral `#F06151`
- Green `#4FBF9F`
- Yellow `#FBBD5E`
- Navy `#183651`

Views consume semantic asset colors rather than hexadecimal values. Navigation, tab bars,
toolbars, sheets, and transitions remain native so iOS 26 can provide Liquid Glass without
applying custom glass to forms, rows, or full-screen backgrounds. Dynamic Type, Reduce Motion,
dark mode, and text-plus-symbol status indicators remain part of the design contract.

## Protected read cache

Only the immutable `GET /admin/countries` list may be persisted locally. It uses a five-minute
stale-while-revalidate TTL, SHA-256 file names, complete file protection, and a
verified `userID` plus authorization scope. Missing scope disables caching. Evidence
Review remains `noStore`. Logout, account changes, and authorization-scope changes
purge the prior protected cache before session state is cleared.

## UI accessibility tests

`SACDIAAdminUITests` uses deterministic, in-memory fixtures for authentication recovery, the
adaptive shell, Countries, and Evidence Review. They are compiled only in `DEBUG` and activate
only when the UI-test runner sends a fresh session identifier through both launch arguments and
environment; launch arguments alone cannot enable fixtures. The fixtures never use the network,
credentials, or real personal data.

For accessibility coverage, the trusted DEBUG fixture applies Dynamic Type through SwiftUI and
suppresses explicit animation with a transaction for its Reduce Motion scenario; it does not rely
on undocumented UserDefaults launch flags or try to overwrite the system's read-only preference.

The 88-test baseline suite was validated successfully, without warnings, on iOS 26.3.1 using
an iPhone 17 Pro and an iPad Pro 13-inch (M5). The Unions, Local Fields, Districts, and Churches
slices add thirty-two focused tests that still require an explicitly authorized test run. Run the
complete checks only with explicit authorization:

```sh
xcodebuild test -project SACDIAAdmin.xcodeproj -scheme SACDIAAdmin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=latest'

xcodebuild test -project SACDIAAdmin.xcodeproj -scheme SACDIAAdmin \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=latest'
```

The suite launches scenarios with `-ui-fixture signed-out`, `shell`, `countries-offline`, or
`reviews`; individual tests also request accessibility Dynamic Type and Reduce Motion settings.
