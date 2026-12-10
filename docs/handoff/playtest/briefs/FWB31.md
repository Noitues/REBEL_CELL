# FWB31: FIELD REFIT wheel sticker (art NF12) [+ NF13 perk placeholders if landed]

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/combat.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb31 in NEW worktree D:/rc_tmp/fwb31/wt. Pattern: FWB21 / FWB27.
Designer 1B (DECISIONS "v24 art (designer 1B 2B)"). Kit: D:/rc_art/art-pass @ fdba9749, README NF12: picto_FIELD_REFIT
(refs/icons), stickers FIELD_REFIT_{slap,print,corp}_{n1,n2} (refs/vector/wheel/stickers). Stand-in amber #ffb21f
(kit port_params LATE).
Rule (engine v24, ENGINE_ORDER section J item 7): FIELD REFIT (REFIT) on a mode card played on a corp wedge sets
w.sr = 1; advance lowers sr instead of clearing the mode while sr > 0.
Items:
1. Import the NF12 files the same way FWB21 / FWB27 imported stickers.
2. Draw a FIELD REFIT chip on a wedge whose mode is kept (sr > 0): a status chip in the wedge's chip row, placed last
   (after the helps), so the FWB25 rim layout, overlap and clearance rules hold unchanged. Corp wedge = corp
   (inverted) variant, player wedge = slap. Count = the turns the mode card has left (read it from the engine: derive
   from sr; say how in the report). Nothing drawn when sr = 0.
3. A test: sr > 0 draws exactly one FIELD REFIT chip with the right count and variant; sr = 0 draws none; preview equals
   the real end state across an advance.
4. Capture: one corp wedge holding a kept mode with FIELD REFIT, alone and with 3 other chips:
   D:/rc_tmp/fwb31/refit.png (tools/fw_lab/fw_chips_capture.tscn).
5. If art NF13 (24 v24 perk placeholder stickers, refs/perks/) has landed by the time you start (ask the coordinator
   for its sha in your first report line if unsure; do not wait), import them where the existing perk / implant art
   is read; otherwise skip and say so.
6. DECISIONS "2026-12-09 FWB31".
Owns: fw_wheel_svg.gd chip list, fw_wheel_kit_sticker.gd, imported sticker files, fwb tests, the chips capture tool.
Not: core rules, layout constants, kit files.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the capture exists.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture path.
