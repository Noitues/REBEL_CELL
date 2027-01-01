extends RaidBoardCase
## The raid board's screen, tier fast: what is in hand and what the panels say. A piece goes where the player points, a refusal has its sign, a card says how many
## are left. The view never changes the raid it draws.


func test_a_trap_in_hand_goes_to_the_slot_under_the_pointer() -> void:
	var view := _open("first")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool:
		return f["phase"] == "plan" and not (f["slots"] as Array).is_empty() and int(f["stock"]["traps"]["FIRE"]) > 0)
	assert_gt(i, -1, "a planning frame with a CAR FIRE in hand")
	view.show_frame(i, true)
	watch_signals(view)
	var slot := int(view.model.frames[i]["slots"][0])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.stage.pixel(view.model.corners[slot])
	view._gui_input(click)
	assert_signal_not_emitted(view, "played", "nothing in hand yet")
	var card: RaidBoardCard = view.cards["FIRE"]
	card.button_pressed = true
	card.pressed.emit()
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "trap", "kind": "FIRE", "corner": slot}])
	view.go.pressed.emit()
	assert_signal_emitted(view, "go_pressed")


func test_a_card_is_dragged_onto_the_board() -> void:
	var view := _open("first")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool:
		return f["phase"] == "plan" and not (f["slots"] as Array).is_empty() and int(f["stock"]["traps"]["FIRE"]) > 0)
	view.show_frame(i, true)
	watch_signals(view)
	var slot := int(view.model.frames[i]["slots"][0])
	var card: RaidBoardCard = view.cards["FIRE"]
	assert_eq(card.action_mode, BaseButton.ACTION_MODE_BUTTON_PRESS, "in hand from the press on")
	view._hold("FIRE")
	var let_go := InputEventMouseButton.new()
	let_go.button_index = MOUSE_BUTTON_LEFT
	let_go.position = card.size * 0.5
	card.gui_input.emit(let_go)
	assert_signal_not_emitted(view, "played", "let go on the card: a plain click")
	assert_eq(view.marks.hands.held, "FIRE", "and it stays in hand")
	let_go.position = card.get_global_transform().affine_inverse() * (view.get_global_transform() * view.stage.pixel(view.model.corners[slot]))
	var moved := InputEventMouseMotion.new()
	moved.button_mask = MOUSE_BUTTON_MASK_LEFT
	moved.position = let_go.position
	card.gui_input.emit(moved)
	assert_eq([view.marks.pointed["id"], view.marks.pointed["ok"]], [slot, true], "the place says so on the way")
	card.gui_input.emit(let_go)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "trap", "kind": "FIRE", "corner": slot}])


func test_start_waits_white_until_something_was_placed() -> void:
	var view := _open("hand")
	var plan := func(f: Dictionary, bare: bool) -> bool: return f["phase"] == "plan" and bare == ((f["roadblocks"] as Array).is_empty() and (f["traps"] as Array).is_empty())
	view.show_frame(_frame_with(view.model, plan.bind(true)), true)
	view._process(0.1)
	assert_eq([view.go.text, view.go.fill], ["START", RaidSticker.WHITE])
	assert_true(view.cards.values().all(func(c: RaidBoardCard) -> bool: return c.awaited), "the cards say that they may be taken")
	view._hold("FOAM")
	view._process(0.1)
	assert_false(view.cards["FOAM"].awaited, "one is in hand")
	var white := view.go
	view._was_there = true
	view._process(0.1)
	assert_eq([view.go.fill, view.go.visible, view.go == white], [RaidSticker.PINK, true, false], "whoever goes there may go")
	view._hold("")
	view.show_frame(_frame_with(view.model, plan.bind(false)), true)
	view._process(0.1)
	assert_eq([view.go.text, view.go.fill], ["START", RaidSticker.PINK])
	assert_false(view.cards["FOAM"].awaited)


func test_in_a_first_raid_the_roadblock_asks_alone_and_then_the_traps() -> void:
	var view := _open("hand")
	view.first_raid = true
	var asks := func(walls: bool, traps: bool) -> bool: return view.cards.keys().all(func(k: String) -> bool: return view.cards[k].awaited == (walls if k == RaidBoardHands.WALL else traps))
	var lies := func(f: Dictionary, walls: bool, traps: bool) -> bool: return f["phase"] == "plan" and walls == not (f["roadblocks"] as Array).is_empty() and traps == not (f["traps"] as Array).is_empty()
	view.show_frame(_frame_with(view.model, lies.bind(false, false)), true)
	view._process(0.1)
	assert_true(asks.call(true, false), "the roadblock alone")
	var frame: Dictionary = view._frame.duplicate(true)
	frame["roadblocks"] = [0]
	view._frame = frame
	view._tell_first()
	assert_true(asks.call(false, true), "one stands: now the traps")
	view._hold(RaidBoardHands.WALL)
	view._tell_first()
	assert_true(asks.call(false, true), "though the next roadblock is in hand already")
	view._hold("")
	frame["traps"] = [{"corner": 0}]
	view._tell_first()
	assert_true(asks.call(false, false), "one lies there: nothing asks")


func test_the_evidence_bands_follow_the_marks() -> void:
	var m := RaidBoardModel.read(DIR + "raid_first.json", _city)
	var bands: Array = m.data["bands"]
	assert_eq(m.band(int(m.data["evidence"])), 0, "nothing burned")
	assert_eq(m.band(int(bands[0])), 1, "on the first mark")
	assert_eq(m.band(0), 5, "all burned")


func test_what_the_player_needs_stays_on_the_map_while_nothing_plays() -> void:
	var view := _open("wall")
	for i in 40:
		view._process(0.1)
	assert_eq(view._away, 0.0, "order, cards and crew leave only for a close look or the report")


func test_a_held_trap_shows_where_it_may_not_go() -> void:
	var view := _open("hand")
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "plan"), true)
	var f := view.marks.frame()
	view._hold("FOAM")
	view.carry(view.stage.pixel(view.model.corners[int(f["slots"][0])]))
	assert_eq([view.marks.pointed["id"], view.marks.pointed["ok"]], [int(f["slots"][0]), true])
	var entry := int(view.model.data["entry"])
	view.carry(view.stage.pixel(view.model.corners[entry]))
	assert_eq([view.marks.pointed["id"], view.marks.pointed["ok"], view.marks.pointed["why"]], [entry, false, "near"], "a unit stands there")


func test_every_move_of_a_turn_is_made_by_hand() -> void:
	var view := _open("hand")
	var m := view.model
	var done: Array[Dictionary] = []
	view.played.connect(func(q: Dictionary) -> void: done.append(q))
	var sign := String(m.frames[1]["posts"][0][0])
	assert_false(view.go.visible, "first everybody has a post")
	(view.crew.rows[sign] as Button).pressed.emit()
	_click(view, view.stage.city_point(view.marks.site_pixel(int(m.frames[1]["posts"][0][1]))))
	assert_eq(done.pop_back(), {"do": "post", "sign": sign, "site": int(m.frames[1]["posts"][0][1])})
	var i := _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "roadblock")
	view.show_frame(i - 1, true)
	assert_true(view.go.visible)
	var street := int(m.frames[i]["roadblocks"][0])
	(view.cards["WALL"] as RaidBoardCard).pressed.emit()
	view._hold(RaidBoardHands.WALL)
	_click(view, m.middle(street)[0])
	assert_eq(done.pop_back(), {"do": "wall", "street": street})
	view.show_frame(i, true)
	_click(view, m.middle(street)[0])
	assert_eq(done.pop_back(), {"do": "take_back", "street": street}, "a new one comes back into the hand")
	i = _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "moved")
	view.show_frame(i - 1, true)
	var from := int(m.frames[i - 1]["moves"][0][0])
	_click(view, m.middle(from)[0])
	assert_eq(view.marks.hands.held, RaidBoardHands.DRIVE, "it is picked up first")
	var to := int((m.frames[i]["roadblocks"] as Array).filter(func(e: float) -> bool: return not (m.frames[i - 1]["roadblocks"] as Array).has(e))[0])
	_click(view, m.middle(to)[0])
	assert_eq(done.pop_back(), {"do": "drive", "from": from, "to": to})
	i = _frame_with(m, func(f: Dictionary) -> bool: return f["did"] == "trap_sprung")
	view.show_frame(i - 1, true)
	var n := RaidBoardView.sprung_corner(m.frames[i - 1], m.frames[i])
	view.carry(view.stage.pixel(m.corners[n]))
	assert_false((view.marks.pointed["us"] as Array).is_empty(), "it shows whom it would catch")
	_click(view, m.corners[n])
	assert_eq(done.pop_back(), {"do": "spring", "trap": n})


func test_every_post_can_be_reached_while_the_crew_is_sent() -> void:
	var view := _open("hand")
	view._hold(RaidBoardHands.POST, -1, "ONYX")
	for q: Dictionary in view.model.data["places"]:
		var at := view.marks.site_pixel(int(q["site"]))
		assert_true(Rect2(Vector2.ZERO, SCREEN).has_point(at), "on the screen")
		assert_eq(view.marks.hands.aim(at)["id"], int(q["site"]), "and its own")


func test_every_refusal_of_a_raid_has_its_sign() -> void:
	var seen := {}
	for raid: String in ["hand", "works"]:
		for f: Dictionary in RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city).frames:
			for code: String in (f["no_streets"] as Dictionary).values() + (f["no_corners"] as Dictionary).values():
				seen[code] = true
	for code: String in seen:
		assert_true(code in ["near", "taken", "closed", "corp", "full", "site", "seal", "far", "used"], code)
	assert_true(seen.has("near") and seen.has("corp") and seen.has("seal"), str(seen.keys()))


func test_who_holds_the_site_is_asked_at_the_door() -> void:
	var view := _open("stay")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "stay")
	view.show_frame(i, true)
	assert_not_null(view.choice.stay)
	assert_false(view.go.visible)
	assert_eq(view.stage.near(), 1.0, "the camera is at the site")
	watch_signals(view)
	view.choice.stay.mouse_entered.emit()
	assert_eq(view.marks.struck, "DRIFT", "staying costs the one who stays")
	view.choice.stay.mouse_exited.emit()
	assert_eq(view.marks.struck, "")
	view.choice.stay.pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "stay", "yes": true}])
	view.show_frame(i + 1, true)
	assert_null(view.choice.stay)
	assert_not_null(view.report.paper)
	var door := view.stage.pixel(view.model.target_at(0))
	assert_gt(door.x, view.report.paper.get_global_rect().end.x, "the report is beside the site")
	view.show_frame(0, true)
	assert_eq(view.stage.nearer(), 1.0, "and back at the whole raid")


func test_a_play_of_the_raid_is_kept_on_the_map() -> void:
	var view := _open("stay")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "keep")
	view.show_frame(i, true)
	assert_null(view.report.paper, "the report has been read")
	assert_eq(view.go.text, "KEEP NOTHING")
	assert_eq(view.go.fill, RaidSticker.WHITE, "it takes nothing: white (ONE HAND)")
	for c: Control in [view._paper, view._hand, view.crew]:
		assert_false(c.visible, "%s has nothing to do here" % c.name)
	watch_signals(view)
	for n in (view.model.frames[i]["keep"] as Array).size():
		(view.find_child("Spoils", true, false) as RaidBoardSpoils).chosen.emit(n)
		assert_signal_emitted_with_parameters(view, "played", [{"do": "keep", "play": n}])
	var before := view.stage.works.get_child_count()
	view.show_frame(i + 1, true)
	assert_gt(view.stage.works.get_child_count(), before, "and stands in the city")


func test_the_map_is_zoomed_in_steps_and_pulled_along() -> void:
	var view := _open("last")
	var on := view.stage.pixel(view.model.corners[5])
	var before := 1.0
	for i in view.look.look_steps.size():
		view.look_closer(on, true)
		view._process(view.look.zoom_seconds)
		assert_gt(view.stage.nearer(), before)
		before = view.stage.nearer()
	var at := view.stage.city_point(Vector2(640, 360))
	view.drag(Vector2(-50, 0))
	assert_almost_eq(view.stage.city_point(Vector2(590, 360)), at, Vector2.ONE, "the ground stays under the pointer")
	for i in view.look.look_steps.size():
		view.look_closer(on, false)
		view._process(view.look.zoom_seconds)
	assert_eq(view.stage.nearer(), 1.0)


func test_an_upgrade_is_picked_and_an_old_one_goes_when_there_is_no_room() -> void:
	var view := _open("spoils")
	watch_signals(view)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "gain"), true)
	assert_eq(view.pick.offers.size(), 3)
	assert_false(view.crew.visible, "nothing of the raid beside the pick")
	for id: String in view.pick.offers:
		assert_true(RaidBoardGlyphs.SIGNS.has(id), "%s has a sign" % id)
	(view.pick.offers["NIGHT"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "pick", "id": "NIGHT", "drop": ""}], 0)
	(view.pick.offers["LIGHTS"] as Button).pressed.emit()
	assert_signal_emit_count(view, "played", 1, "no room: it asks what goes")
	(view.pick.carried["LOOSE"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "pick", "id": "LIGHTS", "drop": "LOOSE"}], 1)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "gained"))
	assert_true(view.pick.carried.has("LIGHTS") and not view.pick.carried.has("LOOSE"))
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["phase"] == "keep"))
	assert_false(view.pick.visible, "then the map again")


func test_the_page_of_combos_starts_blank_and_fills_with_those_landed() -> void:
	var view := _open("wall")
	view.open_page()
	assert_eq(view.page.stickers.size(), 0, "no hint of what there is")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return not (f["combos"] as Array).filter(func(c: Dictionary) -> bool: return c["word"] != "").is_empty())
	view.show_frame(i, true)
	assert_false(view.page.visible, "the raid goes on without it")
	view.open_page()
	assert_gt(view.page.stickers.size(), 0)
	assert_true(Rect2(Vector2.ZERO, view.size).encloses(view.page.back.get_global_rect()), "the way out is in the picture")
	assert_false(view.page.back.get_global_rect().intersects(view.page._liner.get_global_rect()), "and beside the page")
	view.page.back.pressed.emit()
	assert_false(view.page.visible, "BACK closes it")
	view.open_page()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	view._unhandled_input(esc)
	assert_false(view.page.visible)
	view.show_frame(0, true)
	view.open_page()
	assert_eq(view.page.stickers.size(), 0, "a turn taken back takes its sticker back")


func test_what_is_pointed_at_is_explained() -> void:
	var view := _open("wall")
	var book := view.model.book
	for card: RaidBoardCard in view.cards.values():
		card.mouse_entered.emit()
		assert_true(view.tip.visible, "%s says what it does" % card.kind)
		assert_false(Rect2(view.tip.position, view.tip.size).intersects(Rect2(view.fuse.position, view.fuse.size)), "the evidence stays in sight")
		assert_false(Rect2(view.tip.global_position, view.tip.size).intersects(PanelLayer.LOOK.tabs_at), "%s: nor does it lie under PAUSE, HQ and CREW" % card.kind)
		card.mouse_exited.emit()
	assert_false(view.tip.visible)
	for sign: String in view.crew.rows:
		var row: Control = view.crew.rows[sign]
		row.mouse_entered.emit()
		assert_false(Rect2(view.tip.global_position, view.tip.size).intersects(view.crew.get_global_rect()), "nor does it lie on the others")
		row.mouse_exited.emit()
	for group: String in ["upgrades", "units", "classes", "sites", "works"]:
		for q: Dictionary in book.all(group):
			assert_ne(String(q["name"]), "", "%s %s has a name" % [group, q["id"]])


func test_the_extra_pieces_go_where_the_rules_let_them() -> void:
	var view := _open("extras")
	watch_signals(view)
	var at := func(did: String) -> void: view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == did) - 1, true)
	var corner := func(n: float) -> Vector2: return view.stage.pixel(view.model.corners[int(n)])
	var said := func() -> Dictionary: return get_signal_parameters(view, "played")[0]
	at.call("doubled")
	var f := view.marks.frame()
	assert_true(view.extra_cards["DOUBLE"].visible and view.extra_cards["WIRE"].visible and not view.extra_cards["YARD"].visible)
	view._hold("DOUBLE")
	assert_true(view.press(corner.call(f["extras"]["double"]["corners"][0])))
	assert_eq(said.call(), {"do": "double", "corner": int(f["extras"]["double"]["corners"][0])})
	view._hold("WIRE")
	assert_true(view.press(corner.call(f["extras"]["wire"]["corners"][0])))
	assert_eq(said.call()["do"], "wire")
	at.call("again")
	f = view.marks.frame()
	assert_true(view.press(corner.call(f["extras"]["again"].back()[0])), "a sprung trap is set again with an empty hand")
	assert_eq(said.call(), {"do": "again", "corner": int(f["extras"]["again"].back()[0])})
	at.call("container")
	f = view.marks.frame()
	view._hold("YARD")
	assert_true(view.press(view.marks.bar_at(int(f["extras"]["yard"]["streets"][0]))[0]))
	assert_eq(said.call(), {"do": "container", "street": int(f["extras"]["yard"]["streets"][0]), "off": -1})
	at.call("rerouted")
	var q: Array = view.marks.frame()["extras"]["reroute"]["from"][0]
	view._hold("REROUTE")
	var before: int = get_signal_emit_count(view, "played")
	assert_true(view.press(corner.call(q[0])))
	assert_signal_emit_count(view, "played", before, "first the trap, then where it goes")
	assert_true(view.press(corner.call(q[1][0])))
	assert_eq(said.call(), {"do": "reroute", "from": int(q[0]), "to": int(q[1][0])})


func test_a_container_that_would_leave_no_way_asks_which_roadblock_goes() -> void:
	var view := _open("extras")
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "container") - 1, true)
	var f := view.marks.frame().duplicate(true)
	var street: float = f["extras"]["yard"]["streets"][0]
	var wall := float((int(street) + 40) % (view.model.data["streets"] as Array).size())
	f["extras"]["yard"]["instead"] = [[street, [wall]]]
	view._hold("YARD")
	assert_eq(view.marks.hands.streets(f).size(), (f["extras"]["yard"]["streets"] as Array).size())
	view._hold("YARD", int(street))
	assert_eq(view.marks.hands.streets(f), [int(wall)] as Array[int])
	assert_eq(view.marks.hands.move(RaidBoardHands.target("street", int(wall))), {"do": "container", "street": int(street), "off": int(wall)})


func test_a_netrun_card_burns_on_the_second_press_only() -> void:
	var view := _open("extras")
	watch_signals(view)
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "burned") - 1, true)
	assert_eq(view.burn.cards.size(), 3)
	for c: RaidBurnCard in view.burn.cards.values():
		assert_gt(c.position.y, view.size.y * 0.5, "they come up from the lower edge")
	var card: RaidBurnCard = view.burn.cards["REWIRE"]
	card._pressed()
	card.pressed.emit()
	assert_true(card.ready_to_burn)
	assert_signal_not_emitted(view, "played")
	view._hold("")
	assert_false(card.ready_to_burn, "a right click puts it back")
	card.pressed.emit()
	card._pressed()
	assert_signal_emitted_with_parameters(view, "played", [{"do": "burn", "card": "REWIRE"}])
	view.show_frame(_frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "burned"))
	assert_eq(view.burn.cards.size(), 0, "one a raid")
	assert_eq(view.marks.hands.held, "", "its ash is on the way")
	view.land()
	assert_eq(view.marks.hands.held, "REROUTE", "what it gives is in hand where it lands")


func test_the_order_strikes_a_unit_out_when_the_container_is_down_on_it() -> void:
	var column := RaidBoardColumn.new(RaidBoardView.LOOK)
	add_child_autofree(column)
	var units := [{"id": 1, "group": 0, "kind": "TRUCK", "out": false}, {"id": 2, "group": 0, "kind": "SCOUT", "out": true}]
	column.show_units(units, 0)
	assert_eq(column.stroke(2), 1.0, "who was out is struck out at once")
	units[0]["out"] = true
	column.show_units(units, 0, 1.0)
	column._process(0.9)
	assert_eq(column.stroke(1), 0.0, "not before it is hit")
	assert_eq(column.stroke(2), 1.0)
	column._process(0.3)
	assert_eq(column.stroke(1), 1.0)


func test_the_sticker_that_is_sprung_keeps_off_step() -> void:
	for wide: float in [1280.0, 1920.0]:
		var view := _open("first")
		view.size = Vector2(wide, wide * 9.0 / 16.0)
		view.show_frame(32, true)
		view.show_frame(33)
		_run_on(view, 3.0, func() -> bool: return view._in >= 1.0)
		var step := Rect2(view.go.position, view.go.size)
		for p in view.marks.sticker_round(view._trap):
			assert_false(step.has_point(view.stage.pixel(p)), "at %d" % wide)


func test_a_trap_that_only_lies_there_keeps_off_step_too() -> void:
	for wide: float in [1280.0, 1920.0]:
		var view := _open("late")
		view.size = Vector2(wide, wide * 9.0 / 16.0)
		view.show_frame(61, true)
		view.show_frame(62)
		assert_eq(view.model.frames[62]["did"], "feature")
		_run_on(view, 3.0, func() -> bool: return view._in >= 1.0)
		assert_gte(view.stage.near(), 0.5)
		var step := Rect2(view.go.position, view.go.size)
		for t: Dictionary in view.marks.frame()["traps"]:
			for p in view.marks.sticker_round(int(t["corner"])):
				assert_false(step.has_point(view.stage.pixel(p)), "at %d" % wide)


func test_step_puts_reroute_back_on_its_card() -> void:
	var view := _open("extras")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool: return f["did"] == "rerouted")
	view.show_frame(i, true)
	view._hold(RaidBoardHands.REROUTE)
	view.show_frame(i + 1)
	assert_eq(view.model.frames[i + 1]["did"], "step")
	assert_eq(view.marks.hands.held, "")


func test_a_roadblock_card_that_is_lit_never_says_0() -> void:
	var view := _open("first")
	var thrown := 0
	for i in view.model.frames.size():
		view.show_frame(i, true)
		var f: Dictionary = view.model.frames[i]
		var card: RaidBoardCard = view.cards["WALL"]
		if f["phase"] != "run":
			continue
		assert_eq(card.disabled, f["used_up"]["roadblock"], "frame %d" % i)
		if not card.disabled:
			assert_gt(card._count, 0, "frame %d" % i)
			thrown += int(int(f["stock"]["roadblocks"]) == 0)
		else:
			assert_eq(card._count, int(f["stock"]["roadblocks"]), "frame %d" % i)
	assert_gt(thrown, 0, "the MARKET's own is among them")


## The last one of its kind gone a card peels off and leaves its glue; with less motion it is gone at once.
func test_a_card_that_is_spent_peels_off() -> void:
	var card := RaidBoardCard.new("FOAM", "FOAM", Color.WHITE)
	add_child_autofree(card)
	card.set_count(2)
	card.set_count(0, false)
	assert_true(card.disabled)
	assert_eq(card._off, 0.0)
	assert_eq(card._was, 2)
	card._process(RaidBoardCard.PEELS + 0.1)
	assert_gt(card._off, RaidBoardCard.PEELS)
	assert_false(card.is_processing())
	card.set_count(1, false)
	assert_eq(card._off, INF, "there is another one")
	Settings.reduce_motion = true
	card.set_count(0, false)
	assert_eq(card._off, INF)
	Settings.reduce_motion = false


## STEP is ours: pink in their last turn too, red is theirs.
func test_step_stays_pink_in_the_last_turn() -> void:
	var view := _open("late")
	var seen := {}
	for i in range(1, view.model.frames.size()):
		var f: Dictionary = view.model.frames[i]
		if f["phase"] != "run" or seen.has(view.model.last_stand(f).is_empty()):
			continue
		seen[view.model.last_stand(f).is_empty()] = true
		view.show_frame(i, true)
		assert_eq(view.go.fill, RaidSticker.PINK, "frame %d" % i)
	assert_eq(seen.size(), 2)


func test_with_none_of_a_kind_left_the_mast_still_gives_its_free_traps() -> void:
	var view := _open("first")
	var f: Dictionary = view.model.frames[0].duplicate(true)
	f["phase"] = "plan"
	f["stock"]["traps"]["FOAM"] = 0
	f["extras"] = {"radio": {"left": 10}}
	f["trap_corners"] = {"FOAM": [3.0], "JAM": []}
	view.model.frames[0] = f
	view.show_frame(0, true)
	assert_false(view.cards["FOAM"].disabled, "one of it can still be laid")
	assert_eq(view.cards["FOAM"]._count, 1, "and not ten: those are for all kinds together, the mast's own cards count them")
	view.marks.hands.hold("FOAM")
	assert_eq(view.marks.hands.corners(f), [3] as Array[int], "only where the mast allows it")
	assert_true(view.cards["JAM"].disabled, "nobody brings it")


func test_a_roadblock_seen_from_its_edge_is_drawn_without_an_error() -> void:
	var on := Control.new()
	add_child_autofree(on)
	var drawn := [0]
	on.draw.connect(func() -> void:
		for wide: float in [0.0, 0.00002, 0.0001, 0.0003, 0.001, 0.01, 1.0]:
			for left: int in [1, 3]:
				RaidBoardWallMarks.bar(on, Vector2(400, 300), Vector2(0.6, 0.8) * wide, 60.0, left, 3, Color.WHITE, 1.0)
				drawn[0] += 1)
	on.queue_redraw()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return drawn[0] >= 14, 5.0))
