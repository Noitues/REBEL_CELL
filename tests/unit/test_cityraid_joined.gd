extends GutTest
## F1, F7 and F6 on the real city view and raid board (docs/storyboards/transitions): one flow each way. Tier fast.

const FIX := "res://tools/raid_board_lab/fixtures/"
const SITE := 6
const WON := 7
const NONE := CityViewModel.NOWHERE

var _campaign: CityLabCampaign


func before_each() -> void:
	_campaign = CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)


func after_each() -> void:
	Motion.force_live = false


func _facts(heat: int, ours: Array[int], free: Array[int], at: int, lost: bool = false) -> CityViewModel:
	_campaign.heat = heat
	_campaign.ours = ours
	_campaign.free = free
	_campaign.crew = [{"sign": "DRIFT", "cls": "GUNNER", "site": at, "lost": lost}, {"sign": "HEX", "cls": "HACKER", "site": 0 if at != NONE else NONE}]
	return _campaign.model()


func _city(model: CityViewModel) -> CityView:
	var city := CityView.new()
	add_child_autofree(city)
	city.size = Vector2(1280, 720)
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, model)
	return city


func _model() -> RaidBoardModel:
	return RaidBoardModel.read(FIX + "raid_works.json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))


func test_a_run_brings_the_raid_to_hand_and_the_city_waits() -> void:
	var city := _city(_facts(44, [0, 6], [1, 7], NONE))
	var now := _facts(52, [0, 6, 7], [1], WON)
	var hand := RaidAtHandCity.new(city)
	add_child_autofree(hand)
	hand.size = city.size
	watch_signals(hand)
	hand.set_raid(now, Vector2(1818, 2121), [SITE] as Array[int], [] as Array[PackedVector2Array], RaidPaper.new(RaidBoardView.LOOK.corporation, "CHROME GARAGE"))
	hand.play(true, 44, WON)
	assert_signal_emit_count(hand, "ready_to_go", 1, "headless: the end at once")
	assert_eq(city.line.heat, 52.0)
	assert_true(city.line.due)
	assert_eq(city.marks.model.places().size(), 0, "nothing can be taken while a raid is at hand")
	assert_true(WON in city.marks.model.ours)
	var room := Rect2(Vector2.ZERO, city.size)
	assert_true(room.has_point(city.stage.pixel(Vector2(1818, 2121))), "where they come from is in the picture")
	assert_true(room.has_point(city.stage.pixel(city.stage.at(SITE)) + Vector2(0, city.look.raid_room.y)), "and the name of what they want")
	assert_eq(city.process_mode, Node.PROCESS_MODE_INHERIT, "the player can buy and look")
	assert_eq(city.marks.hit, NONE, "ring and line are drawn once, by the raid")
	var stands := city.stage.pixel(city.stage.at(SITE))
	city.show_market(true)
	assert_true(city.choice.market)
	city.show_market(false)
	city.end_motion()
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(stands), 1.0, "the picture stays under their line")
	hand.prepare(44, WON)
	hand.hand.show_at(RaidAtHandView.LOOK.won_takes)
	var at := city.stage.pixel(city.stage.at(WON))
	assert_lt(at.distance_to(RaidAtHandView.LOOK.near_px), 1.0, "near what was won")
	hand.hand.verb.pressed.emit()
	assert_signal_emit_count(hand, "to_the_posts", 1)
	hand.let_go(now)
	assert_eq(city.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_false(city.news)


func test_the_raid_over_gives_the_city_back_whole() -> void:
	var before := _facts(52, [0, 6, 7], [], SITE)
	var city := _city(before)
	var board := RaidBoardView.new()
	add_child_autofree(board)
	board.size = city.size
	var raid := _model()
	board.open(raid, 0)
	CityMeshes.of_session().prepare_near("works", raid)
	var after := _facts(52, [0, 7], [1, 6], NONE, true)
	after.health = 5
	var kept := {}
	for node: Node in [city.stage._view.get_node("Mass"), city.stage._smoke, city.stage.tower]:
		kept[node] = String(node.name)
	var shader := (city.stage._view.get_node("Mass") as MeshInstance3D).material_override.get("shader") as Shader
	var over := RaidOver.new()
	add_child_autofree(over)
	over.size = city.size
	watch_signals(over)
	Motion.force_live = true
	over.play(city, board, "works", before, after, {SITE: RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
	assert_true(over.motion_running())
	assert_true(city.get_index() > board.get_index(), "the city's marks lie over the raid's picture")
	var held := over._path.at(0.0) as HeldPose
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(held.px), 1.0, "the first frame is the board's own")
	over.show_at(RaidOver.LOOK.down + 0.01)
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(RaidOver.LOOK.near_px), 1.0)
	assert_true(SITE in city.marks.model.ours, "ours for one last moment")
	over.show_at(RaidOver.LOOK.dies.y)
	assert_false(SITE in city.marks.model.ours)
	assert_true(SITE in city.marks.model.gone)
	over.show_at(over.seconds() - 0.001)
	var rest := city.stage.pixel(city.stage.at(SITE))
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	over._input(press)
	assert_signal_emit_count(over, "ended", 1)
	assert_false(over.motion_running())
	for node: Node in kept:
		assert_eq(node.get_parent(), city.stage._view, "%s is the city's again" % kept[node])
	for key: String in ["Mass", "Soil", "Road"]:
		assert_not_null(city.stage._view.get_node_or_null(key), "%s is found by its name" % key)
	assert_eq((city.stage._view.get_node("Mass") as MeshInstance3D).material_override.get("shader"), shader)
	assert_eq(city.model, after)
	assert_eq(city.marks.health, 5)
	assert_false(board.visible)
	assert_true(city.stage.visible)
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(rest), 1.0, "no jump at the end")
