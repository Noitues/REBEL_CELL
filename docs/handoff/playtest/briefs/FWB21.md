# FWB21: re-import the art NF6 card kit (designer 2026-12-09: power rings tinted by family, icons may overlap)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb21 in NEW worktree D:/rc_tmp/fwb21/wt. Pattern: FWB20 (88e1ac333).
Ruling: DECISIONS "2026-12-09 (later): Designer rulings relayed by art-pass" (power rings by family; NF6 supersedes the
NF4 power faces). Kit: D:/rc_art/art-pass @ ed42f77b (NF8 = NF7 7838a46c + CORRODE, THORNS cards (87), picto_CORRODE / THORNS / CHARGED, wheel stickers; NF7 = NF6 c85d6c70 + EXPOSED own glyph, WILDFIRE), docs/handoff/art_fw1/port: 34 power cards (ring + stem tinted by
family, icons 1.0-1.98, may overlap the ring), port_params.json new power_ring_tint table, all other cards byte-equal
(say if any differ). EXPOSED: its own glyph (three arrows onto a dot, MARK color); show it in the crops.
Read with git -C D:/rc_art/art-pass show / archive; never commit there.
Items:
1. Refresh tools/fw_lab/kit card files + port_params.json (end_stamp files untouched).
2. The card bake uses power_ring_tint if the faces are not already baked with the tint in the kit vectors (read
   port/*.md to see which; no hand-typed colors). Icons overlapping the ring must not be clipped by the bake rect.
3. Captures (tools/run_windowed.py, one window): all faces D:/rc_tmp/captures/fwb21/faces.png; crops of 6 power cards
   from different families, kit ref | Godot: D:/rc_tmp/captures/fwb21/crops.png; one fight frame with power cards in hand.
3b. NF8: CORRODE and THORNS draw their kit faces (replacing the FWB18 placeholders). Wheel status stickers from refs/vector/wheel/stickers placed per the kit README NF8 section: CORRODE (filled), THORNS (hollow), CHARGED (hollow, use CHARGED_*_nocount: a state, no count). Capture a wheel frame showing all three. WEAKENED / TOXIN / EXPOSED have no wheel sticker yet: leave as is. THORNS icon may still change (designer not seen).
4. DECISIONS "2026-12-09 FWB21" (kit sha, byte-equal count).
Owns: tools/fw_lab/kit (cards, port_params), scripts/ui/fw card bake, capture tools. Not: rules, content, end stamp.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; captures exist.
Stop when: 90 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, with the branch head sha and capture paths.
