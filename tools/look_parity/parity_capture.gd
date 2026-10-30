extends Node
## G1 parity capture: the live raid city (HQ page, seeded Solace campaign, no net layer) at the golden plates' camera, saved as PNG frames.
## Windowed only: python tools/run_windowed.py --log <f> -- --resolution 1920x1080 res://tools/look_parity/parity_capture.tscn -- --out=<abs dir> [--still] [--name=<stem>] [--frames=N] [--perf]
## The plate camera is STYLE_CONTRACT 2: zoom 1.5 about plate px (722, 500), ortho 394.59 BU. --still is the reduce-effects mode the plate base was taken in.
## --perf measures wall-clock frame times over --frames frames instead of saving images.

const HQ := preload("res://scenes/hq/hq_scene.tscn")
const SIZE := Vector2i(1920, 1080)
const MODEL_WAIT_FRAMES := 2400
const SETTLE_FRAMES := 30
const START_HEAT := 80
const SEED := 7
const ZOOM := 1.5
const CEN := Vector2(722.0, 500.0)
## Sanity runs on other seeds and cameras: --seed=N, --zoom=Z, --cen=x,y (view px to bring to the screen centre).
var _seed := SEED
var _lot := Vector2(-99999.0, 0.0)
var _hide: Array[String] = []
var _dump_tree := false
var _dump_prisms := false
var _dump_mask := false
var _dump_walls := false
var _lights_dump := false
var _sun_k := -1.0
var _mat_set: Array[String] = []
var _light_off: Array[String] = []
var _zoom := ZOOM
var _cen := CEN
const PERF_WARMUP := 60

var _out := ""
var _name := "godot"
var _still := false
var _perf := false
## --every=K: frames between two saved frames of a --frames=N loop (traffic gif; default 2).
var _every := 2
var _frames := 1
var _quality := ""
var _debug := 0
var _off := 0
var _level := -1
var _probe := Vector2(-1, -1)
var _river_probe := false
var _lot_dump := ""
var _opaque := false
var _post_set: Array[String] = []
var _no_finish := false
var _grade_path := ""
var _hq: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--name="):
			_name = a.trim_prefix("--name=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--quality="):
			_quality = a.trim_prefix("--quality=")
		elif a.begins_with("--g1-debug="):
			_debug = int(a.trim_prefix("--g1-debug="))
		elif a.begins_with("--g1-off="):
			_off = int(a.trim_prefix("--g1-off="))
		elif a.begins_with("--g1-level="):
			_level = int(a.trim_prefix("--g1-level="))
		elif a.begins_with("--grade="):
			_grade_path = a.trim_prefix("--grade=")
		elif a == "--no-finish":
			_no_finish = true
		elif a.begins_with("--post="):
			_post_set.append(a.trim_prefix("--post="))
		elif a == "--neon-r13":
			(load("res://content/config/city_config.tres") as Resource).set("neon_r12", false)
		elif a == "--neon-dither":
			(load("res://content/config/city_config.tres") as Resource).set("neon_dither", true)
		elif a.begins_with("--set="):
			var kvs := a.trim_prefix("--set=").split("=")
			(load("res://content/config/city_config.tres") as Resource).set(kvs[0], float(kvs[1]) if kvs[1] != "false" and kvs[1] != "true" else (kvs[1] == "true"))
		elif a.begins_with("--hide="):
			_hide.append(a.trim_prefix("--hide="))
		elif a == "--dump-tree":
			_dump_tree = true
		elif a == "--dump-lights":
			_lights_dump = true
		elif a.begins_with("--sun="):
			_sun_k = float(a.trim_prefix("--sun="))
		elif a.begins_with("--mat="):
			_mat_set.append(a.trim_prefix("--mat="))
		elif a.begins_with("--light-off="):
			_light_off.append(a.trim_prefix("--light-off="))
		elif a == "--dump-walls":
			_dump_walls = true
		elif a == "--dump-mask":
			_dump_mask = true
		elif a == "--dump-prisms":
			_dump_prisms = true
		elif a == "--no-holo":
			(load("res://content/config/city_config.tres") as Resource).set("neon_holo_share", 0.0)
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--lot="):
			var lxy := a.trim_prefix("--lot=").split(",")
			_lot = Vector2(float(lxy[0]), float(lxy[1]))
		elif a.begins_with("--zoom="):
			_zoom = float(a.trim_prefix("--zoom="))
		elif a.begins_with("--cen="):
			var xy := a.trim_prefix("--cen=").split(",")
			_cen = Vector2(float(xy[0]), float(xy[1]))
		elif a == "--opaque":
			_opaque = true
		elif a.begins_with("--probe="):
			var pxy := a.trim_prefix("--probe=").split(",")
			_probe = Vector2(float(pxy[0]), float(pxy[1]))
		elif a.begins_with("--lot-dump="):
			_lot_dump = a.trim_prefix("--lot-dump=")
		elif a == "--river-probe":
			_river_probe = true
		elif a == "--still":
			_still = true
		elif a == "--perf":
			_perf = true
		elif a.begins_with("--every="):
			_every = int(a.trim_prefix("--every="))
	DirAccess.make_dir_recursive_absolute(_out)
	if _grade_path != "":
		CityGradeLook.use(load(_grade_path) as CityGradeConfig)
	Settings.path = "user://look_parity_settings.json"
	Settings.reduce_effects = _still
	Settings.reduce_motion = _still
	SaveService.save_dir = "user://saves/look_parity"
	RunManager.save_slot = "gut_look_parity"
	RunManager.scene_switching_enabled = false
	DisplayServer.window_set_size(SIZE)
	await get_tree().process_frame
	await _run()
	print("PARITY DONE")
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
	if _dump_tree:
		var f := FileAccess.open(_out + "/tree.txt", FileAccess.WRITE)
		_dump(v, f, 0)
		f.store_line("=== HQ ===")
		_dump2(_hq, f, 0)
		f.close()
	for hn in _hide:
		if hn.begins_with("all:"):
			for hc in v.find_children(hn.trim_prefix("all:"), "Node3D", true, false):
				(hc as Node3D).visible = false
			continue
		var hparts := hn.split("/")
		var hnode := v.find_child(hparts[0], true, false)
		if hnode != null and hparts.size() > 1:
			hnode = hnode.get_node_or_null(hparts[1])
		if hnode != null:
			hnode.visible = false
		else:
			print("HIDE not found ", hn)
	var net := v.layer(&"network")
	if net != null:
		net.visible = false
	await _settle(10)
	var iso: CityIsoCamera = v.iso.copy()
	var a: Vector3 = v.unproject(_cen, 0.0)
	var b: Vector3 = v.unproject(Vector2(960, 540), 0.0)
	iso.target += a - b
	if _lot.x > -99999.0:
		# Look-dev: centre the frame on lot (i, j) (--lot=i,j).
		var lw := v.lot_world(_lot + Vector2(0.5, 0.5), 0.0)
		iso.target.x = lw.x
		iso.target.z = lw.z
	iso.ortho = iso.ortho / _zoom
	v.set_iso(iso)
	await _settle(60)
	if _dump_prisms:
		# Look-dev (round 19): every building's territory, height and projected screen position, for the district map overlay.
		var rows: Array = []
		for pr: Dictionary in v.model.prisms:
			var c2: Vector2 = pr["centre"]
			var top := v.project(Vector3(c2.x, float(pr["y0"]) + float(pr["h"]), c2.y))
			var bot := v.project(Vector3(c2.x, float(pr["y0"]), c2.y))
			var pcell: Rect2i = pr["cell"]
			var ak := int(CityCorpColor.kinds.get(int(pr["key"]), 0))
			rows.append([String(pr.get("terr", &"")), snappedf(float(pr["h"]), 0.1), snappedf(top.x, 0.1), snappedf(top.y, 0.1), snappedf(bot.y, 0.1), int(pr["key"]), ak, snappedf(float(pcell.position.x) + float(pcell.size.x) * 0.5, 0.1), snappedf(float(pcell.position.y) + float(pcell.size.y) * 0.5, 0.1)])
		var hq_rows: Array = []
		for hc in v.model.hqs:
			var hr: Rect2i = v.model.hqs[hc]
			var hw := v.lot_world(Vector2(hr.get_center()), 0.0)
			var hp := v.project(hw)
			hq_rows.append([String(hc), snappedf(hp.x, 0.1), snappedf(hp.y, 0.1)])
		var hf := FileAccess.open(_out.path_join(_name + "_hqs.json"), FileAccess.WRITE)
		hf.store_string(JSON.stringify(hq_rows))
		hf.close()
		var pf := FileAccess.open(_out.path_join(_name + "_prisms.json"), FileAccess.WRITE)
		pf.store_string(JSON.stringify(rows))
		pf.close()
	# Round 24 look-dev: --dump-lights lists every Light3D under the view and the shader spill sources; --sun=k scales the key light; --mat=name=number sets a building-material uniform;
	# --light-off=<name part> hides the Light3D nodes whose name contains it.
	if _lights_dump:
		var lf := FileAccess.open(_out.path_join(_name + "_lights.txt"), FileAccess.WRITE)
		for ln in v.find_children("*", "Light3D", true, false):
			var l3 := ln as Light3D
			lf.store_line("%s %s energy=%s color=%s pos=%s vis=%s" % [l3.name, l3.get_class(), l3.light_energy, l3.light_color, l3.global_position, l3.visible])
		var bm: ShaderMaterial = v._building_mat
		lf.store_line("SPILL count=%s lights=%s colors=%s" % [bm.get_shader_parameter(&"spill_count"), bm.get_shader_parameter(&"spill_lights"), bm.get_shader_parameter(&"spill_colors")])
		lf.close()
	if _sun_k >= 0.0:
		for ln in v.find_children("*", "DirectionalLight3D", true, false):
			(ln as Light3D).light_energy = (ln as Light3D).light_energy * _sun_k
	for ln2 in _light_off:
		for l4 in v.find_children("*" + ln2 + "*", "Light3D", true, false):
			(l4 as Node3D).visible = false
	for mv in _mat_set:
		var mp := mv.split("=")
		v._building_mat.set_shader_parameter(StringName(mp[0]), float(mp[1]))
	if _dump_walls:
		var pl3 := CityPlan.for_seed(v.city_seed)
		for wid in pl3.a2.a2.walls:
			var ww: Dictionary = pl3.a2.a2.walls[wid]
			var wp: PackedVector2Array = ww["wall"]
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for q in wp:
				var sp3 := v.project(v.lot_world(pl3.a2.lot_of(q), 0.0))
				lo = Vector2(minf(lo.x, sp3.x), minf(lo.y, sp3.y))
				hi = Vector2(maxf(hi.x, sp3.x), maxf(hi.y, sp3.y))
			print("WALL id=%s pts=%d first=%s last=%s screen_bbox=%s..%s gates=%d keys=%s" % [wid, wp.size(), wp[0], wp[wp.size() - 1], lo, hi, (ww["gates"] as PackedVector2Array).size(), str(ww.keys())])
	if _dump_mask:
		# Round 33 look-dev: every lot corner of the terrain rect with the plan's water flags (is_water / is_river) and the terrain height, projected to the screen.
		var plan2 := CityPlan.for_seed(v.city_seed)
		var ras2: CityA2Raster = plan2.a2
		var tr2 := plan2.terrain.coarse_rect
		var mrows: Array = []
		for j in range(tr2.position.y, tr2.end.y, 2):
			for i in range(tr2.position.x, tr2.end.x, 2):
				var wp2 := v.lot_world(Vector2(i + 0.5, j + 0.5), 0.0)
				var sp2 := v.project(wp2)
				if sp2.x < -50 or sp2.x > 1970 or sp2.y < -50 or sp2.y > 1130:
					continue
				var fl := 0
				if ras2 != null and tr2.has_point(Vector2i(i, j)):
					fl = (1 if ras2.is_water(i, j) else 0) + (2 if ras2.is_river(i, j) else 0)
				mrows.append([snappedf(sp2.x, 0.1), snappedf(sp2.y, 0.1), fl, snappedf(plan2.terrain.height_at(i, j), 0.1)])
		var mf := FileAccess.open(_out.path_join(_name + "_mask.json"), FileAccess.WRITE)
		mf.store_string(JSON.stringify({"rows": mrows, "coarse": [tr2.position.x, tr2.position.y, tr2.size.x, tr2.size.y], "city_rect": [v.cfg.city_rect.position.x, v.cfg.city_rect.position.y, v.cfg.city_rect.size.x, v.cfg.city_rect.size.y]}))
		mf.close()
	if _no_finish:
		# Look-dev only: the 2D finish off, so the post output can be compared stage by stage with the plates Python (which finishes last).
		city._view.material = null
		v.set_finish_2d(false)
		v.post_material().set_shader_parameter(&"g1_finish_2d", true)
	for kv in _post_set:
		# Look-dev: --post=name=number (or a,b,c for a vector) sets a city_post uniform.
		var parts := kv.split("=")
		var vs := parts[1].split(",")
		var val: Variant = float(vs[0]) if vs.size() == 1 else (Vector3(float(vs[0]), float(vs[1]), float(vs[2])) if vs.size() == 3 else Vector2(float(vs[0]), float(vs[1])))
		v.post_material().set_shader_parameter(StringName(parts[0]), val)
	if _probe.x >= 0.0:
		var wp: Vector3 = v.unproject(_probe, 0.0)
		var lot := CityIsoCamera.world_to_lot(v.cfg, wp)
		var plan := CityPlan.for_seed(v.city_seed)
		print("PROBE world=%s lot=%s terrain_h=%s" % [wp, lot, plan.terrain.height_at(lot.x, lot.y) if plan.terrain != null else -1.0])
		var ids: Array = []
		for c in v.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or not mi.visible:
				continue
			var bb := mi.global_transform * mi.mesh.get_aabb()
			if Rect2(Vector2(bb.position.x, bb.position.z), Vector2(bb.size.x, bb.size.z)).has_point(Vector2(wp.x, wp.z)) and bb.size.x < 3000.0:
				ids.append("%s(%s)" % [mi.name, mi.get_parent().name])
		print("PROBE meshes=", ids)
	if _lot_dump != "":
		# Round 43 look-dev: every lot of the city rect with its class (street, plaza, built, park, bare ...) and its screen pixel, to a json.
		var lrows: Array = []
		var lstreets := {}
		for s0: Dictionary in v.model.streets:
			lstreets[s0["lot"]] = true
		var lplazas := {}
		for p0: Dictionary in v.model.plazas:
			lplazas[p0["lot"]] = true
		var lpark := {}
		for q0 in CityParkKit.parks_in(v.city_seed, v.cfg.city_rect):
			lpark[q0] = true
		var lbuilt := {}
		for pr0: Dictionary in v.model.prisms:
			var bc0: Rect2i = pr0["cell"]
			for yy0 in range(bc0.position.y, bc0.end.y):
				for xx0 in range(bc0.position.x, bc0.end.x):
					lbuilt[Vector2i(xx0, yy0)] = float(pr0["h"])
		var lzone: Dictionary = v.warm_strip_context(v.model)["zone"]
		var lplan := CityPlan.for_seed(v.city_seed)
		for jj in range(v.cfg.city_rect.position.y, v.cfg.city_rect.end.y):
			for ii in range(v.cfg.city_rect.position.x, v.cfg.city_rect.end.x):
				var lt := Vector2i(ii, jj)
				var sp0 := v.project(v.lot_world(Vector2(ii + 0.5, jj + 0.5), v.model.ground_at(Vector2(ii + 0.5, jj + 0.5))))
				if sp0.x < -40 or sp0.x > 1960 or sp0.y < -40 or sp0.y > 1120:
					continue
				var cls := ""
				cls += "S" if lstreets.has(lt) else ""
				cls += "P" if lplazas.has(lt) else ""
				cls += "K" if lpark.has(lt) else ""
				cls += "B" if lbuilt.has(lt) else ""
				cls += "Z" if lzone.has(lt) else ""
				cls += "W" if lplan.a2 != null and lplan.a2.is_water(ii, jj) else ""
				lrows.append([ii, jj, int(sp0.x), int(sp0.y), cls, lbuilt.get(lt, 0.0)])
		var lf := FileAccess.open(_lot_dump, FileAccess.WRITE)
		lf.store_string(JSON.stringify(lrows))
		lf.close()
	if _river_probe:
		_print_river(v)
	if _opaque:
		# Look-dev: opaque buildings in the legacy post too, for the plate-target base capture.
		v.post_material().set_shader_parameter(&"opacity", 1.0)
		v.post_material().set_shader_parameter(&"has_ground", false)
	if _level >= 0:
		v.post_material().set_shader_parameter(&"g1_level", _level)
	if _off > 0:
		v.post_material().set_shader_parameter(&"g1_off", _off)
	if _debug > 0:
		v.post_material().set_shader_parameter(&"g1_debug", _debug)
		await _settle(10)
	print("PARITY look lb=%s ink_on=%s ink_alpha=%s g1_ink=%s level=%s" % [v._building_mat.get_shader_parameter(&"look_blend"), v.post_material().get_shader_parameter(&"ink_on"), v.post_material().get_shader_parameter(&"ink_alpha"), v.post_material().get_shader_parameter(&"g1_ink"), v.post_material().get_shader_parameter(&"g1_level")])
	print("PARITY art whole=%s art_on=%s night=%s gain=%s" % [v.whole_look, v._building_mat.get_shader_parameter(&"art_on"), v.night_share, v._building_mat.get_shader_parameter(&"art_gain")])
	print("PARITY facades=%s seed=%s" % [v.facades.get_child_count() if v.facades != null else -1, v.city_seed])
	print("PARITY camera ortho=%s still=%s view=%s map_look=%s band_lock=%s" % [v.camera.size, _still, v.size, v.map_look(), v.band_lock])
	if _perf:
		await _run_perf()
	else:
		for i in _frames:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%02d.png" % [_name, i]) if _frames > 1 else _out.path_join(_name + ".png"))
			await _settle(_every)
	_hq.queue_free()


## Frame times over `_frames` frames after a warm-up. The window runs at its 60 Hz cap under run_windowed (vsync cannot be lifted), so wall clock only shows
## the p95 headroom; the GPU time of the city view and of the window is the number that counts (RenderingServer measured render time).
func _run_perf() -> void:
	var v: CityView3D = _hq.wireframe.city.view3d
	var rids: Array[RID] = [v.get_viewport_rid(), get_tree().root.get_viewport_rid()]
	for r in rids:
		RenderingServer.viewport_set_measure_render_time(r, true)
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
	print("PERF name=%s still=%s frames=%d wall %s" % [_name, _still, times.size(), _stats(times)])
	print("PERF name=%s gpu_city %s" % [_name, _stats(gpu_city)])
	print("PERF name=%s gpu_window %s" % [_name, _stats(gpu_all)])


func _stats(a: Array[float]) -> String:
	var t := a.duplicate()
	t.sort_custom(func(x: float, y: float) -> bool: return x < y)  # frame times, ascending (not ids)
	var n := t.size()
	var sum := 0.0
	for x in t:
		sum += x
	return "mean_ms=%.2f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f max_ms=%.2f" % [sum / float(maxi(n, 1)), t[n / 2], t[mini(n - 1, int(float(n) * 0.95))], t[mini(n - 1, int(float(n) * 0.99))], t[n - 1]]


## G1 round 9: the river lots of the city, their run widths and the terrain height across the first run (stdout, `RIVER ...`).
func _print_river(v: CityView3D) -> void:
	var plan := CityPlan.for_seed(v.city_seed)
	var ras: CityA2Raster = plan.a2
	if ras == null:
		return
	var rect := ras.rect
	var n := 0
	for j in range(rect.position.y, rect.end.y):
		for i in range(rect.position.x, rect.end.x):
			if ras.is_river(i, j):
				n += 1
	print("RIVER lots=%d rect=%s seawall_h=%s lot_bu=%s" % [n, rect, v.cfg.seawall_h, v.cfg.lot_bu])
	for j in range(rect.position.y, rect.end.y, 5):
		var line := ""
		var run := 0
		for i in range(rect.position.x, rect.end.x):
			if ras.is_river(i, j):
				run += 1
			elif run > 0:
				line += " [%d at i=%d]" % [run, i - run]
				run = 0
		if line != "":
			print("RIVER j=%d runs:%s" % [j, line])
	# Screen pixels (at the capture camera) of a few river lots, to aim --cen at.
	var k := 0
	for j in range(rect.position.y, rect.end.y):
		for i in range(rect.position.x, rect.end.x):
			if ras.is_river(i, j):
				k += 1
				if k % 8 == 0:
					var px := v.project(v.ground_world(Vector2(i + 0.5, j + 0.5)))
					if px.x > -1000.0 and px.y > -1000.0 and px.x < 3000.0 and px.y < 2000.0:
						print("RIVER px lot=(%d,%d) at %s" % [i, j, px])
	var shown := 0
	for j in range(rect.position.y, rect.end.y, 7):
		for i in range(rect.position.x, rect.end.x):
			if ras.is_river(i, j) and shown < 4:
				shown += 1
				var t := ""
				for ii in range(i - 4, i + 8):
					t += " %d:%s%.2f" % [ii, "R" if ras.is_river(ii, j) else ("W" if ras.is_water(ii, j) else "."), plan.terrain.height_at(ii + 0.5, j + 0.5)]
				print("RIVER transect j=%d:%s" % [j, t])
				break


func _dump(n: Node, f: FileAccess, d: int) -> void:
	if d > 6:
		return
	var extra := ""
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		extra = " mesh=%s aabb=%s" % [(n as MeshInstance3D).mesh.get_class(), (n as MeshInstance3D).mesh.get_aabb()]
	f.store_line("%s%s (%s) vis=%s%s" % ["  ".repeat(d), n.name, n.get_class(), str((n as Node3D).visible) if n is Node3D else "-", extra])
	for c in n.get_children():
		_dump(c, f, d + 1)


func _dump2(n: Node, f: FileAccess, d: int) -> void:
	if d > 4 or n is SubViewport:
		return
	f.store_line("%s%s (%s) vis=%s" % ["  ".repeat(d), n.name, n.get_class(), str((n as CanvasItem).visible) if n is CanvasItem else "-"])
	for c in n.get_children():
		_dump2(c, f, d + 1)
