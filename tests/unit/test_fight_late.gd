extends GutTest
## The fight late in the game: a hand of six to ten shows every card's cost, arrow and name; there is a dot for each energy; what does not go is said at the
## hand, and as soon as it is picked up; a barrier's word keeps off what a needle will do.

const SCENE := "res://scenes/fw/fw_fight.tscn"
const CELL := 288.0
const SHADOW := 6.0  ## of a mark's box, in the cell's px, is its shadow
const LONG := ["RANGE", "SPIKE", "BLACKOUT", "BREACH", "OVERCLOCK", "CASCADE", "AMP", "VIRUS", "DELAY", "FIRESTORM"]


func _open(hand: Array = [], enemy: String = "intake") -> FwFightScreen:
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	screen.bound = true
	add_child_autofree(screen)
	await get_tree().process_frame
	var ctl := FwFightController.start(enemy, 3, "virus", "block", PackedStringArray(), null, {})
	if not hand.is_empty():
		ctl.state.hand.assign(hand)
		ctl.state.energy = 9
	screen.start(ctl)
	await get_tree().process_frame
	return screen


## Left and right of what card `id` has of `kind` on its face (px of the cell); the cost is drawn larger than the kit has it.
func _span(id: String, kind: String, close: bool) -> Vector2:
	for e: Dictionary in FwKit.card(id)["elements"]:
		if String(e["kind"]) != kind or (kind == "mark" and float(e["args"]["x"]) < 0.0):
			continue
		var b: Array = e["bbox"]
		var half: float = float(b[2]) * 0.5 * (1.2 / 0.82 if kind == "cost" else 1.0)
		var mid: float = float(b[0]) + float(b[2]) * 0.5
		if close:
			mid += (48.0 if kind == "cost" else -42.0 if kind == "mark" else -38.0 if id == "OVERDRIVE" else 0.0) * 0.62
		return Vector2(mid - half, mid + half)
	return Vector2(INF, -INF)


func test_six_to_ten_cards_show_their_cost_arrow_and_name() -> void:
	var ids := FwContent.shared().cards.keys().filter(func(id: String) -> bool: return FwCardView.has_art(id))
	assert_gt(ids.size(), 60)
	for n in range(6, 11):
		var l := FwHandLayout.of(n)
		var on := l.step * CELL / l.px  # from one card to the next, in the cell's px
		var cost := INF
		var name_from := INF
		var mark := -INF
		var name_to := -INF
		for id: String in ids:
			cost = minf(cost, _span(id, "cost", l.close).x)
			mark = maxf(mark, _span(id, "mark", l.close).y)
			var t := _span(id, "title", l.close)
			name_from = minf(name_from, t.x)
			name_to = maxf(name_to, t.y)
		assert_lte(mark - SHADOW, cost + on, "%d cards: an arrow ends before the next one's cost" % n)
		assert_lte(name_to, name_from + on + SHADOW, "%d cards: a name ends before the next one's" % n)
		assert_lte(l.x + (n - 1) * l.step + mark * l.px / CELL, FwFightView.SEND_RECT.position.x, "%d cards end before SEND IT" % n)
	assert_eq(FwHandLayout.of(5).px, 150)
	assert_eq(FwHandLayout.of(6).px, 150)
	assert_eq(FwHandLayout.of(5).x, 690.0, "a short hand stands where it stood")
	assert_lt(FwHandLayout.of(8).px, 150)
	assert_gt(FwHandLayout.of(10).px, 100)


func test_a_close_face_moves_only_the_corners() -> void:
	var view := FwCardView.new()
	autofree(view)
	assert_true(view.build("CASCADE", null, true))
	for role in ["numbers", "marks"]:
		var rel: String = view._kit_rel(role)
		assert_string_contains(rel, FwCardView.CLOSE_MARK)
		for from: String in ["translate(-158.0,-160.0)", "translate(166.0,-166.0)"]:
			assert_false(FwKit.kit_text(rel).contains(from), role)
	assert_string_contains(FwKit.kit_text("vector/CASCADE/numbers.svg"), "translate(-158.0,-160.0)", "the usual face is as it was")
	var plain := FwCardView.new()
	autofree(plain)
	plain.build("CASCADE")
	assert_eq(plain._kit_rel("marks"), "vector/CASCADE/marks.svg")


func test_a_close_card_that_cannot_be_played_keeps_its_whole_cost() -> void:
	var card := FwHandCard.new()
	add_child_autofree(card)
	card.setup(0, "AMP", "AMP", 1, "KIND_NOW", PackedStringArray(), false, false, null)
	var tex := PlaceholderTexture2D.new()
	card.take_face(tex)
	assert_eq((card.material as ShaderMaterial).get_shader_parameter(&"cost_in"), 0.0)
	card.take_face(tex, true)
	assert_almost_eq(float((card.material as ShaderMaterial).get_shader_parameter(&"cost_in")), 0.1033, 0.001)


func test_in_a_long_hand_one_card_hears_the_mouse() -> void:
	var screen := await _open(LONG)
	var cards := screen.view.hand_cards()
	assert_eq(cards.size(), 10)
	await get_tree().process_frame
	for i in cards.size():
		var mid: Vector2 = cards[i].position + Vector2(cards[i].size.x * 0.5, 120.0)
		for x in [-30.0, 0.0, 30.0]:
			var heard := cards.filter(func(c: FwHandCard) -> bool: return c._has_point(mid + Vector2(x, 0.0) - c.position))
			assert_eq(heard, [cards[i]], "card %d" % i)
	cards[9].set_hovered(true)
	assert_almost_eq(cards[9].hover_rect(cards[9].face_rect()).size.x, 180.0, 0.01, "pointed at it is as large as any")


func test_there_is_a_dot_for_each_energy() -> void:
	for have in range(0, 13):
		var dots := FwFightUi.pips(have, 3)
		assert_eq(dots.size(), maxi(have, 3))
		assert_eq(dots.filter(func(p: Dictionary) -> bool: return p["full"]).size(), have)
		var more := dots.filter(func(p: Dictionary) -> bool: return p["more"])
		for i in range(1, more.size()):
			assert_gte((more[i]["at"] as Vector2).x - (more[i - 1]["at"] as Vector2).x, float(more[i]["r"]) * 2.0, "they do not touch")
		for p: Dictionary in more:
			assert_lt(float(p["r"]), float(dots[0]["r"]))
			assert_between((p["at"] as Vector2).x, 535.0, 685.0)
	assert_eq(FwFightUi.pips(3, 3)[0]["at"], Vector2(574, 962), "three stand where they stood")


func test_what_cannot_go_is_said_when_it_is_picked_up() -> void:
	var screen := await _open(["SPIKE", "BREACH", "AMP"])
	var ctl := screen.controller
	var tape := screen.view.reason_label
	assert_eq(ctl.told(0), "", "its wedges light up")
	ctl.pick(0)
	assert_false(tape.visible)
	ctl.pick(1)
	assert_eq(tape.text, FwFightController.ANYWHERE, "a power lights no wedge up")
	assert_true(tape.visible)
	ctl.state.powers["BREACH"] = 1
	ctl.pick(-1)
	assert_false(tape.visible)
	ctl.pick(1)
	assert_eq(tape.text, "ALREADY IN PLAY")
	for w in ctl.state.wedges:
		w.sl = 2
	ctl.pick(2)
	assert_eq(tape.text, "NO WEDGE FOR IT", "every wedge is sealed")
	ctl.state.guide = true
	assert_eq(ctl.told(1), "", "the guided fight has its own words")


func test_why_not_stands_at_the_hand() -> void:
	var screen := await _open(LONG)
	var view := screen.view
	for n in range(1, 11):
		for i in n:
			view._say_why("SEALED: NOTHING GETS IN", i, n)
			var r := view.reason_label.rect()
			assert_gt(r.position.x, 690.0)
			assert_lt(r.end.x, view.send_button.position.x)
			assert_between(r.get_center().y, 840.0, 870.0)
	view._say_why("PICK A WEDGE", 4, 9)
	assert_almost_eq(view.reason_label.at.x, view.hand_cards()[4].size.x * 0.5 + FwHandLayout.of(9).x + 4 * FwHandLayout.of(9).step, 12.0, "over its card")


func test_a_barriers_word_keeps_off_what_a_needle_does() -> void:
	var o := FwFightOverlay.new()
	autofree(o)
	var tg: Dictionary = FwFightOverlay.marks_data()["barrier"]["tag"]
	var body := (Vector2(float(tg["size"][0]), float(tg["size"][1])) - Vector2.ONE * float(tg["pad"]) * 2.0) * FwNf44.K
	for b in 12:
		var word := Rect2(o.bar_tag_at(b) - body * 0.5, body)
		for needle: int in FwContent.shared().cfg.needles:
			for n in range(1, 4):
				for i in n:
					var at := o._at(o.r1 + FwFightOverlay.RIM_TAG, -90.0 + needle * 30.0 + (i - (n - 1) * 0.5) * FwFightOverlay.RIM_TAG_STEP)
					var tag := Vector2(3 * 11 + 18, 24) * FwWheelSvg.TAG_K
					assert_false(word.intersects(Rect2(at - tag * 0.5, tag)), "barrier %d, needle %d, tag %d of %d" % [b, needle, i + 1, n])
	assert_almost_eq(o.bar_tag_at(3).y, o._at(420.0, -15.0).y, 0.01, "no needle beside it: at the end of its line")
	assert_almost_eq(o.bar_tag_at(3).x + body.x * 0.5, FwFightOverlay.BAR_TAG_TO, 0.01, "and before the boss's sheet")
