extends GutTest
## SC7a (fight screen A4): the hand is a half page of payload stickers (HandPage): a played sticker leaves its empty
## die-cut and a new hand lays the page afresh (at once without live motion: tests, bots, headless); the page flip's
## fold geometry is one page turning (areas kept, nothing left of the old page at the end), it applies at once when it
## cannot play, and a press ends it (MotionSkip); a peeled sticker dropped on a legal wedge sends the same
## `play:HI@SEG` intent a click does, dropped elsewhere it goes back.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SEED := 7
const MAX_MOVES := 400
## Share of the page's area allowed to remain when the flip has ended.
const END_LEFT_SHARE := 0.03
const AREA_EPS := 0.01


func after_each() -> void:
	BView.free_buried()
	Motion.force_live = false


func _campaign_at_fight() -> BCampaignSession:
	var gs := TakeoverCampaign.new_campaign(SEED)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			return gs
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return null


func _view(gs: BCampaignSession) -> Control:
	var v: Control = add_child_autofree(VIEW.new())
	v.size = Vector2(1280, 686)
	v.call("refresh", gs)
	return v


func _slots(v: Control) -> Array:
	return v.get("_slots")


func test_fold_is_one_page_turning() -> void:
	var size := Vector2(752, 165)
	var whole: float = size.x * size.y
	var f0: Dictionary = PageFlip.fold(size, 0.0, 0.3)
	assert_eq((f0["flap"] as PackedVector2Array).size(), 0, "no flap before it starts")
	assert_almost_eq(PageFlip.area(f0["stay"]), whole, whole * AREA_EPS)
	for p in [0.2, 0.5, 0.8]:
		var f: Dictionary = PageFlip.fold(size, p, 0.3)
		var stay: float = PageFlip.area(f["stay"])
		var src: float = PageFlip.area(f["flap_src"])
		assert_almost_eq(stay + src, whole, whole * AREA_EPS, "the fold splits the page at %.1f" % p)
		assert_almost_eq(PageFlip.area(f["flap"]), src, maxf(1.0, src * AREA_EPS), "turning over keeps the flap's area at %.1f" % p)
	var end: Dictionary = PageFlip.fold(size, 1.0, 0.3)
	assert_lt(PageFlip.area(end["stay"]), whole * END_LEFT_SHARE, "the old page has turned away at 1")


func test_flip_applies_at_once_without_live_motion_and_a_press_ends_it() -> void:
	var host: Control = add_child_autofree(Control.new())
	var still := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var f := PageFlip.new()
	assert_false(f.start(host, Rect2(0, 0, 100, 60), still), "headless: no flip, the new page shows at once")
	assert_eq(host.get_child_count(), 0)
	f.free()
	Motion.force_live = true
	var g := PageFlip.new()
	var ended: Array[int] = [0]
	g.finished.connect(func() -> void: ended[0] += 1)
	assert_true(g.start(host, Rect2(0, 0, 100, 60), still), "live motion plays it")
	assert_true(MotionSkip.running(host).has(g), "a press can end it")
	g.complete_motion()
	assert_eq(ended[0], 1)
	assert_eq(g.progress, 1.0)


func test_page_keeps_peeled_die_cuts_and_a_new_hand_lays_it_afresh() -> void:
	var gs: BCampaignSession = _campaign_at_fight()
	assert_not_null(gs)
	var v := _view(gs)
	var page: Node = v.get_node_or_null("HandPage")
	assert_not_null(page, "the hand is a page")
	var hand: Array = gs.ss.fs.s.deck.hand
	assert_eq(_slots(v).size(), hand.size(), "a slot per payload")
	assert_not_null(page.find_child("Loaded", true, false), "the stickers sit in the page's slots")
	assert_null(v.find_child("Rig", true, false).find_child("Card_0", true, false), "the rig no longer holds the hand")
	var turn_before: int = gs.ss.fs.s.turn
	var played: bool = false
	for n in MAX_MOVES:
		var m: String = Driver.next_move(gs)
		if m.begins_with("play:") and not played:
			assert_true(bool(gs.move(m)["ok"]))
			played = true
			v.call("refresh", gs)
			var empty: int = 0
			for sl in _slots(v):
				if sl["c"] == null:
					empty += 1
			assert_eq(empty, 1, "the played sticker leaves its die-cut")
			assert_eq(_slots(v).size(), hand.size() + 1, "the other slots keep their places")
			continue
		if m == TakeoverSession.MOVE_END:
			break
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_true(played, "a payload was played")
	gs.move(TakeoverSession.MOVE_END)
	v.call("refresh", gs)
	if gs.c.screen != BCampaignState.SCREEN_FIGHT or gs.c.fight.outcome != "":
		return
	assert_gt(int(gs.ss.fs.s.turn), turn_before)
	assert_null(v.get("_flip"), "without live motion the new page shows at once")
	var n_hand: int = gs.ss.fs.s.deck.hand.size()
	assert_eq(_slots(v).size(), n_hand, "the new hand lays the page afresh")
	for sl in _slots(v):
		assert_not_null(sl["c"], "no empty die-cut on a fresh page")


func test_peel_carry_and_drop_play_through_the_same_intent() -> void:
	var gs: BCampaignSession = _campaign_at_fight()
	assert_not_null(gs)
	var v := _view(gs)
	var fs: TakeoverSession = gs.ss.fs
	var moves: Array[String] = []
	v.connect("intent", func(m: String) -> void: moves.append(m))
	var hi: int = -1
	var seg: int = -1
	for k in fs.s.deck.hand.size():
		var c: TakeoverCardState = fs.s.deck.hand[k]
		if not TakeoverSession.TARGETED.has(fs.C.card(c.k).target) or not fs.why_not(c).is_empty():
			continue
		for i in fs.s.segs.size():
			if fs.can_target(c, i):
				hi = k
				seg = i
				break
		if hi >= 0:
			break
	assert_gt(hi, -1, "the fight has a payload with a legal target")
	v.call("begin_carry", hi)
	assert_eq(int(v.get("held")), hi, "peeled: held")
	assert_not_null(v.get_node_or_null("CarryGhost"), "carried by the kit's drag ghost")
	assert_not_null(v.get_node_or_null("Readout"), "the drop readout follows it")
	v.call("carry_to", v.call("content_point", seg))
	v.call("set_hover", seg)
	v.call("finish_carry")
	assert_eq(moves, ["play:%d@%d" % [hi, seg]], "dropped on a legal wedge: the click's own intent")
	moves.clear()
	v.call("refresh", gs)
	v.call("begin_carry", hi)
	v.call("carry_to", Vector2(4, 4))
	v.call("finish_carry")
	assert_eq(moves.size(), 0, "dropped off the wheel: nothing played")
	assert_eq(int(v.get("held")), -1, "and it is back on the page")
