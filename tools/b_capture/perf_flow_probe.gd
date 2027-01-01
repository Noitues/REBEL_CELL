extends Node
## PERF1 frame-time probe: plays the Campaign B flow in real time (no fixed clock) and prints per-phase frame stats
## (mean / p95 / max ms, frames over 33 and 100 ms, process vs render CPU vs GPU, draw calls, nodes). Phases: the title idle,
## the map idle, the jack-in (map to street), the street idle, the room click into the fight (t2_t3), the fight idle, the
## fight's end into the reward page, the reward back to the street. Every frame over HITCH_MS is listed with its phase.
## Windowed only (vsync off):
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 res://tools/b_capture/perf_flow_probe.tscn -- [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const IDLE_SEC := 4.0
## LIFE1: seconds between a shot and its second frame.
const SHOT_GAP_S := 1.2
const SETTLE_FRAMES := 20
const STEP_CAP := 1500
const VEIL_CAP_S := 120.0  # PERF3: the loading veil (city model + session on a worker) lasts seconds, not frames
const HITCH_MS := 50.0
## PERF4: an intent (the session move and the screen's synchronous refresh) over this is printed.
const INTENT_MS := 30
## Seconds of the jack-out and the map's return measured as one phase.
const BACK_SEC := 12.0
## A hitch over this lists its frame's top timed functions (--perf-trace).
var SPAN_DUMP_MS := 150.0  # --span-dump=<ms>

var _seed := 7
## Seconds the title is left to run before the new campaign (--title-sec=); its city builds meanwhile.
var _title_sec := IDLE_SEC
## A folder for a PNG at the end of every idle phase (--shots=); none when empty.
var _shots := ""
var game: BGame = null
var _phase := "boot"
var _rows: Dictionary = {}  # phase -> Array of [frame_ms, proc_ms, cpu_ms, gpu_ms, draws]
var _hitches: PackedStringArray = PackedStringArray()
## The SubViewports measured too (rescanned every SUB_SCAN_FRAMES frames): the 3D cities render in them.
var _subs: Array = []
## Phase -> {label: exclusive usec} (--perf-trace).
var _phase_excl: Dictionary = {}
const SUB_SCAN_FRAMES := 30
var _last_us := 0
## PERF4: the flow driver's own thinking (it forecasts every card x target before a fight move) is not the game's: its
## microseconds are taken out of the frame they fall in.
var _skip_us := 0
var _t0 := 0
## Experiment (--freeze-fight): the street's city stops rendering while a fight or reward shows over it.
var _freeze_fight := false
var _frozen_vps: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--span-dump="):
			SPAN_DUMP_MS = float(a.trim_prefix("--span-dump="))
		if a.begins_with("--title-sec="):
			_title_sec = float(a.trim_prefix("--title-sec="))
		if a.begins_with("--shots="):
			_shots = a.trim_prefix("--shots=")
		if a == "--no-life":  # LIFE1: held picture only (no moving lights over it), for the A/B sheet
			var lc: CityConfig = CityView3D.CONFIG
			lc.life_groups = PackedStringArray()
		if a.begins_with("--life-lift="):  # LIFE2: tune the overlay camera
			var lc1: CityConfig = CityView3D.CONFIG
			lc1.life_cam_lift_bu = float(a.trim_prefix("--life-lift="))
		if a.begins_with("--life-lit-min="):  # LIFE3: tune the facade life
			var lc3: CityConfig = CityView3D.CONFIG
			lc3.life_facade_lit_min = float(a.trim_prefix("--life-lit-min="))
		if a.begins_with("--life-gain="):
			var lc4: CityConfig = CityView3D.CONFIG
			lc4.life_facade_gain = float(a.trim_prefix("--life-gain="))
		if a.begins_with("--life-focus="):
			var lc2: CityConfig = CityView3D.CONFIG
			lc2.life_cam_focus_bu = float(a.trim_prefix("--life-focus="))
		if a == "--pz2":  # PZ2B: the netrun lot on the final stretch (zr_pz2_on) for the flag on / off A/B
			var lc5: CityConfig = CityView3D.CONFIG
			lc5.zr_pz2_on = true
		if a == "--freeze-fight":
			_freeze_fight = true
		if a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_t0 = Time.get_ticks_usec()
	_phase = "boot_to_title"
	print("PERF boot: engine to probe ready %d ms" % Time.get_ticks_msec())
	var t_l := Time.get_ticks_msec()
	var gscene: PackedScene = load("res://scenes/b/b_game.tscn")
	print("PERF boot: load b_game.tscn %d ms" % (Time.get_ticks_msec() - t_l))
	t_l = Time.get_ticks_msec()
	game = gscene.instantiate()
	print("PERF boot: instantiate %d ms" % (Time.get_ticks_msec() - t_l))
	t_l = Time.get_ticks_msec()
	add_child(game)
	print("PERF boot: add_child (ready) %d ms" % (Time.get_ticks_msec() - t_l))
	_last_us = Time.get_ticks_usec()
	_run.call_deferred()


func _process(_d: float) -> void:
	if _freeze_fight and game != null and game.street_bg != null and is_instance_valid(game.street_bg):
		var frozen: bool = _phase.begins_with("fight") or _phase.begins_with("reward") or _phase == "rest_of_run"
		for sv in game.street_bg.find_children("*", "SubViewport", true, false):
			var svp := sv as SubViewport
			if frozen and svp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
				svp.render_target_update_mode = SubViewport.UPDATE_DISABLED
				_frozen_vps[svp] = true
			elif not frozen and _frozen_vps.has(svp):
				svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				_frozen_vps.erase(svp)
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us - _skip_us) / 1000.0
	_skip_us = 0
	_last_us = now
	var vp := get_viewport().get_viewport_rid()
	if Engine.get_process_frames() % SUB_SCAN_FRAMES == 0:
		_subs.clear()
		for sv in get_tree().root.find_children("*", "SubViewport", true, false):
			RenderingServer.viewport_set_measure_render_time((sv as SubViewport).get_viewport_rid(), true)
			_subs.append(sv)
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
	for sv2 in _subs:
		if not is_instance_valid(sv2) or not (sv2 as SubViewport).is_inside_tree():
			continue
		var r: RID = (sv2 as SubViewport).get_viewport_rid()
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(r)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(r)
	var row := [ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, cpu, gpu,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
	if not _rows.has(_phase):
		_rows[_phase] = []
	(_rows[_phase] as Array).append(row)
	if _phase == "map_to_street":  # PERF6: the jack-in's loading frames and its zoom frames, listed apart
		var sub := "m2s_load" if (game.jacking or game.loading()) else "m2s_zoom"
		if not _rows.has(sub):
			_rows[sub] = []
		(_rows[sub] as Array).append(row)
		if "--m2s-frames" in OS.get_cmdline_user_args():
			print("M2S %s %.1f ms proc %.1f cpu %.1f gpu %.1f draws %d nodes %d" % [sub, ms, row[1], row[2], row[3], row[4], row[5]])
	if ms > HITCH_MS:
		print("PERFHIT %s %.0f ms" % [_phase, ms])
		_hitches.append("%s %.0f ms at %.2f s (proc %.1f cpu %.1f gpu %.1f)" % [_phase, ms, (now - _t0) / 1e6, row[1], row[2], row[3]])
		if PerfSpan.enabled() and ms > SPAN_DUMP_MS:
			print("    top: " + ", ".join(PerfSpan.top(PerfSpan.frame_excl, 12)))
	if PerfSpan.enabled():
		if not _phase_excl.has(_phase):
			_phase_excl[_phase] = {}
		var pe: Dictionary = _phase_excl[_phase]
		for k in PerfSpan.frame_excl:
			pe[k] = int(pe.get(k, 0)) + int(PerfSpan.frame_excl[k])
	PerfSpan.frame_excl.clear()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	var end := Time.get_ticks_usec() + int(s * 1e6)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame


func _street() -> Control:
	if game.street_bg != null and is_instance_valid(game.street_bg):
		return game.street_bg
	if game.view != null and is_instance_valid(game.view) and game.view.has_method("can_dock"):
		return game.view
	return null


func _busy() -> bool:
	if game.jacking or game.loading() or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()):
		return true
	var v: Control = _street()
	if v == null:
		return false
	var z: CityZoomToRun = v.get("zoom")
	if z != null and is_instance_valid(z) and z.playing:
		return true
	var mo: BStreetMotion = v.get("motion")
	return mo != null and (mo.playing() or mo.fading())


func _until_idle(p: String) -> void:
	_phase = p
	var idle := 0
	var n := 0
	while n < STEP_CAP and idle < SETTLE_FRAMES:
		await get_tree().process_frame
		idle = 0 if _busy() else idle + 1
		n += 1


func _idle(p: String) -> void:
	_phase = p
	if p == "street_idle" and "--street-only" in OS.get_cmdline_user_args():  # LIFE4: the street's city finishes its staged build first
		for i in STEP_CAP * 4:
			var all_built := true
			for n in get_tree().root.find_children("*", "CityView3D", true, false):
				all_built = all_built and (n as CityView3D).built()
			if all_built:
				break
			await get_tree().process_frame
		await _secs(2.0)
	await _secs(IDLE_SEC)
	if p == "fight_idle" or p == "map_steady" or p == "street_idle":
		_print_viewports(p)
	if p == "street_idle":
		_print_street_traffic()
	if _shots != "":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_shots)
		get_viewport().get_texture().get_image().save_png(_shots.path_join(p + ".png"))
		if game != null and game.street_bg != null and is_instance_valid(game.street_bg) and game.street_bg.get("_city") != null:
			var lt: Texture2D = (game.street_bg.get("_city") as CityView3D).life_texture()  # LIFE1: the overlay's own picture
			var cv := game.street_bg.get("_city") as CityView3D
			var dbg := PackedStringArray()
			for gi: GeometryInstance3D in cv.life_nodes():
				dbg.append("%s:%d:%s:%s" % [gi.name, gi.layers, str(gi.is_visible_in_tree()), str(gi.global_position)])
			if "--life-all" in OS.get_cmdline_user_args() and cv._life_cam != null:  # control: the overlay camera sees the whole world
				cv._life_cam.cull_mask = 0xFFFFF
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
			var cmn: Node = cv.find_child("CityMotion", false, false)
			if cmn != null and cmn.get("layers") != null:  # LIFE2: why the sky cars draw or not
				var ml := cmn.get("layers") as CityMotionLayers
				print("LIFE2DBG ", p, " under=", ml.under_board, " view=", ml.view, " tier=", ml.car_tier, " bu_px=", ml._bu_per_px, " rm=", Settings.reduce_motion, " skyvis=", ml.sky_cars_visible(), " planhide=", ml.plan_hide_bu_per_px)
			for gi2: GeometryInstance3D in cv.life_nodes():
				if gi2.name == "SkyCars2" or gi2.name == "StreetCars":
					var chain := ""
					var q: Node = gi2
					while q != null and q != cv:
						chain += "%s=%s " % [q.name, str((q as Node3D).visible) if q is Node3D else "-"]
						q = q.get_parent()
					print("LIFE2CHAIN ", p, " ", gi2.name, " ", chain, " aabb=", gi2.get_aabb(), " matte=", cv._life_matte.count() if cv._life_matte != null else -1)
			for ln2: StringName in [&"buildings", &"landmarks"]:
				var kinds := {}
				var stack: Array[Node] = [cv.layer(ln2)]
				while not stack.is_empty():
					var nn: Node = stack.pop_back()
					if nn is GeometryInstance3D:
						var kk := "%s/vis=%s/mat=%s" % [nn.get_class(), str((nn as Node3D).is_visible_in_tree()), str((nn as GeometryInstance3D).material_override != null)]
						kinds[kk] = int(kinds.get(kk, 0)) + 1
					stack.append_array(nn.get_children())
				print("LIFE2KINDS ", p, " ", ln2, " ", kinds)
			print("LIFEDBG ", p," n=", dbg.size(), " ", ", ".join(dbg.slice(0, 12)), " cam=", cv.camera.global_transform, " size=", cv.camera.size, " vp=", cv.life_texture().get_size() if cv.life_texture() != null else "none")
			if "--life-lanes" in OS.get_cmdline_user_args() and cmn != null and cv._life_cam != null:
				# LIFE3 item 1: are car lanes in the docked frustum, and does the car shader draw in the overlay at a lane?
				var ml3 := cmn.get("layers") as CityMotionLayers
				var planes_l := CityLifeMatte.outward_planes(cv._life_cam)
				var planes_c := CityLifeMatte.outward_planes(cv.camera)
				var best_pt := Vector3.ZERO
				var best_d := INF
				for kind: String in ["street_rows", "rows"]:
					var n_l := 0
					var n_c := 0
					var n_all := 0
					for row: Dictionary in ml3.lanes.get(kind):
						for pt: Vector3 in row["points"]:
							n_all += 1
							var bx := AABB(pt - Vector3.ONE, Vector3.ONE * 2.0)
							if CityLifeMatte.in_frustum(bx, planes_l):
								n_l += 1
							if CityLifeMatte.in_frustum(bx, planes_c):
								n_c += 1
							var dd := pt.distance_to(cv.camera.global_position)
							if kind == "street_rows" and dd < best_d:
								best_d = dd
								best_pt = pt
					print("LIFE3LANES ", p, " ", kind, " points=", n_all, " in_overlay_frustum=", n_l, " in_city_frustum=", n_c)
				print("LIFE3LANES nearest street lane point ", best_pt, " dist ", best_d, " camera ", cv.camera.global_position, " size ", cv.camera.size)
				if lt != null:
					RenderingServer.frame_pre_draw.disconnect(cv._life_sync)
					cv._life_cam.global_transform = Transform3D(Basis.looking_at(Vector3(0.001, -1, 0.001), Vector3.UP), best_pt + Vector3.UP * 60.0)
					cv._life_cam.size = 40.0
					var lit_max := 0
					for si in 12:
						await _secs(0.5)
						var im3 := lt.get_image()
						var lit3 := 0
						for yy in range(0, im3.get_height(), 2):
							for xx in range(0, im3.get_width(), 2):
								var c3 := im3.get_pixel(xx, yy)
								if c3.r + c3.g + c3.b > 0.06:
									lit3 += 1
						lit_max = maxi(lit_max, lit3)
						if si == 4:
							im3.save_png(_shots.path_join(p + "_lane_aim.png"))
					print("LIFE3AIM ", p, " lit px max over 6 s with the overlay camera 60 bu over the nearest street lane point: ", lit_max)
					RenderingServer.frame_pre_draw.connect(cv._life_sync)
			var ltr: Variant = game.street_bg.get("_life_tex")  # LIFE3: is the overlay's rect on the screen?
			if ltr != null and is_instance_valid(ltr):
				var tr := ltr as TextureRect
				print("LIFE3TEX ", p, " vis=", tr.is_visible_in_tree(), " rect=", tr.get_global_rect(), " mod=", tr.modulate, " idx=", tr.get_index(), " parent=", tr.get_parent().name, " tex=", tr.texture != null)
			else:
				print("LIFE3TEX ", p, " none")
			if lt != null:
				lt.get_image().save_png(_shots.path_join(p + "_life_raw.png"))
			if "--life-seq" in OS.get_cmdline_user_args() and lt != null:
				# LIFE2: the overlay's lit pixels every 0.5 s for 12 s (are cars ever in frame?)
				var counts := PackedInt32Array()
				for si in 24:
					var im := lt.get_image()
					var lit := 0
					for yy in range(0, im.get_height(), 2):
						for xx in range(0, im.get_width(), 2):
							var c := im.get_pixel(xx, yy)
							if c.r + c.g + c.b > 0.06:
								lit += 1
					counts.append(lit)
					if si == 6 or si == 14:
						im.save_png(_shots.path_join("%s_seq%d.png" % [p, si]))
					await _secs(0.5)
				print("LIFE2SEQ ", p, " ", counts)
			if "--life-proof" in OS.get_cmdline_user_args() and lt != null and cv._life_matte != null:
				# LIFE2 item 2: bright boxes on the overlay's layer at growing depth along the view axis; the matte hides the ones behind a solid
				var proof: Array[MeshInstance3D] = []
				var pm := StandardMaterial3D.new()
				pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				pm.albedo_color = Color(1.0, 0.9, 0.2)
				var depths := [4.0, 30.0, 60.0, 100.0, 160.0, 240.0, 340.0, 480.0]
				for k in depths.size():
					var bx := MeshInstance3D.new()
					bx.mesh = BoxMesh.new()
					(bx.mesh as BoxMesh).size = Vector3(1.6, 1.6, 1.6)
					bx.material_override = pm
					bx.layers = 1 << (CityView3D.CONFIG.life_layer_bit - 1)
					cv.add_child(bx)
					bx.global_position = cv._life_cam.global_position - cv._life_cam.global_basis.z * float(depths[k]) + cv._life_cam.global_basis.x * (-7.0 + 2.0 * k)
					proof.append(bx)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				cv.life_texture().get_image().save_png(_shots.path_join(p + "_proof_matte.png"))
				cv._life_matte.clear()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				cv.life_texture().get_image().save_png(_shots.path_join(p + "_proof_nomatte.png"))
				for bx2 in proof:
					bx2.queue_free()
		if p == "street_idle":  # LIFE4: the street city's own picture (under the rooms), frame A
			for n in get_tree().root.find_children("*", "CityView3D", true, false):
				(n as CityView3D).get_texture().get_image().save_png(_shots.path_join(p + "_city.png"))
		await _secs(SHOT_GAP_S)  # LIFE1: a second frame, to show what moved
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join(p + "_b.png"))
		if p == "street_idle":
			for n in get_tree().root.find_children("*", "CityView3D", true, false):
				(n as CityView3D).get_texture().get_image().save_png(_shots.path_join(p + "_city_b.png"))


## LIFE4: the street city's traffic state (groups, the street cut, the sky cars).
func _print_street_traffic() -> void:
	for n in get_tree().root.find_children("*", "CityView3D", true, false):
		var cv := n as CityView3D
		var cm: Node = cv.find_child("CityMotion", false, false)
		var ml: CityMotionLayers = cm.get("layers") if cm != null else null
		var sm: ShaderMaterial = ml.get("_street_mat") if ml != null else null
		var kids := PackedStringArray()
		for c in cv.get_children():
			kids.append("%s:%s" % [c.name, c.get_class()])
		print("LIFE4KIDS %s cm=%s layers=%s" % [", ".join(kids), str(cm), str(cm.get("layers")) if cm != null else "-"])
		print("LIFE4MODEL model %s camera %s staged %s built %s" % [str(cv.model != null), str(cv.camera != null), str(cv.staged_build), str(cv.built())])
		print("LIFE4ST %s traffic %s sky %s sky_cars %s street_cut_on %s overlay %s" % [cv.name, 
			str(cv.layer(&"traffic").visible if cv.layer(&"traffic") != null else null), str(cv.layer(&"sky").visible if cv.layer(&"sky") != null else null),
			str(ml.sky_cars_visible() if ml != null else null), str(sm.get_shader_parameter(&"cut_on")) if sm != null else "-", str(cv.life_overlay_on())])


## The SubViewports in the tree: name, size, update mode (0 disabled, 1 once, 2 when visible, 3 always), 3D scale, visible, nodes.
func _print_viewports(p: String) -> void:
	for sv in get_tree().root.find_children("*", "SubViewport", true, false):
		var v := sv as SubViewport
		print("PERFVP %s %s %s size %s mode %d scale %.2f nodes %d path %s" % [p, v.name, v.get_class(), str(v.size), v.render_target_update_mode,
			v.scaling_3d_scale, v.find_children("*", "", true, false).size(), str(v.get_path()).right(70)])


func _central_option(v: Control) -> int:
	var ids: Array = (v.call("next_ids") as Array).duplicate()
	IdSort.sort_ids(ids)
	var best := -1
	var best_d := INF
	var mid: Vector2 = v.size * 0.5
	for id in ids:
		var r: Rect2 = v.call("room_rect", int(id))
		if r.has_area() and r.get_center().distance_to(mid) < best_d:
			best_d = r.get_center().distance_to(mid)
			best = int(id)
	return best


func _run() -> void:
	print("PERF boot to title %d ms" % Time.get_ticks_msec())
	await _frames(2)
	game.loader.ask_new(_seed)  # PERF2: as the title does for the seed it shows
	var t_pf := Time.get_ticks_msec()
	await _idle("title_idle")
	if "--title-only" in OS.get_cmdline_user_args():  # LIFE4: the title's two frames only
		get_tree().quit(0)
		return
	for i in STEP_CAP * 4:
		if CityModel.shared_if_built(CityView3D.CONFIG, BGame.city_seed_of(_seed)) != null:
			break
		await get_tree().process_frame
	print("PERF prefetch built after %d ms" % (Time.get_ticks_msec() - t_pf))
	_phase = "new_campaign"
	game.new_campaign(_seed)
	await _frames(2)
	var veil_end := Time.get_ticks_usec() + int(VEIL_CAP_S * 1e6)
	while game.loading() and Time.get_ticks_usec() < veil_end:
		await get_tree().process_frame
	await _until_idle("new_campaign")
	await _idle("map_idle")
	var jacked := false
	var fought := false
	var rested := false
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null and game.street_bg == null:
			await _until_idle("street_settle" if not fought else "rest_settle")
			var v: Control = _street()
			if v != null and bool(v.call("can_dock")):
				var pick: int = _central_option(v)
				var nd: StreetNodeState = c.street.node(pick) if pick >= 0 else null
				if not fought and nd != null and (nd.type == StreetNodeState.T_FIGHT or nd.type == StreetNodeState.T_RACK):
					await _idle("street_idle")
					if "--street-only" in OS.get_cmdline_user_args():  # LIFE4: the street's two frames only
						get_tree().quit(0)
						return
					_phase = "t2_t3_into_fight"
					var t_go := Time.get_ticks_usec()
					game.apply_intent("go:%d" % pick)
					print("PERF intent go %d ms" % ((Time.get_ticks_usec() - t_go) / 1000))
					await _until_idle("t2_t3_into_fight")
					await _idle("fight_idle")
					fought = true
					continue
		var t_bot := Time.get_ticks_usec()
		var m: String = Driver.next_move(game.gs)
		_skip_us += Time.get_ticks_usec() - t_bot
		if m == "":
			break
		var screen0: String = c.screen
		var ended: bool = c.screen == BCampaignState.SCREEN_FIGHT and c.fight != null and c.fight.outcome != ""
		if not jacked and screen0 == BCampaignState.SCREEN_MAP:
			_phase = "map_to_street"
		var t_in := Time.get_ticks_usec()
		var res: Dictionary = game.apply_intent(m)
		var in_ms := (Time.get_ticks_usec() - t_in) / 1000
		if in_ms > INTENT_MS:
			print("PERF intent %s %d ms (%s)" % [m, in_ms, _phase])
		if not bool(res["ok"]):
			print("PERF refused %s" % m)
			break
		var screen1: String = game.gs.c.screen
		if not jacked and screen0 == BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_NETRUN:
			jacked = true
			await _until_idle("map_to_street")
		elif ended and screen1 == BCampaignState.SCREEN_REWARD:
			await _until_idle("fight_end_to_reward")
			await _idle("reward_idle")
		elif screen0 == BCampaignState.SCREEN_REWARD and screen1 != BCampaignState.SCREEN_REWARD and fought and not rested:
			rested = true
			await _until_idle("reward_to_street")
		elif jacked and screen0 != BCampaignState.SCREEN_MAP and screen1 == BCampaignState.SCREEN_MAP:
			_phase = "back_to_map"
			await _secs(BACK_SEC)
			await _idle("map_idle_2")
			# PERF2: the map once its city is fully built (every chunk placed), then a steady stretch
			_phase = "map_building"
			for i in STEP_CAP:
				var mv: Control = game.view
				if mv == null or not mv.has_method("city_built") or bool(mv.call("city_built")):
					break
				await get_tree().process_frame
			await _idle("map_steady")
			break
		elif _busy():
			await _until_idle(_phase if (_phase.begins_with("fight") or rested) else "fight_moves")
		else:
			if c.screen == BCampaignState.SCREEN_FIGHT:
				_phase = "fight_moves" if not rested else "rest_of_run"
			elif rested:
				_phase = "rest_of_run"
			await _frames(1)
	set_process(false)  # the report's own printing (~0.3 s) is not a frame of the last phase
	_report()
	get_tree().quit(0)




func _report() -> void:
	var order: Array = _rows.keys()
	for p in order:
		var rs: Array = _rows[p]
		if rs.is_empty():
			continue
		var fm: Array = rs.map(func(r: Array) -> float: return r[0])
		fm.sort_custom(func(a: float, b: float) -> bool: return a < b)
		var sum := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var over33 := 0
		var over100 := 0
		for r in rs:
			for i in 6:
				sum[i] += float(r[i])
			if r[0] > 33.0:
				over33 += 1
			if r[0] > 100.0:
				over100 += 1
		var n := float(rs.size())
		print("PERF %-22s n=%4d mean %6.1f ms p95 %6.1f max %7.1f >33ms %3d >100ms %2d | proc %5.1f cpu %5.1f gpu %5.1f draws %5.0f nodes %5.0f" % [
			p, rs.size(), sum[0] / n, fm[int(n * 0.95) if int(n * 0.95) < fm.size() else fm.size() - 1], fm[-1], over33, over100,
			sum[1] / n, sum[2] / n, sum[3] / n, sum[4] / n, sum[5] / n])
	for h in _hitches:
		print("PERFHITCH " + h)
	for ph in _phase_excl:
		var nf: int = (_rows.get(ph, []) as Array).size()
		var d: Dictionary = _phase_excl[ph]
		var per := {}
		for k in d:
			per[k] = int(d[k]) / maxi(nf, 1)
		print("PERFPHASE %s per-frame: %s" % [ph, ", ".join(PerfSpan.top(per, 12))])
	if PerfSpan.enabled():
		print("PERFTOTAL exclusive: " + ", ".join(PerfSpan.top(PerfSpan.total_excl, 40)))
		print("PERFTOTAL inclusive: " + ", ".join(PerfSpan.top(PerfSpan.total_incl, 40)))
