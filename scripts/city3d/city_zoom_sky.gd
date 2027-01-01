class_name CityZoomSky
extends Node3D
## ART zoom rules (docs 4.3, 4.4): the haze cards (three camera-facing violet gradient cards behind the focus row at 30, 90 and 225 BU, so adjacent depth layers differ in value) and the ambient
## searchlights (cyan / pink / white beams from the roofs of the tallest visible towers, 8-20 degrees off vertical, slow sway). View only, additive. The sky gradient and the fog curve are
## in the post pass (city_post.gdshader, uniforms set by CityZoomStreet). The beams are NOT the Heat rig's searchlights: they follow no game state and are the same for a seed.

const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")

var _view: CityView3D = null
var _cfg: CityConfig = null
var _cards: Array[MeshInstance3D] = []
var _mist: Array[MeshInstance3D] = []
var _beams: Array[Node3D] = []
var _beam_key: String = ""
var beam_count: int = 0


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomSky"
	for i in _cfg.zr_haze_d.size():
		var mi := MeshInstance3D.new()
		mi.name = "Haze_%d" % i
		var m := ShaderMaterial.new()
		m.shader = HAZE
		mi.material_override = m
		mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		_cards.append(mi)
	# the ground mist (docs 4.4, round 2): two low camera-facing gradient cards, in front of and at the facade, that separate the depth layers at the foot
	for j in 2:
		var mm := MeshInstance3D.new()
		mm.name = "Mist_%d" % j
		var m2 := ShaderMaterial.new()
		m2.shader = HAZE
		mm.material_override = m2
		mm.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.extra_cull_margin = 4096.0
		add_child(mm)
		_mist.append(mm)


## The tallest towers (prism indices) in front of the camera between `d0` and `d1` BU of the eye, tallest first, ties by key: the beam bases. Pure.
## PERF5f: `grid` (CityPrismGrid of `prisms`; null: every prism is tested) limits the walk to the prisms within `d1` of the eye.
static func beam_towers(cfg: CityConfig, prisms: Array[Dictionary], eye: Vector2, look: Vector2, d0: float, d1: float, count: int,
		grid: CityPrismGrid = null) -> Array[int]:
	var cand: Array = []
	var near: PackedInt32Array = grid.near(eye, d1) if grid != null else PackedInt32Array()
	for i in (near.size() if grid != null else prisms.size()):
		var n: int = near[i] if grid != null else i
		var pr: Dictionary = prisms[n]
		var h := float(pr["h"])
		if h < 28.0 or bool(pr.get("hq", false)):
			continue
		var c: Vector2 = pr["centre"]
		var d := (c - eye).dot(look)
		if d < d0 or d > d1 or absf((c - eye).cross(look)) > d * 0.6:
			continue
		cand.append([-h, int(pr["key"]), n])
	cand.sort()
	var out: Array[int] = []
	for c: Array in cand:
		if out.size() >= count:
			break
		out.append(int(c[2]))
	return out


## The beam of tower `key`: its tilt (deg off vertical), azimuth (deg), sway period (s) and colour index, all hashes of the key.
static func beam_params(cfg: CityConfig, key: int, i: int) -> Dictionary:
	return {"tilt": lerpf(cfg.zr_beam_angle.x, cfg.zr_beam_angle.y, CityMeshKit.hash01(key, 9897, 0)), "az": CityMeshKit.hash01(key, 9898, 0) * 360.0,
		"period": lerpf(cfg.zr_beam_period.x, cfg.zr_beam_period.y, CityMeshKit.hash01(key, 9899, 0)), "col": i % cfg.zr_beam_colors.size()}


func sync(cam: CityIsoCamera, ppb: float) -> void:
	var k := CityZoomRules.sky_k(_cfg, ppb, cam.pitch_deg)
	var f := cam.forward()
	var look := Vector2(f.x, f.z)
	look = look.normalized() if look.length() > 0.001 else Vector2(1, 0)
	var e := cam.eye()
	var focus := Vector3(e.x + look.x * cam.eye_distance(), e.y, e.z + look.y * cam.eye_distance())
	for i in _cards.size():
		var mi := _cards[i]
		mi.visible = k > 0.01
		if not mi.visible:
			continue
		var d := cam.eye_distance() + _cfg.zr_haze_d[i]
		var c := Vector3(e.x + look.x * d, _view.model.ground_at(CityIsoCamera.world_to_lot(_cfg, Vector3(e.x + look.x * d, 0.0, e.z + look.y * d))), e.z + look.y * d)
		mi.mesh = _card(c, Vector2(-look.y, look.x), d)
		var g := _cfg.zr_haze_gain[mini(i, 2)]
		(mi.material_override as ShaderMaterial).set_shader_parameter(&"fade", k * g / maxf(_cfg.zr_haze_gain.x, 0.001))
	for j in _mist.size():
		var mm := _mist[j]
		mm.visible = k > 0.01 and _cfg.zr_mist_alpha > 0.0
		if not mm.visible:
			continue
		var dm := cam.eye_distance() * MIST_AT[j]
		var cm := Vector3(e.x + look.x * dm, _view.model.ground_at(CityIsoCamera.world_to_lot(_cfg, Vector3(e.x + look.x * dm, 0.0, e.z + look.y * dm))) + 0.05, e.z + look.y * dm)
		mm.mesh = mist_card(_cfg, cm, Vector2(-look.y, look.x), dm, 1.0 if j == 1 else 0.6)
		(mm.material_override as ShaderMaterial).set_shader_parameter(&"fade", k)
	var key := "%d_%d_%d" % [roundi(e.x * 0.25), roundi(e.z * 0.25), roundi(cam.yaw_deg / 5.0)]
	if k > 0.01 and key != _beam_key:
		_beam_key = key
		_rebuild_beams(e, look)
	for b in _beams:
		b.visible = k > 0.01


## The mist cards stand at these shares of the eye distance (nearer to the camera than the facade, and just in front of it).
const MIST_AT: Array[float] = [0.55, 0.94]


## A ground mist card: `c` its foot centre, `side` the unit sideways vector, width 1.6 d, height zr_mist_h_bu, bright at the foot (zr_mist_color x zr_mist_alpha x `k`) fading to black at the top (additive). Pure.
static func mist_card(cfg: CityConfig, c: Vector3, side: Vector2, d: float, k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color(cfg.zr_mist_color.r, cfg.zr_mist_color.g, cfg.zr_mist_color.b, 1.0) * (cfg.zr_mist_alpha * k)
	base.a = 1.0
	var top := Color(0, 0, 0, 1)
	var s3 := Vector3(side.x, 0.0, side.y) * d * 0.8
	var pts := [c - s3, c + s3, c + s3 + Vector3.UP * cfg.zr_mist_h_bu, c - s3 + Vector3.UP * cfg.zr_mist_h_bu]
	var cols := [base, base, top, top]
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		for i: int in tri:
			st.set_color(cols[i])
			st.add_vertex(pts[i])
	return st.commit()


func _card(c: Vector3, side: Vector2, d: float) -> ArrayMesh:
	var w := d * 1.6
	var h := _cfg.zr_haze_h_bu
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color(_cfg.zr_haze_color.r, _cfg.zr_haze_color.g, _cfg.zr_haze_color.b, 1.0) * _cfg.zr_haze_gain.x
	base.a = 1.0
	var top := Color(0, 0, 0, 1)
	var s3 := Vector3(side.x, 0.0, side.y) * w * 0.5
	var pts := [c - s3, c + s3, c + s3 + Vector3.UP * h, c - s3 + Vector3.UP * h]
	var cols := [base, base, top, top]
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		for i: int in tri:
			st.set_color(cols[i])
			st.add_vertex(pts[i])
	return st.commit()


func _rebuild_beams(eye: Vector3, look: Vector2) -> void:
	for b in _beams:
		b.queue_free()
	_beams.clear()
	var m := _view.model
	var towers := beam_towers(_cfg, m.prisms, Vector2(eye.x, eye.z), look, _cfg.zr_haze_d[0], 360.0, _cfg.zr_beam_count, CityPrismGrid.of(_cfg, m))
	beam_count = towers.size()
	for i in towers.size():
		var pr: Dictionary = m.prisms[towers[i]]
		var key := int(pr["key"])
		var p := beam_params(_cfg, key, i)
		var piv := Node3D.new()
		piv.name = "Beam_%d" % key
		var c: Vector2 = pr["centre"]
		piv.position = Vector3(c.x, float(pr["y0"]) + float(pr["h"]) + 2.0, c.y)
		piv.rotation_degrees = Vector3(float(p["tilt"]), float(p["az"]), 0.0)
		var mi := MeshInstance3D.new()
		mi.mesh = _beam_mesh(_cfg.zr_beam_colors[int(p["col"])])
		var mat := ShaderMaterial.new()
		mat.shader = HAZE
		mat.set_shader_parameter(&"fade", _cfg.zr_beam_alpha)
		mi.material_override = mat
		mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		piv.add_child(mi)
		add_child(piv)
		_beams.append(piv)


## A beam: two crossed ribbons from the base (width zr_beam_width_bu.x) widening to .y at zr_beam_len_bu, bright at the base and fading along the length and across.
func _beam_mesh(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := _cfg.zr_beam_len_bu
	var w0 := _cfg.zr_beam_width_bu.x
	var w1 := _cfg.zr_beam_width_bu.y
	var steps := 6
	for ax in 2:
		var side := Vector3.RIGHT if ax == 0 else Vector3.FORWARD
		for s in steps:
			var t0 := float(s) / float(steps)
			var t1 := float(s + 1) / float(steps)
			var rows: Array = []
			for t: float in [t0, t1]:
				var w := lerpf(w0, w1, t)
				var a := (1.0 - t) * (1.0 - t)
				var cc := Color(col.r * a, col.g * a, col.b * a, 1.0)
				var edge := Color(0, 0, 0, 1)
				var y := Vector3.UP * L * t
				rows.append([[y - side * w, edge], [y, cc], [y + side * w, edge]])
			for j in 2:
				var q: Array = [rows[0][j], rows[0][j + 1], rows[1][j + 1], rows[1][j]]
				for tri: Array in [[0, 1, 2], [0, 2, 3]]:
					for i: int in tri:
						st.set_color((q[i] as Array)[1])
						st.add_vertex((q[i] as Array)[0])
	return st.commit()


func _process(_dt: float) -> void:
	if Settings.reduce_motion or _view.zr_freeze:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for b in _beams:
		var key := int(String(b.name).trim_prefix("Beam_"))
		var p := beam_params(_cfg, key, 0)
		b.rotation_degrees.z = sin(t * TAU / float(p["period"])) * _cfg.zr_beam_sway
