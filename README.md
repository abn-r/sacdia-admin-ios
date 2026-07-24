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

The project intentionally starts without third-party dependencies. API contracts and authentication behavior must be validated against the canonical documentation in the parent SACDIA workspace before implementation.

## API configuration

Set the `SACDIA_API_BASE_URL` Info.plist/build-setting value to an HTTPS base URL ending exactly in `/api/v1`, for example through an Xcode configuration. An absent, invalid, non-HTTPS, or non-`/api/v1` value fails closed: password recovery remains unavailable and no URL is invented by the app.

## Current scope

- Native SwiftUI shell adapted for iPhone and iPad
- Fail-closed sign-in and password-recovery boundaries
- Typed networking, session coordination, authorization, and operation states
- Countries CRUD with validation, offline protected reads, and explicit destructive confirmation
- Evidence Review queue, detail, history, approval, and rejection flows
- Swift Testing unit/integration coverage and deterministic XCUITest accessibility scenarios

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

The complete 79-test suite was validated successfully, without warnings, on iOS 26.3 using
an iPhone 17 Pro and an iPad Pro 13-inch (M5). Run the same checks only with explicit
authorization:

```sh
xcodebuild test -project SACDIAAdmin.xcodeproj -scheme SACDIAAdmin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.3'

xcodebuild test -project SACDIAAdmin.xcodeproj -scheme SACDIAAdmin \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.3'
```

The suite launches scenarios with `-ui-fixture signed-out`, `shell`, `countries-offline`, or
`reviews`; individual tests also request accessibility Dynamic Type and Reduce Motion settings.
