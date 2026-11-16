extends Node
## P3 prototype lab: the daemon travel to a stop block and the HOME hit, in the real tide screen's world (the real HQ scene and city camera). A seeded Solace campaign
## opens its raid like tide_ui_capture; the lab then draws its own moment over the city from tide_look.tres (ribbon in the 3D city, head and effects on a 2D layer).
## Windowed only (python tools/run_windowed.py --log <f> -- --resolution 1920x1080 res://tools/raid_tide/tide_proto_lab.tscn -- --out=<abs dir> ...). User args:
##   --moment=daemon|home|probe  --reduce  --capture (step the frame clock, save every frame as PNG)  --perf (wall clock, report frame times)  --seed=N
##   --type=D|N|E  --frames=N (override length)  --pre=N (frames to settle before the moment)

const HQ := preload("res://scenes/hq/hq_scene.tscn")
const MODEL_WAIT_FRAMES := 2400
const SETTLE_FRAMES := 40
const START_HEAT := 80
const SEED := 7
## The ribbon's mesh step along the route (BU): it follows the terrain between corners.
const DENSE_STEP_BU := 6.0
## The route's corners keep every bend of at least this many BU (the street grid's staircases are straightened).
const SIMPLIFY_BU := 3.0
## The raid frame of the plates: ortho BU across the screen (STYLE_CONTRACT 2 is 394.6 at zoom 1.5; the whole route needs a little more).
const ORTHO_BU := 400.0
## The home moment is framed tighter (ortho BU) on the last stretch of its route.
const ORTHO_HOME_BU := 330.0
## The home moment frames the last stretch of its route (BU) so HOME and the approach fill the frame.
const FRAME_TAIL_BU := 150.0
## The golden plates camera (--plate-cam): zoom about this plate px.
const PLATE_ZOOM := 1.5
const PLATE_CEN := Vector2(722.0, 500.0)

var _out := ""
var _moment := "daemon"
var _reduce := false
var _capture := false
var _perf := false
var _baseline := false
var _plate_cam := false
## Close-up checks: --zoom=Z (multiplies the plate camera's zoom) and --cen=x,y (plate px brought to the screen centre).
var _zoom := PLATE_ZOOM
var _cen := PLATE_CEN
var _from := 0
var _stop := "t2_virus"
var _seed := SEED
var _type := ""
var _frames := 0
var _hq: Control = null
var _screen: TideRaidScreen = null
var _city: NeonCity = null
## Round 43: the raid-mode city grade (the forecast, reveal, impact and home-hit beats wear it in the game: TideRaidGrade).
var _raid_grade := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--moment="):
			_moment = a.trim_prefix("--moment=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--type="):
			_type = a.trim_prefix("--type=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
		elif a == "--reduce":
			_reduce = true
		elif a == "--capture":
			_capture = true
		elif a == "--perf":
			_perf = true
		elif a.begins_with("--from="):
			_from = int(a.trim_prefix("--from="))
		elif a.begins_with("--stop="):
			_stop = a.trim_prefix("--stop=")
		elif a == "--baseline":
			_baseline = true
		elif a == "--plate-cam":
			_plate_cam = true
		elif a.begins_with("--set="):
			var kvs := a.trim_prefix("--set=").split("=")
			(load("res://content/config/city_config.tres") as Resource).set(kvs[0], float(kvs[1]) if kvs[1] != "false" and kvs[1] != "true" else (kvs[1] == "true"))
		elif a == "--raid-grade":
			_raid_grade = true
		elif a.begins_with("--zoom="):
			_zoom = float(a.trim_prefix("--zoom="))
		elif a.begins_with("--cen="):
			var xy := a.trim_prefix("--cen=").split(",")
			_cen = Vector2(float(xy[0]), float(xy[1]))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.path = "user://tide_proto_settings.json"
	Settings.reduce_motion = _reduce
	SaveService.save_dir = "user://saves/tide_proto"
	RunManager.save_slot = "gut_tide_proto"
	RunManager.scene_switching_enabled = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await get_tree().process_frame
	await _run()
	print("PROTO DONE")
	RunManager.delete_save()
	get_tree().quit(0)


## The campaign state of tide_ui_capture's first raid (HOME damaged, a district DOWN, Heat 80).
func _setup() -> void:
	RunManager.new_campaign(_seed)
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	c.schematics = 300
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, 4):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.heat = START_HEAT
	c.raids_won = 0
	c.raids_lost = 0
	c.grid.site(ring[0])["condition"] = GridState.Condition.DOWN
	c.grid.home_integrity -= 6
	c.grid.site(c.grid.home_site_id)["integrity"] = c.grid.home_integrity
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})


func _settle(n: int = SETTLE_FRAMES) -> void:
	for i in n:
		await get_tree().process_frame


func _boot() -> bool:
	_hq = HQ.instantiate()
	get_tree().root.add_child(_hq)
	_hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	_hq.new_campaign(_seed)
	_setup()
	_hq.show_raid()
	_city = _hq.wireframe.city
	for i in MODEL_WAIT_FRAMES:
		var view: CityView3D = _city.view3d
		if view != null and view.model != null and view._pending.is_empty() and view.chunks_built() > 0:
			break
		await get_tree().process_frame
	await _settle(SETTLE_FRAMES * 2)
	_screen = _hq.tide_screen
	return _screen != null


func _run() -> void:
	if not await _boot():
		print("PROTO FAIL no tide screen")
		return
	if _moment == "probe":
		await _probe()
	else:
		await _moment_run()
	_hq.queue_free()


## The route of beam line `ln` as world points: the street between each pair of Sites laid on the ground. Returns {logic (corners), marks (Site id -> distance along)}.
func _route(ln: Dictionary) -> Dictionary:
	var layer := _screen.layer
	var v3: CityView3D = _city.view3d
	var ids: Array = [layer.core]
	ids.append_array(ln["cells"])
	if bool(ln["home"]):
		ids.append(layer.home)
	var lots: Array[Vector2] = []
	var marks := {}
	var run_lots: Array[float] = []
	for i in ids.size() - 1:
		var seg := layer.overlay.route_between(StringName(String(ids[i])), StringName(String(ids[i + 1])))
		for q in seg:
			if lots.is_empty() or lots[lots.size() - 1].distance_to(q) > 0.01:
				lots.append(q)
		marks[String(ids[i + 1])] = lots.size() - 1
	marks[String(ids[0])] = 0
	var raw := PackedVector3Array()
	for q in lots:
		raw.append(v3.ground_world(q))
	var keep := {0: true, raw.size() - 1: true}
	for k in marks:
		keep[int(marks[k])] = true
	var logic := PackedVector3Array()
	var dist := {}
	var cut_idx: Array = keep.keys()
	cut_idx.sort_custom(func(a: int, b: int) -> bool: return a < b)  # cut indices, ascending (not ids)
	var run := 0.0
	logic.append(raw[0])
	for ci in range(1, cut_idx.size()):
		var piece := raw.slice(int(cut_idx[ci - 1]), int(cut_idx[ci]) + 1)
		var simple := _rdp(piece, SIMPLIFY_BU)
		for j in range(1, simple.size()):
			run += simple[j - 1].distance_to(simple[j])
			logic.append(simple[j])
		for k in marks:
			if int(marks[k]) == int(cut_idx[ci]):
				dist[k] = run
	dist[String(ids[0])] = 0.0
	return {"logic": logic, "lots": lots, "marks": dist}


## Ramer-Douglas-Peucker on the plan (x, z): `pts` with the points that bend it by less than `tol` BU dropped.
func _rdp(pts: PackedVector3Array, tol: float) -> PackedVector3Array:
	if pts.size() < 3:
		return pts
	var a := Vector2(pts[0].x, pts[0].z)
	var b := Vector2(pts[pts.size() - 1].x, pts[pts.size() - 1].z)
	var worst := -1.0
	var wi := 0
	for i in range(1, pts.size() - 1):
		var q := Vector2(pts[i].x, pts[i].z)
		var dd := absf((b - a).cross(q - a)) / maxf((b - a).length(), 0.0001) if a != b else q.distance_to(a)
		if dd > worst:
			worst = dd
			wi = i
	if worst <= tol:
		return PackedVector3Array([pts[0], pts[pts.size() - 1]])
	var left := _rdp(pts.slice(0, wi + 1), tol)
	var right := _rdp(pts.slice(wi), tol)
	var out := left.duplicate()
	for j in range(1, right.size()):
		out.append(right[j])
	return out


## `pts` cut at `dist` BU (the cut point added).
func _cut(pts: PackedVector3Array, dist: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var run := 0.0
	out.append(pts[0])
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		if run + seg >= dist:
			out.append(pts[i - 1].lerp(pts[i], clampf((dist - run) / maxf(seg, 0.0001), 0.0, 1.0)))
			return out
		run += seg
		out.append(pts[i])
	return out


## `pts` with extra points so that none is more than `step` BU from the next, each dropped on the ground (the ribbon follows the terrain).
func _dense(pts: PackedVector3Array, step: float) -> PackedVector3Array:
	var v3: CityView3D = _city.view3d
	var out := PackedVector3Array()
	out.append(pts[0])
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for k in range(1, n + 1):
			var w := a.lerp(b, float(k) / float(n))
			var lot := CityIsoCamera.world_to_lot(v3.cfg, w)
			out.append(Vector3(w.x, v3.ground_world(lot).y, w.z))
	return out


func _line(key: String, idx: int) -> Dictionary:
	return _screen.flow.raid.ctx.draw[key][idx]


func _moment_run() -> void:
	var lk := TideFx.look()
	var v3: CityView3D = _city.view3d
	_screen.visible = false
	_hq.city_overlay.visible = false
	_city.view3d.set_network(null)
	for c in _hq.get_children():
		if c != _hq.wireframe and c is CanvasItem:
			(c as CanvasItem).visible = false
	var ln := _line("known", 0) if _moment == "daemon" else _line("cands", 2)
	var typ := _type if _type != "" else String(ln["type"])
	var r := _route(ln)
	var logic: PackedVector3Array = r["logic"]
	var path := logic
	if _moment == "daemon":
		var stop_at := _stop
		path = _cut(logic, float((r["marks"] as Dictionary)[stop_at]) - lk.stop_block_gap_bu)
	var dense := _dense(path, DENSE_STEP_BU)
	# The head and the timing follow the same rounded route the braid is laid on (every corner a fillet arc).
	path = TideRibbon.fillet(TideRibbon.corners_of(path), lk.ribbon_fillet_bu, 2)
	var framed := path
	if _moment == "home":
		framed = PackedVector3Array()
		var from := TideFx.path_len(logic) - FRAME_TAIL_BU
		var acc := 0.0
		for i in logic.size():
			if i > 0:
				acc += logic[i - 1].distance_to(logic[i])
			if acc >= from:
				framed.append(logic[i])
	var box := Rect2(Vector2(framed[0].x, framed[0].z), Vector2.ZERO)
	for w in framed:
		box = box.expand(Vector2(w.x, w.z))
	var mid := box.get_center()
	var focus := CityIsoCamera.world_to_lot(v3.cfg, Vector3(mid.x, 0.0, mid.y))
	if not _plate_cam:
		_hq._frame_city(CityMapCamera.scale_for_ortho(_hq.size.x, ORTHO_BU if _moment == "daemon" else ORTHO_HOME_BU), focus, Vector2(0.5, 0.5))
	await _settle(SETTLE_FRAMES * 3)
	if _plate_cam:
		# The golden plates camera (STYLE_CONTRACT 2): zoom 1.5 about plate px (722, 500), as tools/look_parity/parity_capture.gd.
		var iso: CityIsoCamera = v3.iso.copy()
		var pa: Vector3 = v3.unproject(_cen, 0.0)
		var pb: Vector3 = v3.unproject(Vector2(960, 540), 0.0)
		iso.target += pa - pb
		iso.ortho = iso.ortho / _zoom
		v3.set_iso(iso)
		await _settle(SETTLE_FRAMES * 2)
	if _raid_grade:
		v3.set_raid_grade(true, lk, true)
		await _settle(SETTLE_FRAMES)
	var ov := TideProtoOverlay.new()
	ov.name = "ProtoOverlay"
	ov.v3 = v3
	ov.city = _city
	ov.moment = _moment
	ov.reduce = _reduce
	ov.home_world = logic[logic.size() - 1]
	_hq.add_child(ov)
	var ribbon := TideRibbon.new()
	ribbon.name = "Ribbon"
	v3.add_to_layer(&"network", ribbon)
	ribbon.build(dense, typ)
	ov.ribbon = ribbon
	if _baseline:
		ov.visible = false
		ribbon.visible = false
	ov.set_route(path, typ)
	var tl := PackedStringArray()
	for i in ov.times.size():
		tl.append("%.0f/%.0f" % [TideFx.turn_at(path, i), ov.times[i]])
	print("PROTO turns/times ", ",".join(tl), " marks=", r["marks"])
	var total := _frames if _frames > 0 else ov.total_frames()
	print("PROTO moment=%s type=%s reduce=%s path_bu=%.1f dense=%d frames=%d arrive=%.1f px_per_bu=%.3f" % [_moment, typ, _reduce, TideFx.path_len(path), dense.size(), total, ov.t_arrive, ov.px_per_bu(path[0])])
	print("PROTO ribbon first=%s last=%s proj0=%s layer_vis=%s" % [dense[0], dense[dense.size() - 1], ov.proj(dense[0]), v3.layer(&"network").visible])
	await _settle(SETTLE_FRAMES)
	if _perf:
		await _run_perf(ov, total)
	else:
		await _run_frames(ov, total)
	get_tree().root.canvas_transform = Transform2D.IDENTITY


## Steps the frame clock (one render per frame) and saves each frame as a PNG when capturing.
func _run_frames(ov: TideProtoOverlay, total: int) -> void:
	var lk := TideFx.look()
	var f_hit := int(ceil(ov.t_arrive))
	for f in range(_from, total):
		if _moment == "home" and f == f_hit:
			CityMapCamera.shake(TideFx.shake_px(0.0, _reduce), TideFx.frames_secs(float(lk.home_shake_f)))
		if _moment == "home" and CityMapCamera._shake_strength > 0.0:
			CityMapCamera._shake_t0 = Time.get_ticks_msec() - int(1000.0 * TideFx.frames_secs(float(f - f_hit)))
		var off := CityMapCamera.shake_offset()
		get_tree().root.canvas_transform = Transform2D(0.0, off)
		ov.set_frame(float(f))
		await RenderingServer.frame_post_draw
		if _capture:
			var img := get_viewport().get_texture().get_image()
			img.save_png(_out.path_join("f_%04d.png" % f))
		if f % 20 == 0 or off != Vector2.ZERO:
			print("PROTO frame %d off=%s" % [f, off])


## Wall-clock run: the frame times (ms) of the whole moment, p50 / p95 / max. `--baseline` skips the effects (the same city alone).
func _run_perf(ov: TideProtoOverlay, total: int) -> void:
	var lk := TideFx.look()
	var f_hit := int(ceil(ov.t_arrive))
	var times_ms: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	var shaken := false
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var f := TideFx.secs_frames(float(now - t0) / 1000000.0)
		if f >= float(total):
			break
		if _moment == "home" and f >= float(f_hit) and not shaken:
			shaken = true
			CityMapCamera.shake(TideFx.shake_px(0.0, _reduce), TideFx.frames_secs(float(lk.home_shake_f)))
		get_tree().root.canvas_transform = Transform2D(0.0, CityMapCamera.shake_offset())
		ov.set_frame(f)
		times_ms.append(float(now - last) / 1000.0)
		last = now
	times_ms.sort_custom(func(a: float, b: float) -> bool: return a < b)  # frame times, ascending (not ids)
	var n := times_ms.size()
	var sum := 0.0
	for t in times_ms:
		sum += t
	print("PERF moment=%s reduce=%s frames=%d mean_ms=%.2f p50_ms=%.2f p95_ms=%.2f max_ms=%.2f" % [_moment, _reduce, n, sum / float(maxi(n, 1)),
		times_ms[n / 2], times_ms[mini(n - 1, int(float(n) * 0.95))], times_ms[n - 1]])


## Prints the raid's lines and how the overlay's projection compares with the 3D camera's (the ribbon is laid in the 3D city).
func _probe() -> void:
	var flow := _screen.flow
	var layer := _screen.layer
	var d: Dictionary = flow.raid.ctx.draw
	print("PROBE phase=%d home=%s core=%s" % [flow.phase, layer.home, layer.core])
	for key in ["known", "cands", "hunters"]:
		for i in (d[key] as Array).size():
			var ln: Dictionary = d[key][i]
			print("PROBE line %s%d type=%s kind=%s home=%s cells=%s" % [key, i, ln["type"], ln["kind"], ln["home"], ln["cells"]])
	var v3: CityView3D = _city.view3d
	print("PROBE view3d size=%s city size=%s cover=%s" % [v3.size, _city.size, _city.cover_rect()])
	var ids: Array = [layer.core, layer.home]
	var seg := RaidMapAnchor.street(layer.overlay, layer.core, layer.home)
	print("PROBE core->home street pts=%d" % seg.size())
	var cover := _city.cover_rect()
	for q in (layer.overlay.route_between(layer.core, layer.home)).slice(0, 6):
		var w := v3.ground_world(q)
		var pv := v3.project(w)
		var sc := cover.position + pv * (cover.size / Vector2(v3.size))
		var l2 := layer.overlay.grid_point_local(q)
		print("PROBE q=%s 3d->city local=%s overlay local=%s" % [q, sc, l2])
