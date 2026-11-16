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
var _zr := false
var _front := Vector2(-37.0, -23.0)
var _target: CityZoomTarget = null
var _look := "S"
var _dolly := 0
var _probe := false
var _freeze := false
var _area := Rect2i(-60, -40, 50, 50)
var _scan_n := 40
var _auto := false
var _hide: Array[String] = []
var _tree := false
var _use_target := false
var _hl := false
var _flick_only := false
var _gif := Vector3(0.0, 12.0, 0.0)  # round 7: --gif=N,fps,t0: N frames of the sign flicker clock (CityZoomFlicker.set_time) at fps from t0 seconds, saved as gif_NNN.png
var _hide2: Array[String] = []
var _who := Vector2(-1.0, -1.0)
var _track: Array[String] = []
var _settle_n := 60
var _multi: Array[String] = []
## B-103 staged run: --run=L picks the L-layer run near --anchor=x,y (lot) or --anchor=hq:<corp> (that HQ rect's centre) with CityZoomSegment.pick_or_default and stages it (set_target);
## --poses=k,k,.. captures the street camera at those layers (stage 5, file <name>_L<k>.png) after a measured slide over every layer (--slide, on by default with --poses).
var _run_layers := 0
var _anchor := ""
var _poses: Array[int] = []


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
		elif a == "--zr":
			_zr = true
		elif a.begins_with("--front="):
			var fp := a.trim_prefix("--front=").split(",")
			_front = Vector2(float(fp[0]), float(fp[1]))
		elif a.begins_with("--look="):
			_look = a.trim_prefix("--look=")
		elif a.begins_with("--dolly="):
			_dolly = int(a.trim_prefix("--dolly="))
		elif a.begins_with("--area="):
			var ap := a.trim_prefix("--area=").split(",")
			_area = Rect2i(int(ap[0]), int(ap[1]), int(ap[2]), int(ap[3]))
		elif a.begins_with("--hide="):
			for hn in a.trim_prefix("--hide=").split(","):
				_hide.append(hn)
		elif a.begins_with("--multi="):
			for mm in a.trim_prefix("--multi=").split(";"):
				_multi.append(mm)
		elif a.begins_with("--run="):
			_run_layers = int(a.trim_prefix("--run="))
		elif a.begins_with("--anchor="):
			_anchor = a.trim_prefix("--anchor=")
		elif a.begins_with("--poses="):
			for pk in a.trim_prefix("--poses=").split(","):
				_poses.append(int(pk))
		elif a.begins_with("--settle="):
			_settle_n = int(a.trim_prefix("--settle="))
		elif a.begins_with("--who="):
			var wp := a.trim_prefix("--who=").split(",")
			_who = Vector2(float(wp[0]), float(wp[1]))  # round 6: print the visual instances whose box holds the ground point under this screen pixel
		elif a.begins_with("--hide2="):
			for hn2 in a.trim_prefix("--hide2=").split(","):
				_hide2.append(hn2)  # round 6: hide every node of this name after the zoom nodes exist (diagnostic)
		elif a.begins_with("--gif="):
			var gp := a.trim_prefix("--gif=").split(",")
			_gif = Vector3(float(gp[0]), float(gp[1]) if gp.size() > 1 else 12.0, float(gp[2]) if gp.size() > 2 else 0.0)
		elif a == "--flick-only":
			_flick_only = true  # round 7: with --freeze --gif, only the sign flicker moves (the clock is forced on)
		elif a == "--hl":
			_hl = true  # round 6: the city-view highlight of the target street (needs --zr --target)
		elif a == "--target":
			_use_target = true
		elif a == "--tree":
			_tree = true
		elif a == "--scan":
			_probe = true
			_auto = true
		elif a == "--freeze":
			_freeze = true
		elif a == "--probe":
			_probe = true
		elif a == "--perf":
			_perf = true
		elif a.begins_with("--set="):
			var kvs := a.trim_prefix("--set=").split("=")
			(load("res://content/config/city_config.tres") as Resource).set(kvs[0], float(kvs[1]) if kvs[1] != "false" and kvs[1] != "true" else (kvs[1] == "true"))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.path = "user://nr_zoom_settings.json"
	Settings.reduce_effects = false
	Settings.reduce_motion = _freeze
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
	if _zr and _use_target:
		_target = CityZoomTarget.make(v.cfg)
		_front = _target.frontage_lot()
		_look = "N" if _target.look.y < 0 else ("S" if _target.look.y > 0 else ("E" if _target.look.x > 0 else "W"))
	if _zr and _run_layers > 0:
		_target = _pick_run(v)
		_use_target = true
		_front = _target.frontage_lot()
		_look = "N" if _target.look.y < 0 else ("S" if _target.look.y > 0 else ("E" if _target.look.x > 0 else "W"))
	if _freeze:
		v.set_zoom_freeze(true)
		v.post_material().set_shader_parameter("time_scale", 0.0)
	var net := v.layer(&"network")
	if net != null:
		net.visible = false
	await _settle(10)
	if _tree:
		_print_tree(v, 0)
	for hn in _hide:
		var hnode := v.find_child(hn, true, false)
		print("NRZOOM hide %s -> %s" % [hn, str(hnode)])
		if hnode is Node3D:
			(hnode as Node3D).visible = false
	var iso: CityIsoCamera = v.iso.copy()
	var a: Vector3 = v.unproject(CEN, 0.0)
	var b: Vector3 = v.unproject(Vector2(960, 540), 0.0)
	iso.target += a - b
	iso.ortho = iso.ortho / ZOOM
	_plan = iso
	print("NRZOOM plan ortho=%s target=%s lod=%s" % [iso.ortho, iso.target, v.building_lod])
	if _probe and _auto:
		_scan_frames(v)
	elif _probe:
		_dump(v)
		_scan2(v)
	elif _dolly > 0:
		await _run_dolly(v)
	elif _path > 0:
		await _run_path(v)
	elif _perf:
		await _run_perf(v)
	elif not _multi.is_empty():
		_set_layers(v, true)
		for k in _multi.size():
			var mp := _multi[k].split(",")
			_front = Vector2(float(mp[0]), float(mp[1]))
			_look = mp[2]
			v.set_iso(stage_cam(v, 5))
			await _settle(_settle_n)
			_report(v, 5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s_m%d.png" % [_name, k]))
			await _settle(2)
	else:
		var modes: Array[String] = _modes()
		for mode in modes:
			_set_layers(v, mode == "1")
			if (_hl or _run_layers > 0) and _target != null and v.zoom_street != null:
				v.zoom_street.set_target(_target)
			for st in _stages:
				if st == 5 and not _poses.is_empty() and _target != null:
					await _run_poses(v)
					continue
				v.set_iso(stage_cam(v, st))
				await _settle(_settle_n)
				_report(v, st)
				for hn3 in _hide2:
					for nd in v.find_children(hn3, "Node3D", true, false):
						(nd as Node3D).visible = false
				if _hide2.size() > 0:
					await _settle(3)
				if _who.x >= 0.0:
					_print_who(v)
				await RenderingServer.frame_post_draw
				var f := "%s_%d_%s.png" % [_name, st, "layers" if mode == "1" else "base"]
				get_viewport().get_texture().get_image().save_png(_out.path_join(f))
				await _settle(2)
				if _gif.x > 0.0 and v.has_method(&"flicker_clock"):
					var clk: CityZoomFlicker = v.flicker_clock()
					_print_signs(v)
					clk.force = _flick_only
					for k in int(_gif.x):
						clk.set_time(_gif.z + float(k) / _gif.y)
						await _settle(3)
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(_out.path_join("gif_%03d.png" % k))
					print("NRZOOM GIF %d frames at %s fps, flicker on=%s" % [int(_gif.x), str(_gif.y), str(clk.on)])
	_hq.queue_free()


## Round 7 diagnostic: the flickering neon signs of the street dressing (sign id -> mean screen position, quads), decoded from the solid mesh's UV2.y.
func _print_signs(v: CityView3D) -> void:
	if v.neon != null and v.neon.mesh != null:
		var na := v.neon.mesh.surface_get_arrays(0)
		var nu: PackedVector2Array = na[Mesh.ARRAY_TEX_UV2]
		var flagged := 0
		for i in nu.size():
			if nu[i].y > 7.5:
				flagged += 1
		var nm := v.neon.material_override as ShaderMaterial
		print("NRZOOM NEON verts=%d flagged=%d fl_on=%s fl_t=%s mats=%d" % [nu.size(), flagged, str(nm.get_shader_parameter(&"fl_on")), str(nm.get_shader_parameter(&"fl_t")), v.flicker_clock()._mats.size()])
	if v.zoom_street == null:
		return
	var solid := v.zoom_street.find_child("Solid", true, false) as MeshInstance3D
	if solid == null or solid.mesh == null:
		return
	var arr := solid.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var acc := {}
	for i in vs.size():
		if u2[i].y > 0.5:
			var c := int(floor(u2[i].y + 0.5)) - 1
			var sid := c & 1023
			var sp := v.camera.unproject_position(vs[i])
			var e: Array = acc.get(sid, [Vector2.ZERO, 0])
			acc[sid] = [e[0] + sp, int(e[1]) + 1]
	for sid: int in acc:
		var e2: Array = acc[sid]
		print("NRZOOM SIGN sid=%d screen=%s verts=%d" % [sid, str((e2[0] as Vector2) / float(e2[1])), int(e2[1])])


## Hook for the view-only detail layers (CityView3D.set_zoom_layers; absent on the base).
func _set_layers(v: CityView3D, on: bool) -> void:
	if v.has_method(&"set_zoom_rules"):
		v.call(&"set_zoom_rules", on and _zr)
	if _zr:
		return
	if v.has_method(&"set_zoom_layers"):
		v.call(&"set_zoom_layers", on)
	elif on:
		print("NRZOOM layers requested but the view has no set_zoom_layers")


func _report(v: CityView3D, st: int) -> void:
	if st == 5:
		var g0 := v.model.ground_at(_front)
		var fw0 := v.lot_world(_front, g0)
		var ax := Vector2(-_look_vec().y, _look_vec().x)
		var lk := Vector2i(int(_look_vec().x), int(_look_vec().y))
		var fs := CityZoomFrame.score(v.cfg, CityZoomFrame.occupancy(v.model.prisms), CityZoomPlan.street_set(v.model.streets, v.model.plazas), _front, lk, v.model.ground_at(CityIsoCamera.world_to_lot(v.cfg, v.iso.eye())) - g0, func(l: Vector2) -> float: return v.model.ground_at(l))
		print("NRZOOM FRAMESCORE front=%s look=%s score=%.3f gated=%s row=%.2f fill=%.2f open=%.2f wide=%.2f(%d) back=%.2f mean_h=%.1f tower_share=%.2f eye_ok=%s slope=%.2f" % [str(_front), _look, fs["score"], str(fs["gated"]), fs["row"], fs["fill"], fs["open"], fs["wide"], fs["wide_lots"], fs["backdrop"], fs["mean_h"], fs["tower_share"], str(fs["eye_ok"]), fs["slope"]])
		if _tree and v.zoom_street != null:
			var dress: Node3D = v.zoom_street.get_child(1)
			var sm := (dress.get_child(0) as MeshInstance3D).mesh
			var shown := 0
			print("DRESSV mesh=%s verts=%d" % [str(sm), (sm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if sm != null else -1])
			if sm != null:
				var arr := sm.surface_get_arrays(0)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for vi in vs.size():
					var sp2 := v.iso.project(vs[vi])
					if sp2 != Vector2.INF and sp2.x > 100.0 and sp2.x < 200.0 and sp2.y > 950.0 and sp2.y < 985.0 and shown < 8:
						shown += 1
						print("DRESSV world=%s screen=%s cam3d=%s dist=%.1f lot=%s" % [str(vs[vi]), str(sp2), str(v.camera.unproject_position(vs[vi])), v.iso.eye().distance_to(vs[vi]), str(CityIsoCamera.world_to_lot(v.cfg, vs[vi]))])
		if _tree:
			var m3 := v.model
			var rect3 := CityZoomDress.rect_for(v.cfg, v.iso)
			var qs := CityStreetPlan.plan(v.cfg, m3.prisms, CityZoomPlan.street_set(m3.streets, m3.plazas), func(l: Vector2) -> float: return m3.ground_at(l), rect3, CityZoomLayers.focus_ppb(v.iso), v.iso, v.zr_hidden)
			var shown3 := 0
			print("PLANQ total=%d dress_quads=%d hidden=%d" % [qs.size(), v.zoom_street.child_quads(), v.zr_hidden.size()])
			for q in qs:
				if shown3 >= 6 or int(q["cls"]) != CityStreetPlan.TEXT_CLS:
					continue
				var sp3 := v.iso.project((q["pts"] as Array)[0])
				if sp3 != Vector2.INF and sp3.x > 100.0 and sp3.x < 520.0 and sp3.y > 940.0 and sp3.y < 990.0:
					shown3 += 1
					var pr3: Dictionary = m3.prisms[int(q["own"])]
					print("PLANQ screen=%s own=%d cell=%s h=%.1f hidden=%s pt=%s" % [str(sp3), int(q["own"]), str(pr3["cell"]), float(pr3["h"]), str(v.zr_hidden.has(int(q["own"]))), str((q["pts"] as Array)[0])])
		if _tree:
			var mk := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.4, 40.0, 0.4)
			mk.mesh = bm
			var mm := StandardMaterial3D.new()
			mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mm.albedo_color = Color(1, 0, 0)
			mk.material_override = mm
			mk.layers = 1 << (CityView3D.WORLD_LAYER - 1)
			mk.position = fw0 + Vector3(0, 20.0, 0)
			v.add_child(mk)
			var mk2 := mk.duplicate() as MeshInstance3D
			mk2.position = fw0 + Vector3(0, 20.0, 0) + (v.iso.eye() - fw0).normalized() * 20.0
			mk2.position.y = fw0.y + 20.0
			v.add_child(mk2)
			print("MARKER front=%s near=%s" % [str(v.iso.project(fw0)), str(v.iso.project(Vector3(mk2.position.x, fw0.y, mk2.position.z)))])
		var cam3: Camera3D = v.camera
		print("NRZOOM CAM3D pos=%s iso_eye=%s unproject_front=%s fov=%.2f size=%.3f keep=%d" % [str(cam3.global_position), str(v.iso.eye()), str(cam3.unproject_position(fw0)), cam3.fov, cam3.size, cam3.keep_aspect])
		print("NRZOOM frontpt screen=%s dist=%.1f  left=%s right=%s" % [str(v.iso.project(fw0)), v.iso.eye().distance_to(fw0), str(v.iso.project(fw0 + Vector3(ax.x, 0, ax.y) * -20.0)), str(v.iso.project(fw0 + Vector3(ax.x, 0, ax.y) * 20.0))])
	if _tree:
		for n in v.model.prisms.size():
			var pr: Dictionary = v.model.prisms[n]
			var c: Vector2 = pr["centre"]
			var bs := v.iso.project(Vector3(c.x, float(pr["y0"]), c.y))
			if bs != Vector2.INF and bs.x > 0.0 and bs.x < 1920.0 and v.iso.eye().distance_to(Vector3(c.x, 0.0, c.y)) < 90.0 and (c - Vector2(v.iso.eye().x, v.iso.eye().z)).dot(Vector2(v.iso.forward().x, v.iso.forward().z)) > 0.0:
				var cl: Dictionary = v.zoom_street.classes.get(n, {}) if v.zoom_street != null else {}
				print("PRISMVIEW n=%d key=%d h=%.1f cell=%s basey=%.0f x=%.0f dist=%.1f cls=%s treat=%s hidden=%s flat=%s" % [n, int(pr["key"]), float(pr["h"]), str(pr["cell"]), bs.y, bs.x, v.iso.eye().distance_to(Vector3(c.x, 0.0, c.y)), str(cl.get("cls", "-")), str(cl.get("treat", "-")), str(v.zr_hidden.has(n)), str(v.zr_flat.has(n))])
	if st == 5:
		var g0 := v.model.ground_at(_front)
		var fw0 := v.lot_world(_front, g0)
		var ax := Vector2(-_look_vec().y, _look_vec().x)
		print("NRZOOM frontpt screen=%s dist=%.1f  left=%s right=%s" % [str(v.iso.project(fw0)), v.iso.eye().distance_to(fw0), str(v.iso.project(fw0 + Vector3(ax.x, 0, ax.y) * -20.0)), str(v.iso.project(fw0 + Vector3(ax.x, 0, ax.y) * 20.0))])
	if _tree:
		for n in v.model.prisms.size():
			var pr: Dictionary = v.model.prisms[n]
			var c: Vector2 = pr["centre"]
			var top := Vector3(c.x, float(pr["y0"]) + float(pr["h"]) * 0.5, c.y)
			var sp := v.iso.project(top)
			if sp != Vector2.INF and sp.x > 400.0 and sp.x < 950.0 and sp.y > -2000.0 and float(pr["h"]) > 25.0 and v.iso.eye().distance_to(top) < 140.0:
				print("PRISMVIEW n=%d key=%d h=%.1f hq=%s terr=%s ink=%s screen=(%.0f,%.0f) dist=%.1f" % [n, int(pr["key"]), float(pr["h"]), str(pr.get("hq", false)), str(pr["terr"]), str(pr["ink"]), sp.x, sp.y, v.iso.eye().distance_to(top)])
	if v.zoom_street != null:
		print("NRZOOM zr band=%d classes=%d hidden=%d flat=%d melt=%.2f chunks=%d eye=%s" % [v.zoom_street.band, v.zoom_street.classes.size(), v.zr_hidden.size(), v.zr_flat.size(), v.zoom_street.melt, v.chunks_built(), str(v.iso.eye())])
		print("NRZOOM neon screens=%d dropped=%d dress_quads=%d road_lots=%d streaks=%d" % [v.zoom_street.neon_screens, v.zoom_street.neon_dropped, v.zoom_street.child_quads(), v.zoom_street.child_lots(), v.zoom_street.child_streaks()])
	var i := v.iso
	var pj := v.camera.get_camera_projection()
	print("NRZOOM proj P00=%.3f P11=%.3f Pz_x=%.3f Pz_y=%.3f near=%.3f size=%.3f off=%s mode=%d" % [pj.x.x, pj.y.y, pj.z.x, pj.z.y, v.camera.near, v.camera.size, str(v.camera.frustum_offset), v.camera.projection])
	print("NRZOOM stage=%d ortho=%.1f fov=%.1f yaw=%.1f pitch=%.1f eye=%s lod=%d band=%d bu_per_px=%.4f" % [st, i.ortho, i.fov_deg, i.yaw_deg, i.pitch_deg, i.eye(), v.building_lod, v.band, i.bu_per_px()])


## The camera of stage `st` (1..5); see the header.
func stage_cam(v: CityView3D, st: int) -> CityIsoCamera:
	var c := _plan.copy()
	if st == 1:
		if _zr and _target != null:
			c.target = _target.centre_world(v.cfg, 0.0)  # the plan frame centred on the target street (the city-view highlight)
		return c
	var blockw := v.lot_world(BLOCK_LOT, 0.0)
	if _zr and _target != null:
		blockw = _target.centre_world(v.cfg, 0.0)
	var px := _plan.project(blockw)
	if st == 2:
		c.zoom_about(px, 0.5, 20.0, 2000.0)
		return c
	if st == 3:
		c.zoom_about(px, 1.0 / BLOCK_ZOOM, 20.0, 2000.0)
		c.target = blockw
		c.target.y = 0.0
		return c
	if _zr and st >= 4:
		return zr_stage_cam(v, st)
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


## The lot -> look vector table for --look=N|S|E|W (world X/Z; lot y is world Z).
func _look_vec() -> Vector2:
	match _look:
		"N":
			return Vector2(0.0, -1.0)
		"E":
			return Vector2(1.0, 0.0)
		"W":
			return Vector2(-1.0, 0.0)
	return Vector2(0.0, 1.0)


## The final street camera (CityZoomRules.street_cam) at --front=lotx,loty looking --look=.
func street_final(v: CityView3D) -> CityIsoCamera:
	var g := v.model.ground_at(_front)
	var fw := v.lot_world(_front, g)
	var cfg := v.cfg
	var cam := CityZoomRules.street_cam(cfg, fw, _look_vec(), _plan.viewport)
	var e := cam.eye()
	var ge := v.model.ground_at(CityIsoCamera.world_to_lot(cfg, e))
	cam.target.y += (ge + cfg.zr_eye_bu) - e.y
	print("NRZOOM street ground front=%.2f eye=%.2f" % [g, ge])
	return cam


## Stage 4 under the rules: the dolly zoom caught at the Near-street band; stage 5: the final street camera.
func zr_stage_cam(v: CityView3D, st: int) -> CityIsoCamera:
	var fin := street_final(v)
	if st == 5:
		return fin
	var c3 := stage_cam(v, 3)
	return CityZoomRules.dolly_cam(v.cfg, c3, fin, 0.45)


## The dolly as N frames (jpg) from the district camera to the street camera.
func _run_dolly(v: CityView3D) -> void:
	_set_layers(v, true)
	var fin := street_final(v)
	var c3 := stage_cam(v, 3)
	await _settle(30)
	for f in _dolly:
		var t := float(f) / float(maxi(_dolly - 1, 1))
		var cam: CityIsoCamera
		if t < 0.25:
			var k := smoothstep(0.0, 1.0, t / 0.25)
			var c1 := stage_cam(v, 1)
			cam = c1.copy()
			cam.ortho = exp(lerpf(log(c1.ortho), log(c3.ortho), k))
			cam.target = c1.target.lerp(c3.target, k)
		else:
			cam = CityZoomRules.dolly_cam(v.cfg, c3, fin, (t - 0.25) / 0.75)
		v.set_iso(cam)
		await _settle(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_out.path_join("dolly_%03d.jpg" % f), 0.88)
		if _target != null:
			var cw := _target.centre_world(v.cfg, 0.0)
			var ends := _target.end_lots()
			var e0 := v.lot_world(ends[0], 0.0)
			var e1 := v.lot_world(ends[1], 0.0)
			var cm := v.camera
			print("TRACK %d yaw=%.3f ppb=%.2f c=%s e0=%s e1=%s ang=%.2f" % [f, v.iso.yaw_deg, CityZoomLayers.focus_ppb(v.iso), str(cm.unproject_position(cw)), str(cm.unproject_position(e0)), str(cm.unproject_position(e1)), CityZoomTarget.angle_to(v.iso, cw)])
		if f % 10 == 0:
			print("NRZOOM dolly %d ppb=%.1f band=%d" % [f, CityZoomLayers.focus_ppb(v.iso), v.zoom_street.band if v.zoom_street != null else -1])


## Prints the prisms round the block (lot cell, key, height) to choose a frontage.
func _dump(v: CityView3D) -> void:
	for pr: Dictionary in v.model.prisms:
		var c: Vector2 = pr["centre"]
		var lot := CityIsoCamera.world_to_lot(v.cfg, Vector3(c.x, 0.0, c.y))
		if absf(lot.x - BLOCK_LOT.x) < 14.0 and absf(lot.y - BLOCK_LOT.y) < 8.0:
			print("PRISM lot=(%.1f,%.1f) key=%d h=%.1f y0=%.1f hq=%s" % [lot.x, lot.y, int(pr["key"]), float(pr["h"]), float(pr["y0"]), str(pr.get("hq", false))])
	for st in v.model.streets:
		var l: Vector2i = st["lot"]
		if absf(float(l.x) - BLOCK_LOT.x) < 14.0 and absf(float(l.y) - BLOCK_LOT.y) < 8.0:
			print("STREET lot=%s" % [str(l)])


## --probe: the ground height at the frontage and at the eye for frontages along the street rows (to choose a flat street).
func _scan(v: CityView3D) -> void:
	var cfg := v.cfg
	for fy in [-16.0, -18.0, -21.0, -22.0, -15.0]:
		for fx in range(-50, -26, 2):
			var f := Vector2(float(fx), fy)
			var g := v.model.ground_at(f)
			var fw := v.lot_world(f, g)
			var lk := Vector2(0.0, -1.0) if fy in [-18.0, -22.0] else Vector2(0.0, 1.0)
			var cam := CityZoomRules.street_cam(cfg, fw, lk, _plan.viewport)
			var ge := v.model.ground_at(CityIsoCamera.world_to_lot(cfg, cam.eye()))
			print("SCAN front=(%.0f,%.0f) look=%s g=%.2f eye_g=%.2f d=%.2f" % [f.x, f.y, "N" if lk.y < 0.0 else "S", g, ge, ge - g])


## --probe: flat street frames anywhere near the block: |eye ground - frontage ground| small and a row of tall buildings across the frame; prints the best.
func _scan2(v: CityView3D) -> void:
	var cfg := v.cfg
	var dirs := {"N": Vector2(0.0, -1.0), "S": Vector2(0.0, 1.0), "E": Vector2(1.0, 0.0), "W": Vector2(-1.0, 0.0)}
	var rows: Array = []
	for fy in range(-34, -6):
		for fx in range(-62, -18):
			for dn: String in dirs:
				var lk: Vector2 = dirs[dn]
				var f := Vector2(float(fx), float(fy))
				var g := v.model.ground_at(f)
				var fw := v.lot_world(f, g)
				var cam := CityZoomRules.street_cam(cfg, fw, lk, _plan.viewport)
				var ge := v.model.ground_at(CityIsoCamera.world_to_lot(cfg, cam.eye()))
				if absf(ge - g) > 0.25:
					continue
				var cnt := 0
				var tall := 0.0
				var f2 := Vector2(fw.x, fw.z)
				var ax := lk.orthogonal()
				for pr: Dictionary in v.model.prisms:
					var c: Vector2 = pr["centre"]
					var s := (c - f2).dot(lk)
					var a := (c - f2).dot(ax)
					if s > 0.0 and s < 16.0 and absf(a) < 26.0 and float(pr["h"]) > 12.0:
						cnt += 1
						tall += minf(float(pr["h"]), 40.0)
				rows.append([-tall, "SCAN2 front=%d,%d look=%s dg=%.2f frontage=%d tall=%.0f" % [fx, fy, dn, ge - g, cnt, tall]])
	rows.sort()
	for i in mini(rows.size(), 25):
		print(rows[i][1])


## --scan: the best street frames of the real lots in --area (CityZoomFrame.best).
func _scan_frames(v: CityView3D) -> void:
	var occ := CityZoomFrame.occupancy(v.model.prisms)
	var road := CityZoomPlan.street_set(v.model.streets, v.model.plazas)
	print("NRZOOM city_rect=%s area=%s prisms=%d road_lots=%d" % [str(v.cfg.city_rect), str(_area), v.model.prisms.size(), road.size()])
	var hs: Array[float] = []
	for pr: Dictionary in v.model.prisms:
		hs.append(float(pr["h"]))
	hs.sort()
	print("NRZOOM heights p10=%.1f p25=%.1f p50=%.1f p75=%.1f p90=%.1f max=%.1f" % [hs[hs.size() / 10], hs[hs.size() / 4], hs[hs.size() / 2], hs[hs.size() * 3 / 4], hs[hs.size() * 9 / 10], hs[hs.size() - 1]])
	var t0 := Time.get_ticks_msec()
	var rows := CityZoomFrame.best(v.cfg, occ, road, _area, func(l: Vector2) -> float: return v.model.ground_at(l), _scan_n)
	print("NRZOOM scan ms=%d" % (Time.get_ticks_msec() - t0))
	for r: Dictionary in rows:
		print("FRAME front=%s look=%s score=%.3f row=%.2f fill=%.2f open=%.2f wide=%.2f(%d) back=%.2f mean_h=%.1f tower_share=%.2f" % [str(r["front"]), r["name"], r["score"], r["row"], r["fill"], r["open"], r["wide"], r["wide_lots"], r["backdrop"], r["mean_h"], r["tower_share"]])


func _print_tree(n: Node, depth: int) -> void:
	if depth > 3:
		return
	var extra := ""
	if n is MultiMeshInstance3D:
		extra = " mm=%d" % (n as MultiMeshInstance3D).multimesh.instance_count
	print("TREE %s%s (%s)%s" % ["  ".repeat(depth), n.name, n.get_class(), extra])
	for c in n.get_children():
		_print_tree(c, depth + 1)


## Round 6 diagnostic: the visual instances whose world box (grown 1.5 BU) holds the ground point under screen pixel `_who` (names, class, box size).
func _print_who(v: CityView3D) -> void:
	var p := v.unproject(_who, 0.0)
	print("WHO point=%s" % str(p))
	_who_walk(v, p)


func _who_walk(n: Node, p: Vector3) -> void:
	if n is VisualInstance3D:
		var vi := n as VisualInstance3D
		var bb := vi.global_transform * vi.get_aabb()
		if bb.grow(1.5).has_point(p) and bb.size.length() < 600.0 and vi.is_visible_in_tree():
			print("WHO %s (%s) parent=%s size=%s" % [n.name, n.get_class(), n.get_parent().name, str(bb.size)])
	for c in n.get_children():
		_who_walk(c, p)


## B-103: the --run target: CityZoomSegment.pick near the --anchor lot (or an HQ's centre), the default target lengthened when nothing is eligible. Prints the pick.
func _pick_run(v: CityView3D) -> CityZoomTarget:
	var m := v.model
	var cfg := v.cfg
	var anchor := Vector2i(roundi(CityZoomTarget.make(cfg).centre.x), roundi(CityZoomTarget.make(cfg).centre.y))
	if _anchor.begins_with("hq:"):
		var corp := _anchor.trim_prefix("hq:")
		for k in m.hqs:
			if String(k) == corp:
				anchor = (m.hqs[k] as Rect2i).get_center()
	elif _anchor != "":
		var ap := _anchor.split(",")
		anchor = Vector2i(int(ap[0]), int(ap[1]))
	var g := func(l: Vector2) -> float: return m.ground_at(l)
	var t0 := Time.get_ticks_msec()
	var solid := v.cleared_lots()
	var p := CityZoomSegment.pick(cfg, CityZoomFrame.occupancy(m.prisms), CityZoomPlan.street_set(m.streets, m.plazas), anchor, _run_layers, g, -1, solid)
	var t: CityZoomTarget = p["target"]
	if t == null:
		t = CityZoomTarget.for_layers(cfg, _run_layers)
	var cs: Dictionary = (p["check"] as Dictionary).get("staged", {})
	print("NRZOOM RUN solid_lots=%d" % solid.size())
	print("NRZOOM RUN layers=%d anchor=%s pick_ms=%d strict=%s staged=%s centre=%s look=%s half_len=%.1f score=%.3f fill=%s melt=%s reason=%s" % [_run_layers, str(anchor), Time.get_ticks_msec() - t0, str(p["strict"]), str(p["staged"]), str(t.centre), str(t.look), t.half_len_lots, float(p["score"]), str(cs.get("fill", "-")), str(cs.get("melt", "-")), String(p["reason"])])
	return t


## B-103: a measured slide over every layer (set_iso cost and the rebuild counters per layer), then the --poses captures.
func _run_poses(v: CityView3D) -> void:
	var cfg := v.cfg
	var zs := v.zoom_street
	var dress: Node = zs.get_child(1)
	var road: Node = zs.get_child(2)
	for pass_i in 2:
		for k in _target.layers:
			_front = _target.frontage_at(_target.layer_camera_along(cfg, k))
			var cam := stage_cam(v, 5)
			var t0 := Time.get_ticks_usec()
			v.set_iso(cam)
			var dt := Time.get_ticks_usec() - t0
			await _settle(3)
			print("NRZOOM SLIDE pass=%d layer=%d along=%.2f set_iso_us=%d on_run=%s skip_rebuilds=%d road_rebuilds=%d dress_rebuilds=%d hidden=%d infill=%d chunks=%d" % [pass_i, k, _target.layer_camera_along(cfg, k), dt, str(zs.run_for(v.iso) != null), zs.rebuilds, int(road.get("rebuilds")), int(dress.get("rebuilds")), v.zr_hidden.size(), zs._infill.count if zs._infill.visible else 0, v.chunks_built()])
	for k in _poses:
		_front = _target.frontage_at(_target.layer_camera_along(cfg, k))
		v.set_iso(stage_cam(v, 5))
		await _settle(_settle_n)
		_report(v, 5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join("%s_L%d.png" % [_name, k]))
		await _settle(2)
