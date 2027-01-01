# FWB39: talent wheel look NF19 (ballpoint wheel, sprayed family fills, stencil picto, graffiti tags)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb39 in NEW worktree D:/rc_tmp/fwb39/wt. Pattern: FWB35.
Designer 2026-12-10 (DECISIONS "Talent wheel look picked", NF18 "1B 2A"). Kit: D:/rc_art/art-pass @ 49e0b8c5,
docs/handoff/art_fw1/port/refs/perks/talent_wheel/ (talent_wheel_look.json, paper_page, ink_wheel, ink_slot x10,
fill x40, drips_atlas + spawn points, picto x15, names x90, slots.svg, golden/); recipe in that kit's README section
"NF19 talent wheel". Units: json in game px at 1x (ref x1.12); poly_ref in talent_wheel_geom.gd units; PNGs 2 px per game
unit: check against the view's draw scale before placing anything.
Items:
1. Import the kit as is into the shipped kit (assets/fw/kit/talent_wheel/, read through res:// / FwKit.load_png so it ships
   in a .pck; EXPORT1). Never edit the art.
2. Talent wheel view: draw the README layer order (paper, ink wheel, ink slots, sprayed fill per filled slot x family,
   drips, stencil picto on lobes / core, baked name tag on thin rings) with the README blends and placement. Owned /
   offered / locked stay readable (empty = ink only). Family per talent from talent_wheel_look.json, never hand-typed.
3. Retire the FWB35 fit_b clip from the view (remove the code path and its config key, keep talent_fill files in the
   kit unused); its tests go or change to the new look.
4. Tests: every talent on the wheel has a family + picto or name entry; slot polygons equal talent_wheel_geom; empty
   slots draw no fill.
5. Parity: captures of the all-filled and half-empty states vs golden/ through parity_sheet (tools/run_windowed.py only);
   sheet at D:/rc_tmp/fwb39/parity_sheet.png with the mean / p99 numbers next to the kit's bands (export_nf19.py check:
   kit vs NF18 mean 3.75 / 6.27, p99 ~56).
6. DECISIONS "2026-12-10 FWB39".
Owns: talent wheel view + its art lookup, imported files, tests. Not: rules, art content, other screens.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity sheet exists and is inside the bands, or
the misses are listed with crops.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, sheet path.
