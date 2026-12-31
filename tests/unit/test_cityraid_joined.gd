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


func after_all() -> void:
	CityMeshes.of_session().close()  # its threads are done before the program ends
	await get_tree().process_frame


func _facts(heat: int, ours: Array[int], free: Array[int], at: int, lost: bool = false) -> CityViewModel:
	_campaign.heat = heat
	_campaign.ours = ours
	_campaign.free = free
	_campaign.crew = [{"sign": "DRIFT", "cls": "GUNNER", "site": at, "lost": lost}, {"sign": "HEX", "cls": "HACKER", "site": 0 if at != NONE else NONE}]
	return _campaign.model()


func _city(model: CityViewModel) -> CityView:
	var city := CityView.new(World.of_session())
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
	before.crew.append({"sign": "OZZY", "cls": "GUNNER", "site": NONE, "from": SITE})
	before.crew.append({"sign": "JUNO", "cls": "HACKER", "site": NONE, "from": WON})
	var city := _city(before)
	var board := RaidBoardView.new()
	add_child_autofree(board)
	board.size = city.size
	var raid := _model()
	board.open(raid, 0)
	CityMeshes.of_session().prepare_near("works", raid)
	var after := _facts(52, [0, 7], [1, 6], NONE, true)
	after.crew.append({"sign": "OZZY", "cls": "GUNNER", "site": NONE, "from": CityViewModel.HOME})
	after.crew.append({"sign": "JUNO", "cls": "HACKER", "site": NONE, "from": WON})
	after.health = 5
	after.scars.assign([SITE])
	var things := board.stage._place.get_children()
	var shader := (board.stage._mats["building"] as ShaderMaterial).shader
	var over := RaidOver.new()
	add_child_autofree(over)
	over.size = city.size
	watch_signals(over)
	Motion.force_live = true
	over.play(city, board, "works", before, after, {SITE: RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
	assert_true(over.motion_running())
	_hold_with_a_panel(over)
	assert_true(city.get_index() > board.get_index(), "the city's marks lie over the raid's picture")
	var held := over._path.at(0.0) as HeldPose
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(held.px), 1.0, "the first frame is the board's own")
	var lay := board.report.position
	var order := board._paper.position
	over.show_at(RaidOver.LOOK.papers.y * 0.5)
	assert_gt(board.report.position.y, lay.y, "the report is put away, not gone at once")
	assert_true(board.report.visible)
	assert_ne(board._paper.position, order, "and the panels with it")
	over.show_at(RaidOver.LOOK.papers.y)
	assert_false(board.report.visible)
	for c: Control in over._papers:
		assert_false(Rect2(c.position, c.size).intersects(Rect2(Vector2.ZERO, board.size)) and c.visible)
	over.show_at(RaidOver.LOOK.down + 0.01)
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(RaidOver.LOOK.near_px), 1.0)
	assert_true(SITE in city.marks.model.ours, "ours for one last moment")
	var pins := city.hand.pins
	assert_true(pins[2].visible)
	for at: float in [RaidOver.LOOK.down + 0.01, RaidOver.LOOK.dies.y]:
		over.show_at(at)
		assert_lt(pins[3].area().get_center().distance_to(city.stage.pixel(city.stage.at(WON)) + city.look.pin_at), 1.0, "a small photo stays at its place")
	assert_false(pins[2].visible, "there is none at a place that is lost")
	assert_eq(city.hand.photos[2].post, "", "and no sign of it on who started there")
	assert_ne(city.hand.photos[3].post, "")
	assert_false(SITE in city.marks.model.ours)
	assert_true(SITE in city.marks.model.gone)
	assert_almost_eq(city.stage._quarters[SITE].w, 0.0, 0.001, "dark, and no scar yet")
	over.show_at((RaidOver.LOOK.scar.x + RaidOver.LOOK.scar.y) * 0.5)
	assert_almost_eq(city.stage._quarters[SITE].w, 0.5, 0.01, "it comes while the camera goes up")
	over.show_at(over.seconds() - 0.001)
	assert_eq(city.stage._quarters[SITE].w, 1.0, "all of it before the city is given back")
	var rest := city.stage.pixel(city.stage.at(SITE))
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	over._input(press)
	assert_signal_emit_count(over, "ended", 1)
	assert_false(over.motion_running())
	assert_null((city.stage as World).raid, "the raid has left the World")
	for node in things:
		assert_eq(node.get_parent(), board.stage._view, "%s is the board's again" % node.name)
	assert_eq((board.stage._mats["building"] as ShaderMaterial).shader, shader)
	assert_eq(city.model, after)
	assert_eq(city.marks.health, 5)
	assert_false(board.visible)
	assert_true(city.stage.visible)
	assert_lt(city.stage.pixel(city.stage.at(SITE)).distance_to(rest), 1.0, "no jump at the end")


func test_the_city_tips_until_it_is_the_raids_table() -> void:
	var city := _city(_facts(44, [0, 6], [1, 7], NONE))
	var hand := RaidAtHandCity.new(city)
	add_child_autofree(hand)
	hand.size = city.size
	var raid := _model()
	hand.set_raid(_facts(52, [0, 6, 7], [1], 7), Vector2(1818, 2121), [SITE] as Array[int], [raid.path(raid.frames[0]["routes"][0])] as Array[PackedVector2Array],
		RaidPaper.new(RaidBoardView.LOOK.corporation, "CHROME GARAGE"))
	hand.play(true, 44, WON)
	CityMeshes.of_session().prepare_near("works", raid)
	var near := CityMeshes.of_session().borrow_near("works")
	var board := RaidBoardView.new()
	add_child_autofree(board)
	board.size = city.size
	board.open(raid, 0, false, [], near)
	var world := city.stage as World
	var site := world.at(SITE)
	var was := world.pixel(site)
	var there := board.stage.pixel(site)
	var pose := CityPose.of(board.stage.camera)
	var posts := RaidToPosts.new()
	add_child_autofree(posts)
	posts.size = city.size
	watch_signals(posts)
	Motion.force_live = true
	posts.play(hand, board, near, site)
	_hold_with_a_panel(posts)
	assert_eq(board.process_mode, Node.PROCESS_MODE_DISABLED, "the board's own switch is left alone")
	assert_lt(world.pixel(site).distance_to(was), 0.5, "it starts from the city's own picture")
	assert_eq((board.stage._meshes["building"] as Node).get_parent(), world.raid, "the raid stands in the one world")
	assert_null(board.stage.texture)
	posts.show_at(0.4)
	assert_eq(world.camera.ortho, board.stage.camera.ortho, "one camera")
	var line := Geometry2D.get_closest_point_to_segment(world.pixel(site), was, there)
	assert_lt(world.pixel(site).distance_to(line), 0.5, "the place goes straight across the screen")
	posts.complete_motion()
	assert_ne(WorldPanels.place().node, posts, "the flight is over")
	assert_signal_emit_count(posts, "ended", 1)
	assert_true(pose.same_as(world.shown()), "the board's own first picture")
	assert_eq(board.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(board.marks.modulate.a, 1.0)
	assert_false(city.visible)
	board.stage.push(Rect2(site - Vector2.ONE * 150.0, Vector2.ONE * 300.0), 1.0)
	assert_eq(world.camera.ortho, board.stage.camera.ortho, "the World follows the board down into the street")
	board.free()
	assert_null(world.raid, "a board that goes takes its raid with it")


## H in the middle of `flight`: it opens, the flight is not ended by it and is still there when the panel has closed.
func _hold_with_a_panel(flight: Node) -> void:
	assert_same(WorldPanels.place().node, flight)
	assert_eq(WorldPanels.place().mode, &"moving")
	var h := InputEventKey.new()
	h.keycode = KEY_H
	h.physical_keycode = KEY_H
	h.pressed = true
	get_viewport().push_input(h, true)
	assert_eq(WorldPanels.layer().current, &"hq")
	assert_true(get_tree().paused)
	WorldPanels.layer().close_now()
	assert_true(flight.motion_running(), "it goes on")


func test_from_the_house_the_way_back_starts_where_the_ending_stood() -> void:
	var before := _facts(52, [0, 7, 10], [], 7)
	var raid := RaidBoardModel.read(FIX + "raid_held.json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	var city := _city(before)
	var board := RaidBoardView.new()
	add_child_autofree(board)
	board.size = city.size
	board.open(raid, 0)
	board.show_frame(raid.frames.size() - 1, true)
	CityMeshes.of_session().prepare_near("held", raid)
	var got: Array[RaidOverRecord] = []
	board.left.connect(func(r: RaidOverRecord) -> void: got.append(r))
	board.leave_board()
	board.leave_now()
	assert_eq(got.size(), 1)
	var stood := CityPose.of(board.stage.camera)
	var mark: Dictionary = got[0].marks.back()
	var px := board.stage.pixel(mark["under"])
	var over := RaidOver.new()
	add_child_autofree(over)
	over.size = city.size
	Motion.force_live = true
	over.play(city, board, "held", before, before, {0: RaidOver.Mark.LOOP} as Dictionary[int, RaidOver.Mark], got[0].marks)
	assert_true(CityPose.of(board.stage.camera).same_as(stood), "the first frame is the board's last")
	assert_lt(city.stage.pixel(mark["under"]).distance_to(px), 1.0, "and the loop is where it was")
	assert_eq(city.marks.modulate.a, 0.0, "no coin in the street")
	var wide := 0.0
	for i in 20:
		over.show_at((RaidOver.LOOK.down + RaidOver.LOOK.up) * i / 19.0)
		assert_gt(board.stage.camera.ortho, wide - 0.001, "only ever up")
		wide = board.stage.camera.ortho
	assert_eq(board.stage.sunk().x, 0.0, "nothing of the street is left")
	over.complete_motion()
	assert_eq(city.marks.modulate.a, 1.0)
	assert_null((city.stage as World).raid)


## From the second raid on the way back is the same picture by picture, only faster: with the board's own going it stays under three seconds.
func test_a_later_raid_gives_the_city_back_sooner() -> void:
	var before := _facts(52, [0, 7, 10], [], 7)
	var raid := RaidBoardModel.read(FIX + "raid_held.json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	var city := _city(before)
	var board := RaidBoardView.new()
	add_child_autofree(board)
	board.size = city.size
	board.open(raid, 0)
	board.show_frame(raid.frames.size() - 1, true)
	CityMeshes.of_session().prepare_near("held", raid)
	var over := RaidOver.new()
	add_child_autofree(over)
	over.size = city.size
	Motion.force_live = true
	over.again = true
	over.play(city, board, "held", before, before, {0: RaidOver.Mark.LOOP} as Dictionary[int, RaidOver.Mark])
	over._process(0.01)
	assert_almost_eq(over._t, 0.01 * RaidOver.LOOK.pace_again, 0.0001)
	var longest := RaidOver.LOOK.home.y + RaidOver.LOOK.next + RaidOver.LOOK.ends_after
	assert_lt(longest / RaidOver.LOOK.pace_again + RaidBoardEndings.LOOK.leave_over, 2.7, "from above the raid, two on their way home")
	assert_lt((longest + RaidOver.LOOK.up) / RaidOver.LOOK.pace_again + RaidBoardEndings.LOOK.leave_panels, 2.7, "from the street of the raided house")
	over.complete_motion()
