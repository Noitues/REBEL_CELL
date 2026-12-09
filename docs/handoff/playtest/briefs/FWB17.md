# FWB17 (B3d): four-wedge card textures in Godot from the art-pass NF3 tiles

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ 42f8889a9. NEW branch port-b/fwb17 in NEW worktree D:/rc_tmp/fwb17/wt. Pattern: FW8 / FWB15 / FWB15b.
Kit: refresh tools/fw_lab/kit from D:/rc_art/art-pass @ b4b88cf5, docs/handoff/art_fw1/port (NF3: textures.json + tiles at
1x / @2x; recipe port/CARD_TEXTURES.md = source filter, params, blend, UV space, roles per texture). Read with git -C
D:/rc_art/art-pass show / archive; never commit there. The locked faces must stay byte-equal in the kit; say if any differ.
Items (B3d gaps, see DECISIONS "LOCK" / FW9 for the list):
1. Zine grain: card_zine_grain on the clover `zine` role (replaces the rect FWB15b dropped; ThorVG cannot run feTurbulence).
2. Newsprint: card_newsprint behind VIRUS (ground + toner); radial wash and dot circles stay vector.
3. Wax: card_wax_skip + card_wax_disp (displacement tile, RG, B 128, like torn_disp) on card art / title / cost per recipe.
4. Halftone: the card_halftone_* variants on the roles the recipe names (incl. FORTIFY: p55_r16 chevron, p6_r16 / r17 shield
   and gem, wax on the cost digit, spray via the existing spray_* textures). Gem dots and rivets stay vector.
5. Composite in the existing card bake (FwKit / the per-card baked texture, ruled 2A "baked once per card"), as a shader or
   an Image composite, whichever the bake already uses; no per-frame cost in the fight.
6. Check: Godot-baked FORTIFY, VIRUS, DRAIN, PAYLOAD, COUNTERMEASURE vs kit refs/cards, side by side + the numbers art-pass
   used (mean / p99 diff; theirs: tiles vs full SVG mean 0.43-0.74, p99 13-22). Sheet D:/rc_tmp/captures/fwb17/sheet.png
   (ref | Godot before | Godot after), faces strip D:/rc_tmp/captures/fwb17/faces.png. Captures via tools/run_windowed.py.
7. DECISIONS "2026-12-08 FWB17" (kit sha, per-texture where it lands, what is still approximate).
Owns: tools/fw_lab/kit, the card bake in scripts/ui/fw, shaders it needs, capture tools. Not: rules, content, art clone.
Done when: `check.py pre --base 42f8889a9` green; `run_tests --select fwb` 0 failing; sheet + strip exist.
Stop when: 2.5 h or 130k context -> commit, HANDOFF with what is left per texture.
Report: the RESULT block of common.md, <= 15 lines, with paths and the diff numbers.
