# STFX3: finish the sticker fx (STFX2 leftovers)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/stfx3 in NEW worktree D:/rc_tmp/stfx3/wt.
STFX1 + STFX2 (DECISIONS "2026-12-11 STFX1", "2026-12-12 STFX2"): kit in scripts/ui/kit/sticker_fx/, done on hand cards,
sticker buttons, SEND IT, FwWeaponCard, talent MINOR drag, hand-card play dissolve, BAdvanceSticker.
tests/unit/test_stfx2_every_sticker.gd keeps an OPEN list of sticker classes without the fx: empty it.
Items (one commit per group; take each site off the OPEN list as it lands):
1. Talent wheel: tray-item hover peel; MAJOR stencil-card drag lift + drop slam / dissolve.
2. Implant stickers, NF44 stickers (SKIP GUIDE, assist sheet stickers), KVG2 slapped BLOCK / PATCH, KVG5 offer tiles,
   shop_item, choice_sticker, b_fight_view hand and reward stickers.
3. verb / holo / vinyl sticker HOVER_CURL -> the kit peel (remove the old curl).
4. Wedge hover: wedges are not stickers; give them a subtle non-outline hover (brightness or the slot-highlight
   scribble rule), no ring.
5. Rarity ring (b_reward_sticker): art-pass (overnight default, designer to confirm): printed art INSIDE the sticker's
   die-cut rim, on the body, peeling and dissolving with it; move it in if it sits outside / around the white rim; nothing
   glows or hugs the outer edge.
6. OPEN list empty; DECISIONS "2026-12-12 STFX3".
Done when: `check.py pre --base <BASE> --timeout 3000` green; test_stfx2_every_sticker with an empty OPEN list; frames of a
talent MAJOR drag, an implant hover peel and the reward sticker at D:/rc_tmp/stfx3/ (tools/run_windowed.py only, muted).
Stop when: 3 h or 120k context, or the coordinator says pause -> commit, HANDOFF with the OPEN list left.
Report: the RESULT block of common.md, <= 10 lines, head sha, OPEN list left, capture paths.
