# Emulator check

Run on 2026-12-24, 05:10 to 05:34, before any design change. AVD `fe_api34` (1080x2400), started with `-read-only -no-window`, debug APK built from `lib/main_local.dart` (offline, no login needed).

| Step | Result |
|---|---|
| Emulator boots | yes, about 45 s |
| APK builds, installs, starts | yes, no Dart error in logcat |
| Start screen | drawn like the harness render (`design/before/start.png`): same fonts, logo, background |
| Tap "Get started" | FAILED, both times: the whole emulator process quit within seconds of the tap (exit code 5, no message in its log) |
| Welcome, consent, setup, plan reveal | NOT TESTED, never reached |
| Home, Train, Fuel, workout | NOT TESTED; they need a sign-up, and creating accounts is outside the limits of this run |

What is not known: whether the app or the emulator is to blame. The emulator process died, not the app inside it, and the screen after the tap is the first one that draws the full background. That points at the PC's graphics driver path (the app runs on Impeller over OpenGL ES there), but it was not proven.

Not tried, time was up: `-gpu swiftshader_indirect` (software graphics). Try that first next time.

Everything else in this run is judged from widget renders. A real phone was not used.
