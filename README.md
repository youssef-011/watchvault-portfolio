# WatchVault

**Cinema Archive** · A personal watch journal for films and series.

Discover what to watch, move titles from **Want to Watch** to **Watched**, and keep a record of what you thought with half-star ratings.

[![Verify Flutter](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-c9a66b)](LICENSE)

[Live fixture demo](https://youssef-011.github.io/watchvault-portfolio/) · [Run locally](#getting-started) · [Explore the architecture](#architecture) · [Review verification](docs/VERIFICATION.md)

## Cinema Archive — real catalog captures

The images below are archived captures of the actual WatchVault interface from WV13.5 and WV15, with live catalog content visible at the time of capture. The public source runs independently with fictional fixtures; configure your own services to explore the live catalog.

### Desktop discovery

![WatchVault desktop Home with an Avengers: Doomsday feature, Trending shelf, and side navigation](docs/media/avengers-desktop.webp)

*1280 × 980 · Featured-title carousel, horizontal poster shelves, and desktop navigation.*

### Mobile experience

<p align="center">
  <a href="docs/media/avengers-mobile.webp"><img src="docs/media/avengers-mobile.webp" width="250" alt="Mobile Home — Avengers: Doomsday and Trending posters"></a>
  <a href="docs/media/john-wick-details.webp"><img src="docs/media/john-wick-details.webp" width="250" alt="Mobile Movie Details — John Wick: Chapter 4, metadata, and synopsis"></a>
</p>

<p align="center"><strong>Discovery</strong> · <strong>Movie Details</strong></p>

<p align="center">
  <a href="docs/media/john-wick-cast.webp"><img src="docs/media/john-wick-cast.webp" width="250" alt="Mobile Details — official trailer action, cast portraits, and similar titles"></a>
  <a href="docs/media/profile-guest.webp"><img src="docs/media/profile-guest.webp" width="250" alt="Guest Profile — library statistics and sign-in options"></a>
</p>

<p align="center"><strong>Cast &amp; trailer</strong> · <strong>Profile &amp; statistics</strong></p>

*390 × 865 · Responsive Flutter Web captures, not native Android screenshots.*

### Immersive Movie Details

![WatchVault desktop Dune: Part Three Details with backdrop, synopsis, status controls, and external official-trailer action](docs/media/dune-details.webp)

*1280 × 980 · Movie metadata, watch status, synopsis, crew, and trailer preview. The trailer action opens the provider’s site.*

### From discovery to your Library

[▶ Watch the 28-second interface walkthrough](docs/media/dune-library.webm) — save a title, mark it **Watched**, assign a half-star rating, and review the Library entry.

The walkthrough is a silent recording of the WatchVault UI. It is not a movie trailer.

*Catalog artwork, names, scores and release metadata are shown as captured, not independently verified or current. Film posters, backdrops, cast portraits and trailer thumbnails are third-party material, not covered by the WatchVault MIT license. See [third-party notices](docs/THIRD_PARTY_NOTICES.md).*

## The watch journal

- **Discover and revisit titles.** Browse Home, search films and series, and open Details. With the optional live catalog configured, Details can show cast and related titles, and open an official trailer externally when one is available.
- **Build a library.** Save a catalog title or add one by hand. Update its watch status, rate a watched title from 0.5 to 5, or clear its rating. Profile statistics follow the active library.
- **Pick up where you left off.** The fixture demo keeps guest entries in memory for the current session. A reader-configured Firebase account adds session restoration and a separate persistent library.
- **Recover gracefully.** Home keeps usable content where possible, shows a single offline state, and makes bounded retry attempts. Missing posters fall back to a stable placeholder.

The Cinema Archive theme uses Space Grotesk, Manrope, warm charcoal, and brass accents. System, Dark, and Light modes follow a local preference. The rating control uses a semantic slider with half-step keyboard adjustment, and the interface respects reduced-motion preferences.

## Tech stack

| Layer | Technology | Where it runs |
| --- | --- | --- |
| Interface and state | ![Flutter](https://img.shields.io/badge/Flutter-3.47.7-02569B?logo=flutter) ![Dart](https://img.shields.io/badge/Dart-3.13.5-0175C2?logo=dart) | Shared responsive UI, named routes, and ChangeNotifier controllers |
| Identity and persistence | ![Firebase](https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-DD2C00?logo=firebase) | Optional email/password sessions and owner-scoped libraries |
| Catalog | ![Cloudflare Workers](https://img.shields.io/badge/Cloudflare-Workers-F38020?logo=cloudflare) [TMDB API](https://developer.themoviedb.org/docs/getting-started) | Optional reader-operated relay with server-side credentials |
| Build and verification | ![GitHub Actions](https://img.shields.io/badge/GitHub-Actions-2088FF?logo=githubactions&logoColor=white) | Pinned SDK, Flutter widget and unit tests, Worker tests via Node’s built-in runner, and Web builds |

## Architecture

```mermaid
flowchart LR
  UI["Flutter screens"] --> State["Controllers and repositories"]
  State --> Fixture["Fixture catalog"]
  State --> Guest["In-memory guest library"]
  State --> Auth["Optional Firebase Auth"]
  Auth --> Store["Owner-scoped Firestore library"]
  State --> Relay["Optional Cloudflare Worker"]
  Relay --> TMDB["TMDB catalog"]
```

**Account isolation.** Firebase Auth supplies the UID. An account change retires the previous library controller. Firestore rules enforce ownership, document shape, and valid rating steps at `users/{uid}/library/{mediaKey}`. Guest and signed-in libraries stay separate. Catalog records persist the ID and type with personal viewing state. Current catalog metadata is fetched on demand. [Architecture and data model](docs/ARCHITECTURE.md) · [Firestore rules](firestore.rules)

**Catalog boundary.** The Worker accepts allowlisted read requests and uses a server-side TMDB secret. The browser receives catalog results. The template starts with public routes, preview URLs, and shared caching disabled. The fixture entry point bypasses both live integrations. [Worker source](catalog-worker/src/worker.mjs) · [Reader-owned setup](docs/OPTIONAL_SERVICES.md)

## Testing and quality

| Check | Evidence |
| --- | --- |
| Flutter | **109 tests** covering controllers, widget interactions, account changes, recovery states, and ratings |
| Worker | **7 tests** covering request validation, origin controls, rate-limit behavior, credential handling, and upstream errors |
| Public CI | Flutter 3.47.7 pinned to its release commit, locked dependencies, formatting, analyzer, both test suites, and credential-free Web build checks |

The public export has its own local and hosted verification. Its Android source includes account-scoped local profile photos. The separately signed academic APK was accepted by its owner on a Vivo V60 Lite 5G. That acceptance applies to the private binary. This repository provides source, fixture media, and archived interface captures. [Verification record](docs/VERIFICATION.md) · [Workflow](.github/workflows/verify.yml)

## Getting started

Use Flutter **3.47.7** with Dart **3.13.5** and Chrome.

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/portfolio_demo.dart
```

Search for **The Meridian Signal**, open Details, save it, then mark it Watched and rate it. The fixture demo needs no sign-in, API token, or Firebase project. For live development, follow the [optional integration guide](docs/OPTIONAL_SERVICES.md) using services you control.

## Project structure

| Path | Responsibility |
| --- | --- |
| [`lib/`](lib/) | Feature-first UI, controllers, repositories, and shared theme |
| [`tool/portfolio_demo.dart`](tool/portfolio_demo.dart) | Credential-free fixture entry point |
| [`catalog-worker/`](catalog-worker/) | Optional catalog relay and Worker tests |
| [`firestore.rules`](firestore.rules) | Owner-scoped library access and field validation |
| [`test/`](test/) | Flutter regressions and test doubles |
| [`docs/`](docs/) | Architecture, setup, verification, and interface media |

## License and attribution

Created by **Youssef Zenhome**, with Codex assistance under the owner’s direction. Original WatchVault work is covered by the [MIT license](LICENSE). Fonts, platform assets, dependencies, and live catalog content retain their own terms. [Contributor attribution](docs/ATTRIBUTION.md) · [Third-party notices](docs/THIRD_PARTY_NOTICES.md)

This product uses the TMDB API but is not endorsed or certified by TMDB.
