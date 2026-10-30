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
var rebuilds: int = 0


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomRoad"
	_street_at = CityZoomPlan.street_set(view.model.streets, view.model.plazas)
	_mat = ShaderMaterial.new()
	_mat.shader = ROAD
	_mat.set_shader_parameter(&"lot_bu", _cfg.lot_bu)
	_mat.set_shader_parameter(&"wet_period", _cfg.zr_wet_period)
	_mat.set_shader_parameter(&"wet_thresh", _cfg.zr_wet_thresh)
	_mat.set_shader_parameter(&"gutter", _cfg.zr_gutter_bu)
	_mat.set_shader_parameter(&"refl_gain", _cfg.zr_refl_gain)
	_mat.set_shader_parameter(&"refl_smear", _cfg.zr_refl_smear)
	_mat.set_shader_parameter(&"refl_warp", _cfg.zr_refl_warp)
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
static func mesh_for(cfg: CityConfig, street_at: Dictionary, ground: Callable, rect: Rect2, forecourt: Dictionary = {}) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lots: Array = street_at.keys()
	for fl: Vector2i in forecourt:
		if not street_at.has(fl):
			lots.append(fl)
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var any := false
	for l: Vector2i in lots:
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l))
		if not rect.has_point(Vector2(w0.x + cfg.lot_bu * 0.5, w0.z + cfg.lot_bu * 0.5)):
			continue
		var fore := not street_at.has(l)
		var inf := {"axis": 0, "off": 0, "w": 1, "cross": 0} if fore else lot_info(street_at, l)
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


## The car streaks (docs 2.4): long exposures along the lanes of the street lots near the focus, seeded by the lot. Quads in the haze format (colour at the head, black at the tail).
static func streaks_for(cfg: CityConfig, street_at: Dictionary, ground: Callable, focus: Vector2, radius: float) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	var lots: Array = street_at.keys()
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var total := 0.0
	for x in cfg.zr_streak_w:
		total += x
	for l: Vector2i in lots:
		var w0 := CityIsoCamera.lot_to_world(cfg, Vector2(l))
		var c := Vector2(w0.x + cfg.lot_bu * 0.5, w0.z + cfg.lot_bu * 0.5)
		if c.distance_to(focus) > radius or quads.size() >= cfg.zr_streak_count:
			continue
		var inf := lot_info(street_at, l)
		var key := l.x * 7919 + l.y
		for k in 2:
			if CityMeshKit.hash01(key, 9891, k) > 0.55:
				continue
			var len_bu := lerpf(cfg.zr_streak_len_bu.x, cfg.zr_streak_len_bu.y, CityMeshKit.hash01(key, 9892, k))
			var across := lerpf(0.9, cfg.lot_bu - 0.9, CityMeshKit.hash01(key, 9893, k))
			var t0 := CityMeshKit.hash01(key, 9894, k) * (cfg.lot_bu - 1.0)
			var along_z := int(inf["axis"]) == 1
			var base := Vector2(w0.x, w0.z)
			var p0 := base + (Vector2(across, t0) if along_z else Vector2(t0, across))
			var dir := Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)
			var nrm := Vector2(-dir.y, dir.x)
			var y: float = float(ground.call(Vector2(l) + Vector2(0.5, 0.5))) + 0.3 + 0.2 * CityMeshKit.hash01(key, 9895, k)
			var u := CityMeshKit.hash01(key, 9896, k) * total
			var colr := cfg.zr_streak_colors[0]
			for i in cfg.zr_streak_w.size():
				if u < cfg.zr_streak_w[i]:
					colr = cfg.zr_streak_colors[i]
					break
				u -= cfg.zr_streak_w[i]
			var head := Color(colr.r, colr.g, colr.b, 1.0) * 1.6
			head.a = 1.0
			var tail := Color(0.0, 0.0, 0.0, 1.0)
			var th := 0.05
			var a := Vector3(p0.x, y, p0.y)
			var b := Vector3(p0.x + dir.x * len_bu, y, p0.y + dir.y * len_bu)
			var n3 := Vector3(nrm.x, 0.0, nrm.y) * th
			quads.append({"pts": [a - n3, b - n3, b + n3, a + n3], "cols": [head, tail, tail, head], "mode": 2, "cls": CityZoomPlan.Cls.WET, "own": 0})
	return quads


func sync(cam: CityIsoCamera, ppb: float) -> void:
	var k := CityZoomRules.fade(_cfg.zr_fade_road, ppb)
	_mat.set_shader_parameter(&"fade_in", k)
	var on := k > 0.01 and cam.perspective() and _cfg.zr_road_on
	_mesh_node.visible = on
	_streaks.visible = on
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (on and reflect_on) else SubViewport.UPDATE_DISABLED
	_mat.set_shader_parameter(&"refl_on", 1.0 if (on and reflect_on) else 0.0)
	if not on:
		return
	var rect := CityZoomDress.rect_for(_cfg, cam)
	var ctr := rect.get_center()
	var hid := _view.zr_hidden.size()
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
		_mesh_node.mesh = mesh_for(_cfg, _street_at, func(l: Vector2) -> float: return m.ground_at(l), rect, fc)
		var q := streaks_for(_cfg, _street_at, func(l: Vector2) -> float: return m.ground_at(l), ctr, rect.size.x * 0.5)
		streak_count = q.size()
		_streaks.mesh = CityZoomPlan.mesh(q, true, CityZoomPlan.Cls.WET)
		((_streaks.material_override) as ShaderMaterial).set_shader_parameter(&"fade", 1.0)
	((_streaks.material_override) as ShaderMaterial).set_shader_parameter(&"fade", k * 0.8)
	_mirror(cam)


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
	var asp := float(_vp.size.x) / float(_vp.size.y)
	if cam.perspective() and cam.shift_y != 0.0:
		var fv := CityZoomRules.fov_v_of(cam.fov_deg, asp)
		var fsz := 2.0 * _cam.near * tan(deg_to_rad(fv) * 0.5)
		_cam.projection = Camera3D.PROJECTION_FRUSTUM
		_cam.size = fsz
		_cam.frustum_offset = Vector2(0.0, cam.shift_y * fsz)
	else:
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.keep_aspect = Camera3D.KEEP_WIDTH
		_cam.fov = cam.fov_deg
	var proj := _cam.get_camera_projection()
	var vm := Projection(_cam.global_transform.affine_inverse())
	_mat.set_shader_parameter(&"refl_vp", proj * vm)
