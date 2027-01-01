extends GutTest
## PTR1 (designer playtest 2026-11-24): the reward page shows every reward at once (no page flips), the foot sticker reads
## SKIP until every reward is resolved and CONTINUE after, no text sits under a reward sticker, REROLL's cost is circled
## pen, an implant chip wears a post-it and masking-tape tags, and the stash keeps the terminal's choices and rules.
## Golden seed 2's first card pick is the room.

const SCENE := "res://scenes/b/b_game.tscn"
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const SAVE := "user://gut_ptr1.save"

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE


func after_each() -> void:
	BView.free_buried()


func _page() -> BRewardScreen:
	await wait_physics_frames(2)
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	for n in 6000:
		if gs.c.screen == BCampaignState.SCREEN_REWARD and gs.c.offer.kind == StreetOfferState.K_REWARD and not gs.c.offer.card_taken:
			break
		gs.move(Driver.next_move(gs))
	game.gs = gs
	game.refresh()
	return game.view as BRewardScreen


func test_foot_sticker_is_skip_until_every_reward_is_resolved() -> void:
	var v: BRewardScreen = await _page()
	assert_true(v.skip_mode(), "nothing picked: SKIP")
	assert_eq(v.continue_flips(), false, "no page flips")
	var key: String = game.gs.c.offer.cards[0]
	v.select_move("card:" + key)
	assert_false(v.skip_mode(), "the one open reward picked: CONTINUE")
	assert_eq(v.pending_moves(), PackedStringArray(["card:" + key]))
	v.sel_card = ""
	v.select_move("card:skip")
	assert_false(v.skip_mode())
	v.sel_card = ""
	assert_true(v.skip_rest(), "SKIP resolves what is left")
	assert_eq(v.pending_moves(), PackedStringArray(["card:skip"]))
	assert_false(v.skip_mode(), "nothing is left open")


## Nothing is ringed beforehand: SKIP takes nothing, CONTINUE what was chosen, and what is still open then asks.
func test_an_elites_implant_is_taken_by_choosing_it() -> void:
	var v: BRewardScreen = await _page()
	var o: StreetOfferState = game.gs.c.offer
	game.gs.c.fw_goods = true
	o.imps = PackedStringArray(["snare"])
	o.imp_taken = false
	v._offer = null  # as a page that opens with it
	v._rebuild()
	assert_eq(v.sel_imp, "", "nothing is chosen for the player")
	assert_eq(_foot(v), "SKIP")
	assert_null(v.find_child("ChoiceAsk", true, false), "everything is open: nothing asks more than the rest")
	v.select_move("card:" + o.cards[0])
	assert_eq(_foot(v), "CONTINUE", "it takes the card")
	assert_not_null(v.find_child("ChoiceAsk", true, false), "the implant would be left behind")
	v.toggle_move("imp:snare")
	assert_null(v.find_child("ChoiceAsk", true, false))
	assert_eq(v.pending_moves(), PackedStringArray(["card:" + o.cards[0], "imp:snare"]))
	v.toggle_move("imp:snare")
	v.toggle_move("card:" + o.cards[0])
	assert_eq(_foot(v), "SKIP", "all taken back")
	v.skip_rest()
	assert_eq(v.pending_moves(), PackedStringArray(["card:skip", "imp:skip"]), "SKIP takes nothing")


func _foot(v: BRewardScreen) -> String:
	return (v.find_child("Confirm", true, false) as VerbSticker).text


func test_one_press_on_skip_leaves_the_page() -> void:
	var v: BRewardScreen = await _page()
	(v.find_child("Confirm", true, false) as BaseButton).pressed.emit()
	assert_true(game.gs.c.offer == null or game.gs.c.offer.card_taken, "no second press")


func test_no_text_under_reward_stickers_and_reroll_cost_is_pen() -> void:
	var v: BRewardScreen = await _page()
	assert_null(v.find_child("Partners", true, false), "no PARTNERS line")
	assert_null(v.find_child("Rules", true, false), "no rules text under a sticker")
	var key: String = game.gs.c.offer.cards[0]
	var st := v.items["card:" + key] as BRewardSticker
	assert_gt(st.size.y, BRewardScreen.STICKER_SIZE.y * 1.6, "three four-wedge stickers alone on the page are large")
	assert_ne(st.halo_tier(), "", "each has its spray")
	assert_eq(UiTip.noted(st), "", "no tooltips (4A)")
	var rr: Button = v.buttons.get("reroll")
	assert_true(rr is BTakeTag, "REROLL and its price are one tag")
	assert_true((rr as BTakeTag).tag.text.begins_with("$"))


func test_implant_chip_wears_post_it_and_tape_tags() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	var d: BImplantData = null
	for id in gs.K.implants.keys():
		d = gs.K.implants[id] as BImplantData
		break
	assert_not_null(d)
	var host := Control.new()
	add_child_autofree(host)
	ImplantChipDress.dress(host, Rect2(Vector2(10, 10), Vector2(80, 80)), d)
	assert_not_null(host.get_node_or_null(ImplantChipDress.POST_NAME), "a post-it under the chip")
	var tape: Node = host.get_node_or_null(ImplantChipDress.TAPE_NAME)
	assert_not_null(tape, "tape tags on the chip")
	assert_eq(tape.get_child_count(), ImplantChipDress.tags(d).size(), "one strip per tag")
	assert_true(ImplantChipDress.tags(d).has(d.build.to_upper()), "the build is a tag")
	ImplantChipDress.dress(host, Rect2(Vector2(10, 10), Vector2(80, 80)), d)
	assert_eq(host.get_child_count(), 2, "dressing again replaces the first dress")


func test_pen_description_is_short() -> void:
	var lines: PackedStringArray = BPenNote.short_lines("Regulator: the free-sticker limit is gone (zero-cost stickers stay free). Build: ENERGY.")
	assert_lte(lines.size(), BPenNote.MAX_LINES)
	for l in lines:
		assert_lte(l.length(), BPenNote.WRAP_CHARS + 3)
	assert_false(lines[0].begins_with("Regulator"), "the name is not repeated")


## PTD1 RW14: the reward page's post-it is a brief note: few words, sized to its text, tilted.
func test_ptd1_brief_post_it_is_short_and_tilted() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	var d1: BImplantData = gs.K.implants[gs.K.implants.keys()[0]] as BImplantData
	var host := Control.new()
	add_child_autofree(host)
	ImplantChipDress.dress(host, Rect2(Vector2(10, 10), Vector2(80, 80)), d1, true, 0.0, false, 0.0, true, 0.0, true)
	var note: Control = host.get_node(ImplantChipDress.POST_NAME)
	assert_gte(absf(rad_to_deg(note.rotation)), ImplantChipDress.BRIEF_TILT_MIN - 0.01, "tilted")
	assert_lte(note.size.x, 80.0 * ImplantChipDress.POST_W + 0.01, "never wider than the full note")


## PTD1 RW15 / RW16: the hacker's log has no CHALLENGES and no SEGMENTS HELD line.
func test_ptd1_hacker_log_has_no_challenges_or_segments() -> void:
	var v: BRewardScreen = await _page()
	assert_not_null(v.find_child("LootLog", true, false), "who was beaten")
	assert_null(v.find_child("Log_turns", true, false), "only what there is to tell")
	assert_null(v.find_child("Log_challenge", true, false), "no CHALLENGES line")
	assert_null(v.find_child("Log_held", true, false), "no SEGMENTS HELD line")


## PTD1 ST2: the stash is a scene (floor, box, implants, torn page, kit), not a notebook page; the options still move.
func test_ptd1_stash_is_a_box_scene_with_the_same_options() -> void:
	# eventData draws the event table, so golden seed 2 may not meet the stash: the first seed whose bot run does
	var gs: BCampaignSession = null
	for seed_i in range(2, 30):
		gs = BCampaignSession.new_campaign(seed_i)
		for n in 6000:
			if gs.c.screen == BCampaignState.SCREEN_END or (gs.c.screen == BCampaignState.SCREEN_EVENT and gs.c.offer != null and not gs.c.offer.ev_new):
				break
			gs.move(Driver.next_move(gs))
		if gs.c.screen == BCampaignState.SCREEN_EVENT:
			break
	assert_eq(gs.c.screen, BCampaignState.SCREEN_EVENT, "a bot run meets the stash")
	game.gs = gs
	game.refresh()
	await wait_physics_frames(2)
	var v := game.view as BRewardScreen
	assert_eq(v.kind(), BRewardScreen.K_TERMINAL)
	assert_null(v.find_child("LeftPage", true, false), "not on the notebook")
	assert_not_null(v.find_child("StashFloor", true, false), "a floor tile")
	assert_not_null(v.find_child("StashBox", true, false), "the box")
	assert_not_null(v.find_child("ChipPile", true, false), "the pile")
	assert_null(v.find_child("TornPage", true, false), "no fight knows an upgraded sticker: none here")
	assert_false(v.items.has("upgrade"))
	gs.c.fw_goods = false
	game.refresh()
	v = game.view as BRewardScreen
	assert_not_null(v.find_child("TornPage", true, false), "the torn page, for the old deck")
	var up: Button = v.items.get("upgrade") as Button
	assert_not_null(up, "the UPGRADE sticker's page is a choice")
	up.mouse_entered.emit()
	assert_not_null(up.get_node_or_null("HoverPen"), "hover: pen loop and words")
	up.mouse_exited.emit()
	assert_null(up.get_node_or_null("HoverPen"), "removed on unhover")
	assert_true(v.items.has("implant"))
	assert_true(v.select_move("upgrade"))
	assert_not_null(v.find_child("UpgradePicker", true, false), "the deck picker opens")


## A box with nothing for us says so on a note, and LEAVE is the only way.
func test_an_empty_stash_says_so() -> void:
	var gs := BCampaignSession.new_campaign(2)
	for i in gs.pick_n():
		gs.move("op:%s" % gs.c.cand[0].cls)
	gs.move("start")
	gs.move(Driver.next_move(gs))
	assert_not_null(gs.c.street, "a run is on")
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	gs.c.offer = o
	gs.c.screen = BCampaignState.SCREEN_EVENT
	gs.c.fw_goods = true
	gs.c.street.hp = gs.c.street.max_hp
	for x in gs.ss.runner().deck:
		x.up = 1
	game.gs = gs
	game.refresh()
	await wait_physics_frames(2)
	var v := game.view as BRewardScreen
	assert_not_null(v.find_child("Empty", true, false), "the note")
	assert_false(v.items.has("implant"))
	assert_false((v.find_child("Confirm", true, false) as Control).visible, "nothing to take")
	assert_not_null(v.find_child("Move_leave", true, false))
	v._press_continue()
	assert_eq(gs.c.screen, BCampaignState.SCREEN_EVENT, "the key for TAKE IT takes nothing")
	gs.c.street.hp -= 1
	v._offer = null  # as a page that opens with it
	v._rebuild()
	assert_null(v.find_child("Empty", true, false), "the first-aid kit is for us")
	assert_eq(v.sel_term, "heal")
