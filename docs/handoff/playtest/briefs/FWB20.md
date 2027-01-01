# FWB20: re-import the art NF4 card kit (designer 2026-12-09 rulings 1 and 2B)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb20 in NEW worktree D:/rc_tmp/fwb20/wt. Pattern: FWB15 / FWB17.
Rulings (DECISIONS "2026-12-09: Designer rulings on the art morning review" items 1, 2): EXPOSED is a status card and
gets the status-clover face (old power face retired, EXPOSED_V21 gone); bigger icons inside the ring on all 34 power cards.
Kit: D:/rc_art/art-pass @ 465db7be (+ the next commit: CARD_LOCK row), docs/handoff/art_fw1/port. Kit back to 85 cards;
power-card ring icons scaled 1.0-1.54 per card; every other card byte-equal (say if any differ). Family tint (C) is not in
the kit: do not build it. Known older drift: PAYLOAD's layout entry differs on a fresh export, unchanged here (note it,
do not fix). Read with git -C D:/rc_art/art-pass show / archive; never commit there.
Items:
1. Refresh tools/fw_lab/kit card files (leave the end_stamp files FWB19 added untouched).
2. Remove every EXPOSED_V21 / "proposal_for" path in scripts/ui/fw and capture tools; EXPOSED draws its clover face in the
   fight hand, the hover enlarge and loot stickers (clover zine center + FWB17 textures apply as for the other clovers).
3. Faces strip of all 85 as Godot draws them + a crop of 4 power cards old | new and EXPOSED old | new:
   D:/rc_tmp/captures/fwb20/faces.png, D:/rc_tmp/captures/fwb20/crops.png (tools/run_windowed.py, one window).
4. DECISIONS "2026-12-09 FWB20" (kit sha, byte-equal count, PAYLOAD note).
Owns: tools/fw_lab/kit (cards), scripts/ui/fw card bake, capture tools, fwb tests that name EXPOSED_V21.
Not: rules, content, end stamp, art clone.
Done when: `check.py pre --base <BASE>` green; `run_tests --select fwb` 0 failing; faces + crops exist.
Stop when: 90 min or 100k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, with the branch head sha and capture paths.
