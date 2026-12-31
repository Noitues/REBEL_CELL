# FWB26: 6 chips on every wedge type (capture sheet for the designer)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb26 in NEW worktree D:/rc_tmp/fwb26/wt. Pattern: FWB25.
Designer 2026-12-09 (DECISIONS "Chips along the rim locked"): rim layout locked; touching the icon tip with 4-6 chips is
accepted; value and HP must stay clear. "Can you show me on all wedge types to see how 6 interact with the icons there?"
Items:
1. Extend tools/fw_lab/fw_chips_capture.tscn (it takes --counts / --sheet / --harm) to render the top wedge with 6 chips
   (mixed harm and help stickers, e.g. VIRUS, CORRODE, EXPOSED, TOXIN, THORNS, CHARGED) for every wedge type and state
   FwWheelSvg can draw: ATTACK, DEFEND, HEAL, STATUS (and any other type in the wedge-type table), JAMMED, CHARGED / time
   bomb, empty, and the enemy-side wedge if it draws differently. Find the full list in fw_wheel_svg.gd; list it in the
   report. Same zoom as D:/rc_tmp/fwb25_sheets/rim.png; one labelled crop per type, one sheet at D:/rc_tmp/fwb26/types.png.
2. Measure per type (from the same boxes test_fwb25_chip_rim uses, extended to each type's icon / value / HP glyphs):
   flag any type where a chip covers more than the icon tip, or touches the value or HP. Print the flags on the sheet
   (red label) and in the report. Do NOT change the layout: report only.
3. A test only if a type's glyph boxes were missing from the FWB25 test (add them so the clearance check covers 6 chips
   on every type; a type that fails stays failing-as-expected only if marked, otherwise report it).
4. DECISIONS "2026-12-09 FWB26".
Owns: the chips capture tool, fwb tests. Not: fw_wheel_svg layout constants, core, kit.
Done when: `check.py pre --base <BASE>` green; the sheet exists.
Stop when: 60 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, sheet path, the flag list.
