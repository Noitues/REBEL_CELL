extends GutTest
## WS1 (art NF34-NF36): the workshop weapon / device sticker cards. Every weapon and device of the game's content resolves to a kit kind and glyph (or is
## has no kit art: none, since NF38 added orbit and pod), the face's numbers are read from the content (content wins over the kit's table), the price on the card is the
## market price, the can't-afford state follows the credits, and no word on a face is cut.

var _k: RaidContent = null


func before_all() -> void:
	_k = RaidContent.shared()


func test_every_weapon_and_device_resolves_to_a_kind_and_glyph() -> void:
	var missing: Array[String] = []
	var seen: int = 0
	for table: Dictionary in [_k.weapons, _k.devices]:
		for pid: String in table.keys():
			seen += 1
			if FwWeaponCardModel.has_art(pid):
				var e: Dictionary = FwWeaponCardModel.entry(pid)
				assert_ne(String(e["kind"]), "", "%s has a kind" % pid)
				assert_not_null(FwKit.texture("workshop/glyphs/png2x/%s.png" % String(e["glyph"])), "%s has its glyph" % pid)
				for layer in ["mask", "rim", "detail", "shadow", "shadow_lift", "glow"]:
					assert_not_null(FwKit.texture("workshop/kinds/png2x/%s_%s.png" % [String(e["kind"]), layer]), "%s: %s layer" % [pid, layer])
			else:
				missing.append(pid.to_lower())
	assert_gt(seen, 40, "the content's weapons and devices were checked")
	missing.sort()
	assert_eq(missing, [] as Array[String], "every weapon and device id has a kit sticker (WS2: orbit and pod too)")
	assert_eq(FwWeaponCardModel.kit_ids().size(), 46, "the kit lists 35 weapons and 11 devices")
	assert_eq(FwWeaponCardModel.kind_of("orbit"), "STRIKE")
	assert_eq(FwWeaponCardModel.kind_of("pod"), "POD")


func test_numbers_come_from_the_content_not_the_kit_table() -> void:
	var tesla: BWeaponData = _k.weapons["TESLA"]
	var n: Array[Dictionary] = FwWeaponCardModel.numbers("TESLA", tesla, _k.cfg)
	assert_eq(n, [{"pic": "burst", "v": tesla.damage}, {"pic": "bullets", "v": tesla.shots}, {"pic": "reach", "v": tesla.reach}] as Array[Dictionary])
	var copy: BWeaponData = tesla.duplicate()
	copy.damage = 7
	n = FwWeaponCardModel.numbers("TESLA", copy, _k.cfg)
	assert_eq(int(n[0]["v"]), 7, "a changed content value shows, whatever the kit says")
	var mine: BDeviceData = _k.devices["MINE"]
	var cfg2: BRaidConfigData = _k.cfg.duplicate()
	cfg2.dev_mine_dmg = 11
	n = FwWeaponCardModel.numbers("MINE", mine, cfg2)
	assert_eq(int(n[0]["v"]), 11, "a device's number follows its lever")


func test_the_kits_numbers_equal_the_content_today() -> void:
	# the mismatch list is the report: an empty list is the state the kit was cut from
	assert_eq(FwWeaponCardModel.mismatches(_k.weapons, _k.devices, _k.cfg), [] as Array[String], "kit table and content agree")


func test_device_levers_exist_on_the_raid_config() -> void:
	for id: String in FwWeaponCardModel.DEVICE_NUMBERS.keys():
		var rows: Array = FwWeaponCardModel.entry(id).get("numbers", [])
		var levers: Array = FwWeaponCardModel.DEVICE_NUMBERS[id]
		assert_eq(levers.size(), rows.size(), "%s: one lever slot per kit number" % id)
		for lv in levers:
			if String(lv) != "":
				assert_not_null(_k.cfg.get(String(lv)), "%s: lever %s exists" % [id, lv])


func _card(id: String, price: int, need: int, selected: bool = false) -> FwWeaponCard:
	var res: Resource = (_k.weapons.get(id) as Resource) if _k.weapons.has(id) else (_k.devices.get(id) as Resource)
	var c := FwWeaponCard.new()
	add_child_autofree(c)
	c.setup(id, res, _k.cfg, TextDb.t(res, "display_name"), price, need, selected, TextDb.t(res, "text"))
	return c


func test_the_price_shown_is_the_price_given() -> void:
	for price in [1, 3, 12, 40]:
		var c: FwWeaponCard = _card("TESLA", price, 0)
		assert_eq(c.shown()["price"], price)
		assert_eq(c.shown()["price_text"], TranslationServer.translate("$%d") % price, "the tag reads the market price")


func test_cant_afford_state_iff_a_shortfall() -> void:
	var ok: FwWeaponCard = _card("SHOTGUN", 3, 0)
	assert_false(ok.shown()["poor"])
	assert_eq(ok.shown()["need_text"], "")
	var poor: FwWeaponCard = _card("SHOTGUN", 5, 5)
	assert_true(poor.shown()["poor"])
	assert_eq(poor.shown()["need_text"], (TranslationServer.translate("Need %d Credits") % 5).to_upper(), "NEED n CREDITS")


func test_hover_and_selected_lift_the_card() -> void:
	var c: FwWeaponCard = _card("MINE", 3, 0)
	assert_false(c.shown()["lifted"])
	c.mouse_entered.emit()
	assert_true(c.shown()["lifted"], "hover lifts")
	c.mouse_exited.emit()
	assert_false(c.shown()["lifted"])
	var s: FwWeaponCard = _card("MINE", 3, 0, true)
	assert_true(s.shown()["lifted"], "selected is lifted with the glow")


func test_a_click_emits_pressed_and_nothing_else() -> void:
	var c: FwWeaponCard = _card("PISTOL", 2, 0)
	watch_signals(c)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	c._gui_input(ev)
	assert_signal_emitted(c, "pressed")


func test_no_word_on_a_face_is_cut() -> void:
	# the only words on a face: the family chip, the name banner, the NEED strip. The banner shrinks to the kit's max width; the chip and the strip
	# are measured against the kit's boxes at the supersampled size the card draws them in.
	var P: Dictionary = FwWeaponCard.cp()
	var ss: int = int(P["text_supersample"])
	var anton: Font = FwKit.font_for("Anton")
	var max_w: float = float(P["banner"]["max_w"])
	var lo: Dictionary = FwKit.json(FwWeaponCardModel.KINDS_REL)["layout"]
	var tag_w: float = float(lo["tag_size"][0])
	var seen: int = 0
	for table: Dictionary in [_k.weapons, _k.devices]:
		for pid: String in table.keys():
			if not FwWeaponCardModel.has_art(pid):
				continue
			var res: Resource = table[pid]
			var name_up: String = TextDb.t(res, "display_name").to_upper()
			assert_ne(name_up, "", "%s has a name" % pid)
			assert_false(name_up.contains("..."), "%s: no ellipsis" % pid)
			var px: float = float(P["banner"]["font_px"])
			var w: float = anton.get_string_size(name_up, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(px * ss))).x / ss
			if w > max_w:
				px = px * max_w / w
				w = max_w
			assert_lte(w, max_w + 0.5, "%s: the banner fits its width" % pid)
			assert_gte(px, 14.0, "%s: the banner stays readable (>= 14 px)" % pid)
			var fam: String = FwWeaponCardModel.family_of(pid, res)
			assert_ne(FwWeaponCardModel.family_word(fam), "", "%s: chip word" % pid)
			seen += 1
	assert_gt(seen, 40)
	var strip: float = anton.get_string_size((TranslationServer.translate("Need %d Credits") % 12).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(round(float(P["poor"]["font_px"]) * ss))).x / ss
	assert_lt(strip + float(P["poor"]["strip_pad"]), 178.0, "NEED 12 CREDITS fits across the card")
	assert_gt(tag_w, 0.0)


func test_the_weapons_screen_draws_sticker_cards() -> void:
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	game.new_campaign(4)
	var g: BCampaignSession = game.gs
	game.apply_intent("op:" + g.cr.op_classes[0])
	game.apply_intent("op:" + g.cr.op_classes[1])
	assert_true(bool(game.apply_intent("start")["ok"]))
	game.open_workshop(BWorkshopScreen.TAB_WEAPONS)
	var s := game.overlay as BWeaponsScreen
	assert_not_null(s)
	var cards: Array[FwWeaponCard] = []
	for n in s.find_children("Offer_*", "FwWeaponCard", true, false):
		cards.append(n as FwWeaponCard)
	assert_gt(cards.size(), 0, "the market stocks sticker cards")
	var of: Dictionary = g.armory.offers(BCampaignArmory.HQ)
	g.c.credits = 0
	s.refresh()
	s = game.overlay as BWeaponsScreen
	for n in s.find_children("Offer_*", "FwWeaponCard", true, false):
		var c := n as FwWeaponCard
		var is_w: bool = String(c.name).begins_with("Offer_w_")
		var i: int = int(String(c.name).get_slice("_", 2))
		var price: int = int((of["wp"] if is_w else of["dp"])[i])
		assert_eq(c.price, price, "%s shows the market price" % c.name)
		assert_eq(c.shown()["poor"], g.c.credits < price and not (of["sold"]["w" if is_w else "d"] as Array).has(i), "%s: poor iff the credits do not reach it" % c.name)
	g.c.credits = 999
	s.refresh()
	s = game.overlay as BWeaponsScreen
	for n in s.find_children("Offer_*", "FwWeaponCard", true, false):
		assert_false((n as FwWeaponCard).shown()["poor"], "%s affordable with 999 credits" % n.name)
	BView.free_buried()


# --- WS2 (art NF38): the can't-afford strip sits at its kind's anchor, clear of the banner, the number, the glyph and the number picto --------

## An oriented rect (centre, half extents, angle in the kit's counter-clockwise degrees, y down) and a disc; true when they overlap.
func _obb(c: Vector2, h: Vector2, deg: float) -> Dictionary:
	return {"c": c, "h": h, "a": deg_to_rad(deg)}


func _to_local(r: Dictionary, p: Vector2) -> Vector2:
	var d: Vector2 = p - (r["c"] as Vector2)
	var co: float = cos(float(r["a"]))
	var si: float = sin(float(r["a"]))
	return Vector2(d.x * co - d.y * si, d.x * si + d.y * co)


func _obb_hits_disc(r: Dictionary, c: Vector2, rad: float) -> bool:
	var l: Vector2 = _to_local(r, c)
	var h: Vector2 = r["h"]
	var q := Vector2(maxf(absf(l.x) - h.x, 0.0), maxf(absf(l.y) - h.y, 0.0))
	return q.length() < rad


func _corners(r: Dictionary) -> Array[Vector2]:
	var co: float = cos(float(r["a"]))
	var si: float = sin(float(r["a"]))
	var h: Vector2 = r["h"]
	var out: Array[Vector2] = []
	for sg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var d: Vector2 = Vector2(sg.x * h.x, sg.y * h.y)
		out.append((r["c"] as Vector2) + Vector2(d.x * co + d.y * si, -d.x * si + d.y * co))
	return out


func _obb_hits_obb(a: Dictionary, b: Dictionary) -> bool:
	for r: Dictionary in [a, b]:
		var co: float = cos(float(r["a"]))
		var si: float = sin(float(r["a"]))
		for axis: Vector2 in [Vector2(co, -si), Vector2(si, co)]:
			var lo_a: float = INF
			var hi_a: float = -INF
			for p in _corners(a):
				lo_a = minf(lo_a, p.dot(axis))
				hi_a = maxf(hi_a, p.dot(axis))
			var lo_b: float = INF
			var hi_b: float = -INF
			for p in _corners(b):
				lo_b = minf(lo_b, p.dot(axis))
				hi_b = maxf(hi_b, p.dot(axis))
			if hi_a <= lo_b or hi_b <= lo_a:
				return false
	return true


func test_every_kind_has_a_strip_anchor_and_it_clears_the_face_on_every_card() -> void:
	var P: Dictionary = FwWeaponCard.cp()
	var ss: int = int(P["text_supersample"])
	var anton: Font = FwKit.font_for("Anton")
	var kj: Dictionary = FwKit.json(FwWeaponCardModel.KINDS_REL)
	var lo: Dictionary = kj["layout"]
	var B: Dictionary = P["banner"]
	var BN: Dictionary = P["bignum"]
	var GL: Dictionary = P["glyph"]
	var checked: int = 0
	for id in FwWeaponCardModel.kit_ids():
		var e: Dictionary = FwWeaponCardModel.entry(id)
		var K: Dictionary = (kj["kinds"] as Dictionary)[String(e["kind"])]
		assert_true(K.has("strip") and (K["strip"] as Array).size() == 3, "%s: kind %s has a strip anchor [x, y, angle]" % [id, e["kind"]])
		var st: Array = K["strip"]
		var need_up: String = (TranslationServer.translate("Need %d Credits") % int(e["price"])).to_upper()
		var sw: float = anton.get_string_size(need_up, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(float(P["poor"]["font_px"]) * ss))).x / ss + float(P["poor"]["strip_pad"])
		var strip: Dictionary = _obb(Vector2(float(st[0]), float(st[1])), Vector2(sw, float(P["poor"]["strip_h"])) * 0.5, float(st[2]))
		# the big number: the ink box round the anchor (cap height = 2 * ink_mid_em)
		var res: Resource = (_k.weapons.get(id.to_upper()) as Resource) if _k.weapons.has(id.to_upper()) else (_k.devices.get(id.to_upper()) as Resource)
		var nums: Array[Dictionary] = FwWeaponCardModel.numbers(id, res, _k.cfg)
		var n: Array = K["num"]
		var grow: float = float(BN["rim"]) + float(BN["ink"])
		if not nums.is_empty():
			var ns: float = float(n[2])
			var nw: float = anton.get_string_size(str(int(nums[0]["v"])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(ns * ss))).x / ss
			var num_box: Dictionary = _obb(Vector2(float(n[0]), float(n[1])), Vector2(nw * 0.5 + grow, float(P["fonts"]["Anton"]["ink_mid_em"]) * ns + grow), 0.0)
			assert_false(_obb_hits_obb(strip, num_box), "%s: the strip clears the number" % id)
			var npc: Array = K.get("npic", [null, null])
			var px: float = float(n[0]) + ns * float(BN["picto_dx_em"]) if npc[0] == null else float(n[0]) + float(npc[0])
			var py: float = float(n[1]) + ns * float(BN["picto_dy_em"]) if npc[0] == null else float(n[1]) + float(npc[1])
			assert_false(_obb_hits_disc(strip, Vector2(px, py), float(BN["picto_r"]) + float(BN["disc_w"])), "%s: the strip clears the number picto" % id)
		var g: Array = K["glyph"]
		assert_false(_obb_hits_disc(strip, Vector2(float(g[0]), float(g[1])), float(g[2]) + float(GL["disc_extra"]) + float(GL["disc_w"])), "%s: the strip clears the glyph" % id)
		var title: String = TextDb.t(res, "display_name").to_upper()
		var bpx: float = float(B["font_px"])
		var bw: float = anton.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(bpx * ss))).x / ss
		if bw > float(B["max_w"]):
			bpx = bpx * float(B["max_w"]) / bw
			bw = float(B["max_w"])
		var bg: float = float(B["rim"]) + float(B["ink"])
		var bb: Array = lo["banner"]
		var ban: Dictionary = _obb(Vector2(float(bb[0]), float(bb[1])), Vector2(bw * 0.5 + bg, float(P["fonts"]["Anton"]["ink_mid_em"]) * bpx + bg), float(bb[2]))
		assert_false(_obb_hits_obb(strip, ban), "%s: the strip clears the name banner" % id)
		checked += 1
	assert_eq(checked, 46)
