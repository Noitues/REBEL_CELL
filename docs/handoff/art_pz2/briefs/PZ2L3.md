# PZ2L3 — seed 7 overview black block, recapture (art-pass PZ2L)

Designer 2026-11-29: "keep today's size" (netrun close-up rooms stay as PZ2L2 framed them; no 1.4x).
Base: 57c35adde (art/pz2-look), worktree D:/rc_art/pz2_look. Rules: docs/process/agent_rules/common.md, then city rules.

## Item
The seed 7 overview frame in D:/rc_tmp/critic/world/pz2l/pz2l2_sheet.png shows a solid black block in the towers.
Find the cause (likely a culled/unlit mesh, a haze or room-layer mask, or a wall-dissolve leftover) and fix it at the
source, procedurally, with no magic numbers. Do not change room size, focus_k, top_share or framing.

## Done when
- D:/rc_tmp/critic/world/pz2l/pz2l3_sheet.png: same layout as pz2l2_sheet (same seeds), no black block, others unchanged
  (pdiff.py vs pz2l2 on the non-seed-7 frames ~ equal).
- A regression check if the cause is testable headless. QUICK `python tools/dev/check.py pre --base 57c35adde` green.
- Committed on art/pz2-look.
## Stop when
75 min, or 100k context, or 30 min without progress -> HANDOFF.
Report: RESULT block <= 10 lines with cause, sha, sheet path.
