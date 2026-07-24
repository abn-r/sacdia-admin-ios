# ADR-001: Vertical slices and explicit operation workflows

- **Status:** Accepted
- **Date:** 2026-07-23

## Context

Administrative resources combine list filtering, validation, permissions, mutations
and presentation. Review decisions additionally require evidence, comments, state
transitions and history. Treating every operation as a generic CRUD form would hide
those domain rules and make authorization and audit behavior easy to misuse.

## Decision

Organize the iOS client as feature-first vertical slices over a small shared `Core`.
Each feature owns its models, DTO mapping, repository, validation, store and views.
`Core` owns typed transport, session coordination, authorization primitives,
read-only caching and reusable operational UI primitives.

CRUD resources may share typed pagination, load/mutation state and error decoding,
but each resource retains its own permissions, validation and action semantics.
Review features use an explicit `queue → detail → decision → confirmation → server
result → history` workflow; they do **not** use the CRUD contract.

## Consequences and tradeoffs

- Some repetition is intentional and keeps permission and transition rules visible.
- Shared abstractions are limited to behavior proven across features.
- `Core` never imports a feature and features never import each other; app-level
  composition coordinates cross-feature navigation.

## Revisit trigger

Revisit a stronger CRUD protocol only after three production resources demonstrate
the same invariant without feature-specific exceptions.
