extends Control
## A whole run through a street of the World in the real game (`BGame`, `BStage`), room after room as a player goes, for Movie Maker: a line for every thing that
## happens (its second in the film), and for every way in and out how long it takes and how long the camera stood still in it. The street is the first of the
## seeds from --seed on whose first netrun has a way through a fight, an event, a shop and an elite. User args: --seed=<n>; --rooms=<n>: only so many rooms;
## --lose=<n>: the fight of that room is lost (the dev move); --hold=<s>: how long the player looks at each page (1.2); --dry=1: only finds the street;
## --shots=<dir>: a picture without anything on it of every choice, its overview, each room at its window and as the camera stands in it, and its page. Dev tool.

const GAME := preload("res://scenes/b/b_game.tscn")
const KINDS: Array[String] = [StreetNodeState.T_FIGHT, StreetNodeState.T_EVENT, StreetNodeState.T_SHOP, StreetNodeState.T_ELITE]
const SEEDS := 60

var _args := {}
var _game: BGame
var _pilot := BJumpDriver.new()
var _path: Array[int] = []
var _now := 0.0
var _way := ""  # what is under way
var _from := 0.0
var _stood := 0.0
var _stood_long := 0.0
var _stood_now := 0.0
var _page_at := -1.0
var _eye := Transform3D()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	AudioDirector.muted = true
	BJumpDriver.enable()
	RunWorld.forced = true
	if not _find(int(_args.get("seed", "1"))):
		print("WALK no street with all kinds")
		get_tree().quit(1)
		return
	if _args.has("dry"):
		get_tree().quit()
		return
	_game = GAME.instantiate()
	_game.autosave = false
	add_child(_game)
	_game.gs = _pilot.gs
	_game.stage.page_due.connect(func() -> void:
		_page_at = _now
		_mark("page"))
	_game.refresh()
	while _game.stage.view == null or not _game.stage.is_ready():
		await get_tree().process_frame
	await _rest()
	await _walk()
	print("WALK done")
	get_tree().quit()


func _process(delta: float) -> void:
	_now += delta
	if _way == "" or _game == null or _game.stage.view == null:
		return
	var eye := World.of_session()._eye.global_transform
	if eye.is_equal_approx(_eye):
		_stood += delta
		_stood_now += delta
		_stood_long = maxf(_stood_long, _stood_now)
	else:
		_stood_now = 0.0
	_eye = eye


## The first campaign from `at` on whose first netrun has a way through every kind of room; it stands before its first choice then.
func _find(at: int) -> bool:
	for n in SEEDS:
		_pilot.gs = BCampaignSession.new_campaign(at + n, null, null, Callable(), true, "")
		for i in BJumpDriver.MAX_MOVES:
			if _pilot.gs.c.screen == BCampaignState.SCREEN_NETRUN:
				break
			_pilot.gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
		var st := _pilot.gs.c.street
		_path = _way_through(st, st.next_nodes(), [])
		if not _path.is_empty():
			print("WALK seed %d, %d rooms: %s" % [at + n, st.depth, _path.map(func(id: int) -> String: return st.node(id).type)])
			return true
	return false


func _way_through(st: StreetState, next: Array, so_far: Array[int]) -> Array[int]:
	if next.is_empty():
		var seen := so_far.map(func(id: int) -> String: return st.node(id).type)
		return so_far if KINDS.all(func(k: String) -> bool: return k in seen) else ([] as Array[int])
	for n: StreetNodeState in next:
		var on := so_far.duplicate()
		on.append(n.id)
		var was := st.pos
		st.pos = n.id
		var out := _way_through(st, st.next_nodes() if n.layer < st.depth else [], on)
		st.pos = was
		if not out.is_empty():
			return out
	return []


func _walk() -> void:
	var hold := float(_args.get("hold", "1.2"))
	await _wait(1.0)
	for i in mini(_path.size(), int(_args.get("rooms", "99"))):
		var kind := _game.gs.c.street.node(_path[i]).type
		_mark("choice before room %d (%s)" % [i + 1, kind])
		_game.stage.view.select(str(_path[i]))
		if _args.has("shots"):
			_game.stage.view.select("")
			await _wait(0.6)
			await _shot("%d_choice" % (i + 1))
			_game.stage.view.set_base_view(StreetRouteRules.View.OVERVIEW)
			await _wait(2.6)
			await _shot("%d_overview" % (i + 1))
			_game.stage.view.set_base_view(StreetRouteRules.View.DECISION)
			await _wait(2.6)
			_game.stage.view.select(str(_path[i]))
		await _wait(0.6)
		_begin("%d %s in" % [i + 1, kind])
		_game.stage.view.select(str(_path[i]))
		if _args.has("shots"):
			for at: float in [0.5, 1.0]:
				await _wait(at - (_now - _from))
				if _game.stage.moving():
					await _shot("%d_%s_%03d" % [i + 1, kind, roundi(at * 100.0)])
		await _rest()
		_end()
		await _wait(hold)
		if _args.has("shots"):
			await _shot("%d_%s_page" % [i + 1, kind])
		while _game.gs != null and _game.gs.c.screen != BCampaignState.SCREEN_NETRUN:
			var screen := _game.gs.c.screen
			if not screen in BCampaignSession.STREET_SCREENS:
				_mark("the run is over: %s" % screen)
				await _wait(3.0)
				return
			var move := _pilot.next_move(BJumpDriver.NETRUN_BOSS)
			if move == BJumpDriver.DEV_WIN and int(_args.get("lose", "0")) == i + 1:
				move = BJumpDriver.DEV_LOSE
			_begin("%d %s %s" % [i + 1, kind, move])
			_game.apply_intent(move)
			await _rest()
			_end("-> " + _game.gs.c.screen)
			await _wait(hold)


func _begin(what: String) -> void:
	_way = what
	_from = _now
	_stood = 0.0
	_stood_long = 0.0
	_stood_now = 0.0
	_page_at = -1.0
	_mark("begins " + what)


func _end(more: String = "") -> void:
	print("WALK WAY | %s %s | %.2f | page %s | stood %.2f, longest %.2f" % [_way, more, _now - _from, "%.2f" % (_page_at - _from) if _page_at >= 0.0 else "-", _stood, _stood_long])
	_way = ""


## Until no way into a room or out of it is running.
func _rest() -> void:
	for i in 3:
		await get_tree().process_frame
	while _game.stage.moving() or _game.stage.opening != null and _game.stage.opening.playing:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(as_name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_args["shots"])
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args["shots"], as_name])
	print("WALK draws %s %d" % [as_name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _mark(what: String) -> void:
	print("WALK %.2f %s" % [_now, what])
