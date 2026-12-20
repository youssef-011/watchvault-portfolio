# Portfolio candidate verification

| Check | Local result |
| --- | --- |
| SDK and dependency lock | Flutter 3.47.7, Dart 3.13.5. Offline dependency resolution passed with `--enforce-lockfile`. |
| Formatting and analyzer | 128 Dart files checked. Analyzer reported no issues. |
| Automated tests | 109 Flutter tests and 7 Worker tests passed. These use fixtures or simulated dependencies. |
| Web | The release build of `tool/portfolio_demo.dart` compiled. Chrome rendered Home at 1280 × 920 and 390 × 844. No live catalog or Firebase API requests were observed during capture. |
| Android and live services | This export was not signed or run on a physical device. The owner’s acceptance applies to the separately preserved academic APK. |
| Public hosted baseline | [Run 50695095164](https://github.com/youssef-011/watchvault-portfolio/actions/runs/50695095164) passed at `451c00c`, including Flutter 3.47.7, locked dependency resolution, formatting, analyzer, 109 Flutter tests, 7 Worker tests, and default Web compilation. |

The workflow now checks the fixture entry point separately from the default Web build. See [public Actions runs](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml?query=branch%3Amain) for results on the current revision. The private academic release has a separate acceptance record.

Test and build outputs were generated outside the export folder. The published screenshots are existing Flutter Web fixture captures. The two Web maskable icons are original assets prepared for the export.
