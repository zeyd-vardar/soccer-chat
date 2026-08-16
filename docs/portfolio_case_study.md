# SoccerChat — Portfolio Case Study

## Short description

SoccerChat is a Flutter live-football community MVP. Visitors can browse 11
leagues, inspect live match rooms and read match-scoped chat without registering.
Authenticated users can join realtime conversations and manage match notification
preferences.

## My contribution

- Designed a feature-first Clean Architecture for a growing multi-league product.
- Built Supabase email authentication, profile loading and session transitions.
- Implemented match-scoped Supabase Realtime chat with cursor pagination,
  optimistic updates, reconnect recovery and message-ID deduplication.
- Enforced the free-user 30-second cooldown in PostgreSQL, not only in Flutter.
- Prepared Firebase Cloud Messaging, token refresh, notification preferences and
  deep-link navigation without exposing server credentials to the client.
- Added a strictly read-only Guest Mode and local sample fixtures for a reliable
  portfolio walkthrough without production credentials.

## Technical decisions

| Area | Decision | Reason |
|---|---|---|
| Architecture | Feature-first Clean Architecture | Keeps auth, matches, chat and notifications independently replaceable |
| State | Riverpod | Explicit dependencies and lifecycle-aware providers |
| Routing | GoRouter | Central guards for unauthenticated, guest and authenticated sessions |
| Backend | Supabase | Auth, PostgreSQL, Realtime and RLS in one secure boundary |
| Football data | Provider + repository abstraction | API-Football, Sportmonks or another provider can be swapped |
| Security | RLS + security-definer RPC | The Flutter client is treated as untrusted |
| Portfolio reliability | Local sample fixtures | The product remains explorable without secrets or API availability |

## Notable engineering challenges

### Realtime message deduplication

The same message may arrive through optimistic UI, initial history fetch and a
Realtime INSERT. Messages are merged by UUID so the timeline shows one canonical
entry while keeping interaction immediate.

### Cooldown enforcement

The client displays the countdown, but PostgreSQL derives the authenticated user
and subscription tier, locks the rate-limit row and rejects early sends. A
modified client cannot bypass the policy.

### Guest access without an auth bypass

Guest is a local session type, not a fake Supabase user. A central permission
policy allows browsing and chat reads while blocking messages, device tokens,
notification writes, team selection and profile changes.

## Current result

- iOS and Android Flutter codebase
- 11-league sample catalog
- Live/scheduled/finished match states
- Match details, events, lineups, fixtures and statistics
- Realtime chat architecture with bounded in-memory history
- Configurable chat text sizes and accessible read-only guest composer
- 39 automated tests and zero `flutter analyze` findings

## Portfolio card copy

**Title:** SoccerChat — Live Football Community

**Summary:** A production-oriented Flutter MVP combining multi-league match
rooms, secure Supabase Realtime chat, guest browsing and an FCM-ready notification
pipeline. Built with Riverpod, GoRouter, PostgreSQL RLS and replaceable football
data providers.

**Tags:** Flutter, Dart, Riverpod, GoRouter, Supabase, PostgreSQL, Realtime, RLS,
Firebase Cloud Messaging, Clean Architecture
