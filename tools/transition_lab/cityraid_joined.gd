extends Control
## F1, F7 and F6 on the real screens: CityView and RaidBoardView, as the game will join them (docs/storyboards/transitions). The campaign is the small one of
## the city view's lab, the raids are recordings. Between F1 and F6 stands the board;
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/cityraid_joined.tscn -- --edge=F1|F2|F7|F6|F6b
##   ... cityraid_joined.tscn -- --out=<dir> --stills=F1:0.0,F6:1.2      (single frames)
##   ... cityraid_joined.tscn -- --edge=loop      (by hand: F7, TO THE POSTS, the raid's last frame, NEXT, F6, the city)
##   ... cityraid_joined.tscn -- --edge=auto      (the same, pressed by itself, for a film)
##   ... cityraid_joined.tscn -- --edge=opens      (F7, TO THE POSTS, and the board's own opening goes on from there)

const FIX := "res://tools/raid_board_lab/fixtures/"
const HOLD := 0.7
const OURS := [0, 2, 3, 4, 5, 6, 7, 8, 11, 12]
const FREE := [1, 9]
const SITE := 6
const WON := 7
const START := Vector2(1818, 2121)
const POSTS := {"DRIFT": ["GUNNER", 6], "HEX": ["HACKER", 8], "ROOK": ["SAPPER", 12], "FLINT": ["FIXER", 11]}

var campaign := CityLabCampaign.new()
var city: CityView
var board: RaidBoardView
var coming: RaidAtHandCity
var over: RaidOver
var posts: RaidToPosts
var _edge := ""
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	if arg.has("stills"):
		var now := ""
		for s: String in (arg["stills"] as String).split(","):
			var q := s.split(":")
			if q[0] != now:
				_clear()
				_set_up(q[0])
				now = q[0]
			_show(q[0], float(q[1]))
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png((arg["out"] as String).path_join("%s_%s.png" % [q[0], q[1]]))
		get_tree().quit()
		return
	_edge = arg.get("edge", "loop")
	if _edge in ["loop", "auto", "opens"]:
		_loop()
		return
	_set_up(_edge)
	_show(_edge, 0.0)


func _process(delta: float) -> void:
	if _edge in ["", "loop", "auto", "opens"]:
		return
	_show(_edge, _t)
	_t += delta
	if _t > _long(_edge) + HOLD:
		print("DONE ", _long(_edge))
		get_tree().quit()


func _long(edge: String) -> float:
	return over.seconds() if edge.begins_with("F6") else posts.seconds() if edge == "F2" else coming.hand.seconds()


func _show(edge: String, t: float) -> void:
	if edge == "F2":
		posts.show_at(minf(t, posts.seconds()))
	elif not edge.begins_with("F6"):
		coming.hand.show_at(minf(t, coming.hand.seconds()))
	elif t < over.seconds():
		over.show_at(t)
	elif over.visible:
		over.close()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _add(c: Control) -> void:
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The facts: `ours`, `free`; everybody at their post, or home (`taken`: who is lost).
func _facts(heat: int, hq: int, ours: Array, free: Array, home: bool, taken: String = "", fires: Array = []) -> CityViewModel:
	campaign.ours.assign(ours)
	campaign.free.assign(free)
	campaign.heat = heat
	campaign.crew.clear()
	for who: String in POSTS:
		campaign.crew.append({"sign": who, "cls": POSTS[who][0], "site": CityViewModel.NOWHERE if home else POSTS[who][1], "lost": who == taken})
	var m := campaign.model()
	m.health = hq
	m.fires.assign(fires)
	return m


func _set_up(edge: String) -> void:
	city = CityView.new(World.of_session())
	_add(city)
	if edge.begins_with("F6"):
		var burned := edge == "F6b"
		var before := _facts(52, 10, OURS, FREE, false)
		before.free.clear()
		city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, before)
		var model := _raid("raid_works")
		_board(model, 0)
		var ours := OURS.filter(func(id: int) -> bool: return id != SITE)
		var after := _facts(52, 10 if burned else 7, ours, FREE + [SITE], true, "" if burned else "DRIFT", [SITE] if burned else [])
		over = RaidOver.new()
		_add(over)
		over.open(city, board, String(model.data["name"]), before, after, {SITE: RaidOver.Mark.LOOP if burned else RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
		return
	var run := edge == "F7"
	var ours: Array = OURS.filter(func(id: int) -> bool: return id != WON) if run else OURS
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, _facts(44, 10, ours, FREE + [WON] if run else FREE, false))
	coming = RaidAtHandCity.new(city)
	_add(coming)
	var model := _raid("raid_works")
	var now := _facts(52, 10, OURS, FREE, false)
	if run:
		now.crew[1]["site"] = WON  # HEX made the run
	coming.set_raid(now, START, [SITE] as Array[int], [model.path(model.frames[0]["routes"][0])] as Array[PackedVector2Array], _order(model))
	coming.prepare(44, WON if run else CityViewModel.NOWHERE)
	coming.hand.set_plan(true, run)
	if edge == "F2":
		coming.hand.show_at(coming.hand.seconds())
		_board(model, 0)
		posts = RaidToPosts.new()
		_add(posts)
		posts.open(coming, board, CityMeshes.of_session().borrow_near(String(model.data["name"])), city.stage.at(SITE))


func _raid(id: String) -> RaidBoardModel:
	return RaidBoardModel.read(FIX + id + ".json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))


func _board(model: RaidBoardModel, at: int) -> void:
	board = RaidBoardView.new()
	_add(board)
	var opening := RaidBoardOpening.new()
	board.join(opening)
	board.event.force = RaidBoardEvent.Length.LATER
	opening.from_city = at == 0
	CityMeshes.of_session().prepare_near(String(model.data["name"]), model)
	board.open(model, at, false, [], CityMeshes.of_session().borrow_near(String(model.data["name"])))


func _order(model: RaidBoardModel) -> RaidPaper:
	var paper := RaidPaper.new(RaidBoardView.LOOK.corporation, model.data["targets"][0]["name"])
	paper.custom_minimum_size = Vector2(RaidBoardView.PAPER_W, 0)
	paper.add_row("FROM", model.data["start"])
	var column := RaidBoardColumn.new(RaidBoardView.LOOK)
	paper.body.add_child(column)
	column.show_units(model.frames[0]["units"], 0)
	return paper


## All of it by hand, once round.
func _loop() -> void:
	_set_up("F7")
	if _edge != "loop":
		coming.ready_to_go.connect(func() -> void: _after(0.8, coming.hand.verb.pressed.emit))
	coming.play(true, 44, WON)
	await coming.to_the_posts
	var opens := _edge == "opens"
	var model := _raid("raid_works" if opens else "raid_found")
	var over_at := model.frames.find_custom(func(f: Dictionary) -> bool: return f["phase"] == "done")  # their report comes with it
	_board(model, 0 if opens else over_at - 1)
	posts = RaidToPosts.new()
	_add(posts)
	posts.play(coming, board, CityMeshes.of_session().borrow_near(String(model.data["name"])), city.stage.at(SITE))
	await posts.ended
	if opens:
		await board.played_out
		_after(1.0, get_tree().quit)
		return
	await get_tree().create_timer(1.0).timeout
	board.show_frame(over_at)
	if _edge == "auto":
		board.report.told_all.connect(func() -> void: _after(1.0, board.go_pressed.emit), CONNECT_ONE_SHOT)
	await board.go_pressed
	board.stage.push(Rect2(Vector2.ZERO, Vector2.ONE * 1000.0), 0.0)  # the endings will leave it over the map
	coming.let_go(_facts(52, 10, OURS, FREE, false))
	var before := city.model
	var after := _facts(52, 5, OURS.filter(func(id: int) -> bool: return id != SITE), FREE + [SITE], true, "DRIFT")
	over = RaidOver.new()
	_add(over)
	over.play(city, board, String(model.data["name"]), before, after, {SITE: RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
	await over.ended
	board.queue_free()
	print("THE CITY IS YOURS, held: ", city.process_mode == Node.PROCESS_MODE_DISABLED, ", places to take: ", city.model.places())
	if _edge == "auto":
		_after(1.0, get_tree().quit)


func _after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(what)
