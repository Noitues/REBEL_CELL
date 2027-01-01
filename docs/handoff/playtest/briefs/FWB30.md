# FWB30: sharp chip count digits (art-pass review of FWB29)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb30 in NEW worktree D:/rc_tmp/fwb30/wt. Pattern: FWB29.
Art-pass on D:/rc_tmp/fwb29_sheets/parity.png: every Godot count digit ("1", "2") on a status chip is soft and blurred
while the icon beside it is crisp. Likely the count is drawn small and scaled up, or the font has no MSDF.
Items:
1. Find why, at in-game size (the real fight screen at the playtest window size, not only the parity tool): how the
   wheel SVG / chip count text is rasterized (font, size, MSDF, scale of the texture).
2. Fix so the count is as sharp as the icon at in-game size: MSDF on the font import, or the count drawn at its final
   size, or the SVG rasterized at display scale. Keep the font substitute (IBM Plex Mono is not in the repo).
   Check the wedge value / HP digits too; if they share the cause, fix them in the same way.
3. Before / after crop at in-game size, 2x zoom, of one wedge with 3 chips (ours and corp): D:/rc_tmp/fwb30/digits.png.
4. DECISIONS "2026-12-09 FWB30".
Owns: fw_wheel_svg.gd / fw_wheel_view.gd text rendering, the font import settings it uses, fwb tests, capture tools.
Not: layout, colors, core, kit files.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the crop exists.
Stop when: 60 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, crop path, the cause.
