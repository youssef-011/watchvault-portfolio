# Portfolio candidate verification

| Check | Local result |
| --- | --- |
| SDK and dependency lock | Flutter 3.47.7, Dart 3.13.5. Offline dependency resolution passed with `--enforce-lockfile`. |
| Formatting and analyzer | 128 Dart files checked. Analyzer reported no issues. |
| Automated tests | 109 Flutter tests and 7 Worker tests passed. These use fixtures or simulated dependencies. |
| Web | The release build of `tool/portfolio_demo.dart` compiled. Chrome rendered Home at 1280 × 920 and 390 × 844. No live catalog or Firebase API requests were observed during capture. |
| Android and live services | This export was not signed or run on a physical device. The owner’s acceptance applies to the separately preserved academic APK. |
| Public hosted baseline | [Run 50696921054](https://github.com/youssef-011/watchvault-portfolio/actions/runs/50696921054) passed at `2c93b9a`, including the pinned SDK, locked dependencies, formatting, analyzer, both test suites, and default and fixture Web builds. |

The workflow now checks the fixture entry point separately from the default Web build. See [public Actions runs](https://github.com/youssef-011/watchvault-portfolio/actions/workflows/verify.yml?query=branch%3Amain) for results on the current revision. The private academic release has a separate acceptance record.

Test and build outputs were generated outside the export folder. The README uses the owner-provided archived WV13.5 Flutter Web screenshots and WV15 silent UI walkthrough. They illustrate real-catalog interface behavior at capture time, not the current public fixture runtime or physical Android acceptance. The repository also retains the earlier WV16 fixture media. Public CI exercises the bundled fixture entry point. The two Web maskable icons are original assets prepared for the export.
