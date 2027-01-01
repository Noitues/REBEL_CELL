class_name CityZoomLayers
extends Node3D
## ART per-zoom layers (art/netrun-zoom): the view node that dresses the real city's buildings near the camera (CityZoomPlan quads) and fades each class in by screen scale.
## View only: it reads the model (prisms, streets, plazas, terrain) and the camera, writes nothing back. Built by CityView3D.set_zoom_layers; rebuilt when the camera moves a quarter
## of the dressed radius or a tier flips. Which buildings are dressed depends on the camera; what each one gets never does (hashes of the prism key).

const SOLID := preload("res://shaders/city/city_zoom_layer.gdshader")
const HAZE := preload("res://shaders/city/city_zoom_haze.gdshader")
const WORLD_LAYER := 1

var _view: CityView3D = null
var _cfg: CityConfig = null
var _street_at: Dictionary = {}
var _solid_mat: ShaderMaterial = null
var _solid: MeshInstance3D = null
var _glow: Dictionary = {}  # class -> MeshInstance3D
var _built_centre: Vector2 = Vector2.INF
var _built_tier: int = -1
## Last quad count (for tests and the notes).
var quad_count: int = 0
var rebuilds: int = 0


## Binds the view and builds the materials. `streets` / `plazas` are the model's.
func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomLayers"
	_street_at = CityZoomPlan.street_set(view.model.streets, view.model.plazas)
	_solid_mat = ShaderMaterial.new()
	_solid_mat.shader = SOLID
	_solid_mat.set_shader_parameter(&"fades", CityZoomPlan.fades(_cfg))
	_solid = MeshInstance3D.new()
	_solid.name = "Solid"
	_solid.material_override = _solid_mat
	_solid.layers = 1 << (WORLD_LAYER - 1)
	_solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid.extra_cull_margin = 4096.0
	add_child(_solid)
	for cls in [CityZoomPlan.Cls.PROPS, CityZoomPlan.Cls.WET, CityZoomPlan.Cls.HAZE]:
		var mi := MeshInstance3D.new()
		mi.name = "Glow_%d" % cls
		var m := ShaderMaterial.new()
		m.shader = HAZE
		mi.material_override = m
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4096.0
		add_child(mi)
		_glow[cls] = mi


## Screen scale (px per BU) at the focus of `cam`.
static func focus_ppb(cam: CityIsoCamera) -> float:
	if cam.perspective():
		return cam.viewport.x / (2.0 * cam.eye_distance() * tan(deg_to_rad(cam.fov_deg) * 0.5))
	return cam.viewport.x / cam.ortho


## The rects (world X/Z) to dress for `cam`: [area, near]; near is empty below the near tier.
static func rects_for(cfg: CityConfig, cam: CityIsoCamera) -> Array[Rect2]:
	var ppb := focus_ppb(cam)
	var area := Rect2()
	var near := Rect2()
	if ppb < cfg.zl_build_ppb:
		return [area, near]
	if cam.perspective():
		var f := cam.forward()
		var fl := Vector2(f.x, f.z)
		fl = fl.normalized() if fl.length() > 0.001 else Vector2.ZERO
		var e := cam.eye()
		var ctr := Vector2(e.x, e.z) + fl * cfg.zl_radius_bu * 0.5
		area = Rect2(ctr - Vector2.ONE * cfg.zl_radius_bu, Vector2.ONE * cfg.zl_radius_bu * 2.0)
		var nc := Vector2(e.x, e.z) + fl * cfg.zl_near_bu * 0.5
		near = Rect2(nc - Vector2.ONE * cfg.zl_near_bu, Vector2.ONE * cfg.zl_near_bu * 2.0)
	else:
		area = cam.ground_bounds().grow(cfg.zl_ortho_margin_bu)
		if ppb >= cfg.zl_fade_props.x * 0.8:
			near = area
	return [area, near]


## The tier of `cam`: 0 none, 1 far classes (strip, roof signs), 2 with the near classes.
static func tier_of(cfg: CityConfig, cam: CityIsoCamera) -> int:
	var r := rects_for(cfg, cam)
	if not (r[0] as Rect2).has_area():
		return 0
	return 2 if (r[1] as Rect2).has_area() else 1


## Called by the view on every camera change.
func sync(cam: CityIsoCamera) -> void:
	var r := rects_for(_cfg, cam)
	var area: Rect2 = r[0]
	var near: Rect2 = r[1]
	var tier := 0 if not area.has_area() else (2 if near.has_area() else 1)
	var ctr := area.get_center() if area.has_area() else Vector2.INF
	var step := _cfg.zl_radius_bu * 0.25 if cam.perspective() else cam.ortho * 0.2
	var moved := tier != _built_tier or (tier > 0 and (_built_centre == Vector2.INF or ctr.distance_to(_built_centre) > step))
	if moved:
		_rebuild(area, near)
		_built_tier = tier
		_built_centre = ctr
	var ppb := focus_ppb(cam)
	var f := CityZoomPlan.fades(_cfg)
	for cls: int in _glow:
		((_glow[cls] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"fade", CityZoomPlan.fade_at(f[cls], ppb))


func _rebuild(area: Rect2, near: Rect2) -> void:
	rebuilds += 1
	var m := _view.model
	var quads: Array[Dictionary] = []
	if area.has_area() or near.has_area():
		quads = CityZoomPlan.plan(_cfg, m.prisms, _street_at, func(l: Vector2) -> float: return m.ground_at(l), area, near)
	quad_count = quads.size()
	_solid.mesh = CityZoomPlan.mesh(quads, false)
	for cls: int in _glow:
		(_glow[cls] as MeshInstance3D).mesh = CityZoomPlan.mesh(quads, true, cls)
