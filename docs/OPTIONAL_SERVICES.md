# Optional live services

The fixture entry point needs neither service. Use your own project, accounts, rules and endpoint for live development.

## Firebase

1. Register a Web app in a Firebase project you control. For Android, register the package name configured in your build.
2. Enable Email/Password and create a default Firestore database. Review and apply the supplied [owner-only rules](../firestore.rules) to that project.
3. Copy [the client template](../config/firebase.example.json) to ignored `config/firebase.json` and supply your client identifiers. Keep service account credentials and signing files outside the checkout.
4. Run the full app on Chrome.

```sh
flutter run -d chrome --web-port=8080 --dart-define-from-file=config/firebase.json
```

The full entry point requires Firebase settings. Catalog sections need an approved relay to show live content. The fixture entry point remains available for browsing without any accounts.

For Android work, use your installed Flutter and Android toolchain to provision the Gradle wrapper locally. The export carries the wrapper version configuration. Release builds need your own signing setup.

## TMDB catalog relay

Review the [TMDB API terms](https://www.themoviedb.org/documentation/api/terms-of-use) for your intended deployment, relay and media use. Supply the required disclaimer and an approved TMDB logo in About or Credits before offering a live integration. The fixture export omits the third-party logo.

The [Worker example](../catalog-worker/wrangler.toml) uses a generic name with public routes, preview URLs and shared caching disabled. In your own configuration choose a Worker name, rate-limit namespace IDs unique to your account, and exact allowed Web origins such as `http://localhost:8080` for development. Keep your `TMDB_READ_TOKEN` in the Worker’s encrypted secret storage. After you have an authorized HTTPS deployment, pass its URL to Flutter as `--dart-define=CATALOG_PROXY_URL=https://YOUR-RELAY.example/v1`. The Worker source requires a secure deployment boundary and monitoring before public use.

[Worker secrets](https://developers.cloudflare.com/workers/configuration/secrets/) · [TMDB attribution](https://developer.themoviedb.org/docs/faq)
