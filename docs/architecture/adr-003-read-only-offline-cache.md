# ADR-003: Protected read-only offline cache

- **Status:** Accepted
- **Date:** 2026-07-23

## Context

Administrative data is scoped by user permissions and territory. Offline mutations
would need server-approved idempotency, conflict resolution and audit semantics;
those contracts are not available for this client.

## Decision

Allow only typed read responses to be cached, with a policy that is opt-in per
endpoint. Disk entries are protected by iOS data protection and keyed by normalized
endpoint/query plus the effective user and scope. Credentials, legal/health data and
sensitive evidence default to `noStore`. Logout, account change and revocation purge
the applicable cache.

Mutations are online-only. Cached screens visibly disclose their timestamp and
offline state, and mutation controls remain unavailable with an explanation.

## Consequences and tradeoffs

- Offline reads remain useful without pretending data is current.
- There are fewer offline query capabilities than a universal local database.
- Cache invalidation happens only after successful server mutations.

## Revisit trigger

Revisit SwiftData or offline mutation support only when the backend publishes
idempotency, a persistent queue contract and conflict-resolution rules for the
specific workflow.
