# FWB25: crowded wedge chips along the rim, slightly overlapping (designer trial)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb25 in NEW worktree D:/rc_tmp/fwb25/wt. Pattern: FWB24.
Designer 2026-12-09 (DECISIONS "Crowded wedge chips along the rim, trial"): "Can we try to stack slightly overlapping
along the rim?"
Today: FWB24's center-line column in scripts/ui/fw/fw_wheel_svg.gd (chip_slot, CHIP_* constants).
Items:
1. A layout switch (named constant or seam/kit param, default = rim) between "rim" (new) and "column" (FWB24, kept as is).
2. Rim layout, 2+ chips: one row along the wedge's outer rim following the arc, each chip rotated to the arc tangent,
   each slightly overlapping the previous one, later chips drawn on top. One chip: unchanged.
3. You tune overlap and shrink (named constants) so 2 to 6 chips fit inside the wedge width. Targets: the attack icon,
   its value and the HP number stay fully visible; no chip crosses into a neighboring wedge; every stack number stays
   readable (no number covered by the next chip). If 6 cannot meet all three, report it with a crop; invent no rule.
4. Tests: for 1..6 chips on every wedge, chip corners stay within the wedge's angles and no chip box intersects the
   attack-icon / value / HP boxes; both layouts covered; the switch default is rim.
5. Capture (tools/fw_lab/fw_chips_capture.tscn via tools/run_windowed.py): top wedge with 2 / 3 / 4 / 6 chips, one
   sheet at D:/rc_tmp/fwb25/rim.png.
6. DECISIONS "2026-12-09 FWB25".
Owns: scripts/ui/fw/fw_wheel_svg.gd, fw_wheel_kit_sticker.gd (comment), fwb tests, the chips capture tool. Not: core, kit.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the sheet exists.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, sheet path.
