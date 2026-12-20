# WatchVault · Cinema Archive

[![Verify Flutter](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml)

A Flutter watch journal for discovering films and series, tracking what you watch, and keeping personal half-star ratings. The interface pairs warm charcoal and brass with responsive navigation and a quieter light theme.

![WatchVault desktop Home in the fixture demo](docs/media/home-desktop.webp)

Flutter Web fixture capture. Scores displayed next to the TMDB label are fictional. [Mobile Home capture](docs/media/home-mobile.webp)

Built by Youssef Zenhom for Mobile App Programming. This local portfolio candidate is derived from WatchVault V2. The separately accepted academic APK and original Git history remain private. [Attribution](docs/ATTRIBUTION.md)

## Try the fixture demo

Use Flutter **3.47.7** and Dart **3.13.5**.

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/portfolio_demo.dart
```

Search for **The Meridian Signal**, open Details, save it, and explore the Library. You can create manual titles, update watch status and rate finished titles. This entry point uses original fictional descriptions, illustrative scores, and the app’s artwork placeholders. Guest entries last for the current app session. The demo needs no Firebase configuration or catalog account.

## What the source demonstrates

- A feature-first Flutter app with named routes, ChangeNotifier controllers, dependency injection and test doubles.
- An account library with owner-only Firestore rules, reference-only catalog entries, and user-entered manual titles.
- Bounded catalog requests through a read-only relay, plus an offline recovery state and artwork fallback.
- Android profile photos stored locally per signed-in account. The Web profile uses the standard avatar.

```mermaid
flowchart LR
  UI["Flutter UI"] --> State["Controllers and repositories"]
  State --> Guest["In-memory guest library"]
  State --> Fixture["Fictional demo catalog"]
  State --> Auth["Optional Firebase Auth"]
  Auth --> Library["Owner-only Firestore library"]
  State --> Worker["Optional owner-operated catalog relay"]
  Worker --> TMDB["TMDB API"]
```

[Architecture and data boundaries](docs/ARCHITECTURE.md) · [Optional service setup](docs/OPTIONAL_SERVICES.md) · [Verification](docs/VERIFICATION.md)

## Scope and license

The fixture demo was verified locally, with 109 Flutter tests and seven Worker tests passing. The original private project also passed hosted CI at an earlier revision. This export has its own local verification record. Native Android behavior and live services depend on separately configured environments. The [MIT license](LICENSE) covers original WatchVault work. Fonts, platform template assets, dependencies and any live catalog integration have separate terms. [Verification](docs/VERIFICATION.md) · [Third-party notices](docs/THIRD_PARTY_NOTICES.md)
