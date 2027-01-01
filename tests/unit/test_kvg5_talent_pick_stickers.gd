extends GutTest
## KVG5: the level-up talent pick on the NF32 tray stickers. The offer tiles carry one drawn sticker per talent of the entry, and no verb
## sticker of the panel has its word covered by the disabled lock badge (CONFIRM is greyed until the placement is whole).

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


func test_no_verb_sticker_word_is_covered_by_the_lock_badge() -> void:
	var p: TalentPickPanel = _panel()
	await get_tree().process_frame
	await get_tree().process_frame
	var found: int = 0
	for n in p.find_children("*", "VerbSticker", true, false):
		var s: VerbSticker = n as VerbSticker
		if s.vinyl == null:
			continue
		found += 1
		s.disabled = true  # every verb of the panel may grey out: its lock badge must clear the word
		var v: VinylSticker = s.vinyl
		await get_tree().process_frame
		var body := Rect2(v.position + v.body_rect.position, v.body_rect.size)
		var badge: Vector2 = VerbSticker.lock_badge_at(body, func(y_rel: float) -> float: return VerbSticker.rounded_right_edge(body, v.corner_radius, y_rel))
		var badge_left: float = badge.x - KitState.BADGE_R - 1.0
		var blank: int = v.text.length() - v.text.rstrip(" ").length()  # trailing spaces are room, not letters
		var space_w: float = VinylSticker.art_font().get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(v.font_step)).x + VinylSticker.TRACK_PX
		var word_end: float = body.end.x - v.edge() - v.keyline() - float(blank) * space_w
		assert_gte(badge_left, word_end - 0.5, "%s: the lock badge clears the last letter (%s vs %s)" % [s.name, badge_left, word_end])
	assert_gte(found, 3, "IN ORDER, CONFIRM and LATER are all checked")


func test_with_a_full_wheel_every_verb_is_still_in_the_picture() -> void:
	var p := _panel(true)
	await get_tree().process_frame
	await get_tree().process_frame
	for n: String in ["InOrderSticker", "ConfirmSticker", "DiscardSticker", "LaterSticker"]:
		var b := p.find_child(n, true, false) as Control
		assert_not_null(b, n)
		if b != null:
			assert_true(Rect2(0, 0, 1280, 720).encloses(b.get_global_rect()), "%s %s" % [n, b.get_global_rect()])
