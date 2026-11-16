class_name CityZoomDress
extends Node3D
## ART zoom rules (docs 2.1.4, 2.1.5, section 3): the view node that dresses the street frontage at real scale (CityStreetPlan quads: the continuous storefront band, fascia signs with text,
## pavement and kerb, lamps, lanterns) and fades each class in by the screen scale of the fragment (city_zoom_layer.gdshader, the same fade maths as the prototype layers).
## View only. Rebuilt when the camera moved an eighth of the dressed rect, the focus ppb changed by 12%, or the hidden set changed; nothing is built below the District band.

const SOLID := preload("res://shaders/city/city_zoom_layer.gdshader")
const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")

var _view: CityView3D = null
var _cfg: CityConfig = null
var _street_at: Dictionary = {}
var _solid: MeshInstance3D = null
var _glow: Dictionary = {}
var _built_at: Vector2 = Vector2.INF
var _built_ppb: float = 0.0
var _built_hidden: int = -1
var quad_count: int = 0
var rebuilds: int = 0


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomDress"
	_street_at = CityZoomPlan.street_set(view.model.streets, view.model.plazas)
	var mat := ShaderMaterial.new()
	mat.shader = SOLID
	mat.set_shader_parameter(&"fades", CityStreetPlan.fades(_cfg))
	view.flicker_clock().register(mat, true)
	_solid = MeshInstance3D.new()
	_solid.name = "Solid"
	_solid.material_override = mat
	_solid.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid.extra_cull_margin = 4096.0
	add_child(_solid)
	for cls in [CityZoomPlan.Cls.WET, CityZoomPlan.Cls.PROPS]:
		var mi := MeshInstance3D.new()
		mi.name = "Glow_%d" % cls
		var m := ShaderMaterial.new()
		m.shader = HAZE
		mi.material_override = m
		mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		_glow[cls] = mi


## The world X/Z rect dressed round the eye of `cam` (perspective) or the view footprint (ortho).
static func rect_for(cfg: CityConfig, cam: CityIsoCamera) -> Rect2:
	if cam.perspective():
		var f := cam.forward()
		var fl := Vector2(f.x, f.z)
		fl = fl.normalized() if fl.length() > 0.001 else Vector2.ZERO
		var e := cam.eye()
		var r := maxf(cam.eye_distance() * 1.1, cfg.zl_near_bu)
		var ctr := Vector2(e.x, e.z) + fl * cam.eye_distance() * 0.6
		return Rect2(ctr - Vector2.ONE * r, Vector2.ONE * r * 2.0)
	return cam.ground_bounds().grow(cfg.zl_ortho_margin_bu)


func sync(cam: CityIsoCamera, ppb: float) -> void:
	if ppb < _cfg.zr_band_edges.y or not _cfg.zr_store_on:
		if quad_count > 0:
			_solid.mesh = null
			for cls: int in _glow:
				(_glow[cls] as MeshInstance3D).mesh = null
			quad_count = 0
			_built_at = Vector2.INF
		return
	var rect := rect_for(_cfg, cam)
	var ctr := rect.get_center()
	var step := rect.size.x * 0.125
	var hid := _view.zr_hidden.size() * 7 + _view.zr_flat.size()
	var stg := CityZoomStreet.stage_of(_view, cam)
	var on_run: CityZoomRun = _view.zoom_street.run_for(cam) if _view.zoom_street != null else null
	hid += stg.size() * 13
	if _built_at != Vector2.INF and ctr.distance_to(_built_at) <= step and absf(log(ppb / maxf(_built_ppb, 0.01))) < 0.12 and hid == _built_hidden:
		_fade(ppb)
		return
	_built_at = ctr
	_built_ppb = ppb
	_built_hidden = hid
	rebuilds += 1
	var m := _view.model
	var street_now := _street_at.duplicate()
	for sc: Vector2i in stg:
		street_now[sc] = true
	# B-103: on the staged run the infill buildings join the frontage (their storefronts in the same grammar) and their lots stop being street
	var prisms: Array[Dictionary] = m.prisms
	if on_run != null:
		for nl: Vector2i in on_run.near:
			street_now.erase(nl)
		for fl: Vector2i in on_run.fill:
			street_now.erase(fl)
		prisms = m.prisms.duplicate()
		prisms.append_array(on_run.infill)
	var quads := CityStreetPlan.plan(_cfg, prisms, street_now, func(l: Vector2) -> float: return m.ground_at(l), rect, ppb, cam, _view.zr_hidden)
	if not stg.is_empty():
		var sl := CityZoomStage.lamps(_cfg, cam, ppb, func(l: Vector2) -> float: return m.ground_at(l))
		quads.append_array(sl)
		quads.append_array(CityZoomStage.markers(_cfg, cam, func(l: Vector2) -> float: return m.ground_at(l), m.city_seed))
	quad_count = quads.size()
	_solid.mesh = CityZoomPlan.mesh(quads, false)
	for cls: int in _glow:
		(_glow[cls] as MeshInstance3D).mesh = CityZoomPlan.mesh(quads, true, cls)
	_fade(ppb)


func _fade(ppb: float) -> void:
	var f := CityStreetPlan.fades(_cfg)
	for cls: int in _glow:
		((_glow[cls] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"fade", CityZoomPlan.fade_at(f[cls], ppb))
