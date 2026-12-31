extends Control
## The whole game once round in the one `World`, without a loading screen or a cut: title, city, a run (street, rooms, street), the city, a raid, the city.
## Every page is the real one; the campaign is the city view's small one, the run a map of its own, the raid a recording. Not joined to the rules.
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/whole_loop.tscn -- --auto   (pressed by itself, for a film)
##   ... whole_loop.tscn                                                                            (by hand; in a room and in the raid any click goes on)
##   --from=title|city|run|raid: where it begins

## A part of the loop is reached (for the flow test).
signal reached(part: String)

const FIX := "res://tools/raid_board_lab/fixtures/"
const RAID := "raid_found"
const OURS := [0, 2, 3, 4, 5, 6, 7, 8, 11, 12]
const FREE := [1, 9]
## The place the run is at, the one the raid wants, who goes.
const WON := 7
const SITE := 6
const RUNNER := 1
const START := Vector2(1818, 2121)
const POSTS := {"DRIFT": ["GUNNER", 6], "HEX": ["HACKER", 8], "ROOK": ["SAPPER", 12], "FLINT": ["FIXER", 11]}
const HEAT := [44, 54]
## The run's rooms, and those that are played: a real run plays all of them.
const PLAYED := ["L1_0", "L2_1"]
const NEXT := {"": ["L1_0"], "L1_0": ["L2_0", "L2_1", "L2_2"], "L2_1": ["L3_0", "L3_1", "L3_2"]}
const THINKS := 0.9
## The last raid frame, its way to the site and the report (seconds).
const REPORT := 9.0

var campaign := CityLabCampaign.new()
var world := World.of_session()
var city: CityView
var auto := false
## Where it begins (`--from`).
var from := "title"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a == "--auto":
			auto = true
		elif a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	FrameWatch.start(get_tree())
	await get_tree().process_frame
	world.lend(self)
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	if from == "title":
		await _title()
	else:
		_open_city(from == "raid")
	if from != "raid":
		await _run()
	await _raid()
	print("LOOP DONE")
	came_to("DONE")
	if auto and get_tree().current_scene == self:
		await _wait(1.5)
		get_tree().quit()


# --- Title ------------------------------------------------------------------------------------

func _title() -> void:
	var title := (load("res://scenes/menu/title_scene.tscn") as PackedScene).instantiate() as Control
	_add(title)
	var stand: TitleCity = title.get("city")
	var before := _before()  # the campaign that is saved: its ground is what stays lit above
	stand._model = before
	world.set_places(before)
	stand.rest = _rest_of(before)
	var go: VerbSticker = (title.get("verbs") as Array[VerbSticker])[0]
	go.disabled = false  # there is a campaign to go on with
	for c in go.pressed.get_connections():
		go.pressed.disconnect(c["callable"])
	print("TITLE")
	came_to("TITLE")
	if auto:
		_after(2.0, go.pressed.emit)
	await go.pressed
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(title, "modulate:a", 0.0, 0.3)
	await CameraRun.start(self, stand.to_rest(), stand.show_from).ended
	_open_city(false)
	city.modulate.a = 0.0
	create_tween().tween_property(city, "modulate:a", 1.0, 0.25)
	title.queue_free()


# --- City -------------------------------------------------------------------------------------

func _open_city(after_run: bool) -> void:
	city = CityView.new(world)
	_add(city)
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, _after_run() if after_run else _before())


## The facts: `ours`, `free`; everybody at their post, or home; `taken`: who is lost.
func _facts(heat: int, hq: int, ours: Array, free: Array, home: bool, taken: String = "") -> CityViewModel:
	campaign.ours.assign(ours)
	campaign.free.assign(free)
	campaign.heat = heat
	campaign.crew.clear()
	for who: String in POSTS:
		campaign.crew.append({"sign": who, "cls": POSTS[who][0], "site": CityViewModel.NOWHERE if home else POSTS[who][1], "lost": who == taken})
	var m := campaign.model()
	m.health = hq
	return m


## Before the run: its place can still be taken, who will go is at home.
func _before() -> CityViewModel:
	var m := _facts(HEAT[0], 10, OURS.filter(func(id: int) -> bool: return id != WON), FREE + [WON], false)
	m.crew[RUNNER]["site"] = CityViewModel.NOWHERE
	return m


## The run is won: the place is ours, who made it stands there.
func _after_run() -> CityViewModel:
	var m := _facts(HEAT[1], 10, OURS, FREE, false)
	m.crew[RUNNER]["site"] = WON
	return m


# --- Run --------------------------------------------------------------------------------------

func _run() -> void:
	var graph: Dictionary = preload("res://tools/transition_lab/world_route_lab.gd").graph()
	var way := CityRunWay.new(city, world, func(_site: int) -> int: return 7)
	way.run_of = func(_site: int) -> Dictionary: return {"kinds": WorldRouteData.kinds_of(graph)}
	add_child(way)
	if auto:
		_choose()
	var site := int((await city.jack_in as Array)[0])
	print("JACK IN ", site)
	world.prepare_street(site, 7, WorldRouteData.kinds_of(graph))
	var data := WorldRouteData.of_graph(world, site, graph, "solace")
	assert(data.error == "", data.error)
	var route := WorldRouteView.new()
	route.modulate.a = 0.0
	var here := world.shown()
	add_child(route)
	route.setup(data, null, "", [], NEXT[""])
	var stand: WorldPose = data.decision_state("", NEXT[""])["stand"]
	world.show_from(here)
	route.process_mode = Node.PROCESS_MODE_DISABLED
	way.down(site, stand)
	await way.arrived
	print("STREET")
	came_to("STREET")
	route.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 3:  # its marks find their places first
		await get_tree().process_frame
	create_tween().tween_property(route, "modulate:a", 1.0, 0.3)
	var walked: Array = []
	for i in PLAYED.size():
		if auto:
			_after(THINKS, func() -> void: route.select(PLAYED[i]))
			_after(THINKS * 2.0, route.confirm)
		var room: String = await _confirmed(route)
		print("ROOM ", room)
		came_to("ROOM")
		walked.append(room)
		await _room(route, room, walked)
	await _wait(THINKS)
	create_tween().tween_property(route, "modulate:a", 0.0, 0.25)
	route.process_mode = Node.PROCESS_MODE_DISABLED
	var here_now := world.shown()
	while city.undo():  # what was chosen is done
		pass
	city.show_model(_before())  # what the way back shows until the news begins
	city.end_motion()
	world.show_from(here_now)
	way.up(_rest_of(city.model))
	await way.returned
	print("UP")
	came_to("UP")
	route.queue_free()
	way.queue_free()


## The city view's stand for `model`; asking for it moves the camera, which goes back to where it was.
func _rest_of(model: CityViewModel) -> WorldPose:
	var here := world.shown()
	var out := world.on_slant(world.rest(model))
	world.show_from(here)
	return out


func _choose() -> void:
	await _wait(1.3)
	city.pick_site(WON)
	await _wait(1.1)
	city.send_person(RUNNER)
	await _wait(1.3)
	city.go()


## By hand a click on a room is enough, as in a run.
func _confirmed(route: WorldRouteView) -> String:
	if not auto:
		route.node_selected.connect(func(_id: String) -> void: route.confirm.call_deferred(), CONNECT_ONE_SHOT)
	return await route.node_confirmed


## Into the room, what would be played there, and out to the next choice.
func _room(route: WorldRouteView, room: String, walked: Array) -> void:
	var r: Dictionary = route.data.rooms()[room]
	var into := RoomPassage.new()
	add_child(into)
	into.start(route, room, RoomPassage.way_in_of(String(r["kind"]), bool(r["elite"])))
	if into.playing:
		await into.ended
	await _wait(1.0)
	await _go_on()
	if String(r["kind"]) == RoomMaterial.FIGHT_KIND:
		route.win_room()
		while route.motion_running():
			await get_tree().process_frame
	var out := RoomPassage.new()
	out.page_due.connect(func() -> void:
		var next: Array = NEXT.get(room, [])
		route.set_run_state(room, walked, next, false)
		route.passage_find_street())
	add_child(out)
	out.start(route, room, RoomPassage.OUT)
	if out.playing:
		await out.ended


# --- Raid -------------------------------------------------------------------------------------

func _raid() -> void:
	var model := RaidBoardModel.read(FIX + RAID + ".json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	var called := String(model.data["name"])
	CityMeshes.of_session().prepare_near(called, model)
	var now := _after_run()
	var coming := RaidAtHandCity.new(city)
	_add(coming)
	coming.set_raid(now, START, [SITE] as Array[int], [model.path(model.frames[0]["routes"][0])] as Array[PackedVector2Array], _order(model))
	if auto:
		coming.ready_to_go.connect(func() -> void: _after(THINKS, coming.hand.verb.pressed.emit))
	print("RAID COMES")
	coming.play(true, HEAT[0], WON)
	await coming.to_the_posts
	print("TO THE POSTS")
	came_to("RAID")
	var board := RaidBoardView.new()
	_add(board)
	var opening := RaidBoardOpening.new()
	opening.from_city = true
	board.join(opening)
	var near := CityMeshes.of_session().borrow_near(called)
	board.open(model, 0, false, [], near)
	var posts := RaidToPosts.new()
	_add(posts)
	var said := {}
	board.played_out.connect(func() -> void: said["out"] = true, CONNECT_ONE_SHOT)
	posts.play(coming, board, near, city.stage.at(SITE))
	await posts.ended
	while not said.has("out"):  # it may have come during the flight
		await get_tree().process_frame
	for i in range(1, model.frames.size()):
		await _next(board)
		print("STEP ", i)
		board.show_frame(i)
		if model.frames[i]["phase"] == "done":
			break
		await board.played_out
	await _next(board, REPORT)
	print("RAID OVER")
	came_to("OVER")
	coming.let_go(_after_run())
	var before := city.model
	var after := _facts(HEAT[1], 5, OURS.filter(func(id: int) -> bool: return id != SITE), FREE + [SITE], true, "DRIFT")
	var over := RaidOver.new()
	_add(over)
	over.play(city, board, called, before, after, {SITE: RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
	await over.ended
	board.queue_free()


func _next(board: RaidBoardView, seconds: float = THINKS) -> void:
	if auto:
		_after(seconds, board.go_pressed.emit)
	await board.go_pressed


func _order(model: RaidBoardModel) -> RaidPaper:
	var paper := RaidPaper.new(RaidBoardView.LOOK.corporation, model.data["targets"][0]["name"])
	paper.custom_minimum_size = Vector2(RaidBoardView.PAPER_W, 0)
	paper.add_row("FROM", model.data["start"])
	var column := RaidBoardColumn.new(RaidBoardView.LOOK)
	paper.body.add_child(column)
	column.show_units(model.frames[0]["units"], 0)
	return paper


# --- Small things -----------------------------------------------------------------------------

func _add(c: Control) -> void:
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


signal _clicked


func _input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		_clicked.emit()


## In a room: by hand a click, for a film at once.
func _go_on() -> void:
	if not auto:
		await _clicked


func came_to(part: String) -> void:
	FrameWatch.part(part)
	reached.emit(part)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(what)
