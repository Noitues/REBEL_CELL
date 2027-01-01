# FWB27: corp-side status chips with inverted colors (designer trial)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb27 in NEW worktree D:/rc_tmp/fwb27/wt. Pattern: FWB26.
Designer 2026-12-09 (DECISIONS "6-chip overlap accepted; corp chips inverted, trial"): "Can I see a version with the
chips on the corp wedges with the colors inverted? So if red outline and red icon on black, its black outline and icon
on red."
Today: corp chips are drawn in the "print" style (dark fill, colored outline + icon + count) by
FwWheelSvg.status_sticker / fw_wheel_kit_sticker.gd.
Items:
1. A switch (named constant, default = inverted for this trial; "print" kept) for the corp-side chip style.
2. Inverted: the chip's fill takes the color its outline/icon has today (per sticker: its family color, e.g. MARK /
   EXPOSED pink #ff7f9f, VIRUS / CORRODE purple #b052ff, JAM #1fe0ff); outline, icon and count draw in the dark fill
   color used today. Our (player-side) chips unchanged. Layout unchanged. Colors come from the kit / named constants,
   never typed in the draw code. If a kit sticker's icon is a baked png/svg that cannot be recolored, recolor via its
   layers (layers.json) or a modulate; report how.
3. Count stays readable: dark digits on the color; check contrast by eye on the sheet.
4. Capture with tools/fw_lab/fw_chips_capture.tscn --types=1: the corp cases (ATTACK / DEFEND / HEAL / STATUS x2 /
   idle STATUS / JAMMED) with 6 chips, inverted, and next to each the current print style, one sheet at
   D:/rc_tmp/fwb27/corp_inverted.png, same zoom as FWB26, labelled.
5. A test: corp chips in inverted mode draw fill = the sticker's color and dark outline/icon; player chips unchanged.
6. DECISIONS "2026-12-09 FWB27".
Owns: fw_wheel_svg.gd chip drawing, fw_wheel_kit_sticker.gd, fwb tests, the chips capture tool. Not: core, kit files, layout constants.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the sheet exists.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, sheet path.
