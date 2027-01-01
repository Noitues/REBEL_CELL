extends Node
## Art lane B (transitions v6, batch 2): films the netrun's whole screen flow live in the real game (a seeded campaign played by the
## flow driver through the views' intents) on a fixed clock: run it with `--fixed-fps <fps>` so every frame is 1/fps of game time
## (Godot drops real-time sync), and every frame of a filmed step is saved. Steps, each into <out>/<step>/f_NNNN.jpg:
##   t1_jack_in   the map to the street: the jack's map side, the switch, the dive, REVEAL / MARK / ZOOM (BJackRun, CityZoomToRun,
##                BStreetMotion K_ENTRY);
##   t2_t3        a fight room clicked: the camera into the combat pose, then the ring bits and the board (BRoomFx t3);
##   fight_won    the fight's end, won: the wheel to bits into the room, the room's colour, the reward page's bloom;
##   t4_won       the reward taken: the page back into the room with the bits to the purse and the deck, then T4;
##   fight_lost   a fight lost (by ending turns): the wheel to bits, the lost flicker, the loss page rising as bits;
##   t5_lost      the loss page closed: the page back, T4 lost (held on the lost room, its wall up), the jack-out's street side, the
##                select hold, the map side (the whole 6.82 s jack-out).
## A step ends when nothing has played for IDLE_FRAMES frames (capped). Each step also writes <out>/<step>.csv (frame, time, the
## street camera's pitch / frame width, the motion's kind and mode) and prints MOTIONCAP lines. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 2400 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/street_flow_capture.tscn -- --out=<dir> [--seed=7] [--fps=30]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 6000
## Frames with nothing playing that end a filmed step (longer than the jack-out's select hold).
const IDLE_FRAMES := 20
## Cap on one filmed step's frames.
const STEP_CAP := 900
const SETTLE := 30
const JPG_Q := 0.9
## Frames to let the window resize land.
const SIZE_SETTLE := 10

var _out := "user://street_flow"
var _seed := 7
var _fps := 30.0
## The window (and so the frames) size: Settings applies its own resolution to the quiet window over --resolution.
var _size := Vector2i(1920, 1080)
## Stop after this step (empty: the whole flow).
var _only := ""
## "clear": every fight won, the street played to its end (t5_cleared), T2 onto an underground tier-1 room when one is offered
## (t2_tier1, RC4b stacked rooms).
var _mode := ""
var _tier1_done := false
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--fps="):
			_fps = float(a.trim_prefix("--fps="))
		elif a.begins_with("--size="):
			var wh: PackedStringArray = a.trim_prefix("--size=").split("x")
			_size = Vector2i(int(wh[0]), int(wh[1]))
		elif a.begins_with("--only="):
			_only = a.trim_prefix("--only=")
		elif a.begins_with("--mode="):
			_mode = a.trim_prefix("--mode=")
	_size_window()
	DirAccess.make_dir_recursive_absolute(_out)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


## The quiet window at `_size` (Settings.resolution, not saved).
func _size_window() -> void:
	Settings.resolution = _size
	Settings.apply_display()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = _out.path_join(file)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != _size:
		img.resize(_size.x, _size.y, Image.INTERPOLATE_LANCZOS)  # the display's scale can size the window in its own pixels
	if path.ends_with(".png"):
		img.save_png(path)
	else:
		img.save_jpg(path, JPG_Q)


## The street view: the shown one, or the one kept under a room's screen.
func _street() -> Control:
	if game.street_bg != null and is_instance_valid(game.street_bg):
		return game.street_bg
	if game.view != null and is_instance_valid(game.view) and game.view.has_method("can_dock"):
		return game.view
	return null


func _motion() -> BStreetMotion:
	var v: Control = _street()
	return v.get("motion") if v != null else null


## True while anything of the flow plays: the jack, the street's dive or move or cross-fade, the room bits.
func _busy() -> bool:
	if game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()):
		return true
	var v: Control = _street()
	if v == null:
		return false
	var z: CityZoomToRun = v.get("zoom")
	if z != null and is_instance_valid(z) and z.playing:
		return true
	var mo: BStreetMotion = v.get("motion")
	return mo != null and (mo.playing() or mo.fading())


## Films every frame from now until nothing has played for IDLE_FRAMES frames; the camera's pitch logged per frame.
func _film(step: String) -> void:
	var rows: PackedStringArray = PackedStringArray(["frame,t,pitch,ortho,kind,mode,screen,zooming,whole_look,plate"])
	var idle: int = 0
	var n: int = 0
	while n < STEP_CAP and idle < IDLE_FRAMES:
		await _shot("%s/f_%04d.jpg" % [step, n])
		var mo: BStreetMotion = _motion()
		var cam: CityIsoCamera = (mo.last.get("cam") as CityIsoCamera) if mo != null and not mo.last.is_empty() else null
		rows.append("%d,%.4f,%s,%s,%s,%s,%s,%s" % [n, float(n) / _fps, ("%.3f" % cam.pitch_deg) if cam != null else "",
			("%.3f" % cam.ortho) if cam != null else "", String(mo.kind) if mo != null else "", str(mo.mode) if mo != null else "",
			game.gs.c.screen, _look_flags()])
		idle = 0 if _busy() else idle + 1
		n += 1
	var f := FileAccess.open(_out.path_join(step + ".csv"), FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	var mo2: BStreetMotion = _motion()
	print("MOTIONCAP %s frames=%d (%.2f s) end screen=%s mode=%s" % [step, n, float(n) / _fps, game.gs.c.screen,
		str(mo2.mode) if mo2 != null else "-"])
	if mo2 != null and mo2.room >= 0 and _street() != null:
		var v: Control = _street()
		print("MOTIONCAP %s room=%d room_px=%s view_pos=%s" % [step, mo2.room, str(mo2.room_px(mo2.room, v.size)),
			str(v.global_position)])
	if step == _only:
		get_tree().quit(0)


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


func _wait_idle() -> void:
	for i in STEP_CAP:
		if not _busy():
			break
		await get_tree().process_frame
	await _frames(SETTLE)


func _run() -> void:
	await _frames(3)
	_size_window()
	await _frames(3)
	await _frames(SIZE_SETTLE)
	print("MOTIONCAP frame size %s" % str(get_viewport().get_texture().get_size()))
	game.new_campaign(_seed)
	for i in 3600:  # PCN1: the new campaign loads behind the veil (city first), then the class pick is played to the map
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	for i in 400:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(game.gs)
		if m0 == "" or not bool(game.gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(240)
	print("MOTIONCAP seed=%d city_seed=%d fixed_fps=%d" % [_seed, game.gs.c.city_seed, Engine.physics_ticks_per_second])
	var jacked := false
	var won_done := false
	var lose := false
	var lost_done := false
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var m: String = ""
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and game.street_bg == null:
			await _wait_idle()
			var v: Control = _street()
			if v != null and bool(v.call("can_dock")):
				if _mode == "clear":
					var t1: int = -1 if _tier1_done else _tier1_option(v)
					if t1 >= 0:
						_tier1_done = true
						game.apply_intent("go:%d" % t1)
						print("MOTIONCAP go tier1 %d lot=%s" % [t1, str(game.gs.room_lot(t1))])
						await _film("t2_tier1")
						continue
				var pick: int = _central_option(v)
				var nd: StreetNodeState = c.street.node(pick) if pick >= 0 else null
				if _mode != "clear" and nd != null and (nd.type == StreetNodeState.T_FIGHT or nd.type == StreetNodeState.T_RACK) and (not won_done or not lose):
					lose = won_done
					var r: Dictionary = game.apply_intent("go:%d" % pick)
					print("MOTIONCAP go %d type=%s ok=%s lose=%s" % [pick, nd.type, str(r["ok"]), str(lose)])
					if not won_done:
						await _film("t2_t3")
					else:
						await _wait_idle()
					continue
		if c.screen == BCampaignState.SCREEN_FIGHT and lose and c.fight != null and c.fight.outcome == "":
			m = TakeoverSession.MOVE_END
		if m == "":
			m = Driver.next_move(game.gs)
		if m == "":
			break
		var screen0: String = c.screen
		var ended: bool = c.screen == BCampaignState.SCREEN_FIGHT and c.fight != null and c.fight.outcome != ""
		var res: Dictionary = game.apply_intent(m)
		if not bool(res["ok"]):
			print("MOTIONCAP refused %s: %s" % [m, str(res)])
			break
		var screen1: String = game.gs.c.screen
		if not jacked and screen0 == BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_NETRUN:
			jacked = true
			await _film("t1_jack_in")
		elif ended and screen1 == BCampaignState.SCREEN_REWARD and ((not won_done and not lose) or (lose and not lost_done)):
			await _film("fight_lost" if lose else "fight_won")
			await _shot(("fight_lost" if lose else "fight_won") + "_end.png")
		elif screen0 == BCampaignState.SCREEN_REWARD and screen1 != BCampaignState.SCREEN_REWARD and not won_done and not lose:
			won_done = true
			await _film("t4_won")
			await _shot("t4_won_end.png")
		elif _mode == "clear" and jacked and screen0 != BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_MAP:
			await _film("t5_cleared")
			await _shot("t5_cleared_end.png")
			break
		elif screen0 == BCampaignState.SCREEN_REWARD and lose and not lost_done and screen1 == BCampaignState.SCREEN_MAP:
			lost_done = true
			await _film("t5_lost")
			await _shot("t5_lost_end.png")
			break
		elif _busy():
			await _wait_idle()
		else:
			await _frames(1)
	print("MOTIONCAP done jack=%s won=%s lost=%s" % [str(jacked), str(won_done), str(lost_done)])
	await _frames(5)
	get_tree().quit(0)


## The street's look state for the log: zooming (the dive), the city's whole-city look, the plate dress shown.
func _look_flags() -> String:
	var v: Control = _street()
	if v == null:
		return ",,"
	var city: CityView3D = v.get("_city")
	var pl: CityNetrunPlate = v.get("plate")
	return "%s,%s,%s" % [str(v.call("zooming")), str(city.whole_look) if city != null else "", str(pl.shown) if pl != null else ""]


## An offered room underground (tier 1 or deeper, RC4b), ties by id; -1 when none.
func _tier1_option(v: Control) -> int:
	var ids: Array = (v.call("next_ids") as Array).duplicate()
	IdSort.sort_ids(ids)
	for id in ids:
		if int(game.gs.room_lot(int(id)).get("tier", 0)) >= 1:
			return int(id)
	return -1
