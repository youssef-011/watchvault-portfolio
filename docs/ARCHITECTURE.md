# Architecture

`lib/app.dart` composes the catalog, auth, library and appearance dependencies. Screens use feature controllers and inherited scopes. `tool/portfolio_demo.dart` supplies a fake-backed catalog and leaves Firebase uninitialized. `lib/main.dart` is the separately configured full entry point.

| Boundary | Behavior |
| --- | --- |
| Guest | In-memory library for the current run. Signing in opens a separate authenticated collection. |
| Authentication | Firebase Auth restores the account and supplies a UID. A changed UID retires the old library controller. |
| Firestore | `users/{uid}/library/{mediaKey}` stores the media reference or manual title plus added date, status and optional personal rating. Rules validate ownership, shape, identity and ratings. |
| Catalog | The configured Flutter client talks to an HTTPS relay. The relay uses a restricted upstream route set, a server-side secret, bounded responses and rate limits. Browser origins are explicitly configured. |
| Android photos | The device gallery picker and private storage are isolated by account. Photos are excluded from Android backups and stay local. |

```mermaid
sequenceDiagram
  participant App as Flutter
  participant Auth as Firebase Auth
  participant DB as Firestore
  App->>Auth: Sign in or restore session
  Auth-->>App: Current account UID
  App->>App: Retire previous library controller
  App->>DB: Read or write the current account library
  DB-->>App: Owner-scoped result
```

Positive IDs represent catalog references. Negative IDs identify manual titles. Title metadata is fetched on demand for catalog entries. The Worker template has shared caching and public routes disabled. The fixture demo makes no live catalog requests.
