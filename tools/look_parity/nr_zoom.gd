extends Node
## Netrun zoom prototype capture (art/netrun-zoom): the live r43 city (HQ raid page, seed 7) seen by ONE camera path from the plan frame down to a street.
## Windowed only: bash tools/look_parity/nr_zoom.sh <out dir> <log name> [--stages=1,2,3,4,5] [--layers=0|1|both] [--perf --frames=N] [--path=N]
## Stages: 1 city (the plan frame), 2 x2, 3 district x3, 4 near street (~40 m up), 5 street (~12 m up). Same block as netrun_cel v2: the boulevard at lot rows j -26..-24 by the Solace park.
## --path=N renders N frames of the whole camera move (for Movie Maker: --write-movie ... --fixed-fps 30 --quit-after M).

const HQ := preload("res://scenes/hq/hq_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const MODEL_WAIT_FRAMES := 2400
const SETTLE_FRAMES := 30
const START_HEAT := 80
const SEED := 7
const ZOOM := 1.5
const CEN := Vector2(722.0, 500.0)
const PERF_WARMUP := 60
## The block (lot coordinates): boulevard rows j -26..-24 between lots i -44..-30, the park to its north.
const BLOCK_LOT := Vector2(-37.0, -24.5)
const BLOCK_ZOOM := 3.0
const STREET_FOV := 62.0
## Eye (lot x, lot y, height above the ground in BU), look yaw, pitch (down) for the two perspective stages.
const NEAR_EYE := Vector3(-30.0, -24.4, 20.0)
const NEAR_YAW := 195.0
const NEAR_PITCH := 20.0
const STREET_EYE := Vector3(-32.0, -24.8, 5.0)
const STREET_YAW := 192.0
const STREET_PITCH := 5.0
const FOCUS_BU := 40.0
## The ortho stages hand over to a near-orthographic perspective of this fov for the dive.
const HANDOVER_FOV := 6.0

var _seed := SEED
var _out := ""
var _name := "stage"
var _stages: Array[int] = [1, 2, 3, 4, 5]
var _layers := "0"
var _perf := false
var _frames := 400
var _path := 0
var _hq: Control = null
var _plan: CityIsoCamera = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--name="):
			_name = a.trim_prefix("--name=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--stages="):
			_stages.clear()
			for s in a.trim_prefix("--stages=").split(","):
				_stages.append(int(s))
		elif a.begins_with("--layers="):
			_layers = a.trim_prefix("--layers=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--path="):
			_path = int(a.trim_prefix("--path="))
		elif a == "--perf":
			_perf = true
		elif a.begins_with("--set="):
			var kvs := a.trim_prefix("--set=").split("=")
			(load("res://content/config/city_config.tres") as Resource).set(kvs[0], float(kvs[1]) if kvs[1] != "false" and kvs[1] != "true" else (kvs[1] == "true"))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.path = "user://nr_zoom_settings.json"
	Settings.reduce_effects = false
	Settings.reduce_motion = false
	SaveService.save_dir = "user://saves/nr_zoom"
	RunManager.save_slot = "gut_nr_zoom"
	RunManager.scene_switching_enabled = false
	DisplayServer.window_set_size(SIZE)
	await get_tree().process_frame
	await _run()
	print("NRZOOM DONE")
	RunManager.delete_save()
	get_tree().quit(0)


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


func _holds_city(n: Node) -> bool:
	var city: Node = _hq.wireframe.city
	return n == city or n.is_ancestor_of(city) or city.is_ancestor_of(n)


func _run() -> void:
	_hq = HQ.instantiate()
	get_tree().root.add_child(_hq)
	_hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	_hq.new_campaign(_seed)
	_setup()
	_hq.show_raid()
	var city: NeonCity = _hq.wireframe.city
	for i in MODEL_WAIT_FRAMES:
		var view: CityView3D = city.view3d
		if view != null and view.model != null and view._pending.is_empty() and view.chunks_built() > 0:
			break
		await get_tree().process_frame
	await _settle(SETTLE_FRAMES * 2)
	var s: TideRaidScreen = _hq.tide_screen
	var hidden: Array[CanvasItem] = []
	for c in s.get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			hidden.append(c)
	for c in _hq.get_children():
		if c is CanvasItem and (c as CanvasItem).visible and c != s and not _holds_city(c):
			hidden.append(c)
	var tm := _hq.find_child("TerritoryMarks", true, false)
	if tm is CanvasItem and (tm as CanvasItem).visible:
		hidden.append(tm)
	if s.overlay != null and s.overlay.visible:
		hidden.append(s.overlay)
	for c in hidden:
		c.visible = false
	var v: CityView3D = city.view3d
	var net := v.layer(&"network")
	if net != null:
		net.visible = false
	await _settle(10)
	var iso: CityIsoCamera = v.iso.copy()
	var a: Vector3 = v.unproject(CEN, 0.0)
	var b: Vector3 = v.unproject(Vector2(960, 540), 0.0)
	iso.target += a - b
	iso.ortho = iso.ortho / ZOOM
	_plan = iso
	print("NRZOOM plan ortho=%s target=%s lod=%s" % [iso.ortho, iso.target, v.building_lod])
	if _path > 0:
		await _run_path(v)
	elif _perf:
		await _run_perf(v)
	else:
		var modes: Array[String] = _modes()
		for mode in modes:
			_set_layers(v, mode == "1")
			for st in _stages:
				v.set_iso(stage_cam(v, st))
				await _settle(60)
				_report(v, st)
				await RenderingServer.frame_post_draw
				var f := "%s_%d_%s.png" % [_name, st, "layers" if mode == "1" else "base"]
				get_viewport().get_texture().get_image().save_png(_out.path_join(f))
				await _settle(2)
	_hq.queue_free()


## Hook for the view-only detail layers (CityView3D.set_zoom_layers; absent on the base).
func _set_layers(v: CityView3D, on: bool) -> void:
	if v.has_method(&"set_zoom_layers"):
		v.call(&"set_zoom_layers", on)
	elif on:
		print("NRZOOM layers requested but the view has no set_zoom_layers")


func _report(v: CityView3D, st: int) -> void:
	var i := v.iso
	print("NRZOOM stage=%d ortho=%.1f fov=%.1f yaw=%.1f pitch=%.1f eye=%s lod=%d band=%d bu_per_px=%.4f" % [st, i.ortho, i.fov_deg, i.yaw_deg, i.pitch_deg, i.eye(), v.building_lod, v.band, i.bu_per_px()])


## The camera of stage `st` (1..5); see the header.
func stage_cam(v: CityView3D, st: int) -> CityIsoCamera:
	var c := _plan.copy()
	if st == 1:
		return c
	var blockw := v.lot_world(BLOCK_LOT, 0.0)
	var px := _plan.project(blockw)
	if st == 2:
		c.zoom_about(px, 0.5, 20.0, 2000.0)
		return c
	if st == 3:
		c.zoom_about(px, 1.0 / BLOCK_ZOOM, 20.0, 2000.0)
		c.target = blockw
		c.target.y = 0.0
		return c
	if st == 4:
		return _persp(v, NEAR_EYE, NEAR_YAW, NEAR_PITCH, STREET_FOV)
	return _persp(v, STREET_EYE, STREET_YAW, STREET_PITCH, STREET_FOV)


func _persp(v: CityView3D, eye_def: Vector3, yaw: float, pitch: float, fov: float) -> CityIsoCamera:
	var c := _plan.copy()
	var g := v.model.ground_at(Vector2(eye_def.x, eye_def.y))
	var e := v.lot_world(Vector2(eye_def.x, eye_def.y), 0.0)
	e.y = g + eye_def.z
	c.yaw_deg = yaw
	c.pitch_deg = pitch
	c.fov_deg = fov
	c.ortho = 2.0 * FOCUS_BU * tan(deg_to_rad(fov) * 0.5)
	c.target = e + c.forward() * FOCUS_BU
	return c


## A perspective camera from an eye, angles, fov and focus distance.
func _from_eye(eye: Vector3, yaw: float, pitch: float, fov: float, focus: float) -> CityIsoCamera:
	var c := _plan.copy()
	c.yaw_deg = yaw
	c.pitch_deg = pitch
	c.fov_deg = fov
	c.ortho = 2.0 * focus * tan(deg_to_rad(fov) * 0.5)
	c.target = eye + c.forward() * focus
	return c


## The whole camera move as `n` frames (Movie Maker renders them).
func _run_path(v: CityView3D) -> void:
	_set_layers(v, _layers == "1")
	await _settle(30)
	for f in _path:
		var t := float(f) / float(maxi(_path - 1, 1))
		v.set_iso(path_cam(v, t))
		await _settle(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_out.path_join("path_%03d.jpg" % f), 0.9)


## Camera at path parameter t in 0..1: plan -> x3 district (ortho, t 0..0.35), then a perspective dive through stage 4 (t 0.65) to stage 5.
func path_cam(v: CityView3D, t: float) -> CityIsoCamera:
	var c1 := stage_cam(v, 1)
	var c3 := stage_cam(v, 3)
	if t <= 0.35:
		var k := smoothstep(0.0, 1.0, t / 0.35)
		var c := c1.copy()
		c.ortho = exp(lerpf(log(c1.ortho), log(c3.ortho), k))
		c.target = c1.target.lerp(c3.target, k)
		return c
	var focus3 := c3.ortho * 0.5 / tan(deg_to_rad(HANDOVER_FOV) * 0.5)
	var k3 := _kf(c3.target, c3.yaw_deg, c3.pitch_deg, HANDOVER_FOV, focus3)
	var k4 := _kf(stage_cam(v, 4).target, NEAR_YAW, NEAR_PITCH, STREET_FOV, FOCUS_BU)
	var k5 := _kf(stage_cam(v, 5).target, STREET_YAW, STREET_PITCH, STREET_FOV, FOCUS_BU)
	var u := (t - 0.35) / 0.65
	var a: Dictionary
	var b: Dictionary
	var w: float
	if u < 0.5:
		a = k3
		b = k4
		w = smoothstep(0.0, 1.0, u / 0.5)
	else:
		a = k4
		b = k5
		w = smoothstep(0.0, 1.0, (u - 0.5) / 0.5)
	# A dolly zoom on the focus point: the target slides, the distance and the field of view shrink in log space, so the eye never leaves the city.
	var tgt: Vector3 = (a["tgt"] as Vector3).lerp(b["tgt"], w)
	var fov := exp(lerpf(log(float(a["fov"])), log(float(b["fov"])), w))
	var focus := exp(lerpf(log(float(a["focus"])), log(float(b["focus"])), w))
	var cs := _plan.copy()
	cs.yaw_deg = lerpf(float(a["yaw"]), float(b["yaw"]), w)
	cs.pitch_deg = lerpf(float(a["pitch"]), float(b["pitch"]), w)
	cs.fov_deg = fov
	cs.ortho = 2.0 * focus * tan(deg_to_rad(fov) * 0.5)
	cs.target = tgt
	return cs


func _kf(tgt: Vector3, yaw: float, pitch: float, fov: float, focus: float) -> Dictionary:
	return {"tgt": tgt, "yaw": yaw, "pitch": pitch, "fov": fov, "focus": focus}


func _run_perf(v: CityView3D) -> void:
	var rids: Array[RID] = [v.get_viewport_rid(), get_tree().root.get_viewport_rid()]
	for r in rids:
		RenderingServer.viewport_set_measure_render_time(r, true)
	var modes: Array[String] = _modes()
	for mode in modes:
		_set_layers(v, mode == "1")
		for st in _stages:
			v.set_iso(stage_cam(v, st))
			await _settle(PERF_WARMUP)
			var times: Array[float] = []
			var gpu_city: Array[float] = []
			var gpu_all: Array[float] = []
			var last := Time.get_ticks_usec()
			for i in _frames:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append(float(now - last) / 1000.0)
				last = now
				gpu_city.append(RenderingServer.viewport_get_measured_render_time_gpu(rids[0]))
				gpu_all.append(RenderingServer.viewport_get_measured_render_time_gpu(rids[1]))
			print("PERF stage=%d layers=%s frames=%d wall %s" % [st, mode, times.size(), _stats(times)])
			print("PERF stage=%d layers=%s gpu_city %s" % [st, mode, _stats(gpu_city)])
			print("PERF stage=%d layers=%s gpu_window %s" % [st, mode, _stats(gpu_all)])


func _stats(a: Array[float]) -> String:
	var t := a.duplicate()
	t.sort_custom(func(x: float, y: float) -> bool: return x < y)  # frame times, ascending (not ids)
	var n := t.size()
	var sum := 0.0
	for x in t:
		sum += x
	return "mean_ms=%.2f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f" % [sum / float(maxi(n, 1)), t[n / 2], t[mini(n - 1, int(float(n) * 0.95))], t[mini(n - 1, int(float(n) * 0.99))], t[n - 1]]


func _modes() -> Array[String]:
	var m: Array[String] = []
	if _layers == "both":
		m.append("0")
		m.append("1")
	else:
		m.append(_layers)
	return m
