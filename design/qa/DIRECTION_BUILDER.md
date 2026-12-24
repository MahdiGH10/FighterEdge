# Task for a direction builder

You build ONE direction (A, B or C) from design/DIRECTIONS.md in Flutter: Home and the session player. A blind jury will compare it with the two others, so finish quality counts. ROOT = C:\Users\Mahdi\Downloads\FE-design, app in ROOT\fighter_edge. Bash: `export PATH="/c/src/flutter/bin:$PATH"`.

Read: ROOT\design\BRIEF.md, DIRECTIONS.md section 0 plus ONLY your own direction, the 10 bans in SLOP.md, "Typical traps" below. Skim UX.md findings on Home and the player. Do not read the other directions.

Rules
- You are already on your branch `design-direction-<letter>`. Stay on it. Never touch main, never push, never switch branches.
- UI, theme, assets, l10n strings (en + de, then `flutter gen-l10n`) and tests only. No logic, models, auth, data, Firestore. If a layout needs logic, pick another layout and say so.
- No raw Color(0x, Colors., TextStyle( or fontSize: in screens: put tokens in lib/theme. A direction may add its own token file. No glow, gradient, glass, blur.
- Keep other screens compiling and not broken; they need not look finished (Phase 4 does that).
- Home and player widget tests must stay green: test/widget/dashboard_test.dart, session_player_screen_test.dart, session_called_strikes_test.dart, session_finish_sheet_test.dart, first_week_test.dart, nutrition_mode_test.dart, hide_numbers_test.dart, weekly_review_screen_test.dart. Never delete, skip or weaken one. If a test pins pure styling that must change, update only that assertion to the new look and list it. Other suites may fail on this branch only for colour/typography tokens; list them.
- `dart format` and `flutter analyze` clean.
- Add your font to the test font loader (test/design/harness/assets.dart).

Work loop: build -> render -> OPEN THE PNG with Read -> compare with the brief's wireframe -> fix. At least 3 rounds. The wireframe numbers were made in a browser; if something looks wrong in the render (crowded, uneven, clipped, dull), fix it with your own eye and keep the idea.

Render: `flutter test test/design/render_test.dart --dart-define=SHOTS_DIR=../design/directions/<letter> --dart-define=ONLY=home_training_day,...` (options in test/design/harness/config.dart; SIZE, SCALE, LANG, SUFFIX).
Final renders into ROOT\design\directions\<letter>\: home_training_day, home_rest_day, home_done, home_fight_week, home_read_only, session_player_running, session_player_rest, session_player_last10, session_player_paused, session_player_warmup. Plus the first and sixth with SUFFIX=_small SIZE=360x640, SUFFIX=_large SCALE=2.0 SIZE=360x640, and SUFFIX=_de LANG=de.
Check no overflow: `flutter test test/design/matrix_test.dart --dart-define=ONLY=home,session_player` (all sizes, scales, languages) must pass.

Finish: `git checkout -- windows` (from fighter_edge), commit everything on your branch (message "Direction <letter>: Home and session player", ending with the line `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`). Commit early as WIP too: the network is unstable. Report in 10 lines max: what is built, what you changed from the wireframe and why, tests, weak spots you still see. Report even if blocked.

Typical traps: tabular figures only on numbers; variable fonts need fontVariations AND fontWeight, no weight: in pubspec; positions by baseline; text scale capped only for 40 px and larger; tap targets 48 or more; the session progress strip has a pinned key and height; the clock must not jump in width while it runs; system bar icon brightness must match the ground.
