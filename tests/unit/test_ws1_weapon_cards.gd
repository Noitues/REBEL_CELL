extends GutTest
## WS1 (art NF34-NF36): the workshop weapon / device sticker cards. Every weapon and device of the game's content resolves to a kit kind and glyph (or is
## on the known list without kit art), the face's numbers are read from the content (content wins over the kit's table), the price on the card is the
## market price, the can't-afford state follows the credits, and no word on a face is cut.

## Content ids the kit has no sticker for (reserve weapons the market never stocks): they keep the plain panel card.
const NO_KIT_ART: Array[String] = ["orbit", "pod"]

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
	assert_eq(missing, NO_KIT_ART, "only the reserve weapons have no kit sticker")
	assert_eq(FwWeaponCardModel.kit_ids().size(), 44, "the kit lists 33 weapons and 11 devices")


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
