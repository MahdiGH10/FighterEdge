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

## In progress
- 1.1 leftovers: guideline check finished and clean, design/SCREENS.md

## Next
- 1.3 UX Agent -> UX.md; 1.4 Slop Detective -> SLOP.md
- Phase 2: three directions, jury. Phase 3: DESIGN.md + tokens. Phase 4/5: 5 screens. FINISH.

## Remaining for a later run
(filled in once the 5 screens are chosen)
