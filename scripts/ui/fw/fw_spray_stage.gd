class_name FwSprayStage
extends Node
## KVG3: renders the cell's sprayed glyphs (icons and numbers of FwSpraySplit's spray documents) through the kit's f14 stencil.
## One transparent SubViewport holds three CanvasGroups (one per f14_sp variant, each with its own patch / rough / speck tiles) whose
## children draw the variant's spray document (its raster plus its text items); the group's shader (shaders/wheel/fw_spray.gdshader)
## turns the plain glyphs into the stencil. The result is `texture()`, drawn by the view where the crisp glyphs used to be.
## Headless has no renderer: `is_ready()` stays false and the view keeps drawing the crisp glyphs.

signal rendered

const SHADER_PATH := "res://shaders/wheel/fw_spray.gdshader"
const FIT_MARGIN := 16        ## the specks' halo reaches about 12 px past the glyph
const WAIT_FRAMES := 2
const CELL_OVERSPRAY := 0.5   ## designer decision (KVG3): the cell's overspray specks at half the generator's strength
const WHEEL_UNIT_PX := 1.0    ## the wheel's filter user space is 1 px
const READABLE_PATCH_GAIN := 0.5   ## the recipe patch (min .66) is halved toward plain: white digits stay solid (readability gate, KVG3)
const TEX_PATCH := "textures/spray_patch_%d.png"
const TEX_ROUGH := "textures/spray_rough_%d.png"
const TEX_SPECK := "textures/spray_speck_%d.png"

static var _shader: Shader = null
## Switch for the capture / before-after tooling: false = every view keeps its crisp glyphs.
static var enabled: bool = true

var _vp: SubViewport = null
var _drawers: Array[Node2D] = []
var _groups: Array[CanvasGroup] = []
var _ready_once: bool = false
var _refreshing: bool = false


## Builds the viewport. `px` = its size, `origin` = the world px of its top-left (texture phase), `unit_px` = px per filter unit,
## `overspray` = the speck alpha factor (half strength on the cell's side).
func setup(px: Vector2i, origin: Vector2, unit_px: float, overspray: float, patch_gain: float = READABLE_PATCH_GAIN) -> void:
	if _vp != null:
		return
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
	_vp = SubViewport.new()
	_vp.size = px
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.disable_3d = true
	add_child(_vp)
	for v in FwSpraySplit.VARIANTS:
		var g := CanvasGroup.new()
		g.fit_margin = FIT_MARGIN
		g.clear_margin = FIT_MARGIN
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("patch_tex", FwKit.texture(TEX_PATCH % v))
		mat.set_shader_parameter("rough_tex", FwKit.texture(TEX_ROUGH % v))
		mat.set_shader_parameter("speck_tex", FwKit.texture(TEX_SPECK % v))
		mat.set_shader_parameter("view_px", Vector2(px))
		mat.set_shader_parameter("origin", origin + Vector2(37.0 * v, 53.0 * v))
		mat.set_shader_parameter("unit_px", unit_px)
		mat.set_shader_parameter("overspray", overspray)
		mat.set_shader_parameter("patch_gain", patch_gain)
		g.material = mat
		var d := _Glyphs.new()
		g.add_child(d)
		_vp.add_child(g)
		_groups.append(g)
		_drawers.append(d)


## What `setup` reads, one by one, for who wants it read before.
static func pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for v in FwSpraySplit.VARIANTS:
		for tex: String in [TEX_PATCH, TEX_ROUGH, TEX_SPECK]:
			out.append(FwKit.texture.bind(tex % v))
	return out


## Points the three variants at their spray documents and renders once. `rels_by_variant` = [[rels of variant 0], [variant 1], [variant 2]]
## (kit-relative rels; "" entries are skipped; an empty array clears the stage).
func set_docs(rels_by_variant: Array) -> void:
	for v in _drawers.size():
		var list: Array[String] = []
		if v < rels_by_variant.size():
			for r in rels_by_variant[v] as Array:
				if String(r) != "":
					list.append(String(r))
		(_drawers[v] as _Glyphs).rels = list
	refresh()


## The rendered stencil layer (the viewport's texture), null before setup.
func texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## True once the stencil has been rendered at least once (never on headless).
func is_ready() -> bool:
	return _ready_once


## Renders the groups again (UPDATE_ONCE) and emits `rendered` two frames later.
func refresh() -> void:
	if _vp == null or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	for d in _drawers:
		d.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _refreshing:
		return
	_refreshing = true
	for i in WAIT_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree():
			_refreshing = false
			return
	_refreshing = false
	_ready_once = true
	rendered.emit()


## One variant's glyphs: each spray document's raster, then its text items.
class _Glyphs extends Node2D:
	var rels: Array[String] = []

	func _draw() -> void:
		for rel in rels:
			var tex: Texture2D = FwKit.svg_texture(rel)
			if tex != null:
				draw_texture(tex, Vector2.ZERO)
			FwSvgText.draw_items(self, FwSvgText.items_at(rel))
