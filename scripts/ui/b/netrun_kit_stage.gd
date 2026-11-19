class_name NetrunKitStage
extends NetrunStageBase
## Art lane A (netrun E13, the 2D E7 kit stage; KIT_SPEC.md): the netrun street drawn as a 2D picture of the kit's pieces in
## its own SubViewport with a Camera2D. It only DRAWS: the placements come from the pure core stage NetrunKitPlan (Signal
## Up, Call Down); the kit is the read-only content NetrunKitDef (content/netrun_kit/netrun_kit.tres, sprites under
## res://art/netrun_kit/; a piece without its sprite draws nothing). The same camera
## API as NetrunSectionStage (frame, project), so the view lays, picks and marks the rooms the same way. View only.


## The scenery's dim-and-desaturate shader (k8 hierarchy).
const SCENE_SHADER := "res://shaders/city/netrun_kit_scene.gdshader"

var cfg: CityConfig = null
var kit: NetrunKitDef = null
var camera: Camera2D = null
var close: bool = false
var layout: Dictionary = {}
var _back: Node2D = null
var _haze: Node2D = null
var _canvas: Node2D = null
var _focus: Node2D = null
var _haze_layer: int = -1
var _glow: Node2D = null
var _pl: Array[Dictionary] = []
var _tex: Dictionary = {}
var _boxes: Dictionary = {}
var _zoom: float = 1.0


## Makes the stage's 2D world (camera, the picture and its glow) for config `p_cfg`, with the kit content.
func setup(p_cfg: CityConfig) -> void:
	cfg = p_cfg
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	if kit == null:
		kit = NetrunKitDef.new()
	camera = Camera2D.new()
	camera.name = "KitCamera"
	add_child(camera)
	camera.make_current()
	# k6: the sky behind (layers up to the additive haze's), the haze added over it only, then the picture, then the glows
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_back = Node2D.new()
	_back.name = "KitBack"
	_back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_back.draw.connect(_draw_part.bind(true))
	add_child(_back)
	_haze = Node2D.new()
	_haze.name = "KitHaze"
	_haze.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_haze.material = gm
	_haze.draw.connect(_draw_haze)
	add_child(_haze)
	# k8: the scenery (and the back) dimmed and desaturated; the route's lit rooms (YOU, the next ones) drawn plain over it
	var sm := ShaderMaterial.new()
	sm.shader = load(SCENE_SHADER) as Shader
	sm.set_shader_parameter("desat", cfg.zr_e_kit_scene_desat)
	sm.set_shader_parameter("dim", cfg.zr_e_kit_scene_dim)
	_back.material = sm
	_canvas = Node2D.new()
	_canvas.name = "KitPicture"
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.material = sm
	_canvas.draw.connect(_draw_part.bind(false))
	add_child(_canvas)
	_focus = Node2D.new()
	_focus.name = "KitFocus"
	_focus.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_focus.draw.connect(_draw_focus)
	add_child(_focus)
	_glow = Node2D.new()
	_glow.name = "KitGlow"
	_glow.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # glow_scale's bilinear upscale
	_glow.material = gm
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## Shows placements `pl` (NetrunKitPlan.make) of layout `lay`.
func show_plan(lay: Dictionary, pl: Array[Dictionary]) -> void:
	layout = lay
	_pl = pl
	_haze_layer = -1
	for p: Dictionary in pl:
		if String(p.get("blend", "")) == "add":
			_haze_layer = maxi(_haze_layer, int(p["layer"]))
	for ci: Node2D in [_back, _haze, _canvas, _focus, _glow]:
		ci.queue_redraw()


## Points the camera: the overview at zr_e_kit_over_room_k (a storey that share of the frame's height), centred on the
## current room and its forks (`focus_ids`), the grade zr_e_kit_grade_y_k down; the close view on the current room and its
## forks, a storey zr_e_kit_close_room_k of the frame, the group within 1 / zr_e_kit_close_pad of it. `vis` (stage px): the
## part of the picture on screen; empty: the whole.
func frame(p_close: bool, focus_ids: Array = [], vis: Rect2 = Rect2()) -> void:
	close = p_close
	var vs := Vector2(size)
	if vs.x < 2.0 or vs.y < 2.0 or camera == null:
		return
	var fr: Rect2 = vis if vis.has_area() else Rect2(Vector2.ZERO, vs)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var boxes: Dictionary = layout.get("boxes", {})
	for id in focus_ids:
		if boxes.has(id):
			var r: Rect2 = NetrunKitPlan.box_px(cfg, kit, boxes[id])
			lo = lo.min(r.position)
			hi = hi.max(r.end)
	if lo == Vector2.INF:
		lo = Vector2.ZERO
		hi = Vector2.ZERO
	var centre := Vector2((lo.x + hi.x) * 0.5, 0.0)
	var want_y: float = fr.size.y * cfg.zr_e_kit_grade_y_k
	if p_close:
		_zoom = fr.size.y * cfg.zr_e_kit_close_room_k / kit.storey_h
		var bw: float = (hi.x - lo.x) * cfg.zr_e_kit_close_pad
		var bh: float = (hi.y - lo.y) * cfg.zr_e_kit_close_pad
		if bw > 0.0:
			_zoom = minf(_zoom, fr.size.x / bw)
		if bh > 0.0:
			_zoom = minf(_zoom, fr.size.y / bh)
		centre.y = (lo.y + hi.y) * 0.5
		want_y = fr.size.y * 0.5
		# k8: the grade (y 0) at least zr_e_kit_close_band_k of the frame down, so a thin street band (skyline, signs, rain)
		# shows over a close view of rooms under grade
		var gy: float = want_y + (0.0 - centre.y) * _zoom
		var min_gy: float = fr.size.y * cfg.zr_e_kit_close_band_k
		if gy < min_gy:
			centre.y -= (min_gy - gy) / _zoom
	else:
		_zoom = fr.size.y * cfg.zr_e_kit_over_room_k / kit.storey_h
	var at := Vector2(fr.position.x + fr.size.x * 0.5, fr.position.y + want_y)
	camera.zoom = Vector2(_zoom, _zoom)
	camera.position = centre - (at - vs * 0.5) / _zoom


## The stage pixel of stage point `w` (metres; its depth z is not drawn in 2D). Pure maths of the camera.
func project(w: Vector3) -> Vector2:
	if camera == null:
		return Vector2.INF
	return (NetrunKitPlan.m2px(cfg, kit, w.x, w.y) - camera.position) * _zoom + Vector2(size) * 0.5


func _texture(file: String) -> Texture2D:
	if file == "":
		return null
	if _tex.has(file):
		return _tex[file]
	var path: String = NetrunKitDef.ART_DIR + file
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex[file] = t
	return t


## The part of piece `pc`'s glow file the stage draws (px, from the top-left): at glow_scale over 1 the glow size /
## glow_scale, so the file scaled up by glow_scale and cropped to the glow size from its top-left (kit notes.glow_scale);
## ZERO at glow_scale 1 (the whole file, which is the glow size).
static func glow_src(pc: NetrunKitPiece) -> Vector2:
	return pc.glow_size() / float(pc.glow_scale) if pc.glow_scale > 1 else Vector2.ZERO


## Whether placement `p` is on the lit route (YOU or a next room: its room, frame, doors, stairs and figure), drawn plain.
static func is_focus(p: Dictionary) -> bool:
	var st: String = String(p.get("light_state", ""))
	return st == NetrunKitPlan.LIGHT_LEAD or st == NetrunKitPlan.LIGHT_YOU


## The lit route's pieces (is_focus), over the dimmed scenery.
func _draw_focus() -> void:
	_draw_part(false, true)


## The pieces of the back (`back`: layers up to the haze's) or of the picture (the rest; `focus`: only the lit route's,
## else all but those), additive pieces left out.
func _draw_part(back: bool, focus: bool = false) -> void:
	var ci: Node2D = _back if back else (_focus if focus else _canvas)
	for p: Dictionary in _pl:
		if String(p.get("blend", "")) == "add" or (int(p["layer"]) <= _haze_layer) != back:
			continue
		if not back and is_focus(p) != focus:
			continue
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var id: String = String(p["piece_id"])
		var col: Color = p.get("col", Color.WHITE)
		if id == NetrunKitPlan.SKY_FILL:
			ci.draw_rect(r, col)
			continue
		var pc: NetrunKitPiece = kit.piece(id)
		var t: Texture2D = _texture(pc.file) if pc != null else null
		if t == null:
			continue  # k6: a piece without its sprite draws nothing (never a black box); the plan logs its misses
		if pc.slice != Vector4.ZERO:
			_sliced(ci, pc, t, r, col)
			continue
		if bool(p.get("flip", false)):
			r = Rect2(r.end.x, r.position.y, -r.size.x, r.size.y)  # mirrored (a figure turned to its light)
		_tiled(ci, t, pc.size, String(p.get("tile", "none")), r, col, 0.0)


## The additive pieces (blend add: the sky haze), over the back only.
func _draw_haze() -> void:
	for p: Dictionary in _pl:
		if String(p.get("blend", "")) != "add":
			continue
		var pc: NetrunKitPiece = kit.piece(String(p["piece_id"]))
		var t0: Texture2D = _texture(pc.file) if pc != null else null
		if t0 != null:
			var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
			_tiled(_haze, t0, pc.size, String(p.get("tile", "none")), r, p.get("col", Color.WHITE), 0.0)


## Texture `t` (a piece `size` px) over `r` by tile mode `tile`: none stretched; h tiled along at the rect's height (its
## height scaled to it), v tiled down at its width, hv tiled 1:1; `pad` (px) round each tile (a glow layer's pad).
func _tiled(ci: CanvasItem, t: Texture2D, sz: Vector2, tile: String, r: Rect2, col: Color, pad: float,
		src: Vector2 = Vector2.ZERO) -> void:
	# the texture's used part, from its top-left (a downscaled glow: its glow size / glow_scale; else the whole file)
	var ts: Vector2 = Vector2(t.get_size()) if src == Vector2.ZERO else src
	var cell: Vector2 = r.size
	if tile == "h" or tile == "hv":
		cell.x = sz.x * (r.size.y / maxf(sz.y, 1.0) if tile == "h" else 1.0)
	if tile == "v" or tile == "hv":
		cell.y = sz.y * (r.size.x / maxf(sz.x, 1.0) if tile == "v" else 1.0)
	if pad <= 0.0 and (tile == "h" or tile == "v" or tile == "hv"):
		# one draw: the region runs past the texture and the canvas repeats it
		var reg := Rect2(Vector2.ZERO, Vector2(r.size.x / cell.x * ts.x, r.size.y / cell.y * ts.y))
		ci.draw_texture_rect_region(t, r, reg, col)
		return
	var k := Vector2(cell.x / maxf(sz.x, 1.0), cell.y / maxf(sz.y, 1.0))
	var y: float = r.position.y
	while y < r.end.y - 0.5:
		var hh: float = minf(cell.y, r.end.y - y)
		var x: float = r.position.x
		while x < r.end.x - 0.5:
			var ww: float = minf(cell.x, r.end.x - x)
			var part := Rect2(x - pad * k.x, y - pad * k.y, ww + pad * k.x * 2.0, hh + pad * k.y * 2.0)
			var reg2 := Rect2(Vector2.ZERO, Vector2(ts.x * (ww + pad * k.x * 2.0) / (cell.x + pad * k.x * 2.0),
				ts.y * (hh + pad * k.y * 2.0) / (cell.y + pad * k.y * 2.0)))
			ci.draw_texture_rect_region(t, part, reg2, col)
			x += cell.x
		y += cell.y


## A 9-slice piece (its slice margins [l, t, r, b] px) over `r`.
func _sliced(ci: CanvasItem, pc: NetrunKitPiece, t: Texture2D, r: Rect2, col: Color) -> void:
	var sb: StyleBoxTexture = _boxes.get(pc.piece_id, null)
	if sb == null:
		sb = StyleBoxTexture.new()
		sb.texture = t
		sb.texture_margin_left = pc.slice.x
		sb.texture_margin_top = pc.slice.y
		sb.texture_margin_right = pc.slice.z
		sb.texture_margin_bottom = pc.slice.w
		_boxes[pc.piece_id] = sb
	sb.modulate_color = col
	ci.draw_style_box(sb, r)


## The glow layer (additive): every placement's glow sprite (its pad round it, tiled as its piece) at its gain, tinted
## (a white route-state glow by its route colour). A downscaled glow (NetrunKitPiece.glow_scale, kit notes.glow_scale) is
## scaled up by glow_scale (bilinear: the glow layer filters linear) and cropped to the glow size from its top-left (the
## file is the ceil of glow size / glow_scale); glow_scale 1 draws the whole file. An RGB glow (no alpha, black = no
## light) adds the same light as a straight RGBA one under the additive blend.
func _draw_glow() -> void:
	for p: Dictionary in _pl:
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var pc: NetrunKitPiece = kit.piece(String(p["piece_id"]))
		if pc == null:
			continue
		var gk: float = float(p.get("glow_k", 0.0))
		if gk <= 0.0 or String(p.get("glow", "")) == "":
			continue
		var gt: Texture2D = _texture(String(p["glow"]))
		if gt == null:
			continue
		var gc: Color = p.get("glow_col", Color.WHITE)
		_tiled(_glow, gt, pc.size, String(p.get("tile", "none")), r, Color(gc.r * gk, gc.g * gk, gc.b * gk, 1.0), pc.glow_pad,
			glow_src(pc))
