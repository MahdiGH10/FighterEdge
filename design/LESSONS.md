# Lessons

One entry per redesigned screen: problem, why it looked weak, fix, reusable rule, before/after images. A mistake that appears twice becomes a rule in DESIGN.md.

## Session player
- **Problem:** Skip sat above Pause, the last ten seconds hid the drill, the phase word, clock and how-to fought for height, Pause and Skip buzzed twice, X threw the session away without asking.
- **Why it looked weak:** every state had its own layout, so things jumped; text was cut mid-line; big digits did not start on the margin.
- **Fix:** one stage for all states (`LiveStage`). The clock takes what the words leave, between fixed limits. Text ends only at whole lines, and a rule with a caret says there is more.
- **Rules:** measure the ink, not the glyph box (a tabular "1" starts 10% of its size too far right). Clamp limits must hold on 320 px too. Text measured by a painter needs the same letter spacing as the widget. One event, one haptic.
- **Images:** before `design/before/session_player*.png`, after `design/after/session_player_*.png`, variants in `design/after/variants/`.
