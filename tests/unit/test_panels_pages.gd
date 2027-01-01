extends GutTest
## What the HQ and CREW panels show: the browser rules' facts (the lab's fixture) and none at all, the lens under the pointer, the leaves,
## and another person.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const SCREEN := Rect2(0, 0, 1280, 720)

var _host: Control
var _layer: PanelLayer
var _place: PanelPlace


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test_panels_pages"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_host = Control.new()
	add_child(_host)
	_place = WorldPanels.here(_host, &"run")
	_layer = WorldPanels.layer()


func after_each() -> void:
	Settings.by_mouse = false  # the clicks set it
	_layer.close_now()
	_host.free()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _open(id: StringName, mode: StringName, fixture: bool) -> PanelSheet:
	_layer.close_now()
	_place.mode = mode
	_place.facts = FIXTURE.read if fixture else Callable()
	_layer.open(id)
	_layer.finish()
	return _layer.page() as PanelSheet


func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	get_viewport().push_input(e, true)


## Everything that comes up large under the pointer.
func _targets(page: PanelSheet) -> Array[Control]:
	var out: Array[Control] = []
	for box: Control in [page.first, page.rest]:
		for c in box.find_children("*", "Control", true, false):
			if (c as Control).get_script() == null and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP and not (c as Control).mouse_entered.get_connections().is_empty():
				out.append(c)
	return out


func test_every_page_in_every_mode_keeps_to_the_screen_and_answers_the_pointer_at_once() -> void:
	for fixture: bool in [false, true]:
		for id: StringName in [&"hq", &"crew"]:
			for mode: StringName in PanelLayer.MODES:
				var page := _open(id, mode, fixture)
				for leaf in page._leaves.size():
					page.turn_to(leaf)
					await get_tree().process_frame
					var where := "%s %s leaf %d %s" % [id, mode, leaf, "browser" if fixture else "empty"]
					for t in _targets(page):
						assert_true(SCREEN.encloses(t.get_global_rect()), "%s: %s on the screen" % [where, t.get_global_rect()])
						assert_false(t.get_global_rect().intersects(PanelLayer.LOOK.tabs_at), "%s: clear of the tabs" % where)
						t.mouse_entered.emit()
						assert_true(page.lens.visible and page.lens.thing["name"] != "", "%s: large at once" % where)
						assert_true(SCREEN.encloses(page.lens.get_global_rect()), "%s: %s is seen whole (%s)" % [where, page.lens.thing["name"], page.lens.get_global_rect()])
						t.mouse_exited.emit()
						assert_false(page.lens.visible)


func test_the_arrows_take_the_next_person_and_tab_turns_the_leaf() -> void:
	var page := _open(&"crew", &"run", true) as CrewPage
	assert_eq(page.chosen, &"cinder", "who is out comes first")
	_key(KEY_RIGHT)
	assert_eq(page.chosen, &"flint")
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	assert_eq(page.chosen, &"latch", "round and round")
	_key(KEY_TAB)
	assert_eq(page.leaf, CrewPage.LOST)
	assert_eq(_layer.current, &"crew", "still open")


func test_root_cracks_at_its_marks() -> void:
	var f := PanelFacts.new()
	f.set_wedges([] as Array[Dictionary])
	assert_eq(f.wedges.map(func(q: Dictionary) -> int: return q["cracks_at"]), [80, 60, 40, 20, 0])
	for q: Array in [[100, 0], [81, 0], [80, 1], [41, 2], [40, 3], [1, 4], [0, 5]]:
		var w := RootWheel.new(q[0], f.wedges, 100.0)
		assert_eq(range(5).filter(func(i: int) -> bool: return w.cracked(i)).size(), q[1], "%d %%" % q[0])
		w.free()


func test_a_choice_waits_and_is_made_only_in_the_city() -> void:
	var got: Array = []
	_layer.picked.connect(func(of: StringName, at: Variant, id: String) -> void: got.append([of, at, id]))
	for q: Array in [[&"crew", &"talent", &"flint", &"flint"], [&"hq", &"upgrade", &"upgrade", null]]:
		FIXTURE.waits = q[1]
		for mode: StringName in [&"run", &"city"]:
			_layer.close_now()
			_place.mode = mode
			_place.facts = FIXTURE.read
			_layer.open(q[0], q[2])
			_layer.finish()
			await get_tree().process_frame
			var cards := _layer.page().find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PanelOffer)
			assert_eq(cards.size(), 3 if mode == &"city" else 0, "%s in the %s" % [q[1], mode])
			for c: PanelOffer in cards:
				assert_true(SCREEN.encloses(c.get_global_rect()), "%s is seen whole (%s)" % [c.thing["name"], c.get_global_rect()])
			if mode == &"city":
				(cards[1] as PanelOffer).taken.emit()
				(cards[2] as PanelOffer).taken.emit()
				assert_eq(got.size(), 1, "one is taken, once")
				assert_eq(got[0].slice(0, 2), [q[1], q[3]])
				got.clear()
	FIXTURE.waits = &""


func test_root_begins_empty_and_every_sticker_has_its_own_colour_and_sign() -> void:
	for id: String in FIXTURE.ROOT:
		assert_true(RootSign.TONES.has(id), id)
	var sheet := Control.new()
	sheet.draw.connect(func() -> void:
		for id: String in FIXTURE.ROOT:
			PanelKit.sign(sheet, {"of": "root", "id": id}, Vector2(100, 100), 40.0))
	_host.add_child(sheet)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_engine_error_count(0, "all of them can be drawn")


func _open_city(waits: StringName) -> Array:
	FIXTURE.waits = waits
	_place.mode = &"city"
	_place.facts = FIXTURE.read
	_layer.open(&"hq", waits)
	_layer.finish()
	return _layer.page().find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PanelOffer)


func test_a_press_while_the_taken_card_flies_lands_it_and_does_no_more() -> void:
	var got: Array = []
	_layer.picked.connect(func(_of: StringName, _at: Variant, id: String) -> void: got.append(id))
	var cards := _open_city(&"upgrade")
	Motion.force_live = true
	(cards[0] as PanelOffer).taken.emit()
	assert_eq(got, [], "it flies")
	_layer._input(_esc())
	Motion.force_live = false
	FIXTURE.waits = &""
	assert_eq(got, ["GLUE"])
	assert_eq(_layer.current, &"hq", "the page stays open")
	assert_true(MotionSkip.opens_panel(_esc()))
	assert_true(_layer.tabs.is_in_group(MotionSkip.PANEL_STICKERS), "a tab is no press on what plays")
	for i in PanelTabs.IDS.size():
		assert_true(Rect2(Vector2.ZERO, PanelLayer.LOOK.tabs_at.size).encloses(_layer.tabs.tab_rect(i)), "whole, not cut by the edge")


func _esc() -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ESCAPE
	e.keycode = KEY_ESCAPE
	e.pressed = true
	return e


func _button(at: Vector2, down: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.position = at
	e.global_position = at
	e.pressed = down
	_layer._input(e)


func test_a_sticker_hangs_at_the_pointer_until_it_is_on_a_free_wedge() -> void:
	var got: Array = []
	_layer.picked.connect(func(of: StringName, at: Variant, id: String) -> void: got.append([of, at, id]))
	_layer.moved.connect(func(a: int, b: int) -> void: got.append([a, b]))
	var cards := _open_city(&"root")
	assert_eq(cards.size(), 3)
	var page := _layer.page() as HqPage
	var spot := func(i: int) -> Vector2: return page.wheel.global_position + page.wheel.sticker_at(i)
	for i in RootWheel.WEDGES:
		assert_eq(page.wheel.wedge_at(page.wheel.sticker_at(i)), i)
	(cards[1] as PanelOffer).taken.emit()
	assert_not_null(page.hand)
	assert_true(page.wheel.calling, "the free wedges call")
	_button(spot.call(0), true)
	assert_eq(got, [], "a wedge with a sticker refuses, cracked or not")
	assert_not_null(page.hand, "and it still hangs there")
	_layer._input(_esc())
	assert_null(page.hand, "Esc puts it back")
	assert_eq(_layer.current, &"hq", "and no more")
	(cards[1] as PanelOffer).taken.emit()
	_button(Vector2(640, 690), true)
	assert_null(page.hand, "a press beside the wheel puts it back")
	assert_eq(_layer.current, &"hq")
	(cards[1] as PanelOffer).taken.emit()
	_button(spot.call(4), false)
	assert_eq(got, [[&"root", 4, "GHOST"]], "let go over a wedge: it is there")
	got.clear()
	page._lift(page.facts.wedges[2]["sticker"], 2)
	_button(spot.call(1), true)
	assert_eq(got, [[2, 1]], "a sticker of the wheel goes anywhere: two change places")
	FIXTURE.waits = &""


func test_names_of_combos_are_said_only_once_landed() -> void:
	var f: PanelFacts = FIXTURE.read(&"city")
	f.combos = ["WIPEOUT"] as Array[String]
	for u: Dictionary in f.book.upgrades:
		for rank in range(1, 4):
			var words := f.known_words(f.book.card_words(u["id"], rank))
			for q: Dictionary in f.book.combos:
				if not f.combos.has(String(q["id"])):
					assert_false(words.contains(q["name"]), "%s: %s" % [u["id"], words])
			assert_false(words.contains("()") or words.contains("  "), words)
	assert_string_contains(f.known_words(f.book.card_words("GLUE", 1)), "FOAM or JAM (WIPEOUT) are")


func test_a_card_of_the_four_wedge_fight_comes_up_large_with_its_words() -> void:
	_place.mode = &"fight"
	_place.facts = FIXTURE.read
	_layer.open(&"crew")
	_layer.finish()
	await get_tree().process_frame
	var all := _layer.page().find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is BuffCard)
	assert_eq(all.size(), 7, "five in hand, two piles to come")
	for c: BuffCard in all:
		assert_true(SCREEN.encloses(c.get_global_rect()), c.card["name"])
	assert_eq(_layer.page().find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is ZineCard).size(), 0, "no other card")


func test_the_offer_in_the_hand_stays_lit_and_the_others_step_back() -> void:
	FIXTURE.waits = &"root"
	_layer.close_now()
	_place.mode = &"city"
	_place.facts = FIXTURE.read
	_layer.open(&"hq", &"root")
	_layer.finish()
	var page := _layer.page() as HqPage
	var all := page.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PanelOffer)
	(all[1] as PanelOffer).taken.emit()
	assert_true((all[1] as PanelOffer).lifted)
	assert_eq(all.map(func(o: PanelOffer) -> bool: return o.modulate.v < 1.0), [true, false, true])
	assert_eq(all.map(func(o: PanelOffer) -> float: return o.modulate.a), [1.0, 1.0, 1.0], "darker, not paler")
	page._put_back()
	assert_eq(all.map(func(o: PanelOffer) -> bool: return o.lifted or o.modulate.v < 1.0), [false, false, false])
	FIXTURE.waits = &""


func test_what_the_cell_took_lies_in_the_roster_as_tickets() -> void:
	var gs := BCampaignSession.new_campaign(2)
	gs.move("op:" + gs.c.cand[0].cls)
	gs.move("start")
	var who := gs.c.crew[0]
	var n := 0
	for id: String in ["A1", "B1", "C1"]:
		n += 1
		var s := gs.c.site(id)
		s["state"] = "claimed" if id != "B1" else "taken"
		s["claimedAt"] = n
		gs.crew_book.won_by[id] = who.id
	gs.c.doc_runs = 7
	var taken := TakenTicket.taken(gs)
	assert_eq(taken.map(func(f: Dictionary) -> String: return f["id"]), ["C1", "B1", "A1"], "the newest first")
	assert_eq(taken.map(func(f: Dictionary) -> bool: return f["ours"]), [true, false, true], "one they have back says so")
	for f in taken:
		assert_eq(f["cs"], who.cs.to_upper())
		assert_eq(f["name"], String((BCityPage.places()[CityCampaign.place_of(f["id"]).x] as Dictionary)["name"]).to_upper(), "called as on the city")
	var book := BRosterBook.new()
	add_child_autofree(book)
	book.setup(gs)
	assert_eq(book.find_children("Ticket_*", "", true, false).size(), 3)
	assert_eq(book.find_children("Untaken_*", "", true, false).size(), BRosterBook.DEEDS_FREE - 3)
	gs.c.stn_at[who.id] = "A1"
	assert_eq(book.where_words(who), "AT " + String(taken[2]["name"]), "and so is a post")
	assert_eq((book.find_child("Tally_NETRUNS", true, false) as TallyRow).count, 7)
	for k: String in ["GUNNER", "HACKER"]:
		gs.add_op(k, gs.roll_set(PackedStringArray([k]))[0])
	book.setup(gs)
	await wait_process_frames(2)
	assert_eq(book.find_children("Crew_*", "", true, false).size(), 3)
	assert_gt(book.find_children("Ticket_*", "", true, false).size(), 0, "with people on both pages they lie along the foot")
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	menu.put_taken(taken)
	assert_null(menu.find_child("MoreTaken", true, false), "all are there")
	var many: Array[Dictionary] = []
	for i in 7:
		many.append(taken[i % 3])
	var late := PauseMenu.new()
	add_child_autofree(late)
	late.put_taken(many)
	assert_eq((late.find_child("MoreTaken", true, false) as Label).text, "+3", "seven taken, four have room")
	await wait_process_frames(2)
	for t: Control in menu.find_children("Ticket_*", "", true, false):
		for b in menu._stickers:
			assert_false(t.get_global_rect().intersects(b.get_global_rect()), "%s lies on no sticker" % t.name)
