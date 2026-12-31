extends Node
## Art lane B (transitions v6): captures the netrun street camera's moves in the real game flow on the campaign's own city (a
## seeded campaign played by the flow driver through the views' intents): the node zoom in and out, T2 (the clicked room: the
## camera into the combat pose, the other walls down), the room's screen over the combat pose, T4 won (the move back, the walls
## redissolve) and T4 lost (a fight lost by ending turns: the move back, the others redissolve, the lost room's wall goes up),
## each at `--fps` frames a second of its own clock (BStreetMotion.hold + seek: every frame is the move's state at that time),
## into <out>/<kind>/f_NNN.png, plus <out>/<kind>_end.png (the screen the move lands on). Prints MOTIONCAP lines. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 2400 -- --resolution 1920x1080 \
##       res://tools/b_capture/street_motion_capture.tscn -- --out=<dir> [--seed=7] [--fps=30]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 6000
const CITY_WAIT_CAP := 3000
const SETTLE := 60
## Frames rendered per captured time (the dress rebuilt on the moved camera, the cut pushed).
const PER_SHOT := 3

var _out := "user://street_motion"
var _seed := 7
var _fps := 30.0
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--fps="):
			_fps = float(a.trim_prefix("--fps="))
	DirAccess.make_dir_recursive_absolute(_out)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = _out.path_join(file)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	get_viewport().get_texture().get_image().save_png(path)


## The street view once its city is drawn and the zoom from the city has landed.
func _street_view() -> Control:
	var v: Control = game.view if game.view != null and game.view.has_method("can_dock") else null
	if v == null:
		return null
	for i in CITY_WAIT_CAP:
		if bool(v.call("city_built")) and v.get("_city") != null and (v.get("_city") as CityView3D).model != null:
			break
		await get_tree().process_frame
	var z: CityZoomToRun = v.get("zoom")
	if z != null and is_instance_valid(z) and z.playing:
		z.complete_motion()
	await _frames(SETTLE)
	return v


## Films the move `mo` plays now, frame by frame on its own clock, then lands it and shoots the landing.
func _film(mo: BStreetMotion, tag: String) -> void:
	if mo == null or not mo.playing():
		print("MOTIONCAP %s did not play" % tag)
		return
	mo.hold = true
	var dur: float = mo.length()
	var n: int = int(ceil(dur * _fps)) + 1
	print("MOTIONCAP %s kind=%s room=%d dur=%.2f frames=%d" % [tag, mo.kind, mo.room, dur, n])
	for i in n:
		mo.seek(minf(float(i) / _fps, dur))
		await _frames(PER_SHOT)
		await _shot("%s/f_%03d.png" % [tag, i])
	mo.hold = false
	mo.complete_motion()
	await _frames(SETTLE)
	await _shot("%s_end.png" % tag)


## The next room most central on screen (ties by id).
func _central_option(v: Control) -> int:
	var best := -1
	var best_d := INF
	var ids: Array = (v.call("next_ids") as Array).duplicate()
	IdSort.sort_ids(ids)
	var mid: Vector2 = v.size * 0.5
	for id in ids:
		var r: Rect2 = v.call("room_rect", int(id))
		if r.has_area() and r.get_center().distance_to(mid) < best_d:
			best_d = r.get_center().distance_to(mid)
			best = int(id)
	return best


func _motion_of(v: Control) -> BStreetMotion:
	return v.get("motion") if v != null else null


func _run() -> void:
	game.new_campaign(_seed)
	print("MOTIONCAP seed=%d city_seed=%d" % [_seed, game.gs.c.city_seed])
	var node_done := false
	var t2_done := false
	var t4_done := false
	var lose := false
	var lost_done := false
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var m: String = ""
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and game.street_bg == null:
			var v: Control = await _street_view()
			var mo: BStreetMotion = _motion_of(v)
			if v != null and mo != null and bool(v.call("can_dock")):
				if not node_done:
					node_done = true
					await _shot("street_wide.png")
					v.call("frame_node", true)
					await _film(mo, "node_in")
					v.call("frame_node", false)
					await _film(mo, "node_out")
				var pick: int = _central_option(v)
				var nd: StreetNodeState = c.street.node(pick) if pick >= 0 else null
				if nd != null and not t2_done and (nd.type == StreetNodeState.T_FIGHT or nd.type == StreetNodeState.T_RACK):
					var r: Dictionary = game.apply_intent("go:%d" % pick)
					print("MOTIONCAP go %d type=%s ok=%s" % [pick, nd.type, str(r["ok"])])
					await _film(_motion_of(game.street_bg), "t2")
					t2_done = true
					continue
				if nd != null and t2_done and t4_done and not lose and (nd.type == StreetNodeState.T_FIGHT or nd.type == StreetNodeState.T_RACK):
					lose = true
					var r2: Dictionary = game.apply_intent("go:%d" % pick)
					print("MOTIONCAP go (to lose) %d ok=%s" % [pick, str(r2["ok"])])
					var bg: BStreetMotion = _motion_of(game.street_bg)
					if bg != null and bg.playing():
						bg.complete_motion()
					await _frames(SETTLE)
					continue
		if c.screen == BCampaignState.SCREEN_FIGHT and lose and c.fight != null and c.fight.outcome == "":
			m = TakeoverSession.MOVE_END
		elif c.screen == BCampaignState.SCREEN_FIGHT and c.fight != null and c.fight.outcome != "" and t2_done and not t4_done:
			await _frames(SETTLE)
			await _shot("fight_over.png")
		if c.screen == BCampaignState.SCREEN_REWARD and t2_done and Driver.next_move(game.gs) == "continue":
			await _frames(SETTLE)
			await _shot("reward_lost.png" if lose else "reward.png")
		if m == "":
			m = Driver.next_move(game.gs)
		if m == "":
			break
		var bg0: Control = game.street_bg
		var res: Dictionary = game.apply_intent(m)
		if not bool(res["ok"]):
			print("MOTIONCAP refused %s: %s" % [m, str(res)])
			break
		# the street came back from a room: T4 (won) or the street left (lost)
		if bg0 != null and game.street_bg == null:
			var mo2: BStreetMotion = _motion_of(bg0)
			if mo2 != null and mo2.playing():
				var tag: String = "t4_lost" if mo2.kind == CityZoomMotion.K_T4_LOST else "t4"
				if (tag == "t4" and not t4_done) or (tag == "t4_lost" and not lost_done):
					await _film(mo2, tag)
				t4_done = t4_done or tag == "t4"
				lost_done = lost_done or tag == "t4_lost"
				if lost_done:
					break
			elif mo2 != null:
				mo2.complete_motion()
	print("MOTIONCAP done node=%s t2=%s t4=%s lost=%s" % [str(node_done), str(t2_done), str(t4_done), str(lost_done)])
	await _frames(5)
	get_tree().quit(0)
