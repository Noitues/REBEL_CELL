class_name CityZoomRoad
extends Node3D
## ART zoom rules (docs 2.4): the wet road. One mesh over the street lots near the camera (lot-local data per vertex, see city_zr_road.gdshader), a planar reflection of the world layer
## (a second camera mirrored about the street plane into a 1/4 resolution SubViewport) and the long-exposure car streaks. View only; the fade follows the focus ppb (zr_fade_road),
## the whole node costs nothing below it. If the reflection is switched off (`reflect_on`), the streak quads and the additive shop spill of the dress layer are the fallback.

const ROAD := preload("res://shaders/city/city_zr_road.gdshader")
const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")
const ROAD_LAYER := 12
const MAX_ACROSS := 3

var _view: CityView3D = null
var _cfg: CityConfig = null
var _street_at: Dictionary = {}
var _mesh_node: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _streaks: MeshInstance3D = null
var _vp: SubViewport = null
var _cam: Camera3D = null
var _built_at: Vector2 = Vector2.INF
var _built_hidden: int = -1
## The reflection is on (a toggle for the perf ladder and the tests).
var reflect_on: bool = true
var lot_count: int = 0
var streak_count: int = 0
var _moving: Array[PackedVector3Array] = []
var _moving_sent: bool = true
var rebuilds: int = 0
var _last_sync_frame: int = 0
var _road_on: bool = false
var _run_built: CityZoomRun = null
var _run_rect: Rect2 = Rect2()


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomRoad"
	_street_at = CityZoomPlan.street_set(view.model.streets, view.model.plazas)
	_mat = ShaderMaterial.new()
	_mat.shader = ROAD
	_mat.set_shader_parameter(&"lot_bu", _cfg.lot_bu)
	_mat.set_shader_parameter(&"asphalt", Vector3(_cfg.zr_asphalt.r, _cfg.zr_asphalt.g, _cfg.zr_asphalt.b))
	_mat.set_shader_parameter(&"paint_white", Vector3(_cfg.zr_paint_white.r, _cfg.zr_paint_white.g, _cfg.zr_paint_white.b))
	_mat.set_shader_parameter(&"paint_yellow", Vector3(_cfg.zr_paint_yellow.r, _cfg.zr_paint_yellow.g, _cfg.zr_paint_yellow.b))
	_mat.set_shader_parameter(&"sheen", Vector3(_cfg.zr_sheen.r, _cfg.zr_sheen.g, _cfg.zr_sheen.b))
	_mat.set_shader_parameter(&"wet_period", _cfg.zr_wet_period)
	_mat.set_shader_parameter(&"wet_thresh", _cfg.zr_wet_thresh)
	_mat.set_shader_parameter(&"gutter", _cfg.zr_gutter_bu)
	_mat.set_shader_parameter(&"refl_gain", _cfg.zr_refl_gain)
	_mat.set_shader_parameter(&"refl_smear", _cfg.zr_refl_smear)
	_mat.set_shader_parameter(&"refl_warp", _cfg.zr_refl_warp)
	_mat.set_shader_parameter(&"refl_fres_min", _cfg.zr_refl_fres_min)
	_mat.set_shader_parameter(&"refl_fres_pow", _cfg.zr_refl_fres_pow)
	_mat.set_shader_parameter(&"plate_every", _cfg.zr_plate_every_bu)
	_mat.set_shader_parameter(&"pave_bu", _cfg.zr_pave_w_bu)
	_mat.render_priority = 1
	_mesh_node = MeshInstance3D.new()
	_mesh_node.name = "Road"
	_mesh_node.material_override = _mat
	_mesh_node.layers = 1 << (ROAD_LAYER - 1)
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_node.extra_cull_margin = 4096.0
	add_child(_mesh_node)
	_streaks = MeshInstance3D.new()
	_streaks.name = "Streaks"
	var sm := ShaderMaterial.new()
	sm.shader = HAZE
	_streaks.material_override = sm
	_streaks.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streaks.extra_cull_margin = 4096.0
	add_child(_streaks)
	_vp = SubViewport.new()
	_vp.name = "Reflection"
	_vp.size = Vector2i(maxi(int(float(view.size.x) * _cfg.zr_refl_scale), 64), maxi(int(float(view.size.y) * _cfg.zr_refl_scale), 36))
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.use_hdr_2d = false
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.cull_mask = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_cam.far = _cfg.camera_far
	_vp.add_child(_cam)
	_cam.current = true
	_mat.set_shader_parameter(&"refl_tex", _vp.get_texture())
	_mat.set_shader_parameter(&"refl_texel", Vector2(1.0 / float(_vp.size.x), 1.0 / float(_vp.size.y)))


## The street lots of `streets` (lot -> true) with the road's data per lot: {"axis": 0 along X / 1 along Z, "off": index across, "w": lots across, "cross": 0/1}.
## A pure function of the street set (the longer run of street lots through a lot is its axis; the shorter, up to MAX_ACROSS, its width).
static func lot_info(street_at: Dictionary, lot: Vector2i) -> Dictionary:
	var rx_m := 0
	var rx_p := 0
	while street_at.has(lot + Vector2i(-(rx_m + 1), 0)) and rx_m < 64:
		rx_m += 1
	while street_at.has(lot + Vector2i(rx_p + 1, 0)) and rx_p < 64:
		rx_p += 1
	var rz_m := 0
	var rz_p := 0
	while street_at.has(lot + Vector2i(0, -(rz_m + 1))) and rz_m < 64:
		rz_m += 1
	while street_at.has(lot + Vector2i(0, rz_p + 1)) and rz_p < 64:
		rz_p += 1
	var run_x := rx_m + rx_p + 1
	var run_z := rz_m + rz_p + 1
	var along_z := run_z > run_x or (run_z == run_x and (lot.x + lot.y) % 2 == 0)
	var w := mini(run_x if along_z else run_z, MAX_ACROSS)
	var off := mini(rx_m if along_z else rz_m, MAX_ACROSS - 1)
	var cross := 1 if (absi(lot.x * 7 + lot.y * 13) % 4 == 0 and (run_z if along_z else run_x) >= 3) else 0
	return {"axis": 1 if along_z else 0, "off": off, "w": maxi(w, 1), "cross": cross}


## The road mesh for the street lots inside `rect` (world X/Z); ground(lot: Vector2) -> height.
static func mesh_for(cfg: CityConfig, street_at: Dictionary, ground: Callable, rect: Rect2, forecourt: Dictionary = {}, infos: Dictionary = {}) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lots: Array = street_at.keys()
	for fl: Vector2i in forecourt:
		if not street_at.has(fl):
			lots.append(fl)
	for il: Vector2i in infos:
		if not street_at.has(il) and not forecourt.has(il):
			lots.append(il)
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var any := false
	for l: Vector2i in lots:
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l))
		if not rect.has_point(Vector2(w0.x + cfg.lot_bu * 0.5, w0.z + cfg.lot_bu * 0.5)):
			continue
		var fore := not street_at.has(l) and not infos.has(l)
		var inf: Dictionary = infos[l] if infos.has(l) else ({"axis": 0, "off": 0, "w": 1, "cross": 0} if fore else lot_info(street_at, l))
		var w := int(inf["w"])
		var col := Color(float(int(inf["axis"])), float(int(inf["off"])) / float(w), 1.0 / float(w), 1.0 if fore else 0.0)
		var u2 := Vector2(float(int(inf["cross"])), CityMeshKit.hash01(l.x * 7919 + l.y, 9890, 0))
		var cs: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var pts: Array[Vector3] = []
		for c in cs:
			var lp := Vector2(l) + c
			pts.append(Vector3(w0.x + c.x * cfg.lot_bu, float(ground.call(lp)) + 0.03, w0.z + c.y * cfg.lot_bu))
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for i: int in tri:
				st.set_color(col)
				st.set_uv(cs[i])
				st.set_uv2(u2)
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[i])
		any = true
	return st.commit() if any else null


## The car light streaks (docs 2.4, DIRECTION_REVIEW "corp-colour traffic adopted"): long exposures along the lanes of the street lots near `focus`, nearest lots first, seeded by the lot. Each car takes ONE
## corporation (CityCorpColor.weights at the lot, the seeded draw of CityTrafficCorp.corp_of); head = lerp(corp, white, zr_car_head_white), tail = the corp hue at value zr_car_tail_v. A car is two quads in the haze
## format (additive; colour at the lit end, black at the far end): the head half and the tail half, the head at the front by lane direction. `px_per_bu` keeps a streak at least 2.5 px thick. Pure and seeded.
static func streaks_for(cfg: CityConfig, street_at: Dictionary, ground: Callable, focus: Vector2, radius: float, corps: Array[StringName] = [], hq_at: Dictionary = {}, city_seed: int = 0, px_per_bu: float = 38.0, extra: Dictionary = {}, extra_axis: int = 0) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	var lots: Array = []
	var all_lots: Array = street_at.keys()
	for l2: Vector2i in extra:
		if not street_at.has(l2):
			all_lots.append(l2)
	for l: Vector2i in all_lots:
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l))
		var d := Vector2(w0.x + cfg.lot_bu * 0.5, w0.z + cfg.lot_bu * 0.5).distance_to(focus)
		if d <= radius:
			lots.append([d, l.x, l.y])
	lots.sort()
	var total := 0.0
	for x in cfg.zr_streak_w:
		total += x
	var half := maxf(cfg.zr_car_w_bu * 0.5, 1.25 / maxf(px_per_bu, 1.0))
	for rec: Array in lots:
		var l := Vector2i(int(rec[1]), int(rec[2]))
		if quads.size() >= cfg.zr_car_count * 2:
			break
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l))
		var inf := lot_info(street_at, l) if street_at.has(l) else {"axis": extra_axis}
		var key := l.x * 7919 + l.y
		var along_z := int(inf["axis"]) == 1
		for k in cfg.zr_car_slots:
			if quads.size() >= cfg.zr_car_count * 2:
				break
			if CityMeshKit.hash01(key, 9891, k) > cfg.zr_car_keep:
				continue
			var len_bu := lerpf(cfg.zr_car_len_bu.x, cfg.zr_car_len_bu.y, CityMeshKit.hash01(key, 9892, k))
			var across := lerpf(0.9, cfg.lot_bu - 0.9, CityMeshKit.hash01(key, 9893, k))
			var t0 := CityMeshKit.hash01(key, 9894, k) * (cfg.lot_bu - 1.0)
			var base := Vector2(w0.x, w0.z)
			var p0 := base + (Vector2(across, t0) if along_z else Vector2(t0, across))
			var fwd := 1.0 if CityMeshKit.hash01(key, 9898, k) < 0.5 else -1.0
			var dir := (Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)) * fwd
			var nrm := Vector2(-dir.y, dir.x)
			var y: float = float(ground.call(Vector2(l) + Vector2(0.5, 0.5))) + 0.3 + 0.2 * CityMeshKit.hash01(key, 9895, k)
			var col: Color
			var corp_col := cfg.zr_streak_colors[0]
			if corps.is_empty():
				var u := CityMeshKit.hash01(key, 9896, k) * total
				for i in cfg.zr_streak_w.size():
					if u < cfg.zr_streak_w[i]:
						corp_col = cfg.zr_streak_colors[i]
						break
					u -= cfg.zr_streak_w[i]
			else:
				corp_col = car_corp_colour(cfg, corps, hq_at, city_seed, Vector2(l) + Vector2(0.5, 0.5), key * 7 + k)
			var head := car_head(cfg, corp_col)
			var tail := car_tail(cfg, corp_col)
			head = Color(head.r * cfg.zr_car_gain, head.g * cfg.zr_car_gain, head.b * cfg.zr_car_gain, 1.0)
			var black := Color(0.0, 0.0, 0.0, 1.0)
			var n3 := Vector3(nrm.x, 0.0, nrm.y) * half
			# the car runs from `tail_end` (behind) to `head_end` (front): the head half is the front 40 %
			var head_end := Vector3(p0.x + dir.x * len_bu, y, p0.y + dir.y * len_bu)
			var mid := Vector3(p0.x + dir.x * len_bu * 0.6, y, p0.y + dir.y * len_bu * 0.6)
			var tail_end := Vector3(p0.x, y, p0.y)
			quads.append({"pts": [mid - n3, head_end - n3, head_end + n3, mid + n3], "cols": [tail * 1.2, head, head, tail * 1.2], "mode": 2, "cls": CityZoomPlan.Cls.WET, "own": 0})
			quads.append({"pts": [tail_end - n3, mid - n3, mid + n3, tail_end + n3], "cols": [black, tail * 1.2, tail * 1.2, black], "mode": 2, "cls": CityZoomPlan.Cls.WET, "own": 0})
	return quads


## TR1: the lane polylines of the moving fast traffic over the road lots `strip` (lot -> {axis} or true): per column of lots across the road's axis (`axis` 1 = along z) each
## contiguous run of lots gets `zr_moving_lanes` lanes spread over the lot width, one polyline per lane through the lots (ground height + zr_moving_lift_bu). Pure, ordered by
## (column, run start, lane), so seeded cars land the same.
static func moving_lanes(cfg: CityConfig, strip: Dictionary, axis: int, ground: Callable, floor_y: float = NAN) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var cols := {}
	for l: Vector2i in strip.keys():
		var c: int = l.x if axis == 1 else l.y
		var a: int = l.y if axis == 1 else l.x
		if not cols.has(c):
			cols[c] = []
		(cols[c] as Array).append(a)
	var keys: Array = cols.keys()
	keys.sort()
	for c: int in keys:
		var al: Array = cols[c]
		al.sort()
		var i := 0
		while i < al.size():
			var j := i
			while j + 1 < al.size() and int(al[j + 1]) == int(al[j]) + 1:
				j += 1
			for ln in cfg.zr_moving_lanes:
				var across := cfg.lot_bu * (float(ln) + 0.5) / float(maxi(cfg.zr_moving_lanes, 1))
				var pts := PackedVector3Array()
				for a_i in range(int(al[i]), int(al[j]) + 2):
					var lot := Vector2i(c, a_i) if axis == 1 else Vector2i(a_i, c)
					var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(lot))
					var gy: float = float(ground.call(Vector2(lot) + Vector2(0.5, 0.5)))
					if not is_nan(floor_y):
						gy = maxf(gy, floor_y)  # TR1: on the netrun street the section's earth lids anything under the curb grade
					gy += cfg.zr_moving_lift_bu
					pts.append(Vector3(w0.x + across, gy, w0.z) if axis == 1 else Vector3(w0.x, gy, w0.z + across))
				out.append(pts)
			i = j + 1
	return out


## The corporation colour of the car `key` at lot point `lot` (the seeded draw of CityTrafficCorp.corp_of over CityCorpColor.weights); white for a city without corporations.
static func car_corp_colour(cfg: CityConfig, corps: Array[StringName], hq_at: Dictionary, city_seed: int, lot: Vector2, key: int) -> Color:
	if corps.is_empty():
		return Color.WHITE
	var w := CityCorpColor.weights(cfg, corps, hq_at, lot)
	var u := CityMeshKit.hash01(key, 4409 + city_seed % 997, 5)
	var pick := corps[corps.size() - 1]
	for i in corps.size():
		if u < w[i]:
			pick = corps[i]
			break
		u -= w[i]
	return cfg.corp_colors.get(pick, Color.WHITE)


## Headlight (round 4 rule): the corporation hue at value zr_car_head_v (0.55), drawn at a higher gain than the tail.
static func car_head(cfg: CityConfig, corp_col: Color) -> Color:
	return Color.from_hsv(corp_col.h, 1.0, cfg.zr_car_head_v)


## Taillight: the corporation hue at value zr_car_tail_v (0.38), saturated.
static func car_tail(cfg: CityConfig, corp_col: Color) -> Color:
	return Color.from_hsv(corp_col.h, 1.0, cfg.zr_car_tail_v)


func sync(cam: CityIsoCamera, ppb: float) -> void:
	var k := CityZoomRules.fade(_cfg.zr_fade_road, ppb)
	_mat.set_shader_parameter(&"fade_in", k)
	var on := k > 0.01 and cam.perspective() and _cfg.zr_road_on
	_mesh_node.visible = on
	_streaks.visible = on
	_last_sync_frame = Engine.get_process_frames()
	_road_on = on and reflect_on
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _road_on else SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter(&"refl_on", 1.0 if (on and reflect_on) else 0.0)
	if not on:
		var ml0 := _view.zoom_street.motion_layers() if _view.zoom_street != null else null
		if ml0 != null and ml0.has_zoom_lanes():
			ml0.set_zoom_lanes([])  # TR1: the road left: its moving cars go
			_moving_sent = true
			_built_at = Vector2.INF
		return
	var rect := CityZoomDress.rect_for(_cfg, cam)
	var stg := CityZoomStreet.stage_of(_view, cam)
	# B-103: on the staged run the road covers the whole run once (its rect fixed per target), so sliding the camera along it rebuilds nothing
	var on_run: CityZoomRun = _view.zoom_street.run_for(cam) if _view.zoom_street != null else null
	if on_run != null:
		if on_run != _run_built:
			_run_built = on_run
			_run_rect = on_run.road_rect(_cfg)
		rect = _run_rect
	var ctr := rect.get_center()
	var hid := _view.zr_hidden.size() + stg.size() * 13  # the staged road appearing or leaving rebuilds the mesh (the dolly reaches the street band after the road was built)
	if _view.zoom_street != null and _view.zoom_street.dive_hide and _built_at != Vector2.INF:
		hid = _built_hidden  # PZ1c: the dive's corridor set changes pose by pose: the road follows the camera's moves only (rebuilt at landing)
	if _built_at == Vector2.INF or ctr.distance_to(_built_at) > rect.size.x * 0.125 or hid != _built_hidden:
		_built_hidden = hid
		_built_at = ctr
		rebuilds += 1
		var m := _view.model
		var fc := {}
		for n: int in _view.zr_hidden:
			var cell: Rect2i = m.prisms[n]["cell"]
			for yy in range(cell.position.y, cell.end.y):
				for xx in range(cell.position.x, cell.end.x):
					fc[Vector2i(xx, yy)] = true
		var street_now := _street_at
		if on_run != null:
			# the melted near side is one wet forecourt, cross streets included; the infill lots are building, not road
			street_now = _street_at.duplicate()
			for nl: Vector2i in on_run.near:
				street_now.erase(nl)
				fc[nl] = true
			for il: Vector2i in on_run.fill:
				street_now.erase(il)
		# the plaza: lots in the wedge between the eye and the frontage that no visible prism covers (a park, a lawn) become wet forecourt too
		var f3 := cam.forward()
		var look3 := Vector2(f3.x, f3.z)
		var eye_lot := CityIsoCamera.world_to_lot(_cfg, cam.eye())
		var plaza := {}
		if _cfg.zr_plaza_on:
			# PERF5f: only the lots plaza_lots reads (its window round the eye), from the prism index, not every prism of the city
			var reach_lots: float = cam.eye_distance() / _cfg.lot_bu
			var pr_lots: int = CityZoomFrame.plaza_radius(_cfg, reach_lots)
			var win := Rect2i(floori(eye_lot.x) - pr_lots, floori(eye_lot.y) - pr_lots, 2 * pr_lots + 1, 2 * pr_lots + 1)
			var occ := CityZoomFrame.occupancy_in(CityPrismGrid.of(_cfg, m), m.prisms, win, _view.zr_hidden, _view.zr_flat)
			plaza = CityZoomFrame.plaza_lots(_cfg, eye_lot, look3, occ, reach_lots)
		var strip := {}
		var stage_axis := -1
		for pl: Vector2i in plaza:
			if not _street_at.has(pl):
				fc[pl] = true
			var s_along := (Vector2(pl) + Vector2(0.5, 0.5) - eye_lot).dot(look3.normalized())
			if absf(s_along - cam.eye_distance() / _cfg.lot_bu) <= _cfg.zr_plaza_cars_lots:
				strip[pl] = true
		_mesh_node.mesh = mesh_for(_cfg, street_now, func(l: Vector2) -> float: return m.ground_at(l), rect, fc, stg)
		if not stg.is_empty():
			strip = stg
			stage_axis = int((stg.values()[0] as Dictionary)["axis"])
		var corps := CityCorpColor.present(_cfg, m.hqs)
		var hq_at := {}
		for c: StringName in corps:
			var r: Rect2i = m.hqs[c] if m.hqs.has(c) else m.hqs[String(c)]
			hq_at[c] = Vector2(r.get_center())
		var q := streaks_for(_cfg, street_now, func(l: Vector2) -> float: return m.ground_at(l), ctr, rect.size.x * 0.5, corps, hq_at, m.city_seed, CityZoomLayers.focus_ppb(cam), strip, (stage_axis if stage_axis >= 0 else (1 if absf(look3.x) >= absf(look3.y) else 0)))
		streak_count = q.size()
		_streaks.mesh = CityZoomPlan.mesh(q, true, CityZoomPlan.Cls.WET)
		_moving = moving_lanes(_cfg, strip, (stage_axis if stage_axis >= 0 else (1 if absf(look3.x) >= absf(look3.y) else 0)), func(l: Vector2) -> float: return m.ground_at(l), _view.zoom_street.curb_grade if _view.zoom_street != null else NAN)
		_moving_sent = false
		((_streaks.material_override) as ShaderMaterial).set_shader_parameter(&"fade", 1.0)
	((_streaks.material_override) as ShaderMaterial).set_shader_parameter(&"fade", k * 0.8)
	if not _moving_sent and _view.zoom_street != null:  # TR1: the fast traffic that moves on this road (the streaks are the still exposures); the motion layers may arrive after the road
		var ml := _view.zoom_street.motion_layers()
		if ml != null:
			ml.set_zoom_lanes(_moving)
			_moving_sent = true
	_mirror(cam)


## Round 2 perf: the reflection only changes with the camera, so once the camera has been still for a few frames the mirror re-renders every zr_refl_idle_frames frames (not every frame).
## `idle` frames since the last camera change; returns the update mode (SubViewport.UPDATE_*). Pure.
static func reflect_mode(cfg: CityConfig, idle: int, frame: int) -> int:
	if idle <= 12 or cfg.zr_refl_idle_frames <= 0:
		return SubViewport.UPDATE_ALWAYS
	return SubViewport.UPDATE_ONCE if frame % cfg.zr_refl_idle_frames == 0 else SubViewport.UPDATE_DISABLED


func _process(_dt: float) -> void:
	if not _road_on:
		return
	var f := Engine.get_process_frames()
	_vp.render_target_update_mode = reflect_mode(_cfg, f - _last_sync_frame, f)  # type: ignore


## Places the mirrored camera (about the street plane) and gives the road shader its view-projection.
func _mirror(cam: CityIsoCamera) -> void:
	var e := cam.eye()
	var f := cam.forward()
	var plane_y := _view.model.ground_at(CityIsoCamera.world_to_lot(_cfg, Vector3(cam.target.x, 0.0, cam.target.z))) + 0.03
	var up := cam.up()
	var e2 := Vector3(e.x, 2.0 * plane_y - e.y, e.z)
	var f2 := Vector3(f.x, -f.y, f.z)
	var u2 := Vector3(up.x, -up.y, up.z)
	_cam.global_transform = Transform3D(Basis.looking_at(f2, u2), e2)
	_cam.near = maxf(cam.near_bu, 0.25) if cam.near_bu > 0.0 else 1.0
	_cam.far = maxf(cam.eye_distance() * _cfg.zr_refl_far_k, _cam.near * 8.0)  # the mirror draws the frontage and a little behind it, not the whole city (round 2 perf)
	var asp := float(_vp.size.x) / float(_vp.size.y)
	if cam.perspective() and cam.shift_y != 0.0:
		# round 4 fix: the mirror always keeps its HEIGHT in the frustum branch (size = the frame height at the near plane, offset = shift x height); the dolly's perspective branch below sets
		# KEEP_WIDTH, and the street frame inherited it (a 1.8x zoomed reflection, the pink floor, whenever the dolly reached the street).
		var fv := CityZoomRules.fov_v_of(cam.fov_deg, asp)
		var fsz := 2.0 * _cam.near * tan(deg_to_rad(fv) * 0.5)
		_cam.projection = Camera3D.PROJECTION_FRUSTUM
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		_cam.size = fsz
		_cam.frustum_offset = Vector2(0.0, cam.shift_y * fsz)
	else:
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.keep_aspect = Camera3D.KEEP_WIDTH
		_cam.fov = cam.fov_deg
	var proj := _cam.get_camera_projection()
	var vm := Projection(_cam.global_transform.affine_inverse())
	_mat.set_shader_parameter(&"refl_vp", proj * vm)
