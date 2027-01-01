# FW3: four-wedge look proof, pass 3 (PK3 textures + splats + outlines + real fonts)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-b/fw-lab @ c655524ff (FW2: read its commit message + tools/fw_lab). Continue on port-b/fw-lab.
Kit: art-pass @ 24fc4281, D:/rc_art/art-pass/docs/handoff/art_fw1/port/ (README "PK3"); refresh tools/fw_lab/kit/.
Designer rulings 12-06 (port DECISIONS): Godot places its own paint blobs/specks with its own seeds (parity by bands, not
pixels); cards baked once per card to a texture; sticker die-cut 5 px (not the generator's 5.9).
Items:
1. Fonts: copy D:/rc_tmp/fonts_fw/* (Bungee-Regular, BigShouldersStencilDisplay-wght variable -> weight 900 via
   FontVariation, IBMPlexMono 500/600/700, OFL_*.txt) into assets/fonts/; use them where FONTS.md says; drop the FW2 substitutes.
2. Painted wedges: rebuild per PAINT_RECIPE.md from refs/textures/ (torn-edge displacement, grain, blot, spray) with
   sample / multiply / mask / offset only (shader), own seeds; drips stay FwDripPass.
3. Splats / stamps: refs/atlas/ (15 shapes, atlas.json); spawn rule PAINT_RECIPE.md section 3; for the 5 stills use
   "placements" from each _state.json.
4. Outlines: OUTLINES.md + refs/wheel/outlines_sendit.json (THREAT rim white 4.8 a1; hit arcs white 2-2.6 a.7-.81; our yellow
   pen 3.9-6.4 a.19-.95; the ours-attack 12 px "white_outline" entries are stamp rings). Fix FW2's over-strong outlines.
5. Bugs: circled wedge numbers render "0" (should show the state's number). Card: bake once to a texture; die-cut 5 px.
6. Parity with parity_v2.py. Score on bands v3 (refs/bands.json v3) if art-pass has committed it when you score (check
   `git -C D:/rc_art/art-pass log -1 -- docs/handoff/art_fw1/port/refs/bands.json`); else v2, and say which.
Owns / Not: as FW1/FW2 (tools/fw_lab, assets/fonts additions, its test; no scripts/core, scripts/state, takeover fight, existing combat views).
Done when: `check.py pre --base c655524ff` green; sheet D:/rc_tmp/captures/fw3/parity_sheet.png + D:/rc_tmp/captures/fw3/parity.json;
in-band count per still vs FW2; top 3 gaps with crops for what stays out.
Stop when: 2 h or 150k context, or 1 h without the in-band count rising -> commit, HANDOFF with the top 3 gaps.
Report: the RESULT block of common.md, <= 15 lines.
