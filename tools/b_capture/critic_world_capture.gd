extends Node
## Critic loop (art session 2026-11-17, lane "world"): one instrumented capture pack per screen group, so every critic round
## recaptures the same states. Real game (BGame) at 1920x1080, a fixed clock (`--fixed-fps 30`: every frame is 1/30 s of game
## time, so the city's life, the jack and the moves land on the same frame every run). Groups (`--group=`):
##   city    seed 7: the first map (campaign start), a site hovered, the map after the first claimed site, a road raid's
##           route and stop marks on the map (b106_map_capture's called raid).
##   netrun  seed 7, the flow driver's moves: the jack-in mid map side, the first street's landing, the most central option
##           hovered, the node zoom, a fight / rack room entered (T2_AT frames into T2), its won reward page (landed), back on
##           the street (T4 landed), mid-run (path >= MID_PATH), the first street's final reward and the map after it (won end),
##           then on the next street a fight lost by ending turns: the loss page, T4 lost and the jack-out (fixed frames into
##           the close), the map after.
## Saves <out>/<group>_<NN>_<state>.png and <out>/shots_<group>.json ([{file, group, state}]); prints CRITICCAP lines and
## CRITICCAP missing <state> for any state not reached. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 2400 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/critic_world_capture.tscn -- --out=<dir> --group=<city|netrun>

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 6000
const CITY_WAIT_CAP := 3000
const SETTLE := 40
const SIZE_SETTLE := 10
const SIZE_TRIES := 8
const SIZE_TOL := 2
## Frames into the jack-in's map side (at 30 fps) where the jack is shot.
const JACK_AT := 40
## The street path length that counts as mid-run.
const MID_PATH := 3
## Frames into T2 (the camera into the clicked room) where it is shot.
const T2_AT := 20
## Frames into the lost close (loss page closed): T4 lost, then the jack-out street side.
const LOST_T4_AT := 30
const LOST_OUT_AT := 120
## Idle frames that end a wait, and its cap.
const IDLE_FRAMES := 20
const IDLE_CAP := 900

var _out := "user://critic_world"
var _group := "city"
var _seed := 7
var _size := Vector2i(1920, 1080)
var game: BGame = null
var _n := 0
var _shots: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--group="):
			_group = a.trim_prefix("--group=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.resolution = _size
	Settings.apply_display()
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	# SC4a: the player view, no dev strip (BGame's own switch, the one F3 and b_dev_strip drive)
	game.set_dev_strip(false)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## As street_integrated_capture: re-ask the window until the root frame is `_size` (the canvas stretch grows it).
func _settle_size() -> void:
	var last := Vector2i.ZERO
	for i in SIZE_TRIES:
		await _frames(SIZE_SETTLE)
		var got: Vector2i = get_viewport().get_texture().get_size()
		if got.x <= 0 or (absi(got.x - _size.x) <= SIZE_TOL and absi(got.y - _size.y) <= SIZE_TOL):
			return
		if got == last:
			var k: Vector2 = Vector2(_size) / Vector2(got)
			Settings.resolution = Vector2i((Vector2(Settings.resolution) * Vector2(sqrt(k.x), sqrt(k.y))).round())
			Settings.apply_display()
			last = Vector2i.ZERO
		else:
			last = got


func _shot(state: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != _size:
		img.resize(_size.x, _size.y, Image.INTERPOLATE_LANCZOS)
	_n += 1
	var file: String = "%s_%02d_%s.png" % [_group, _n, state]
	img.save_png(_out.path_join(file))
	_shots.append({"file": file, "group": _group, "state": state})
	print("CRITICCAP shot %s" % file)


func _missing(state: String) -> void:
	print("CRITICCAP missing %s" % state)


func _run() -> void:
	await _frames(3)
	await _settle_size()
	print("CRITICCAP group=%s seed=%d frame=%s" % [_group, _seed, str(get_viewport().get_texture().get_size())])
	match _group:
		"city":
			await _city()
		"netrun":
			await _netrun()
		_:
			print("CRITICCAP unknown group %s" % _group)
	var f := FileAccess.open(_out.path_join("shots_%s.json" % _group), FileAccess.WRITE)
	f.store_string(JSON.stringify(_shots, "  "))
	f.close()
	print("CRITICCAP done %d shots" % _shots.size())
	await _frames(5)
	get_tree().quit(0)


# --- city -------------------------------------------------------------------------------------------------------------

func _map_view() -> Control:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v != null and v.has_method("route_lots") and bool(v.call("city_built")) and v.get("cam") != null:
			return v
		await get_tree().process_frame
	return null


func _city() -> void:
	game.new_campaign(_seed)
	for step in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(game.gs)
		if m0 == "" or not bool(game.apply_intent(m0)["ok"]):
			break
		MotionSkip.complete_all(game)
		await _frames(2)
	var v: Control = await _map_view()
	if v == null:
		_missing("overview_start")
		return
	await _shot("overview_start", SETTLE * 2)
	# a site hovered (the info line and the hover box), the first site in id order that is not ours
	var ids: Array = []
	for s in game.gs.c.sites:
		if String(s["id"]) != BCampaignState.HQ:
			ids.append(String(s["id"]))
	IdSort.sort_ids(ids)
	if not ids.is_empty():
		# the real hover path: a mouse move over the site's badge on the site layer (its gui_input)
		var r: Rect2 = (v.get("_rects") as Dictionary).get(String(ids[0]), Rect2())
		var mv := InputEventMouseMotion.new()
		mv.position = r.get_center()
		v.call("_site_input", mv)
		print("CRITICCAP hover %s at %s -> %s" % [String(ids[0]), str(mv.position), str(v.get("hover_site"))])
		await _shot("site_hover")
		mv.position = Vector2(-1000, -1000)
		v.call("_site_input", mv)
	else:
		_missing("site_hover")
	var claimed := false
	for step in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP and claimed:
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
		for s in game.gs.c.sites:
			if String(s["state"]) == "claimed":
				claimed = true
		MotionSkip.complete_all(game)
		await _frames(2)
	if await _map_view() != null and claimed:
		await _shot("after_first_claim", SETTLE * 2)
	else:
		_missing("after_first_claim")
	# the advance choice answered (the driver's STAY), so the raid's marks are not under its panel
	if not game.gs.c.adv.is_empty():
		game.apply_intent(Driver.next_move(game.gs))
		MotionSkip.complete_all(game)
		await _frames(2)
	# a real called road raid shown on the map (b106_map_capture): the route dotted, the stop rings
	var thr: int = int(game.gs.raid.thr_list()[0])
	for x in game.gs.raid.thr_list():
		if (game.gs.raid.route_for(int(x)).get("path", []) as Array).size() > 1:
			thr = int(x)
			break
	game.gs.raid.begin_raid(thr)
	game.gs.c.screen = BCampaignState.SCREEN_MAP
	game.refresh()
	if await _map_view() != null:
		await _shot("raid_route_marks", SETTLE * 2)
	else:
		_missing("raid_route_marks")


# --- netrun -----------------------------------------------------------------------------------------------------------

func _street_view() -> Control:
	for i in CITY_WAIT_CAP:
		if not (game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing())):
			break
		await get_tree().process_frame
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
	var mo: BStreetMotion = v.get("motion")
	if mo != null and is_instance_valid(mo) and mo.playing():
		mo.complete_motion()
	await _frames(SETTLE)
	return v


func _motion_of(v: Control) -> BStreetMotion:
	return v.get("motion") if v != null and is_instance_valid(v) else null


func _land(mo: BStreetMotion) -> void:
	if mo != null and is_instance_valid(mo) and mo.playing():
		mo.complete_motion()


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


func _is_fight_room(nd: StreetNodeState) -> bool:
	return nd != null and (nd.type == StreetNodeState.T_FIGHT or nd.type == StreetNodeState.T_RACK)


## True while anything of the flow plays (street_flow_capture._busy): the jack, the room bits, the street's dive / move / fade.
func _busy() -> bool:
	if game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()):
		return true
	for v: Control in [game.view, game.street_bg]:
		if v == null or not is_instance_valid(v) or not v.has_method("can_dock"):
			continue
		var z: CityZoomToRun = v.get("zoom")
		if z != null and is_instance_valid(z) and z.playing:
			return true
		var mo: BStreetMotion = v.get("motion")
		if mo != null and is_instance_valid(mo) and (mo.playing() or mo.fading()):
			return true
	return false


## Waits until nothing has played for IDLE_FRAMES frames (capped at IDLE_CAP).
func _wait_idle() -> void:
	var idle := 0
	for i in IDLE_CAP:
		if idle >= IDLE_FRAMES:
			return
		idle = 0 if _busy() else idle + 1
		await get_tree().process_frame


func _netrun() -> void:
	game.new_campaign(_seed)
	var done := {}
	var first_street := ""
	var lose := false
	var last_key := ""
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		var m: String = ""
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and game.street_bg == null:
			var key := "%s/%d" % [c.street.name, c.street.path.size()]
			if key != last_key:
				last_key = key
				var v: Control = await _street_view()
				if v != null and bool(v.call("can_dock")):
					if first_street == "":
						first_street = c.street.name
						await _shot("landing")
						var h: int = _central_option(v)
						if h >= 0:
							# critic r0: 03 matched 02; hover as the mouse does (a motion over the room) and log what took
							var mv := InputEventMouseMotion.new()
							mv.position = (v.call("room_rect", h) as Rect2).get_center()
							v.call("_web_input", mv)
							if int(v.get("hover_room")) != h:
								v.call("set_hover", h)
							await _frames(IDLE_FRAMES)
							print("CRITICCAP node_hover want=%d hover_room=%d" % [h, int(v.get("hover_room"))])
							await _shot("node_hover")
							v.call("set_hover", -1)
						v.call("frame_node", true)
						_land(_motion_of(v))
						await _shot("node_zoom")
						v.call("frame_node", false)
						_land(_motion_of(v))
						await _frames(SETTLE)
					if c.street.name == first_street and done.has("room_won_street") and not done.has("mid_run") \
							and c.street.path.size() >= MID_PATH:
						done["mid_run"] = true
						await _shot("mid_run")
					var pick: int = _central_option(v)
					var nd: StreetNodeState = c.street.node(pick) if pick >= 0 else null
					if _is_fight_room(nd) and not done.has("room_enter"):
						done["room_enter"] = true
						game.apply_intent("go:%d" % pick)
						await _frames(T2_AT)
						await _shot("room_enter_t2", 0)
						await _wait_idle()
						continue
					if _is_fight_room(nd) and c.street.name != first_street and done.has("street_cleared") and not lose:
						lose = true
						# netrun_11: the loss page names this street's site (c.district, the site jacked to), not the first street's
						print("CRITICCAP lose street=%s site=%s first=%s" % [c.street.name, c.street.site_id, first_street])
						game.apply_intent("go:%d" % pick)
						await _wait_idle()
						continue
		if c.screen == BCampaignState.SCREEN_FIGHT and lose and c.fight != null and c.fight.outcome == "":
			m = TakeoverSession.MOVE_END
		if m == "":
			m = Driver.next_move(game.gs)
		if m == "":
			break
		var screen0: String = c.screen
		var on_first: bool = c.street != null and c.street.name == first_street
		var ended: bool = c.screen == BCampaignState.SCREEN_FIGHT and c.fight != null and c.fight.outcome != ""
		var res: Dictionary = game.apply_intent(m)
		if not bool(res["ok"]):
			print("CRITICCAP refused %s: %s" % [m, str(res)])
			break
		var screen1: String = game.gs.c.screen
		var st: StreetState = game.gs.c.street
		if screen0 == BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_NETRUN and not done.has("jack_in"):
			done["jack_in"] = true
			await _frames(JACK_AT)
			await _shot("jack_in", 0)
			await _wait_idle()
		elif ended and screen1 == BCampaignState.SCREEN_REWARD:
			await _wait_idle()
			if lose and not done.has("lost_page"):
				done["lost_page"] = true
				await _shot("lost_page")
			elif not lose and on_first and st != null and st.done and not done.has("final_reward_won"):
				done["final_reward_won"] = true
				await _shot("final_reward_won")
			elif not lose and not done.has("room_won_reward"):
				done["room_won_reward"] = true
				await _shot("room_won_reward")
		elif screen0 == BCampaignState.SCREEN_REWARD and screen1 == BCampaignState.SCREEN_NETRUN and not lose \
				and done.has("room_won_reward") and not done.has("room_won_street"):
			done["room_won_street"] = true
			await _wait_idle()
			await _shot("room_won_street")
		elif screen0 != BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_MAP and on_first and not lose \
				and not done.has("street_cleared"):
			done["street_cleared"] = true
			await _wait_idle()
			await _shot("street_cleared_map")
		elif screen0 == BCampaignState.SCREEN_REWARD and lose and screen1 == BCampaignState.SCREEN_MAP:
			done["lost_t4"] = true
			await _frames(LOST_T4_AT)
			await _shot("lost_t4", 0)
			await _frames(LOST_OUT_AT - LOST_T4_AT)
			await _shot("lost_jack_out", 0)
			await _wait_idle()
			await _shot("lost_back_on_map")
			break
		elif _busy():
			await _wait_idle()
		else:
			await _frames(1)
	for s in ["jack_in", "room_enter", "room_won_reward", "room_won_street", "mid_run", "final_reward_won", "street_cleared",
			"lost_page", "lost_t4"]:
		if not done.has(s):
			_missing(s)
