# Progress

Read BRIEF.md and DECISIONS.md first. Then continue at "Next". Updated 2026-12-24 after the 13:30 restart.

## Environment
- Bash: `export PATH="/c/src/flutter/bin:$PATH"`. PowerShell 5.1 may also be there.
- Worktree `C:\Users\Mahdi\Downloads\FE-design`, app in `fighter_edge\`. Base for every diff: **cb1a8f1** (origin/main b7d404f + feat/food-database 0dd31a3).
- One agent runs flutter at a time, 4 agents at most. Never touch main or PR #148. Never push `snapshot-before-design-overhaul`. Never commit `design/references/`.
- Before every commit: `git checkout -- fighter_edge/windows`.

## Scope (approved by the owner)
Redesign the 5 most important screens to the full bar, list the rest under "Remaining for a later run", then FINISH.

## Done
- Step 0: brief, decisions, snapshot branch (local only), skills installed, SKILLS_DIGEST.md, baseline (design/qa/baseline.md: all pass)
- 1.2 Reference Agent: 20 crops from 13 apps, REFERENCES.md
- 1.1 Screenshot Agent: harness in fighter_edge/test/design, 171 states in design/before, matrix/token/emulator notes in design/qa
- 1.1 finished: analyze clean, design tests pass, SCREENS.md. Before images re-rendered in full colour, fixture date fixed
- 1.3 UX.md (25 findings), 1.4 SLOP.md (30 findings, 10 bans)
- The 5 screens: session player, Home, round timer, Train Week tab, finish sheet + recap
- 2.5a concepts in design/DIRECTIONS.md (A bout sheet, B the mat, C fight poster)
- 2.5b directions built: A 0d9d094, B c63bc64, C 8fadb82 (branches design-direction-a/-b/-c, local)
- 2.6 jury: C wins 4 / 5 / 9 (design/JURY.md). C merged into design-overhaul
- 3.7 design system: DESIGN.md, theme, core components (0dfae03, bd3c361). The whole app now inherits the poster theme

## In progress
- Phase 4/5, screen 1: session player (round 1). Per screen: builder, motion, test agent, then visual critic, usability critic, 3 blind judges

## Next
- Home, round timer, Train Week, finish sheet
- FINISH

## Remaining for a later run
Every screen in SCREENS.md after the first five. Next in line: Fuel Today, then setup and plan reveal.
