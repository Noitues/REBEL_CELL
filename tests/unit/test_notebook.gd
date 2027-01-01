extends GutTest
## The notebook HQ and CREW are spreads of: how it opens, turns and shuts, where talents have their places, and what is told of an offer.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")

var _host: Control


func before_each() -> void:
	_host = Control.new()
	add_child(_host)


func after_each() -> void:
	FIXTURE.waits = &""
	Motion.force_live = false
	_host.free()


func _page(page: PanelSheet, mode: StringName) -> PanelSheet:
	_host.add_child(page)
	page.fill(mode, FIXTURE.read(mode))
	return page


func _lies_open(p: PanelSheet) -> bool:
	return p.first.visible and p.rest.visible and p.first.scale == Vector2.ONE and p.rest.scale == Vector2.ONE and p.edge.visible and not p.shut.visible


func test_the_book_is_thrown_on_opens_turns_and_shuts() -> void:
	var look := PanelLayer.LOOK
	var hq := _page(HqPage.new(), &"run")
	hq.arrive(0.0, look)
	assert_true(hq.shut.visible and not hq.first.visible and not hq.rest.visible, "it comes shut")
	assert_ne(hq.shut.position.y, NotebookKit.look.book.position.y)
	hq.arrive(NotebookKit.look.lands_at, look)
	assert_eq(hq.shut.scale, Vector2.ONE, "it lies on the right half")
	hq.arrive(1.0, look)
	assert_true(_lies_open(hq))
	var crew := _page(CrewPage.new(), &"run")
	for onward: bool in [true, false]:
		PanelSheet.turn_over(hq, crew, 0.25, onward)
		assert_eq([crew.first.visible, crew.rest.visible], [not onward, onward], "the page below lies there already")
		var turning := hq.rest if onward else hq.first
		assert_lt(turning.scale.x, 1.0)
		PanelSheet.turn_over(hq, crew, 1.0, onward)
		assert_true(_lies_open(crew))
	crew.go(NotebookKit.look.shut_by, look)
	assert_true(crew.shut.visible and not crew.first.visible, "shut")
	crew.go(1.0, look)
	assert_eq(crew.shut.modulate.a, 0.0, "and gone")


func test_a_leaf_and_another_person_move_and_a_press_ends_it() -> void:
	Motion.force_live = true
	var crew := _page(CrewPage.new(), &"run") as CrewPage
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	crew.choose(&"flint")
	assert_true(crew.ends(press), "the press is for the photos")
	var photo: Dictionary = crew._spots[&"flint"]
	assert_eq((photo["node"] as Control).scale, Vector2.ONE, "large, where it belongs")
	assert_almost_eq((photo["node"] as Control).get_global_transform() * ((photo["node"] as Control).size * 0.5), (photo["rect"] as Rect2).get_center(), Vector2.ONE)
	crew.turn_to(CrewPage.LOST)
	assert_true(crew.ends(press), "and for the leaf")
	assert_eq(crew._turning, [])
	assert_true(_lies_open(crew))
	var hq := _page(HqPage.new(), &"run")
	for leaf: int in [HqPage.RAID, HqPage.OURS]:
		hq.turn_to(leaf)
		assert_eq([hq.first.scale, hq._turning[0].visible], [Vector2.ONE, false], "the cover stays")
		assert_true(hq.ends(press) and _lies_open(hq))


func test_a_talent_has_its_place_by_its_level() -> void:
	var core := {"name": "A", "says": "", "sign": {"of": "talent", "id": "W_DEADSHOT"}, "size": PanelTalentWheel.CORE}
	var major := core.merged({"size": PanelTalentWheel.MAJOR}, true)
	var minor := core.merged({"size": PanelTalentWheel.MINOR}, true)
	for q: Array in [
		[[], [], [[0, 0]]],
		[[core], [[0, 0]], [[1, 0], [2, 0], [3, 0]]],
		[[core, major, minor, minor], [[0, 0], [1, 0], [3, 0], [2, 0]], [[1, 1], [2, 1], [3, 1]]],
		[[core, major, minor, minor, major, minor, minor, major, minor, minor], [[0, 0], [1, 0], [1, 1], [1, 2], [3, 0], [2, 0], [3, 1], [2, 1], [3, 2], [2, 2]], []],
	]:
		var w := PanelTalentWheel.new(q[0], true, 100.0)
		assert_eq(w.filled().map(func(f: Array) -> Array: return f.slice(1)), q[1])
		assert_eq(w.opens(), q[2], "the next level's places")
		w.open = false
		assert_eq(w.opens(), [])
		w.free()


func test_every_talent_has_one_family() -> void:
	var look := NotebookKit.look
	var talents: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE.FACTS))["talents"]
	for list: String in ["changes_the_signature_card_level_2", "majors", "minors"]:
		for t: Dictionary in talents[list]:
			var id := StringName(String(t["id"]))
			assert_true(look.family_of.has(id) != look.family_proposed.has(id), "%s: in one of the two tables" % id)
			assert_true(look.families.has(look.family(id)), "%s has a colour" % id)


func test_an_offer_whose_words_do_not_fit_tells_them_all_under_the_pointer() -> void:
	FIXTURE.waits = &"talent"
	var facts := FIXTURE.read(&"city")
	facts.choice["offers"][0]["says"] = "word ".repeat(90)
	var page := CrewPage.new()
	_host.add_child(page)
	page.chosen = &"flint"
	page.fill(&"city", facts)
	var all := page.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PanelOffer)
	assert_eq(all.size(), 3)
	(all[0] as PanelOffer).mouse_entered.emit()
	assert_true(page.lens.visible, "the long one")
	(all[0] as PanelOffer).mouse_exited.emit()
	(all[1] as PanelOffer).mouse_entered.emit()
	assert_false(page.lens.visible, "the short one is read where it lies")
	for r in 2:
		assert_true(Rect2(Vector2.ZERO, PanelOffer.SIZE).grow(16).encloses(PanelOffer.small_rect(r)))
