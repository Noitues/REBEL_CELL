class_name NetrunKitStage
extends NetrunStageBase
## Art lane A (netrun E13, the 2D E7 kit stage; KIT_SPEC.md): the netrun street drawn as a 2D picture of the kit's pieces in
## its own SubViewport with a Camera2D. It only DRAWS: the placements come from the pure core stage NetrunKitPlan (Signal
## Up, Call Down); the kit is the read-only content NetrunKitDef (content/netrun_kit/netrun_kit.tres, sprites under
## res://art/netrun_kit/; a piece without its sprite is drawn as its placeholder rect, zr_e_kit_ph_cols). The same camera
## API as NetrunSectionStage (frame, project), so the view lays, picks and marks the rooms the same way. View only.

## A placeholder piece's edge (px).
const PH_EDGE_PX := 1.5

var cfg: CityConfig = null
var kit: NetrunKitDef = null
var camera: Camera2D = null
var close: bool = false
var layout: Dictionary = {}
var _canvas: Node2D = null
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
	_canvas = Node2D.new()
	_canvas.name = "KitPicture"
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_glow = Node2D.new()
	_glow.name = "KitGlow"
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = gm
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## Shows placements `pl` (NetrunKitPlan.make) of layout `lay`.
func show_plan(lay: Dictionary, pl: Array[Dictionary]) -> void:
	layout = lay
	_pl = pl
	_canvas.queue_redraw()
	_glow.queue_redraw()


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


func _ph(id: String) -> Color:
	# a placeholder's colour: the id's, else its family's (the id less its last parts)
	var cols: Dictionary = cfg.zr_e_kit_ph_cols
	var k: String = id
	while k != "":
		if cols.has(k):
			return cols[k]
		var i: int = k.rfind("_")
		if i < 0:
			break
		k = k.substr(0, i)
	return Palette.NIGHT_BLOCK


func _draw_canvas() -> void:
	for p: Dictionary in _pl:
		if String(p.get("blend", "")) == "add":
			continue
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var id: String = String(p["piece_id"])
		var col: Color = p.get("col", Color.WHITE)
		if id == NetrunKitPlan.SKY_FILL:
			_canvas.draw_rect(r, col)
			continue
		var pc: NetrunKitPiece = kit.piece(id)
		var t: Texture2D = _texture(pc.file) if pc != null else null
		if t == null:
			_canvas.draw_rect(r, _ph(id))
			_canvas.draw_rect(r, _ph(id).darkened(0.45), false, PH_EDGE_PX)
			continue
		if pc.slice != Vector4.ZERO:
			_sliced(pc, t, r, col)
			continue
		_tiled(_canvas, t, pc.size, String(p.get("tile", "none")), r, col, 0.0)


## Texture `t` (a piece `size` px) over `r` by tile mode `tile`: none stretched; h tiled along at the rect's height (its
## height scaled to it), v tiled down at its width, hv tiled 1:1; `pad` (px) round each tile (a glow layer's pad).
func _tiled(ci: CanvasItem, t: Texture2D, sz: Vector2, tile: String, r: Rect2, col: Color, pad: float) -> void:
	var ts := Vector2(t.get_size())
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
func _sliced(pc: NetrunKitPiece, t: Texture2D, r: Rect2, col: Color) -> void:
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
	_canvas.draw_style_box(sb, r)


## The glow layer (additive): every placement's glow sprite (its pad round it, tiled as its piece) at its gain, tinted
## (a white route-state glow by its route colour), and the additive pieces (blend add).
func _draw_glow() -> void:
	for p: Dictionary in _pl:
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var pc: NetrunKitPiece = kit.piece(String(p["piece_id"]))
		if pc == null:
			continue
		if String(p.get("blend", "")) == "add":
			var t0: Texture2D = _texture(pc.file)
			if t0 != null:
				_tiled(_glow, t0, pc.size, String(p.get("tile", "none")), r, p.get("col", Color.WHITE), 0.0)
		var gk: float = float(p.get("glow_k", 0.0))
		if gk <= 0.0 or String(p.get("glow", "")) == "":
			continue
		var gt: Texture2D = _texture(String(p["glow"]))
		if gt == null:
			continue
		var gc: Color = p.get("glow_col", Color.WHITE)
		_tiled(_glow, gt, pc.size, String(p.get("tile", "none")), r, Color(gc.r * gk, gc.g * gk, gc.b * gk, 1.0), pc.glow_pad)
