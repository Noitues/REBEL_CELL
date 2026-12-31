# FWB29: parity check of the inverted corp chips against art NF11

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb29 in NEW worktree D:/rc_tmp/fwb29/wt. Pattern: FWB27.
Kit: D:/rc_art/art-pass @ c3063da8, refs/vector/wheel/stickers/<STATUS>_corp_n<k> (VIRUS, CORRODE, WEAKENED, TOXIN,
EXPOSED, THORNS, CHARGED nocount and n1), README NF11. Rule: body = family color, outline / icon / count dark
(#2a0b12 harm, #0a2430 help). Designer locked inverted corp chips (DECISIONS "Corp chips inverted, locked").
Items:
1. Side-by-side sheet D:/rc_tmp/fwb29/parity.png: per status (all seven above, WEAKENED included), the Godot corp chip
   (FWB27 recolor, from fw_chips_capture) next to the kit's <STATUS>_corp_n1 png, same scale, labelled.
2. Compare colors per role (body, outline, icon, count) against the kit; list any role whose color differs by more
   than a small tolerance. Known and kept: the kit VIRUS icon overhangs the chip's left edge, Godot fits it inside
   (keep Godot's fit). Count values differ only as test data.
3. If a role color differs, fix the Godot recolor to match the kit (named constants; the dark values above), re-sheet.
   Do not import the kit corp files as the drawing source unless the recolor cannot match; say which in the report.
4. DECISIONS "2026-12-09 FWB29".
Owns: fw_wheel_kit_sticker.gd recolor, the chips capture tool, fwb tests. Not: layout, core, kit files.
Done when: `check.py pre --base <BASE>` green; the sheet exists; the mismatch list is empty or explained.
Stop when: 60 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, sheet path, mismatches.
