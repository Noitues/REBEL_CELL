# FWB31: FIELD REFIT wheel sticker (art NF12) + v24 perk placeholder stickers (art NF13)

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
5. Art NF13 (designer 2B) at D:/rc_art/art-pass @ f45c35d6 (use this sha: 29 stickers, includes the 085414e0 hourglass):
   docs/handoff/art_fw1/port/refs/perks/ (svg, png 64 / 128, layers.json, perks_v24.json keyed by Campaign B ids,
   README). Talents: a round violet die for the talent_wheel_view sticker slots (48 / 34 px). Implants: a green chip die
   with pins, replacing the NotebookChip letter die (62 px) for these perks. The FIELD REFIT talent uses the NF12
   hourglass. Import and wire them where talent / implant art is read. The Campaign B ids for these 24 perks are not
   in Campaign B content yet (asked of the prototype session): key the art by the perks_v24.json ids so it lights up
   when content arrives; show it now in a dev capture. DEADMAN / FILTER / PLATED / ETCHING / SNAPNUDGE (already in content)
   now have implant chip dies too (designer "Yes, all five", art DECISIONS 75842805): wire them the same way.
5b. Capture the talent wheel and the implant notebook with the new stickers in place (include one of DEADMAN / FILTER /
   PLATED / ETCHING / SNAPNUDGE in the notebook): D:/rc_tmp/fwb31/perks.png.
6. DECISIONS "2026-12-09 FWB31".
Owns: fw_wheel_svg.gd chip list, fw_wheel_kit_sticker.gd, talent_wheel_view / NotebookChip art lookup, imported sticker and perk files, fwb tests, the chips capture tool.
Not: core rules, layout constants, kit files.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; the capture exists.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture path.
