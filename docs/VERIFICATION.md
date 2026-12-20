# Portfolio candidate verification

| Check | Local result |
| --- | --- |
| SDK and dependency lock | Flutter 3.47.7, Dart 3.13.5. Offline dependency resolution passed with `--enforce-lockfile`. |
| Formatting and analyzer | 128 Dart files checked. Analyzer reported no issues. |
| Automated tests | 109 Flutter tests and 7 Worker tests passed. These use fixtures or simulated dependencies. |
| Web | The release build of `tool/portfolio_demo.dart` compiled. Chrome rendered Home at 1280 × 920 and 390 × 844. No live catalog or Firebase API requests were observed during capture. |
| Android and live services | This export was not signed or run on a physical device. The owner’s acceptance applies to the separately preserved academic APK. |
| Hosted CI | The original private workflow passed on `46f24ba`, including the pinned SDK, formatting, analyzer, both test suites, and Web build. The checks above are local results for this export. The export has no hosted CI run. |

The test and build outputs were generated outside the export folder. After compilation the two Web maskable icon assets were replaced with original images and copied into the local capture build. Application code was unchanged after verification.
