# Architecture Baseline

## Decisions

- **Native SwiftUI**: the administrator client is iOS-only and should follow Apple platform conventions directly.
- **Swift 6 language mode**: strict concurrency checking is enabled from the beginning.
- **iOS 18 minimum**: establishes a modern platform baseline without coupling the app to the newest OS release.
- **Feature-first organization**: business capabilities live under `Features/`; app composition and shared infrastructure remain separate.
- **No third-party dependencies at bootstrap**: dependencies will be added only when a concrete requirement and tradeoff justify them.
- **Contract-first integration**: endpoints, DTOs, permissions, and errors come from the SACDIA backend and canonical API documentation.

## Dependency direction

```text
App -> Features -> Core
```

`Core` must not depend on feature code. Cross-feature coordination belongs in the application composition root, not inside individual screens.

## Operations architecture

The client follows the operation boundaries recorded in the following ADRs:

- [ADR-001: Vertical slices and explicit operation workflows](architecture/adr-001-vertical-slices.md)
- [ADR-002: Adaptive native navigation](architecture/adr-002-adaptive-navigation.md)
- [ADR-003: Protected read-only offline cache](architecture/adr-003-read-only-offline-cache.md)

Administrative authentication is intentionally an interface boundary until a public,
verified iOS admin authentication contract is published. The application must not
connect a production login flow to private `/api/v1/auth/admin/*` work.

## Security baseline

- Never persist credentials in `UserDefaults`.
- Use Keychain for access and refresh credentials when authentication is implemented.
- Do not disable App Transport Security globally.
- Avoid logging tokens, personal information, or backend response bodies containing sensitive data.
