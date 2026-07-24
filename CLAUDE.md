# SACDIA Admin iOS

Native iOS administration client for SACDIA.

## Baseline

- UI: SwiftUI
- Language mode: Swift 6
- Minimum OS: iOS 18
- Bundle identifier: `com.sacdia.admin`
- Dependencies: Apple SDK only at bootstrap
- Architecture: feature-first presentation with shared infrastructure in `Core/`

## Project

Open `SACDIAAdmin.xcodeproj` and use the shared `SACDIAAdmin` scheme.

## Source layout

```text
SACDIAAdmin/
├── App/
├── Core/
├── Features/
└── Resources/
```

## Contracts

The backend and API documentation in the parent SACDIA workspace are authoritative. Do not encode endpoints, DTOs, permissions, or authentication behavior without validating them there first.

## Validation

Prefer focused unit tests in `SACDIAAdminTests/`. Do not run builds unless the user explicitly requests it.
