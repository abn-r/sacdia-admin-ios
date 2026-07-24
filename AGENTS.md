# SACDIA Admin iOS — Agent Adapter

The complete workspace contract lives in `../AGENTS.md` and remains authoritative.

Before changing this repository:

1. Read `../AGENTS.md`, `../CLAUDE.md`, and the applicable canonical documentation under `../docs/`.
2. Read this repository's `CLAUDE.md`.
3. Validate API behavior against `../docs/api/ENDPOINTS-LIVE-REFERENCE.md`; never invent runtime contracts.

Repository rules:

- Native iOS application built with SwiftUI and Swift 6.
- Minimum deployment target: iOS 18.
- Keep code organized by feature; shared infrastructure belongs under `Core/`.
- Keep credentials and tokens out of source control. Authentication secrets must use Keychain when implemented.
- Add tests for behavior changes.
- Never run builds after changes unless the user explicitly requests it.
- Use conventional commits and never add AI attribution.
