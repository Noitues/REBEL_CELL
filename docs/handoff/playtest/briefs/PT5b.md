# PT5b: GLITCH card look (designer 2026-11-30)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (and combat.md for the hand)
Base: port-campaign-b (sha in the launch prompt). Branch port-b/pt5b.
Record: DECISIONS "2026-11-30 Designer: GLITCH kept, sheets offered on a full wheel".
Owns: the card view / hand view lines that draw junk cards, their flow tests. Not: scripts/core rules, the junkGlitch
lever (the prototype flips it back; SY sync), generated content, art kit internals beyond a color / text choice.

Designer: "Keep them, just remove the odd grease pen tooltip on it. Also, maybe color it gray and an energy cost of \"-\""
Items:
1. Find the grease-pen note drawn under the GLITCH card (likely the unplayable-reason pen line from the 11-09 "unusable
   cards red + why" work). Remove it for GLITCH (junk that is never playable). Other unplayable cards keep theirs.
2. GLITCH card body gray (an existing Palette gray token; no new literal), cost pip shows "-" instead of a number.
   If other never-playable junk shares the path, give it the same look and say so.
Proof: a before | after crop of a hand holding GLITCH via tools/run_windowed.py at D:/rc_tmp/port_b/pt5b/pt5b_sheet.png.
Done when: the sheet exists; `check.py pre --base <launch sha>` green; touched flow tests pass.
Stop when: 90 min or 120k context -> HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
