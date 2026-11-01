class_name CityZoomHighlight
extends Node3D
## ART zoom rules round 6: the target street (CityZoomTarget) as a highlight in the city view: a pink fill over the staged segment (zr_stage_rows lots across, 2 x half_len lots along), a cyan outline
## of at least zr_hl_line_px pixels, a cyan marker square on each end lot and a pink light column over the centre. Additive, unshaded, view only. Built only when `set_target` was called (by
## CityZoomStreet.set_target, which exists only while the zoom rules are on); it fades out over zr_hl_fade (focus ppb) so the districts and the street never see it. All numbers are zr_*.

const HAZE := preload("res://shaders/city/city_zoom_hl.gdshader")
const FILL := preload("res://shaders/city/city_zoom_hl_fill.gdshader")

var _view: CityView3D = null
var _cfg: CityConfig = null
var _mi: MeshInstance3D = null
var _fill_mi: MeshInstance3D = null
var _road: Dictionary = {}
var _target: CityZoomTarget = null
var _built_ppb: float = 0.0
var quad_count: int = 0
var fade: float = 0.0


func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg
	name = "ZoomHighlight"
	_mi = MeshInstance3D.new()
	_mi.name = "Glow"
	var mat := ShaderMaterial.new()
	mat.shader = HAZE
	_mi.material_override = mat
	_mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.extra_cull_margin = 4096.0
	add_child(_mi)
	# round 7: the ground fill is its own depth-tested mesh, so it lies ON the road cells and the buildings in front hide it
	_fill_mi = MeshInstance3D.new()
	_fill_mi.name = "Fill"
	var fmat := ShaderMaterial.new()
	fmat.shader = FILL
	_fill_mi.material_override = fmat
	_fill_mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
	_fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill_mi.extra_cull_margin = 4096.0
	add_child(_fill_mi)
	if view.model != null:
		_road = CityZoomPlan.street_set(view.model.streets, view.model.plazas)


func set_target(t: CityZoomTarget) -> void:
	_target = t
	_built_ppb = 0.0
	if _view != null and _view.iso != null:
		sync(_view.iso, CityZoomLayers.focus_ppb(_view.iso))


## The highlight's visibility at focus ppb `ppb`: 1 in the City band, 0 from the District band's start.
static func fade_at(cfg: CityConfig, ppb: float) -> float:
	return 1.0 - smoothstep(cfg.zr_hl_fade.x, cfg.zr_hl_fade.y, ppb)


func sync(_cam: CityIsoCamera, ppb: float) -> void:
	fade = fade_at(_cfg, ppb) if _target != null else 0.0
	(_mi.material_override as ShaderMaterial).set_shader_parameter(&"fade", fade)
	(_fill_mi.material_override as ShaderMaterial).set_shader_parameter(&"fade", fade)
	if _target == null or fade <= 0.0:
		return
	if _mi.mesh != null and absf(log(ppb / maxf(_built_ppb, 0.01))) < 0.1:
		return
	_built_ppb = ppb
	var m := _view.model
	var quads := quads_for(_cfg, _target, ppb, func(l: Vector2) -> float: return m.ground_at(l) if m != null else 0.0, _road)
	quad_count = quads.size()
	var fills: Array[Dictionary] = []
	var lines: Array[Dictionary] = []
	for q: Dictionary in quads:
		(fills if q.get("fill", false) else lines).append(q)
	_mi.mesh = CityZoomPlan.mesh(lines, true, CityZoomPlan.Cls.PROPS)
	_fill_mi.mesh = CityZoomPlan.mesh(fills, true, CityZoomPlan.Cls.PROPS)


## The additive quads (CityZoomPlan format, mode 2, class PROPS) of the highlight of `t` at focus ppb `ppb`. Pure: a function of the config and the target; `ground` maps a lot to its height; `road`
## is the street-lot set (Vector2i -> true): with `zr_hl_fill_roads` the faint fill (quads marked "fill") covers only the road cells of the segment (round 7); an empty set gives no fill.
static func quads_for(cfg: CityConfig, t: CityZoomTarget, ppb: float, ground: Callable, road: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var h := Vector2(t.heading())
	var l := Vector2(t.look)
	var along := t.half_len_lots
	var across := float(t.rows) * 0.5
	var g := float(ground.call(t.centre))
	var lift := 0.35
	var pink := Color(cfg.zr_pink_color.r, cfg.zr_pink_color.g, cfg.zr_pink_color.b, 1.0)
	var cyan := Color(cfg.zr_cyan_color.r, cfg.zr_cyan_color.g, cfg.zr_cyan_color.b, 1.0)
	var fill := pink * (cfg.zr_hl_gain * cfg.zr_hl_fill)
	var edge := cyan * cfg.zr_hl_gain
	if cfg.zr_hl_fill_roads:
		_road_fill(out, cfg, t, h, l, g + lift, along, across, fill, road)
	elif fill.r > 0.0:
		_rect(out, cfg, t, h, l, g + lift, -along, along, -across, across, fill)
		out[out.size() - 1]["fill"] = true
	# the outline: four strips of at least zr_hl_line_px pixels
	var lw := maxf(cfg.zr_hl_line_px / maxf(ppb, 0.01), 0.1) / cfg.lot_bu  # in lots
	_rect(out, cfg, t, h, l, g + lift, -along, along, -across, -across + lw, edge)
	_rect(out, cfg, t, h, l, g + lift, -along, along, across - lw, across, edge)
	_rect(out, cfg, t, h, l, g + lift, -along, -along + lw, -across, across, edge)
	_rect(out, cfg, t, h, l, g + lift, along - lw, along, -across, across, edge)
	# a marker square on each end lot
	var ml := 2.0 * lw
	_rect(out, cfg, t, h, l, g + lift, -along, -along + ml, -ml, ml, edge * 1.4)
	_rect(out, cfg, t, h, l, g + lift, along - ml, along, -ml, ml, edge * 1.4)
	# the light column over the centre: two crossed quads, pink at the foot, black at the top
	var foot := pink * (cfg.zr_hl_gain * cfg.zr_hl_beam_k)
	var top := Color(0, 0, 0, 1)
	var c0 := CityIsoCamera.lot_to_world(cfg, t.centre, g + lift)
	var cw := maxf(cfg.zr_hl_beam_px / maxf(ppb, 0.01), 0.15)
	for d: Vector3 in [Vector3.RIGHT, Vector3.FORWARD]:
		out.append({"pts": [c0 - d * cw, c0 + d * cw, c0 + d * cw * 0.3 + Vector3.UP * cfg.zr_hl_beam_bu, c0 - d * cw * 0.3 + Vector3.UP * cfg.zr_hl_beam_bu], "cols": [foot, foot, top, top], "mode": 2, "cls": CityZoomPlan.Cls.PROPS, "own": 0})
	return out


## A flat quad over the lot-space rect (a0..a1 along the heading, c0..c1 across the look, from the target centre) at height `y`.
static func _rect(out: Array[Dictionary], cfg: CityConfig, t: CityZoomTarget, h: Vector2, l: Vector2, y: float, a0: float, a1: float, c0: float, c1: float, col: Color) -> void:
	var p: Array[Vector3] = []
	for ac: Vector2 in [Vector2(a0, c0), Vector2(a1, c0), Vector2(a1, c1), Vector2(a0, c1)]:
		p.append(CityIsoCamera.lot_to_world(cfg, t.centre + h * ac.x + l * ac.y, y))
	out.append({"pts": p, "cols": [col, col, col, col], "mode": 2, "cls": CityZoomPlan.Cls.PROPS, "own": 0})


## The faint ground fill on the road cells of the segment (lot cells in `road`), each clipped to the segment rectangle; marked "fill".
static func _road_fill(out: Array[Dictionary], cfg: CityConfig, t: CityZoomTarget, h: Vector2, l: Vector2, y: float, along: float, across: float, col: Color, road: Dictionary) -> void:
	if col.r <= 0.0 or road.is_empty():
		return
	var reach := int(ceil(along + across)) + 1
	var c0 := Vector2i(floori(t.centre.x), floori(t.centre.y))
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			var cell := c0 + Vector2i(dx, dy)
			if not road.has(cell):
				continue
			var amin := INF
			var amax := -INF
			var cmin := INF
			var cmax := -INF
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var d := Vector2(cell) + corner - t.centre
				var a := d.dot(h)
				var c := d.dot(l)
				amin = minf(amin, a)
				amax = maxf(amax, a)
				cmin = minf(cmin, c)
				cmax = maxf(cmax, c)
			amin = maxf(amin, -along)
			amax = minf(amax, along)
			cmin = maxf(cmin, -across)
			cmax = minf(cmax, across)
			if amax - amin < 0.001 or cmax - cmin < 0.001:
				continue
			_rect(out, cfg, t, h, l, y, amin, amax, cmin, cmax, col)
			out[out.size() - 1]["fill"] = true
