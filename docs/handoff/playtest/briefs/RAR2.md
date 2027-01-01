# RAR2: the NF50 rarity band on the loot card faces

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/rar2 in NEW worktree D:/rc_tmp/rar2/wt. Pattern: RAR1.
RAR1 (DECISIONS "2026-12-12 RAR1", scripts/ui/b_reward/rarity_band.gd) draws the locked NF50 band on reward STICKERS only;
when an offer carries loot, the reward screen draws kit card faces with no band. Art-pass rule for the faces (no new art):
- band = offset(-inset) minus offset(-(inset + band)) on the face's own die-cut silhouette (its alpha), with the band and
  inset scaled by the face's drawn scale; same tier patterns and colors, 1.0 px black outline on the shapes, no edge line;
- pattern origin = the face's canvas corner (same convention as the sticker path; art-pass README fixed at 78e8f3d57);
- layer: after the face's paper / body layer and before its art, number and title layers if the face is layered
  (cards_layers.json); with only a flat baked face, draw the band on top clipped to the band.
Items:
1. Reuse RarityBand (one rule, two hosts); bake per face texture / scale / tier and cache; common = no band.
2. The band is part of the card face (peels / dissolves with it under the sticker fx where the face is a sticker).
3. Tests: a loot offer at each tier draws its pattern on the face; band width scales with the face scale; no band on common.
4. Capture: one loot offer at 2 tiers, D:/rc_tmp/rar2/loot_tiers.png (tools/run_windowed.py only, muted); if the band
   covers art at the edge on a busy face, also a close crop D:/rc_tmp/rar2/busy_edge.png for art-pass.
5. DECISIONS "2026-12-12 RAR2".
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests 0 failing; captures exist.
Stop when: 90 min or 120k context, or the coordinator says pause -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, layered or flat path, capture paths.
