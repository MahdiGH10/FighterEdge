# Rules for agents working on a screen

ROOT = C:\Users\Mahdi\Downloads\FE-design, app in ROOT\fighter_edge, branch design-overhaul: stay on it, never push, never touch main. Bash: `export PATH="/c/src/flutter/bin:$PATH"`. Python with Pillow: C:\Python314\python.exe. Read first: design/BRIEF.md, design/DESIGN.md (the law), design/LESSONS.md. Then only the files you need. The connection can drop: commit WIP early, write result files early.

Everyone who edits
- UI, theme, assets, strings (en + de, then `flutter gen-l10n`) and tests only. No logic, models, auth, data, Firestore, packages. No invented data. If a design needs logic, choose another and say so.
- No Color(0x, Colors., TextStyle(, fontSize: in screens. Use or extend components in lib/widgets; no one-off copies.
- Never delete, skip or weaken a test. If a test pins only the old look, update that assertion with equal strictness and list it.
- Look at your renders with Read (contact sheets of 3-4, full size for details) and fix what looks wrong, at least 3 rounds: 390x844, then 360x640, 200% text, German.
- Commit messages end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Before a commit: `git checkout -- windows` in fighter_edge, `dart format .`, `flutter analyze`.

Commands (from fighter_edge/), PFX = catalogue id prefixes of the screen, comma separated
- Render: `flutter test test/design/render_test.dart --dart-define=SHOTS_DIR=../design/after --dart-define=ONLY=PFX` (SIZE=360x640 SCALE=2.0 LANG=de SUFFIX=_x PAGES=3)
- Matrix, 3 sizes x 3 text scales x 2 languages: `flutter test test/design/matrix_test.dart --dart-define=ONLY=PFX`
- Guidelines: `flutter test test/design/guidelines_test.dart --dart-define=ONLY=PFX --dart-define=STRICT=true` (also with SIZE=360x640 and SCALE=2.0)
- Flow: `flutter test test/design/flow_test.dart`; token lint: `flutter test test/design/token_lint_test.dart`
- When done, add the screen to test/design/harness/redesigned.dart (ids and source files) so every normal run holds it to the checks.
- Whole suite: `flutter test --exclude-tags golden --reporter compact` (about 3 minutes).

Final renders of a screen go to design/after/<id>.png; variants (_small = 360x640, _large = 360x640 at 2.0, _de) to design/after/variants/.
Reports: 10 lines max, also when blocked.
