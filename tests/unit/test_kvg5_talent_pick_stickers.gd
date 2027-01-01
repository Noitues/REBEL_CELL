extends GutTest
## KVG5: the level-up talent pick on the NF32 tray stickers. The offer tiles carry one drawn sticker per talent of the entry, the
## chosen entry lies on the wheel at once, and no word of the page is cut.

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _panel(full := false) -> TalentPickPanel:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if bool(r.get("fw_only", false)):
			continue
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [],
		"offers": [[{"k": majors[0], "m": [minors[0], minors[1]], "ring": 0}]], "wheel": TalentWheel2.empty()}
	if full:  # three to choose from, and no room on the wheel
		rec["offers"] = [range(3).map(func(i: int) -> Dictionary: return {"k": majors[i], "m": [minors[0], minors[1]], "ring": 0})]
		var seg: Array = rec["wheel"]["seg"]
		for i in seg.size():
			seg[i] = minors[i % minors.size()]
	var host := Control.new()
	host.size = Vector2(1280.0, 720.0)
	add_child_autofree(host)
	var p: TalentPickPanel = TalentPickPanel.new().setup(K, rec, Callable(), 1)
	host.add_child(p)
	return p


func test_an_offer_tile_holds_one_sticker_per_talent() -> void:
	var p: TalentPickPanel = _panel()
	var t: TalentOfferTile = p.find_child("Offer_0", true, false) as TalentOfferTile
	assert_not_null(t)
	assert_eq(t.ids.size(), 3, "a MAJOR and two MINORs")
	assert_true(p.choice == 0 and t.on, "the chosen tile is lifted")


func test_a_locked_sticker_says_why_under_it() -> void:
	var fills := {}
	for use: BVerb.Use in [BVerb.Use.ACT, BVerb.Use.CHOOSE, BVerb.Use.WAY]:
		var s := BVerb.button("PATCH", use, use == BVerb.Use.WAY)
		add_child_autofree(s)
		await get_tree().process_frame
		fills[s.fill] = s.base_size
		assert_false(s.disabled)
		var was := s.size
		BVerb.lock(s, "$6 SHORT")
		await get_tree().process_frame
		assert_true(s.disabled)
		assert_eq(s.size, was, "the strip takes no room of the page's")
		var word := s.kit_body().grow(-s.vinyl.edge())
		assert_false(KitState.reason_rect(s.kit_body(), s.why).intersects(word), "the strip leaves the word alone")
		BVerb.lock(s, "")
		assert_true(not s.disabled and s.why == "")
	assert_eq(fills, {VerbSticker.Fill.PINK: 44.0, VerbSticker.Fill.YELLOW: 30.0, VerbSticker.Fill.WHITE: 18.0})



func test_with_a_full_wheel_every_verb_is_still_in_the_picture() -> void:
	var p := _panel(true)
	await get_tree().process_frame
	await get_tree().process_frame
	for n: String in ["InOrderSticker", "ConfirmSticker", "DiscardSticker", "LaterSticker"]:
		var b := p.find_child(n, true, false) as Control
		assert_not_null(b, n)
		if b != null:
			assert_true(Rect2(0, 0, 1280, 720).encloses(b.get_global_rect()), "%s %s" % [n, b.get_global_rect()])


func test_what_is_chosen_lies_on_the_wheel_and_can_be_confirmed() -> void:
	var p := _panel()
	assert_eq(p.find_children("PenCircle", "", true, false).size(), 1, "our pen goes round the chosen set")
	assert_ne(p.move_text(), "", "its free places are filled")
	assert_false((p.find_child("ConfirmSticker", true, false) as VerbSticker).disabled)
	assert_false((p.find_child("InOrderSticker", true, false) as Control).visible, "nothing is left to lay")
	p.wheel._drop(p.wheel.placed[1], TalentWheelHit.TRAY)
	assert_eq(p.move_text(), "", "one is lifted off again")
	assert_true((p.find_child("InOrderSticker", true, false) as Control).visible)
	var full := _panel(true)
	assert_eq(full.move_text(), "", "no room: the player says which ones go")
	assert_true((full.find_child("ConfirmSticker", true, false) as VerbSticker).disabled)


func test_the_words_of_every_talent_stand_on_the_page_whole() -> void:
	var p := _panel(true)
	assert_eq(p.find_children("*", "ScrollContainer", true, false).size(), 0)
	for id: String in TalentWheel2.cfg().w2_talents:
		p.tell(id)
		var words := p.find_child("TalentWords", true, false) as Label
		assert_true(p.words_high(words.text, words.get_theme_font_size("font_size")) <= words.size.y, id)
	p.tell("")
	assert_eq(p.told, String(p.entries()[0]["k"]), "no pointer: the chosen set's first")
	var tile := p.find_child("Offer_1", true, false) as TalentOfferTile
	var to := InputEventMouseMotion.new()
	to.position = tile._pos[2].get_center()
	tile._gui_input(to)
	assert_eq(p.told, tile.ids[2], "the one under the pointer")

