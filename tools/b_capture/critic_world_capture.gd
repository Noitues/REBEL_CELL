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
##   raid    golden seed 2's Heat 100 raid and golden seed 3's held raid (b_sc2_capture's saves): review (brief folded and
##           unfolded), FIELD SUPPLY, a weapon held over a slot, a round playing, the site fallen, the HQ stop, the units in,
##           lost and held results with their after-action reports.
## Saves <out>/<group>_<NN>_<state>.png and <out>/shots_<group>.json ([{file, group, state}]); prints CRITICCAP lines and
## CRITICCAP missing <state> for any state not reached. Windowed only:
##   rs1b    the RS1b compact raid (tests/fixtures/saves/rs1b_compact_raid.json's route: test_raid_compact's city raid,
##           seed --seed, default 2): the briefing and plan at the target, at the next stop and at the HQ stop, framed on
##           the compact graph with the off-map HQ ends parked at the window's edge.
##   python tools/run_windowed.py --log <log> --timeout 2400 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/critic_world_capture.tscn -- --out=<dir> --group=<city|netrun|raid>
##   rs_story  A-196 storyboard: one whole raid (the rs1b session) driven through the view's own flow, brief to
##           after-action, each shot captioned in shots_rs_story.json.
## `--noir=1` / `--noir=0` (A-196): the raid noir side version on / off over RaidLook noir_on.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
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
const REPORT_MARGIN := 0.4
const LOST_FILE := "01_seed2_won.json"
const HELD_FILE := "02_seed3_won.json"
const LOST_AT: Array = [2125, 2128, 2133, 2137, 2144, 2147]
const HELD_AT: Array = [888]

var _out := "user://critic_world"
var _group := "city"
var _seed := 7
## PG5c: whether --seed was given (the rs groups default to seed 2; a given 7 was read as "none" and fell back to 2).
var _seed_given := false
var _size := Vector2i(1920, 1080)
var game: BGame = null
var _n := 0
var _shots: Array = []
var _saves: Dictionary = {}
## `--marks=glow|pencil` (A-218): the v5 board's marks style over the shipped look (a working copy).
## `--quick=1` (A-196 iteration): rs1b stops after the plan shot.
var _quick: bool = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--group="):
			_group = a.trim_prefix("--group=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
			_seed_given = true
		elif a.begins_with("--noir="):
			# A-196: the raid noir side version on (1) or off (0) over the look's own switch
			RaidLook.noir_override = int(a.trim_prefix("--noir="))
		elif a.begins_with("--hostile="):
			# A-203 pass 5: the hostile ink for the user's call (corp = the raiding corp's color, red = CORP_REBEL_CELL)
			RaidNoirStageLook.hostile_override = 0 if a.trim_prefix("--hostile=") == "red" else 1
		elif a.begins_with("--noir_mode="):
			# A-196 blend: the noir mode (full / plan_only) over the look's own
			RaidLook.noir_mode_override = a.trim_prefix("--noir_mode=")
		elif a.begins_with("--marks="):
			# A-218: the v5 board's marks style (glow | pencil) on a working copy of the look (the shipped .tres untouched)
			var wl: RaidHoloLook = RaidHoloLook.shared().duplicate() as RaidHoloLook
			wl.marks_style = a.trim_prefix("--marks=")
			RaidHoloLook.use_for_tools(wl)
		elif a.begins_with("--quick="):
			_quick = a.trim_prefix("--quick=") == "1"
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
		"raid":
			await _raid()
		"rs1b":
			await _rs1b()
		"rs_story":
			await _story()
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


# --- raid -------------------------------------------------------------------------------------------------------------

func _raid_view() -> BRaidView:
	return game.view as BRaidView


func _record(file: String, at: Array) -> void:
	var keep := func(i: int, gs: BCampaignSession) -> String:
		if at.has(i):
			_saves["%s@%d" % [file, i]] = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(file, [], int(at.max()) + 1, keep)


func _open(file: String, at: int) -> void:
	game.gs = BCampaignSave.load_save(BCampaignSave.from_text(String(_saves["%s@%d" % [file, at]])))
	game.refresh()
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and _raid_view().city_built():
			await _frames(30)
			break
		await get_tree().process_frame
	if _raid_view() != null:
		var cam: Variant = _raid_view().get("_seated")
		print("CRITICCAP frame %s@%d lots=%d ortho=%.0f" % [file.get_file(), at, _raid_view().frame_lots().size(), (cam as CityIsoCamera).ortho if cam != null else -1.0])
	if _raid_view() != null and _raid_view().step() == BRaidView.STEP_PLAYBACK:
		_press("Primary")


func _press(id: String) -> void:
	var b: Variant = _raid_view().buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


func _talents() -> void:
	for n in 8:
		var any: bool = false
		for o in game.gs.c.rs.d["ops"]:
			if not (o.get("offers", []) as Array).is_empty():
				_press("talent:%d@0" % int(o["id"]))
				any = true
		if not any:
			return


## Holds the weapon with the most legal slots (ties by id) and hovers its first target.
func _hold_most() -> bool:
	var v: BRaidView = _raid_view()
	var best: String = ""
	var best_n := 0
	var ids: Array = []
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON:
			ids.append(String(pc["id"]))
	IdSort.sort_ids(ids)
	for pid in ids:
		var n: int = (v.model.targets(String(pid)) as Array).size()
		if n > best_n:
			best_n = n
			best = String(pid)
	if best == "":
		return false
	v.hold(best)
	v.board.set_hover(v.model.targets(best)[0])
	print("CRITICCAP held %s targets=%d" % [best, best_n])
	return true


## The result moment alone (critic r0: 10/11 and 12/13 were the same picture): the report page is held off for this one
## shot (the view keeps it; it slides in after the moment in play), then shown again for the after-action shot.
func _result_alone(state: String) -> void:
	var page: Control = _raid_view().get_node_or_null("FactsPanel") as Control if _raid_view() != null else null
	if page != null:
		page.visible = false
		_raid_view().look_skin().mark_dirty()
	await _shot(state)
	if page != null and is_instance_valid(page):
		page.visible = true
		_raid_view().look_skin().mark_dirty()


func _after_report(state: String) -> void:
	var wait: float = Motion.seconds(&"raid_report_in") + Motion.delay_of(&"raid_report_in") + REPORT_MARGIN
	await get_tree().create_timer(wait).timeout
	await _shot(state)


func _raid() -> void:
	_record(LOST_FILE, LOST_AT)
	_record(HELD_FILE, HELD_AT)
	await _open(LOST_FILE, 2125)
	await _shot("a_review_brief")
	var v: BRaidView = _raid_view()
	if v != null and v.step() == BRaidView.STEP_BRIEF:
		v.look_skin().set_open(true)
		await _shot("a_review_brief_open")
		v.look_skin().set_open(false)
	else:
		_missing("a_review_brief_open")
	await _open(LOST_FILE, 2128)
	_talents()
	await _shot("b_field_supply_plan")
	# critic r5: the A/B frame, the same plan with the quiet facades off (RaidLook plan_quiet_on), then back on
	RaidLook.shared().plan_quiet_on = false
	_raid_view()._place()
	await _shot("b_field_supply_plan_quiet_off")
	RaidLook.shared().plan_quiet_on = true
	_raid_view()._place()
	if _hold_most():
		await _shot("b_weapon_held")
		_raid_view().hold("")
	else:
		_missing("b_weapon_held")
	_press("Primary")
	_press("TickNext")
	_press("TickNext")
	_press("TickNext")
	await _shot("c_playback_mid_round")
	await _open(LOST_FILE, 2133)
	await _shot("d_site_falls")
	await _open(LOST_FILE, 2137)
	_talents()
	await _shot("d_resupply")
	await _open(LOST_FILE, 2144)
	_talents()
	await _shot("e_hq_stop")
	_press("Primary")
	_press("TickEnd")
	await _shot("e_hq_units_in")
	await _open(LOST_FILE, 2147)
	await _result_alone("f_result_lost")
	await _after_report("f_after_action_lost")
	await _open(HELD_FILE, 888)
	await _result_alone("f_result_held")
	await _after_report("f_after_action_held")


# --- rs1b -------------------------------------------------------------------------------------------------------------

## test_raid_compact's city raid on seed `seed` (tiers 1 and 2 on our row claimed, one operative stationed at tier 2,
## routeRule 1, the raid begun): the rs1b_compact_raid fixture's route C2 > C1 > HQ on seed 2.
func _rs1b_session(seed: int) -> BCampaignSession:
	TakeoverContent.shared().levers["routeRule"] = 1
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == g.c.our_row and (int(x["col"]) == 1 or int(x["col"]) == 2):
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == 2:
				t2 = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _rs1b_show() -> void:
	game.refresh()
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and _raid_view().city_built():
			await _frames(30)
			break
		await get_tree().process_frame
	if _raid_view() != null:
		var cam: Variant = _raid_view().get("_seated")
		var sk: RaidLookSkin = _raid_view().look_skin()
		print("CRITICCAP frame rs1b stop=%s step=%s lots=%d ortho=%.0f ends=%d" % [str(game.gs.c.rctx.get("stopIdx")),
			_raid_view().step(), _raid_view().frame_lots().size(), (cam as CityIsoCamera).ortho if cam != null else -1.0,
			(sk.stop_layer.get("ends") as Array).size() if sk != null and sk.stop_layer != null and sk.stop_layer.get("ends") is Array else -1])


func _rs1b_drag() -> Array:
	var rv: BRaidView = _raid_view()
	if rv == null or rv.model == null or rv.board == null:
		_missing("b2_target_drag")
		return []
	var pid: String = ""
	var slot: int = -1
	for pc in rv.model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON or int(pc["at"]) >= 0:
			continue
		for c in rv.model.slots(String(pc["id"])):
			if rv.model.piece_at(c) == "":
				pid = String(pc["id"])
				slot = c
				break
		if pid != "":
			break
	if pid == "":
		_missing("b2_target_drag")
		return []
	# the pointer over the slot (the view's pointer seam), so the held sticker hangs by it as under a real drag
	rv.pointer_seam = rv.board.position + rv.board.centers[slot]
	rv.hold(pid)
	rv.board.set_hover(slot)
	await _frames(20)
	await _shot("b2_target_drag")
	rv.board.set_hover(-1)
	rv.hold("")
	rv.pointer_seam = Vector2(INF, INF)
	await _frames(5)
	return [pid, slot]


func _rs1b() -> void:
	var g: BCampaignSession = _rs1b_session(_seed if _seed_given else 2)
	game.gs = g
	print("CRITICCAP rs1b stops=%s compact=%s ends=%s" % [str(g.c.rctx.get("stops")), str(g.city.compact_lots(g.c.rctx["stops"], g.city.our_row)), str(g.raid.route_ends())])
	await _rs1b_show()
	await _shot("a_target_brief")
	g.move("deploy")
	await _rs1b_show()
	# RS1b pass 6 (judge raid_ig9: "show placement in progress"): a weapon held over its first free slot (the ghost and
	# its reach), staged through the view's own hold / hover seams
	# RS1b pass 11 (judge raid_ig14: "after the drop nothing shows placed"): the drag comes first and is then dropped
	# for real on that cell (the view's click_cell, the rules' own move), and the plan is shot with it placed
	var drop: Array = await _rs1b_drag()
	if not drop.is_empty():
		var rv: BRaidView = _raid_view()
		rv.hold(String(drop[0]))
		rv.click_cell(int(drop[1]))
		await _rs1b_show()
		print("CRITICCAP rs1b dropped %s on %d: at=%d" % [String(drop[0]), int(drop[1]), int(_raid_view().model.piece(String(drop[0])).get("at", -1))])
	await _shot("b_target_plan")
	if _quick:
		return
	# the rounds play on (the rules' own moves): each later stop is shot at its plan, before its first round
	var hq_shot: bool = false
	var next_shot: bool = false
	for guard in 24:
		if g.c.screen == BCampaignState.SCREEN_BRIEF:
			g.move("deploy")
		elif g.c.screen == BCampaignState.SCREEN_RAID:
			var b: Dictionary = g.raid.route_banner()
			var n: int = (b.get("stops", []) as Array).size()
			var fresh: bool = g.c.rs != null and g.c.rs.d.get("result") == null
			if fresh and not next_shot and n > 2 and int(b.get("stop", 0)) == 2:
				await _rs1b_show()
				await _shot("c_next_plan")
				next_shot = true
			if fresh and not hq_shot and int(b.get("stop", 0)) == n:
				await _rs1b_show()
				await _shot("d_hq_plan")
				hq_shot = true
			if fresh:
				g.move("round")
			else:
				g.move("continue")
		else:
			break
	if not next_shot:
		_missing("c_next_plan")
	if not hq_shot:
		_missing("d_hq_plan")
	if g.c.screen == BCampaignState.SCREEN_AFTER:
		await _rs1b_show()
		await _shot("e_after")
	else:
		_missing("e_after")


# --- rs_story ---------------------------------------------------------------------------------------------------------
# A-196 storyboard (user request 2026-11-18): one whole raid on the noir stage, driven through the real flow (the view's
# own buttons and seams: TO FIELD SUPPLY, hold / click_cell, SEND IT, the round bar, DONE, CONTINUE), each frame
# captioned in shots_rs_story.json. Seed --seed (default 2: the rs1b route C2 > C1 > HQ).

const STORY_CAP_ROUNDS := 16
## The blend shots' frames (at 30 fps): its start, middle and end.
const STORY_BLEND_AT: Array = [3, 18, 18]


func _story_shot(state: String, caption: String, settle: int = SETTLE) -> void:
	await _shot(state, settle)
	_shots[_shots.size() - 1]["caption"] = caption
	print("CRITICCAP caption %s" % caption)


## The first unplaced piece (devices first, then weapons; ids sorted) with a free slot, skipping `skip`: [pid, cell].
func _story_free(skip: Array) -> Array:
	var v: BRaidView = _raid_view()
	if v == null or v.model == null:
		return []
	for kind in [BRaidPlaceModel.DEVICE, BRaidPlaceModel.WEAPON]:
		var ids: Array = []
		for pc in v.model.pieces():
			if String(pc["kind"]) == kind and int(pc["at"]) < 0 and not skip.has(String(pc["id"])):
				ids.append(String(pc["id"]))
		IdSort.sort_ids(ids)
		for pid in ids:
			for c in v.model.slots(String(pid)):
				if v.model.piece_at(c) == "":
					return [String(pid), int(c)]
	return []


func _story_key(pid: String) -> String:
	var v: BRaidView = _raid_view()
	return String(v.model.piece(pid).get("key", pid)).to_upper() if v != null else pid


## Drops a free piece for real (the view's hold + click_cell); returns its key ("" = none placed).
func _story_place(skip: Array) -> String:
	var fp: Array = _story_free(skip)
	if fp.is_empty():
		return ""
	var v: BRaidView = _raid_view()
	v.hold(String(fp[0]))
	v.click_cell(int(fp[1]))
	await _rs1b_show()
	return _story_key(String(fp[0]))


## The playback's frame indices of note: [first with units, first with a device firing / popping, the most kills, last].
func _story_ticks(fr: Array) -> Array:
	var enter := -1
	var fire := -1
	var fight := -1
	var most := 0
	for i in fr.size():
		var f: Dictionary = fr[i]
		if enter < 0 and not (f.get("units", []) as Array).is_empty():
			enter = i
		if fire < 0 and i > 0 and (not (f.get("fired", []) as Array).is_empty() or not (f.get("pops", []) as Array).is_empty()):
			fire = i
		var k: int = (f.get("kills", []) as Array).size() if f.get("kills") is Array else int(f.get("kills", 0))
		if k > most:
			most = k
			fight = i
	var last: int = fr.size() - 1
	if enter < 0:
		enter = mini(last, fr.size() / 6)
	if fire < 0:
		fire = mini(last, fr.size() / 2)
	if fight < 0:
		fight = mini(last, fr.size() * 3 / 4)
	if fight == fire:
		fire = maxi(enter + 1, fire - 1) if fire > enter + 1 else fire
		fight = mini(last, maxi(fight, fire + 1))
	return [enter, fire, fight, last]


## What tick `f` shows, in words: the corp units on the street, the shots fired and the kills.
func _story_tick_words(f: Dictionary) -> String:
	var k: int = (f.get("kills", []) as Array).size() if f.get("kills") is Array else int(f.get("kills", 0))
	return "%d corp units on the street, %d shots, %d kills" % [(f.get("units", []) as Array).size(),
		(f.get("fired", []) as Array).size() + (f.get("pops", []) as Array).size(), k]


func _story_banner() -> Dictionary:
	return game.gs.raid.route_banner() if game.gs.raid != null else {}


func _story_stop_id() -> String:
	var b: Dictionary = _story_banner()
	var st: Array = b.get("stops", [])
	var i: int = int(b.get("stop", 1)) - 1
	if i < 0 or i >= st.size():
		return "?"
	var s: Variant = st[i]
	return String((s as Dictionary).get("id", "?")) if s is Dictionary else str(s)


## Three shots through the blend just started (`way`: "into the live raid" / "back to the noir stage").
func _story_blend(tag: String, way: String) -> void:
	var v: BRaidView = _raid_view()
	if v == null or not v.blending():
		print("CRITICCAP story no blend at %s" % tag)
		return
	var words: Array = ["start", "middle", "end"]
	for i in STORY_BLEND_AT.size():
		await _story_shot("%s_%d" % [tag, i + 1], "Blend %s, %s: %s" % [way, words[i], "the camera moves, the noir ribbons dissolve and the city lights come up" if way == "into the live raid" else "the camera returns, the city dims and the noir stage comes back"], int(STORY_BLEND_AT[i]))


func _story() -> void:
	var g: BCampaignSession = _rs1b_session(_seed if _seed_given else 2)
	game.gs = g
	print("CRITICCAP story stops=%s" % str(g.c.rctx.get("stops")))
	await _rs1b_show()
	var hv0: BRaidView = _raid_view()
	if hv0 != null and hv0.holo_on():
		# A-203 pass 4: the briefing frame mid-reveal, the incoming legs drawing in from the corp's end
		hv0.noir_stage.start_reveal()
		await _frames(26)
		await _story_shot("brief", "Briefing on the city view: RAID INCOMING, the corp's route to our HQ dashed in its ink, the legs drawing in from the corp's end", 2)
		var hvd: BRaidView = _raid_view()
		if hvd != null:
			var tl: Array = []
			for td: Dictionary in hvd._noir_tags.tags:
				tl.append("%s@%s" % [td.get("id", ""), str(td["at"])])
			print("CRITICCAP brieftags safe=%s tags=%s placed=%d avoid=%d" % [str(hvd._noir_tags.safe), " ".join(tl), hvd._noir_tags.placed.size(), hvd._noir_tags.avoid.size()])
	else:
		await _story_shot("brief", "Briefing: SOLACE intel on the raid, the stops chain TARGET %s > THEN > END HQ" % _story_stop_id())
	var hv: BRaidView = _raid_view()
	if hv != null and hv.holo_on():
		# A-203: the player pans the city view (the view's own pan, as a mouse drag would)
		for i in 12:
			hv.pan_city(Vector2(-34.0, 22.0))
			await get_tree().process_frame
		await _story_shot("brief_panned", "City view panned by the player (mouse drag / WASD), the rest of the route in view")
	_press("Primary")
	hv = _raid_view()
	if hv != null and hv.holo_on() and hv.holo_moving():
		# A-204: the color city pitches and fades to its ghost, the holoboard comes up over it
		var names: Array = ["to_holo_1", "to_holo_2", "to_holo_ghost", "to_holo_3"]
		var words: Array = ["start: the color city's camera pitches toward the holoboard pose over the stop",
			"middle: the city dims toward its ghost opacity as the camera comes down",
			"the ghost city: the city held at its ghost opacity, the holoboard's outline starting over it",
			"end: the holoboard up over the ghost city, its tactical layer last"]
		var at: Array = [4, 10, 7, 25]
		for i in 4:
			await _story_shot(String(names[i]), "Transition to the holoboard, %s" % words[i], int(at[i]))
	await _rs1b_show()
	await _story_shot("plan_rest", "Planning, stop 1 (%s): the plan at rest, street cells lit cyan, FIELD SUPPLY tray below" % _story_stop_id())
	var hvp: BRaidView = _raid_view()
	if hvp != null:
		var tl2: Array = []
		for td2: Dictionary in hvp._noir_tags.tags:
			tl2.append("%s@%s" % [td2.get("id", ""), str(td2["at"])])
		print("CRITICCAP freecells at=%s boardpos=%s holo_k=%s planning=%s frame=%d clip=%s" % [str(hvp.board.holo_free_at), str(hvp.board.position), str(hvp.board.holo_k), str(hvp.board.model.planning()), hvp.board.frame.size(), str(hvp.board.clip_contents)])
		print("CRITICCAP plantags safe=%s tags=%s placed=%d avoid=%d zone=%d live=%d held=%s" % [str(hvp._noir_tags.safe), " ".join(tl2), hvp._noir_tags.placed.size(), hvp._noir_tags.avoid.size(), hvp._noir_tags.zone.size(), hvp._noir_tags.live_avoid.size(), str(hvp._noir_tags.held_avoid)])
	var fp: Array = _story_free([])
	var rv: BRaidView = _raid_view()
	if not fp.is_empty():
		rv.pointer_seam = rv.board.position + rv.board.centers[int(fp[1])]
		rv.hold(String(fp[0]))
		rv.board.set_hover(int(fp[1]))
		await _frames(20)
		await _story_shot("place_held", "Placing: drag %s over a street cell by %s, its legal cells lit" % [_story_key(String(fp[0])), _story_stop_id()])
		rv.board.set_hover(-1)
		rv.pointer_seam = Vector2(INF, INF)
		rv.click_cell(int(fp[1]))
		await _rs1b_show()
		await _story_shot("place_dropped", "Placing: %s dropped on the cell; the tray and budget update" % _story_key(String(fp[0])))
	else:
		_missing("place_held")
	var k2: String = await _story_place([])
	if k2 != "":
		await _story_shot("place_second", "Placing: %s placed too, the plan loaded" % k2)
	else:
		_missing("place_second")
	var rv2: BRaidView = _raid_view()
	if rv2 != null and rv2.model != null:
		var placed: PackedStringArray = []
		for pc in rv2.model.pieces():
			if int(pc["at"]) >= 0:
				placed.append("%s@%d" % [String(pc["key"]), int(pc["at"])])
		print("CRITICCAP story placed=%s" % ",".join(placed))
	var dev_shot: bool = false
	var stop_seen: Dictionary = {_story_stop_id(): true}
	var first_round: bool = true
	var blend_back_shot: bool = false
	for guard in STORY_CAP_ROUNDS:
		var v: BRaidView = _raid_view()
		if g.c.screen == BCampaignState.SCREEN_AFTER or v == null:
			break
		if g.c.screen == BCampaignState.SCREEN_BRIEF:
			_press("Primary")
			await _rs1b_show()
			continue
		var b: Dictionary = _story_banner()
		var n: int = (b.get("stops", []) as Array).size()
		var si: int = int(b.get("stop", 1))
		var sid: String = _story_stop_id()
		var fresh: bool = g.c.rs != null and g.c.rs.d.get("result") == null
		if not fresh:
			# the stop is over: CONTINUE (the rules' own move, as the button)
			if v.buttons.has("continue"):
				_press("continue")
			else:
				g.move("continue")
			await _rs1b_show()
			continue
		var new_stop: bool = not stop_seen.has(sid)
		if new_stop:
			stop_seen[sid] = true
			var role: String = "END HQ" if si == n else "THEN"
			await _story_shot("plan_stop%d" % si, "Planning, stop %d (%s, %s): the plan at rest, the legs recolored for the stop fought" % [si, sid, role])
			var k3: String = await _story_place([])
			if k3 != "":
				await _story_shot("plan_stop%d_placed" % si, "Planning, stop %d: %s placed by %s" % [si, k3, sid])
		var rd: int = maxi(1, int(g.c.rs.d.get("round", 1))) if g.c.rs != null else 1
		_press("Primary")
		if first_round:
			if _raid_view() != null and _raid_view().blending():
				await _story_blend("blend_out", "into the live raid")
			else:
				await _story_shot("send_it", "SEND IT pressed: round %d at %s starts, the round bar comes up" % [rd, sid], 6)
		await _rs1b_show()
		v = _raid_view()
		if v == null or v.step() != BRaidView.STEP_PLAYBACK:
			print("CRITICCAP story no playback at stop %d (step %s)" % [si, v.step() if v != null else "-"])
			_missing("playback_stop%d" % si)
			continue
		v.playing = false
		var fr: Array = v._frames()
		var tk: Array = _story_ticks(fr)
		print("CRITICCAP story round stop=%d ticks=%d marks=%s" % [si, fr.size(), str(tk)])
		# A-196 blend pass 2: how many device triggers (pops) and kills the round really had (seed scans read this)
		var pops: int = 0
		var kills: int = 0
		for f0: Dictionary in fr:
			pops += (f0.get("pops", []) as Array).size()
			kills = maxi(kills, (f0.get("kills", []) as Array).size() if f0.get("kills") is Array else int(f0.get("kills", 0)))
		print("CRITICCAP story devices stop=%d pops=%d kills=%d" % [si, pops, kills])
		var over: bool = g.c.rs != null and g.c.rs.d.get("result") != null
		var holo: bool = v.holo_on()
		# A-203: the tick a device's rule fired (a hit with no shooter: the sim's own record)
		var dev_tick: int = -1
		for i in fr.size():
			for pp in (fr[i] as Dictionary).get("pops", []):
				if pp.get("from") == null and dev_tick < 0:
					dev_tick = i
		if holo and first_round:
			v.set_tick(int(tk[0]))
			await _story_shot("exec_enter", "Holoboard execution, round %d at %s, tick %d: the corp enters, %s" % [rd, sid, int(tk[0]), _story_tick_words(fr[int(tk[0])])])
			v.set_tick(int(tk[2]))
			await _story_shot("exec_fight", "Holoboard execution, tick %d: crew tracers and damage, %s" % [int(tk[2]), _story_tick_words(fr[int(tk[2])])])
			v.toggle_exec_view()
			await _story_shot("exec_city", "The VIEW toggle: the same tick on the city view as a drone feed (tracking boxes, tracers, REC HUD)", 60)
			v.toggle_exec_view()
			await _frames(60)
			first_round = false
		if holo and dev_tick >= 0 and not dev_shot:
			dev_shot = true
			v.set_tick(dev_tick)
			await _story_shot("exec_device", "Holoboard execution, round %d tick %d: a device fires (the sim's log), its pulse ring, event pop and damage, %s" % [rd, dev_tick, _story_tick_words(fr[dev_tick])])
		if holo:
			pass
		elif first_round:
			v.set_tick(int(tk[0]))
			await _story_shot("exec_enter", "Execution, round %d at %s, tick %d: the corp enters, %s" % [rd, sid, int(tk[0]), _story_tick_words(fr[int(tk[0])])])
			v.set_tick(int(tk[1]))
			await _story_shot("exec_trigger", "Execution, tick %d: our devices and crew open fire, %s" % [int(tk[1]), _story_tick_words(fr[int(tk[1])])])
			v.set_tick(int(tk[2]))
			await _story_shot("exec_fight", "Execution, tick %d: the fight resolves, %s" % [int(tk[2]), _story_tick_words(fr[int(tk[2])])])
			if not over:
				v.set_tick(int(tk[3]))
				await _story_shot("exec_round_end", "Execution, last tick: round %d at %s over, the stop still stands; next round" % [rd, sid])
			first_round = false
		elif new_stop:
			v.set_tick(int(tk[2]))
			await _story_shot("exec_stop%d_r%d" % [si, rd], "Execution at stop %d (%s), round %d, tick %d: %s" % [si, sid, rd, int(tk[2]), _story_tick_words(fr[int(tk[2])])])
		if over:
			v.set_tick(int(tk[3]))
			var res: Dictionary = g.c.rs.d.get("result") if g.c.rs.d.get("result") is Dictionary else {}
			await _story_shot("stop%d_resolved" % si, "Stop %d (%s) resolved after round %d: %s, %d corp units, %d killed, %d leaked to the core" % [si, sid,
				rd, String(res.get("outcome", "?")).to_upper(), int(res.get("units", 0)), int(res.get("killed", 0)), int(res.get("leaked", 0))])
		_press("Primary")
		if not blend_back_shot and _raid_view() != null and _raid_view().blending():
			blend_back_shot = true
			await _story_blend("blend_back", "back to the noir stage")
		await _rs1b_show()
	if g.c.screen == BCampaignState.SCREEN_AFTER:
		await _rs1b_show()
		await _result_alone("result")
		_shots[_shots.size() - 1]["caption"] = "The raid is over: the final result on the stage"
		await _after_report("after_report")
		_shots[_shots.size() - 1]["caption"] = "After-action report: held or lost, kills, leaks, credits kept, heat, crew"
	else:
		_missing("after_report")
