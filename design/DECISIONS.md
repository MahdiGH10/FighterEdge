# Decisions made while you slept

Each entry: choice, reason, how to undo it.

## From the launching session (changes to the brief)

1. **Your uncommitted work is on a local-only branch, not on design-overhaul.**
   Choice: 740 files from the main folder are saved in the branch `snapshot-before-design-overhaul` (commit d2aa28a), never pushed. Left out: untracked `google-services.json` and two browser logs containing API-key-like strings.
   Reason: the GitHub repo is public; pushing design-overhaul would have published old browser logs and private notes. The branch was built with a temporary index, so your main folder's files, index and branch did not change.
   Undo: `git branch -D snapshot-before-design-overhaul`.
2. **Base includes `feat/food-database`** (food search and barcode scan) so the redesign does not conflict with it. Undo: `git revert -m 1 <merge commit>` on design-overhaul.
3. **The scheduled task and the keep-awake process belong to the launching session.** It removes both when PROGRESS.md says ALL DONE. Undo: nothing to undo here.
4. **Models:** opus for design, building and judging, sonnet for mechanical work. This replaces the older "Sonnet only, one sub-agent at a time" preference for this run only.
5. **The day-3 check-in (step 5 of earlier work) is on hold** and was not built.
6. **Third-party skills are reference only.** None of their scripts or hooks run, except ui-ux-pro-max `scripts/search.py`.

## Mine

7. **Installed skills are not committed.** Your `.gitignore` already excludes `.claude/`, and they are other people's work in a public repo. They are on disk in `FE-design\.claude\skills`. Undo: delete the folders. The final `fighteredge-design` skill is ours and is force-added.
8. **Reference screenshots from other apps are never committed or embedded in the report**, only described in REFERENCES.md. Undo: none needed; they are on disk in `design/references/`.
9. **Five screens, chosen by the UX audit:** session player, Home, round timer, Train (Week tab), finish sheet with recap. Reason: used every training day and they decide whether someone trains (design/UX.md). Other screens inherit the new theme and shared components but were not redesigned. The list is in PROGRESS.md.
10. **The session player will keep the screen awake.** One call in screen code to a package the round timer already uses (`wakelock_plus`). Without it the phone can lock mid-round. Not business logic, but it is behaviour, so it is listed. Undo: remove the WakelockPlus lines from `lib/screens/session_player_screen.dart`.
11. **Test account date fixed in the harness only.** "WEEK 0" on Train came from a test account created on the real day while the test clock was earlier. Before images were re-rendered. App code unchanged.
12. **Text contrast is measured twice.** Flutter's own check samples at 1x and misreads thin small text; the harness also measures at 4x. Redesigned screens must pass both (`STRICT=true`). Any exception is listed in the report.
13. **Direction C "Fight poster" won the blind jury** (rank total 4, against 5 for A and 9 for B; design/JURY.md). It was close. C is the base, with A's ruled list and B's safe distance between Pause and Skip, because the jury asked for exactly that. Undo: `git switch design-direction-a` or `-b`; all three branches are kept.
