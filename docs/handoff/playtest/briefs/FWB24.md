# FWB24: crowded wedge status chips in one column (designer 2A)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb24 in NEW worktree D:/rc_tmp/fwb24/wt. Pattern: FWB21.
Designer 2026-12-09 (2A, DECISIONS "Crowded wedge status chips in one column").
Today: scripts/ui/fw/fw_wheel_svg.gd (~line 188) fans chips side by side at radius RA.st, 15.5 deg apart, 0.8 scale for 2+.
Items:
1. Two or more chips: one column on the wedge's center line (angle a), first chip at the outer slot near the rim,
   each next chip one chip-height further toward the hub. Scale 1.0 for 2-3 chips, 0.8 for more than 3. One chip: unchanged.
2. No chip crosses into a neighboring wedge: the chip's half-width at its radius stays inside the wedge's half-angle
   (check at the innermost chip; with the largest chip count a wedge can carry, nothing leaves the wedge). Chips may not
   cover the wedge's value / HP box; if they would, say so in the report with a crop instead of inventing a new rule.
3. Constants named (step, scales, rim offset); the fw_wheel_kit_sticker.gd header comment states the new rule.
4. A test: for 1..max chips on every wedge, each chip's corners stay within its wedge's angles (layout at text 1.0).
5. Capture via tools/run_windowed.py: the top wedge carrying 4 chips (plus 2 and 3 for comparison), one sheet at
   D:/rc_tmp/fwb24/chips.png.
6. DECISIONS "2026-12-09 FWB24".
Owns: scripts/ui/fw/fw_wheel_svg.gd, fw_wheel_kit_sticker.gd (comment), fwb tests, capture tool. Not: core, kit files.
Done when: `check.py pre --base <BASE>` green apart from the known pre-existing smoke reds (PG3 city streets,
A-208 fill4 / city look, Fx autoload); `run_tests --select fwb` 0 failing; the sheet exists.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, sheet path.
