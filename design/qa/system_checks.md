# Checks after the design system (0dfae03)

| Check | Result |
|---|---|
| dart format | 585 files, 0 changed |
| flutter analyze | no issues |
| tests without goldens | 2486 passed, 0 failed (172 render tests skipped by design) |
| goldens | 5 passed (regenerated for the new look, looked at first) |
| layout matrix, 171 states x 18 setups | 19 problems in 4 sheets that did not scroll (17 at baseline). Fixed afterwards: 0 left in those 4 states |

bd3c361 (DESIGN.md and unused tokens) was formatted only; the next screen's checks cover it.
