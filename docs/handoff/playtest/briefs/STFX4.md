# STFX4: empty the sticker OPEN list (convert the stickers, exempt the non-stickers)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/stfx4 in NEW worktree D:/rc_tmp/stfx4/wt.
STFX1-3 (DECISIONS "2026-12-11 STFX1", "2026-12-12 STFX2", "2026-12-12 STFX3"). tests/unit/test_stfx2_every_sticker.gd
OPEN list after STFX3: b_fight_cine, b_fight_play, b_icon_row, b_street_cine, hand_page, netrun_b4_marks, shop_c2_roll,
shop_c2_strip, talent_pick_panel, root_doctrine_layer, deck_pocket, fw_card_view, fw_nf44_text, fw_sendit_player,
buy_button, closed_notebook, dog_ear_tab, glass_panel, hud_bar, hud_name_sticker, kit_state, kraft_tag, nudge_arrow,
segment_mark, send_it_sticker, settings_icon_chip, shop_item, site_marker, site_marker_view, sticker_sheet, terminal_chip,
zine_card, hold_ring, fx_draw_kit, fx_sticker_slap, system_word_sticker, title_sticker_canvas, nb_index_tab, nb_tab_dock,
notebook_cover, raid_crew_look, raid_facts_look, sticker_fx.
Coordinator ruling (overnight default; art-pass reviews the list in the morning): a documented NOT_STICKER list is allowed.
The standing rule's "sticker" = a die-cut sticker the player sees as a sticker (static things and buttons, mixed-media rule).
Plates, panels, tags, notebooks, tabs, cine / playback drivers, raid looks (the raid is being redesigned: do NOT touch raid
code; raid_* go to a RAID_PENDING list instead) and the fx kit itself are not stickers.
Items:
1. Classify every OPEN entry: STICKER (convert), NOT_STICKER (one-line reason each), RAID_PENDING. Put the table in
   DECISIONS "2026-12-12 STFX4" and in the test (NOT_STICKER and RAID_PENDING arrays with reasons as comments).
2. Convert every STICKER entry (first the ones still visible in a normal run: implant chips through the notebook pieces,
   NF44 SKIP GUIDE and assist stickers (fw_nf44_*), KVG2 slapped BLOCK / PATCH (fx_sticker_slap / fw_sendit_player),
   shop_item, buy_button, settings_icon_chip, terminal_chip, hud_name_sticker, system_word_sticker, title_sticker_canvas,
   sticker_sheet; old send_it_sticker: delete it if unused since FwSendSticker). Any outline / glow / dog-ear on them goes.
3. OPEN list empty; the test fails on any new sticker-like class not in a list.
Done when: `check.py pre --base <BASE> --timeout 3000` green; OPEN empty; frames of an implant hover peel and the SKIP GUIDE
sticker at D:/rc_tmp/stfx4/ (tools/run_windowed.py only, muted).
Stop when: 3 h or 120k context, or the coordinator says pause -> commit, HANDOFF with the OPEN list left.
Report: the RESULT block of common.md, <= 10 lines, head sha, counts converted / NOT_STICKER / RAID_PENDING, capture paths.
