# FWB41: talent wheel kit NF22 (the locked NF21 "C-blended" spray)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check (parity).
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb41 in NEW worktree D:/rc_tmp/fwb41/wt. Pattern: FWB39.
Designer 2026-12-10 (art-pass DECISIONS "talent wheel spray = NF21 C-blended, locked; rebuild kit (NF22)": "Lock, rebuild
kit"). Kit: D:/rc_art/art-pass @ 97e6cf19, docs/handoff/art_fw1/port/refs/perks/talent_wheel/ (talent_wheel_look.json
version "nf22"); README "NF19 talent wheel" -> subsection "NF22 changes"; reference compositor compose_wheel22 in
tools/art_pipeline/port_export/export_nf22.py (export_nf19.py superseded). Read with `git -C D:/rc_art/art-pass show`.
Items:
1. Re-import the kit as is into assets/fw/kit/talent_wheel/ (never edit art): fill x40 regenerated (same names, the
   fills.* boxes changed); NEW fleck/<FAMILY>_<slot>.png (40).
2. scripts/ui/kit/talent_wheel_look.gd to the NF22 recipe: layer_order has 5 steps (fleck drawn in a second loop after
   all fills and drips, before pictos and names); slots[].drips[].tint 0..3 (0 = sample the fill as before; k =
   families.<F>.hues[k] x 0.93); drips_rule.clash (one drip per wheel in a clash color: the filled slot with the lowest
   rank[talent][slot] gets drip 0 in hue 0 of the family two places on, ATTACK<->HEAL, DEFEND<->STATUS). Read every
   value from the json; match compose_wheel22.
3. Tests: fleck layer order; the clash drip pick (slot and hue) equals the rule for the all-filled and half-empty
   states; tint mapping.
4. Parity: redo FWB39's check vs the kit's golden/ (all filled, half empty) and the NF21 render, bands = the measured
   kit values x1.25 (`export_nf22.py check`); sheet D:/rc_tmp/fwb41/parity_sheet.png (tools/run_windowed.py only).
5. DECISIONS "2026-12-10 FWB41".
Owns: talent_wheel_look.gd, its shader, imported files, tests. Not: rules, art content, other stickers (they keep the old
look, art-pass knows).
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; parity inside the bands or misses listed with
crops.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, parity numbers, sheet path.
