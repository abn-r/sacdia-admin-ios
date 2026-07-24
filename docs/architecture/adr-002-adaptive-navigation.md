# ADR-002: Adaptive native navigation

- **Status:** Accepted
- **Date:** 2026-07-23

## Context

The web admin panel's tables and modal-heavy flows do not translate directly to
iPhone or iPad. Administrators need stable top-level destinations on iPhone and
productive list-detail navigation where iPad has enough space.

## Decision

Use SwiftUI system navigation: `TabView` for the three stable primary destinations,
`NavigationStack` for compact flows and `NavigationSplitView` for high-productivity
iPad domains. Prefer native toolbars, search, sheets, alerts and confirmation
dialogs. Short forms use sheets; long or multi-section forms use dedicated compact
navigation and wide iPad sheets.

The iOS 26 visual baseline is adopted through standard SwiftUI structures and
controls. Any iOS 26-only Liquid Glass customization must be availability-gated and
must have an iOS 18–25 native fallback. Glass is reserved for functional navigation
or controls, never used as content-card decoration.

## Consequences and tradeoffs

- The composition is more adaptive than duplicating web layouts.
- Feature views need compact and regular-size behavior, but gain platform-consistent
  keyboard, pointer, Dynamic Type and VoiceOver behavior.
- Motion remains system-led and functional; frequent actions do not gain decorative
  transitions.

## Revisit trigger

Revisit the information architecture after real administrator usability feedback
shows that the three primary destinations no longer cover the most frequent work.
