# Baseline before any design change

Run by ui orch on 2026-12-24, 03:43 to 03:51, on design-overhaul at cb1a8f1 (origin/main b7d404f plus feat/food-database 0dd31a3). Written down afterwards by the launching session from the output of that run.

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed` | 566 files, 0 changed |
| `flutter analyze` | no issues |
| `flutter test --exclude-tags golden` | 2458 passed, 0 failed |
| `flutter test --tags golden` | 5 passed, 0 failed |
| `flutter build apk --debug` | built |

- The new harness files in `fighter_edge/test/design/` were first written at about 03:50, during this run. They are not part of these counts.
- The app code at this commit is identical to 0dd31a3, which also passed all 9 jobs of GitHub run 51489254107 (emulator integration test, performance smoke test, release APK launch and iOS build included).
- Not covered: a real phone.
