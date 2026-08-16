# SoccerChat

Production-oriented Flutter live football community MVP.

[![Flutter CI](https://github.com/zeyd-vardar/soccer-chat/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/zeyd-vardar/soccer-chat/actions/workflows/flutter_ci.yml)
[![Web Demo](https://img.shields.io/badge/Live%20Demo-GitHub%20Pages-2ea44f)](https://zeyd-vardar.github.io/soccer-chat/)
![Flutter](https://img.shields.io/badge/Flutter-3.44.8-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.12.2-0175C2?logo=dart)
![Supabase](https://img.shields.io/badge/Supabase-Realtime%20%2B%20RLS-3FCF8E?logo=supabase)

## Screenshots

<p align="center">
  <img src="docs/screenshots/login.png" width="30%" alt="SoccerChat login and guest access" />
  <img src="docs/screenshots/home.png" width="30%" alt="SoccerChat league catalog" />
  <img src="docs/screenshots/match-room.png" width="30%" alt="SoccerChat live match room" />
</p>

## Overview

SoccerChat combines live football match
rooms, deterministic match-event simulation, Supabase Realtime chat and secure
user accounts. The MVP focuses on Türkiye's Süper Lig while keeping league and
football-provider boundaries generic. A read-only Guest Mode makes the complete
product walkthrough available without credentials or registration.

## Features

- Live match rooms and score timelines
- Real-time match events
- Match-scoped Supabase Realtime chat
- Email/password authentication and user profiles
- Database-enforced 30-second free-user chat cooldown
- Match notification preferences and FCM-ready delivery pipeline
- Registration-free, read-only Guest Mode
- Local sample fixtures for portfolio/offline browsing
- User-selectable small, medium and large chat text sizes

## Tech Stack

- Flutter and Dart
- Riverpod and GoRouter
- Supabase Auth, PostgreSQL, Realtime and Row Level Security
- Firebase Cloud Messaging
- External football REST API behind a provider/repository abstraction

## Architecture

The app uses feature-first Clean Architecture. Each feature owns its domain,
data and presentation concerns; shared infrastructure lives under `core/`.
Presentation code talks to Riverpod controllers/providers, repositories isolate
Supabase and HTTP access, and football API DTOs are mapped into domain models.

Sample data reuses `FootballMatch`, `MatchDetails` and `MatchEvent`. Its engine and
fixtures remain local/in-memory, so no portfolio data is written into production
tables.

```mermaid
flowchart LR
  UI[Flutter UI] --> C[Riverpod controllers]
  C --> R[Repositories]
  R --> S[Supabase Auth / Realtime / PostgreSQL]
  R --> P[FootballDataProvider]
  P --> A[External football API]
  S --> E[Secure Edge Functions]
  E --> F[Firebase Cloud Messaging]
```

## Security

- RLS limits profile, message, notification preference and device-token access.
- Message identity and cooldown are enforced by a PostgreSQL function using
  `auth.uid()` and the protected `subscription_tier`.
- Football catalog writes and push delivery stay server-side.
- `.env`, service-account JSON, APNs keys and backend secrets are ignored.
- Flutter receives only client-safe Supabase/Firebase configuration.

## Guest Mode

No registration is required to browse leagues, search matches, open match rooms,
read chat, and view lineups, fixtures, and statistics. Select **Misafir Olarak
Devam Et** on Login.

Guest sessions are explicitly separate from Supabase users and are read-only.
Sending messages, team selection, notifications, and profile customization
require a real account. Guest preference persistence can be configured in `.env`:

**Live portfolio demo:** https://zeyd-vardar.github.io/soccer-chat/

```dotenv
GUEST_MODE_ENABLED=true
PERSIST_GUEST_SESSION=true
SAMPLE_DATA_ENABLED=true
DEMO_MATCH_TICK_MILLISECONDS=3000
```

The portfolio build does not require production credentials. Supabase, Firebase,
OAuth, football-provider and store-release paths remain available behind central
configuration flags. Sample fixtures are local preview data and are not claimed
to be current real-world schedules.

## Project Structure

```text
lib/
  core/                  configuration, routing, theme, errors
  features/
    auth/                Supabase authentication
    matches/             football provider/repository and match list
    match_room/          shared match event domain and live room
    chat/                Supabase Realtime chat
    notifications/       preferences, device registration and FCM client
    demo/                local sample fixtures and preview engine
    profile/             user profile
  shared/                reusable widgets and models
supabase/
  migrations/            schema, RLS and server-side cooldown
  functions/             football proxy and notification sender
test/                    unit and widget tests
```

## Getting Started

The portfolio build works with sample fixtures and Guest Mode; production
credentials are optional.

1. Clone the repository.
2. Copy `.env.example` to `.env`.
3. Keep credentials empty for local Guest Mode, or add only the client-safe
   Supabase URL and anon/publishable key.
4. Apply `supabase/migrations/` only when connecting a Supabase project.
5. Run:

```sh
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

Authentication, chat, football API and notification setup details are under
`docs/`, including `docs/production_setup.md`. Never place service-role keys, database passwords, OAuth secrets,
Firebase Admin credentials or football provider secrets in the Flutter app.

## Quality

GitHub Actions verifies formatting, static analysis and tests on every push and
pull request. The current suite contains 39 passing tests with zero analyzer
findings.

## Portfolio and production notes

- [Portfolio case study](docs/portfolio_case_study.md)
- [Portable portfolio entry](docs/portfolio_entry.json)
- [Production setup checklist](docs/production_setup.md)
- [Security policy](SECURITY.md)

## Future Improvements

- Additional leagues
- Premium memberships
- Live polls
- Team badges
- Following and reactions
- Advanced moderation and reporting
