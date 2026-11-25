extends GutTest
## PTR1 (designer playtest 2026-11-24): the reward page shows every reward at once (no page flips), the foot sticker reads
## SKIP until every reward is resolved and CONTINUE after, no text sits under a reward sticker, REROLL's cost is circled
## pen, an implant chip wears a post-it and masking-tape tags, and the stash keeps the terminal's choices and rules.
## Golden seed 2's first card pick is the room.

const SCENE := "res://scenes/b/b_game.tscn"
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/data/golden/campaigns"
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
	assert_false(v.skip_mode(), "after SKIP the sticker reads CONTINUE")


func test_no_text_under_reward_stickers_and_reroll_cost_is_pen() -> void:
	var v: BRewardScreen = await _page()
	assert_null(v.find_child("Partners", true, false), "no PARTNERS line")
	assert_null(v.find_child("Rules", true, false), "no rules text under a sticker")
	var key: String = game.gs.c.offer.cards[0]
	var st := v.items["card:" + key] as BRewardSticker
	assert_eq(st.size, BRewardScreen.STICKER_SIZE, "reward stickers are the fight hand's size")
	assert_eq(st.tooltip_text, "", "no tooltips (4A)")
	var rr: Button = v.buttons.get("reroll")
	assert_not_null(rr, "REROLL is a sticker on the page")
	assert_false(rr is Button and rr.text.contains("cr"), "no credit price on the sticker")
	assert_not_null(rr.get_node_or_null(BCostPen.NODE_NAME), "its cost is circled grease pen")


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
