# STFX2: the sticker fx on every remaining sticker (STFX1 leftovers)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/stfx2 in NEW worktree D:/rc_tmp/stfx2/wt.
STFX1 (DECISIONS "2026-12-11 STFX1") built the kit (scripts/ui/kit/sticker_fx/, content/config/sticker_fx.json, shaders/ui;
code-drawn stickers snapshot through set_painter) and wired FwHandCard, StickerButton and FwSendSticker. Standing rule: every
sticker, everywhere (hover peel, select / move lift, execute / drop slam + dissolve), never an outline.
Items (most visible first; one commit per group):
1. FwWeaponCard (drop its own 7 px lift; swap draw_* to a canvas member and use set_painter).
2. Talent wheel tray / drag stickers (TalentWheelUi / TalentWheelUiItem; drag = the lift; a placed talent = slam + dissolve
   of the drag ghost, the placed fill stays).
3. Hand-card play dissolve: wire play_dissolve() into the play flow (keep the played card's node alive for the ~650 ms, or
   draw the dissolve on an overlay at its last rect) so the hand row rebuild does not cut it; MotionSkip lands it.
4. Implant stickers, NF44 stickers (SKIP GUIDE, assist sheet stickers), KVG2 slapped BLOCK / PATCH stickers, KVG5 offer
   tiles, shop_item / choice / buy / advance stickers, b_fight_view hand and reward stickers.
5. verb / holo / vinyl sticker HOVER_CURL -> the kit peel.
6. Wedge hover feedback: STFX1 removed the ring; wedges are not stickers, so give them the existing non-sticker hover (a
   subtle brightness or the slot-highlight scribble rule), no outline.
7. Rarity ring (b_reward_sticker draw_polyline): art-pass confirmed (overnight default, designer to confirm): keep it as printed art INSIDE the sticker's die-cut rim, on the sticker body, peeling and dissolving with it; if it is drawn outside or around the white rim today, move it in; nothing glows or hugs the outer edge.
8. A test that walks every class using a sticker and asserts it has a StickerFx and draws no outline (so a new sticker
   without fx fails).
9. DECISIONS "2026-12-12 STFX2".
Owns: the listed sticker sites, tests. Not: the kit's numbers (sticker_fx.json), rules, art content.
Done when: `check.py pre --base <BASE> --timeout 3000` green; selected tests 0 failing; frames of a weapon card, a talent
drag + drop and a hand card play dissolve at D:/rc_tmp/stfx2/ (tools/run_windowed.py only, muted), every file on disk.
Stop when: 3 h or 120k context, or the coordinator says pause -> commit, HANDOFF with the sites left.
Report: the RESULT block of common.md, <= 10 lines, head sha, sites converted / left, capture paths.
