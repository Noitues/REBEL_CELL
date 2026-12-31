extends GutTest
## SC1 flow test (CP-001.1: one flow test per screen): the three HQ workshop screens (Recruit, Weapons + roster, Talents
## + dossier) and the map's STAY / GO advance stickers, driven through BGame and the on-screen controls on seeded
## Campaign B sessions. Each screen opens from its map door, shows its states, sends only the rules' moves, greys a
## refused primary with the rules' reason before the press (preview == result: the refusal sent anyway comes back with
## the same code), fits 1280 x 720 at text 1.0, and closes with ESC.

const SCENE := "res://scenes/b/b_game.tscn"
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const Gen := preload("res://tests/unit/test_street_generator.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const VIEW := Rect2(0, 0, 1280, 720)

var game: BGame = null


func before_each() -> void:
	game = add_child_autofree(load(SCENE).instantiate())


func after_each() -> void:
	BView.free_buried()


func _map_game(p_seed: int) -> void:
	game.new_campaign(p_seed)
	var g: BCampaignSession = game.gs
	game.apply_intent("op:" + g.cr.op_classes[0])
	game.apply_intent("op:" + g.cr.op_classes[1])
	assert_true(bool(game.apply_intent("start")["ok"]), "the class pick starts the campaign")
	assert_eq(g.c.screen, BCampaignState.SCREEN_MAP)


func _use(g: BCampaignSession) -> void:
	game.gs = g
	game.refresh()


func _door(n: String) -> BWorkshopScreen:
	var b: Button = game.view.find_child(n, true, false)
	assert_not_null(b, "the map's %s door" % n)
	b.pressed.emit()
	return game.overlay as BWorkshopScreen


## The sticker that sends `m` now (null when the screen shows none).
func _sticker(s: BWorkshopScreen, m: String) -> Button:
	var b: Variant = s.buttons.get(m)
	return b as Button if b is Button and is_instance_valid(b) else null


## Preview == result: the refused sticker's rule code is the code the session answers when the move is sent anyway.
func _refused_like_preview(s: BWorkshopScreen, m: String, why: Dictionary) -> void:
	var b: Button = _sticker(s, m)
	assert_not_null(b, "a control for %s" % m)
	assert_true(b.disabled, "%s greys before the press" % m)
	var r: Dictionary = game.apply_intent(m)
	assert_false(bool(r["ok"]), "%s is refused" % m)
	assert_eq(String(r.get("why", "")), String(why.get("why", "")), "%s: preview %s, result %s" % [m, why, r])
	assert_eq(String(r.get("rule", "")), String(why.get("rule", "")), "%s: the same rule" % m)


func _inside(c: Control, what: String) -> void:
	assert_true(VIEW.encloses(c.get_global_rect()), "%s inside 1280 x 720: %s" % [what, str(c.get_global_rect())])


func test_no_recruit_tab_or_empty_offer_from_the_hq() -> void:
	# M11HQ (HQ9): recruiting reaches the player only as the netrun-complete reward; the HQ has no RECRUIT tab or door
	_map_game(4)
	var crew: Button = game.view.find_child("DoorCrew", true, false)
	assert_not_null(crew, "the map's CREW door")
	crew.pressed.emit()
	assert_true(game.overlay is BHqScreen, "CREW opens the HQ crew panel (sell / bench live there)")
	assert_null(game.overlay.find_child("Door_RECRUIT", true, false), "no RECRUIT door on the HQ")
	assert_eq(BWorkshopScreen.TABS, [BWorkshopScreen.TAB_WEAPONS, BWorkshopScreen.TAB_DOSSIER] as Array[String], "the workshop tabs: WEAPONS and the DOSSIER")
	game.open_workshop(BWorkshopScreen.TAB_WEAPONS)
	var ws := game.overlay as BWorkshopScreen
	assert_null(ws.find_child("Tab_RECRUIT", true, false), "no RECRUIT tab")
	assert_null(ws.find_child("Tab_TALENTS", true, false), "the TALENTS tab is the DOSSIER now")
	var door: Button = ws.find_child("Door_CREW", true, false)
	door.pressed.emit()
	assert_true(game.overlay is BHqScreen, "the workshop's CREW door leads to the HQ too")
	game.open_workshop("recruit")
	assert_false(game.overlay.find_child("EmptyBoard", true, false) != null, "no empty-offer board from a stale tab id")
	assert_null(game.overlay.find_child("EmptyStamp", true, false), "no NO OFFER stamp anywhere")
	# the one DOSSIER: the HQ's ARCHIVE door and the workshop's DOSSIER tab open the same screen
	game.open_workshop(BWorkshopScreen.TAB_WEAPONS)
	(game.overlay.find_child("Tab_DOSSIER", true, false) as Button).pressed.emit()
	assert_true(game.overlay is BDossierScreen, "the DOSSIER tab opens the archive book")


func test_weapons_buy_sold_slot_and_merge_words() -> void:
	_map_game(4)
	var g: BCampaignSession = game.gs
	var s := _door("DoorMarket") as BWeaponsScreen
	assert_not_null(s, "MARKET opens the Weapons screen")
	var S: Dictionary = s.shown_station()
	assert_false(S.is_empty(), "the HQ station has an armory")
	assert_eq(String(S["id"]), BCampaignArmory.HQ)
	var chip: Button = s.find_child("Station_HQ", true, false)
	assert_not_null(chip, "the STASH chip")
	assert_eq(chip.text, tr("STASH"), "the HQ station's stock is the STASH (designer 2026-11-16)")
	assert_eq(s.kind, BCampaignArmory.KIND_W, "a weapon offer is picked first")
	var sticker: FwWeaponCard = s.find_child("Offer_*", true, false) as FwWeaponCard
	assert_not_null(sticker, "WS1: each offer is a die-cut sticker card (kind silhouette, glyph, family chip with its rarity pips)")
	assert_ne(String(sticker.shown()["kind"]), "", "WS1: the sticker has its kit kind")
	assert_gt(int(sticker.shown()["pips"]), 0, "WS1: the chip carries the rarity pips")
	assert_false(BHqLook.missing_glyphs(g.RK).has("weapon:RAIL"), "RAIL has a pictogram in the raid look's set")
	assert_eq(BHqLook.missing_glyphs(g.RK), [] as Array[String], "SC3b (art/glyphs-hq): every weapon and device has its pictogram")
	var o: BOperativeState = s.buyer_op(S)
	var m: String = "arm:w:HQ:%d@%d" % [s.index, o.id]
	g.c.credits = 0
	s.refresh()
	_refused_like_preview(s, m, g.armory.why(BCampaignArmory.KIND_W, "HQ", s.index, o.id))
	g.c.credits = 999
	s = game.overlay as BWeaponsScreen
	s.refresh()
	await get_tree().process_frame
	_inside(_sticker(s, m), "BUY")
	var k0: int = o.keep.size()
	_sticker(s, m).pressed.emit()
	s = game.overlay as BWeaponsScreen
	assert_false(s.note_refused, "bought: %s" % s.note)
	assert_true(o.keep.size() == k0 + 1 or not g.merge.on(), "the weapon goes to the buyer's slots or locker")
	# the same offer again: sold, greyed with the rules' reason
	assert_true(s.select_move(m), "the sold card can still be picked")
	_refused_like_preview(s, m, g.armory.why(BCampaignArmory.KIND_W, "HQ", s.index, o.id))
	# +SLOT: the workshop's weapon slot, preview == result
	s = game.overlay as BWeaponsScreen
	var sm: String = "ws:slot:%d" % o.id
	var sb: Button = _sticker(s, sm)
	assert_not_null(sb, "+SLOT on the buyer's row")
	var sw: Dictionary = g.ws_why("slot", str(o.id))
	var r: Dictionary = game.apply_intent(sm)
	assert_eq(bool(r["ok"]), sw.is_empty(), "+SLOT: preview %s, result %s" % [sw, r])
	# merges: every chip on the roster is a legal merge now
	s = game.overlay as BWeaponsScreen
	for mv in s.buttons.keys():
		if String(mv).begins_with("lmerge:"):
			assert_true(g.merge.why(int(String(mv).get_slice(":", 1)), String(mv).get_slice(":", 2), int(String(mv).get_slice(":", 3))).is_empty(),
				"%s is legal" % mv)
	# a device offer goes to the STASH's stock
	for i in (g.armory.offers("HQ")["d"] as Array).size():
		assert_true(s.select_move("arm:d:HQ:%d" % i))
		s = game.overlay as BWeaponsScreen
		assert_not_null(_sticker(s, "arm:d:HQ:%d" % i), "BUY for device %d" % i)
		break
	# the DEFENSE door opens the HQ upgrades
	(s.find_child("Door_DEFENSE", true, false) as Button).pressed.emit()
	assert_true(game.overlay is BHqScreen, "DEFENSE opens the HQ upgrades")


func test_talents_dossier_and_a_pick_at_the_aftermath() -> void:
	_map_game(4)
	var g0: BCampaignSession = game.gs
	game.open_workshop(BWorkshopScreen.TAB_TALENTS)
	var s := game.overlay as BTalentsScreen
	assert_not_null(s, "the Talents screen")
	var o0: BOperativeState = s.shown_op()
	assert_eq(s.find_child("LevelUp", true, false) != null, not o0.offers.is_empty(), "LEVEL UP shows only with a pick waiting")
	var expect: int = 0
	for k in g0.RK.talents:
		var td: BTalentData = g0.RK.talents[k]
		if td.class_id == "" or td.class_id.to_upper() == o0.cls.to_upper():
			expect += 1
	var shown: int = 0
	for n in s.find_child("Dossier", true, false).get_children():
		if String(n.name).begins_with("Entry_"):
			shown += 1
	assert_eq(shown, expect, "the dossier lists every talent the operative could get")
	# a pick waiting at a raid's aftermath (golden seed 2)
	var found: bool = false
	for rec in Golden.raids_of(FILE):
		if not rec.has("after"):
			continue  # v47: a raid record that ends without an aftermath (the route fell)
		var rp: Dictionary = Golden.replay(FILE, [], int(rec["after"]["at"]) + 1)
		var g: BCampaignSession = rp["session"]
		if g.c.screen != BCampaignState.SCREEN_AFTER:
			continue
		for o in g.c.crew:
			if o.offers.is_empty():
				continue
			_use(g)
			game.open_workshop(BWorkshopScreen.TAB_TALENTS)
			s = game.overlay as BTalentsScreen
			var m: String = "talent:%d@0" % o.id
			assert_true(s.select_move(m), "the offer is picked")
			assert_not_null(s.find_child("LevelUp", true, false), "LEVEL UP: PICK 1")
			var b: Button = _sticker(s, m)
			assert_not_null(b, "TAKE")
			assert_false(b.disabled, "TAKE is live at the aftermath")
			await get_tree().process_frame
			_inside(b, "TAKE")
			var t0: int = o.tal.size() + o.traits.size()
			b.pressed.emit()
			assert_gt(o.tal.size() + o.traits.size(), t0, "the operative gains the talent")
			found = true
			break
		if found:
			break
	if not found:
		pending("no golden aftermath of %s leaves a talent offer" % FILE)


func test_take_on_the_map_says_aftermath() -> void:
	_map_game(4)
	var o: BOperativeState = game.gs.c.crew[0]
	o.offers = [[{"k": String(game.gs.RK.talents.keys()[0])}]]
	game.open_workshop(BWorkshopScreen.TAB_TALENTS)
	var s := game.overlay as BTalentsScreen
	assert_true(s.select_move("talent:%d@0" % o.id))
	var b: Button = _sticker(s, "talent:%d@0" % o.id)
	assert_not_null(b, "TAKE drawn with a pick waiting")
	assert_true(b.disabled, "TAKE greys on the map")
	var why: Label = s.find_child("Why_" + b.name, true, false)
	assert_not_null(why, "the reason under it")
	assert_true(why.text.contains("aftermath"), "the reason in words: %s" % why.text)
	var r: Dictionary = game.apply_intent("talent:%d@0" % o.id)
	assert_false(bool(r["ok"]), "the rules refuse it on the map too")


func _advance_session() -> BCampaignSession:
	var moves: Array = Gen.read_json(GOLDEN.path_join(FILE))["moves"]
	var at: int = moves.find("advance:yes")
	assert_gt(at, 0, "the golden advances")
	var g: BCampaignSession = Golden.replay(FILE, [], at)["session"]
	assert_false(g.c.adv.is_empty(), "an advance choice is open")
	return g


func test_stay_and_go_stickers() -> void:
	var g: BCampaignSession = _advance_session()
	_use(g)
	var v: Control = game.view
	var go: Button = v.find_child("Move_advance_yes", true, false)
	var stay: Button = v.find_child("Move_advance_no", true, false)
	assert_not_null(stay, "STAY over the operative's station")
	assert_true(stay.text.begins_with("BACK TO "), stay.text)
	var gw: Dictionary = v.call("go_why")
	assert_eq(go != null, gw.is_empty(), "GO only when the rules take it")
	await get_tree().process_frame
	_inside(stay, "STAY")
	var st_id: String = g.c.station_of(int(g.c.adv["op"]))
	var box: Rect2 = (v.get("_rects") as Dictionary).get("_home" if st_id == BCampaignState.HQ else st_id, Rect2())
	if box.has_area():
		var sites: Control = v.get("_sites")
		var gbox := Rect2(sites.global_position + box.position, box.size)
		var sc: Vector2 = stay.get_global_rect().get_center()
		assert_true(sc.y >= gbox.position.y and sc.y <= gbox.end.y, "A-157: STAY stands beside its station, not above it (clear of the END ring)")
		assert_false(stay.get_global_rect().intersects(gbox), "A-157: STAY does not cover its station's box")
	assert_not_null(v.find_child("Dispatch", true, false), "the dispatch line")
	var panel: Control = v.find_child("SitePanel", true, false)
	assert_not_null(panel, "A-152: the site panel with the two options")
	if panel != null:
		_inside(panel, "SitePanel")
		assert_not_null(panel.find_child("OptionStay", true, false), "the STAY option")
		assert_false(panel.get_global_rect().intersects(stay.get_global_rect()), "the tags stand clear of the panel")
	if go != null:
		_inside(go, "GO")
		assert_eq(go.text, "MOVE IN", "the city's word for it")
		assert_ne(go.get_global_rect().get_center(), stay.get_global_rect().get_center(), "GO and STAY over two places")
		var op: int = int(g.c.adv["op"])
		var site: String = String(g.c.adv["site"])
		go.pressed.emit()
		assert_true(g.c.adv.is_empty(), "the choice is made")
		assert_eq(g.c.station_of(op), site, "GO moves the operative up to the site just taken")
	var g2: BCampaignSession = _advance_session()
	_use(g2)
	var op2: int = int(g2.c.adv["op"])
	var st0: String = g2.c.station_of(op2)
	(game.view.find_child("Move_advance_no", true, false) as Button).pressed.emit()
	assert_true(g2.c.adv.is_empty(), "STAY makes the choice")
	assert_eq(g2.c.station_of(op2), st0, "STAY holds the original station")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
