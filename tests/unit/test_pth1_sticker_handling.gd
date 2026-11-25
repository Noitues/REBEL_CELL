extends GutTest
## PTH1 (designer playtest 2026-11-24): one sticker behaviour on every screen. CB10 / CB11 hover dog-ear and peel (StickerCorner),
## CB12 a valid spot shows only the sticker and a pen circle, CB4 an unaimed play circles the hub, CB25 NUDGE drops on one of
## two arrows (no +/- buttons), CB7 / CB8 the Deleted and Slap Stack sheets (x2, paging, back), RW3 the reward page's
## Slap Stack dog-ear replaces the DECK pocket.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400


func after_each() -> void:
	BView.free_buried()


func _gs_at(screen: String) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == screen and (screen != BCampaignState.SCREEN_FIGHT or gs.c.fight.outcome == ""):
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, screen)
	return gs


func _view() -> Control:
	var gs: BCampaignSession = _gs_at(BCampaignState.SCREEN_FIGHT)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


## A card key whose data has `target` (searched in the fight's own content), "" when none.
func _key_with_target(v: Control, target: String) -> String:
	var fs: TakeoverSession = v.get("fs")
	for pile in [fs.s.deck.hand, fs.s.deck.draw, fs.s.deck.discard, fs.s.deck.exh]:
		for c in pile:
			if fs.C.card((c as TakeoverCardState).k).target == target:
				return (c as TakeoverCardState).k
	var keys: Array = fs.C.cards.keys()
	keys.sort()
	for key in keys:  # none in this deck: the content's first one (sorted, deterministic)
		var d: BCardData = fs.C.card(String(key))
		if d != null and d.target == target and d.kind != "JUNK":
			return String(key)
	return ""


func _put_in_hand(v: Control, k: String, at: int = 0) -> void:
	var fs: TakeoverSession = v.get("fs")
	fs.s.deck.hand[at] = TakeoverCardState.make(900 + at, k, 0)
	fs.s.en = 9  # RAM for any card
	v.call("_rebuild")


func _marks(v: Control) -> Dictionary:
	v.call("flush_pencil")
	return (v.get("_pen") as PencilSet).get("_used")


# ---- CB10 / CB11: the dog-ear (the one kit piece)

func test_a_hovered_sticker_dog_ears_and_a_pick_opens_the_fold() -> void:
	var look: DefaceLook = DefaceLook.shared()
	assert_eq(StickerCorner.share(look, false, 0.0), 0.0, "at rest the corner is flat")
	assert_eq(StickerCorner.share(look, true, 0.0), look.hover_curl, "hover folds the corner a little")
	assert_eq(StickerCorner.share(look, true, 1.0), look.peel_curl, "a pick opens the fold to the peel")
	assert_gt(look.peel_curl, look.hover_curl)
	assert_between(StickerCorner.share(look, true, 0.5), look.hover_curl, look.peel_curl, "the peel opens it from the hover's fold")


func test_a_carried_sticker_peels_from_its_hover_fold() -> void:
	var v: Control = _view()
	v.call("begin_carry", 0)
	assert_eq(int(v.get("_peel_for")), 0)
	assert_not_null(v.get("_carry_face"), "the ghost carries the peeling sticker")
	v.set("_peel_t", 0.0)
	v.call("_process", 0.05)
	assert_gt(float(v.get("_peel_t")), 0.0, "the fold opens as the sticker peels")


# ---- CB12: a valid spot shows the carried sticker and a pen circle only

func test_a_valid_spot_has_no_arrow_numbered_ring_or_result_line() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var k: String = _key_with_target(v, "corp")
	if k == "":
		pending("no aimed card in this seed's deck")
		return
	_put_in_hand(v, k)
	v.call("press_card", 0)
	assert_eq(int(v.get("held")), 0)
	var seg: int = -1
	for i in fs.s.segs.size():
		if fs.can_target(fs.s.deck.hand[0], i):
			seg = i
			break
	assert_gt(seg, -1)
	v.call("set_hover", seg)
	var marks: Dictionary = _marks(v)
	assert_true(marks.has("pick_%d" % seg), "the pen circles the valid spot")
	for key in marks.keys():
		assert_false(String(key).begins_with("aim"), "no arrow to the spot")
		assert_false(String(key).begins_with("pick_c_") or String(key).begins_with("pick_n_"), "no circled number")
	assert_eq((v.get("_readout") as Label).text, "", "no result line")


# ---- CB4: an unaimed play circles the hub

func test_an_unaimed_carry_circles_the_hub() -> void:
	var v: Control = _view()
	var k: String = _key_with_target(v, TakeoverSession.T_NONE)
	if k == "":
		pending("no unaimed card in this seed's deck")
		return
	_put_in_hand(v, k)
	v.call("begin_carry", 0)
	assert_true(_marks(v).has("hub"), "the grease-pen circle goes round the wheel hub")
	v.call("carry_to", VIEW.CENTER)
	v.call("_track_drop_zone")
	assert_true(bool(v.get("_hub_hot")), "over the wheel it is the hero stroke")


# ---- CB25: NUDGE drops on one of two arrows

func test_nudge_arrows_turn_the_wheel_the_way_they_point() -> void:
	var v: Control = _view()
	var k: String = _key_with_target(v, TakeoverSession.T_DIR)
	if k == "":
		pending("no direction card in this seed's deck")
		return
	_put_in_hand(v, k)
	assert_null(v.find_child("Nudge_cw", true, false), "no arrows until a NUDGE is held")
	v.call("begin_carry", 0)
	var cw: NudgeArrow = v.find_child("Nudge_cw", true, false)
	var ccw: NudgeArrow = v.find_child("Nudge_ccw", true, false)
	assert_not_null(cw)
	assert_not_null(ccw)
	assert_lt(ccw.position.x, VIEW.CENTER.x, "the counter-clockwise arrow is left of the wheel")
	assert_gt(cw.position.x, VIEW.CENTER.x, "the clockwise arrow is right of it")
	for b in v.find_children("Move_*", "BaseButton", true, false):
		assert_false(String(b.name).begins_with("Move_spin"), "no +/- buttons")
	var fs: TakeoverSession = v.get("fs")
	var probe: TakeoverSession = TakeoverSession.make(fs.s.copy(), fs.C)
	assert_true(probe.play(0, -1, 1))
	assert_gt(probe.s.nudge, 0, "+1 adds a positive nudge: the end-of-turn spin turns the wheel up the slots")
	assert_gt(VIEW.slot_angle(1), VIEW.slot_angle(0), "a higher slot is clockwise on screen, so +1 is the right arrow")
	watch_signals(v)
	v.call("carry_to", cw.position + cw.size * 0.5)
	v.call("finish_carry")
	assert_signal_emitted_with_parameters(v, "intent", ["play:0@+1"])


# ---- CB7 / CB8: the sheets

func test_the_deleted_dog_ear_flips_to_a_sheet_with_x2_and_back() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var k: String = fs.s.deck.hand[0].k
	fs.s.deck.exh.append(TakeoverCardState.make(801, k, 0))
	fs.s.deck.exh.append(TakeoverCardState.make(802, k, 0))
	v.call("_rebuild")
	var tab: DogEarTab = v.find_child("DeletedTab", true, false)
	assert_not_null(tab)
	assert_true(tab.word.ends_with("2") or tab.word.contains("%d" % fs.s.deck.exh.size()), "the dog-ear shows the deleted count")
	tab.pressed.emit()
	var sh: StickerSheet = v.get("_sheet")
	assert_not_null(sh, "the page rises over the wheel")
	assert_eq(sh.entries.size(), 1, "two copies are one sticker")
	assert_eq(int(sh.entries[0]["count"]), 2, "marked x2")
	assert_not_null(sh.find_child("Count_%s" % k, true, false))
	assert_not_null(sh.find_child("Back", true, false), "a back dog-ear is in the top-left")
	sh.back_pressed.emit()
	assert_null(v.get("_sheet"), "back returns to the fight page")
	assert_eq(String(v.get("_sheet_mode")), "")


func test_a_long_sheet_pages_with_an_arrow() -> void:
	var keys: Array[Dictionary] = []
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	for key in fs.C.cards.keys():
		keys.append({"k": String(key), "up": 0})
		if keys.size() >= StickerSheet.PER_PAGE + 2:
			break
	var sh := StickerSheet.new()
	sh.size = Vector2(752, 560)
	add_child_autofree(sh)
	sh.setup("Slap Stack", StickerSheet.group(keys, func(k: String) -> BCardData: return fs.C.card(k)))
	assert_eq(sh.page_count(), 2)
	assert_eq(sh.page_entries(0).size(), StickerSheet.PER_PAGE)
	assert_not_null(sh.find_child("NextPage", true, false), "an arrow when there is more")
	sh.next_page()
	assert_eq(sh.page, 1)
	assert_not_null(sh.find_child("Back", true, false), "every page has a back dog-ear")
	assert_not_null(sh.find_child("Rules_%s" % String(sh.page_entries(1)[0]["k"]), true, false), "the full text is on the page")


func test_slap_stack_lists_every_sticker_in_the_deck() -> void:
	var v: Control = _view()
	var fs: TakeoverSession = v.get("fs")
	var total: int = 0
	for pile in [fs.s.deck.hand, fs.s.deck.draw, fs.s.deck.discard, fs.s.deck.exh]:
		total += (pile as Array).size()
	var stack := DogEarTab.new()
	assert_not_null(v.find_child("SlapStackTab", true, false), "the page's top-left dog-ear")
	stack.free()
	v.call("open_sheet", "stack")
	var n: int = 0
	for e in (v.get("_sheet") as StickerSheet).entries:
		n += int(e["count"])
	assert_eq(n, total)
	v.call("_unhandled_key_input", _esc())
	assert_null(v.get("_sheet"), "ESC turns back")


func _esc() -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.pressed = true
	return k


# ---- RW3 / RW9: the reward page

func test_the_reward_page_has_the_slap_stack_dog_ear_and_no_deck_pocket() -> void:
	var gs: BCampaignSession = _gs_at(BCampaignState.SCREEN_REWARD)
	var v := BRewardScreen.new()
	v.size = Vector2(1280, 720)
	add_child_autofree(v)
	v.call("refresh", gs)
	var tab: DogEarTab = v.find_child("SlapStackTab", true, false)
	assert_not_null(tab, "the Slap Stack dog-ear replaces the pocket")
	assert_false(v.find_child("Deck", true, false).visible, "the DECK pocket is gone")
	tab.pressed.emit()
	assert_not_null(v.get("_stack_sheet"), "it flips to the deck's stickers")
	(v.get("_stack_sheet") as StickerSheet).back_pressed.emit()
	assert_false(bool(v.get("_stack_open")))
