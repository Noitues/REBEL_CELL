extends GutTest
## SC1 flow test (CP-001.1: one flow test per screen): the HQ's doors, the archive and the map's STAY / GO advance stickers, driven through BGame and the on-screen controls on seeded
## Campaign B sessions.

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


func _inside(c: Control, what: String) -> void:
	assert_true(VIEW.encloses(c.get_global_rect()), "%s inside 1280 x 720: %s" % [what, str(c.get_global_rect())])


func test_no_recruit_tab_or_empty_offer_from_the_hq() -> void:
	# M11HQ (HQ9): recruiting reaches the player only as the netrun-complete reward; the HQ has no RECRUIT tab or door
	_map_game(4)
	var crew: Button = game.view.find_child("DoorCrew", true, false)
	assert_not_null(crew, "the map's CREW door")
	crew.pressed.emit()
	assert_true(game.overlay is HqTable, "CREW opens HQ (its ROSTER sells and benches)")
	assert_null(game.overlay.find_child("Door_RECRUIT", true, false), "no RECRUIT door on the HQ")
	game.open_workshop("recruit")
	assert_true(game.overlay is BDossierScreen, "a stale tab id opens the archive book")
	assert_null(game.overlay.find_child("EmptyStamp", true, false), "no NO OFFER stamp anywhere")
	(game.overlay as BWorkshopScreen).tab_requested.emit(BWorkshopScreen.TAB_WEAPONS)
	assert_true(game.overlay is HqTable, "MARKET leads to the ARMORY of HQ")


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
