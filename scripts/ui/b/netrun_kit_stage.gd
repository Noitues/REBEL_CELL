class_name NetrunKitStage
extends NetrunStageBase
## Art lane A (netrun E13, the 2D E7 kit stage; KIT_SPEC.md): the netrun street drawn as a 2D picture of the kit's pieces in
## its own SubViewport with a Camera2D. It only DRAWS: the placements come from the pure core stage NetrunKitPlan (Signal
## Up, Call Down); the kit is the read-only content NetrunKitDef (content/netrun_kit/netrun_kit.tres, sprites under
## res://art/netrun_kit/; a piece without its sprite is drawn as its placeholder rect, zr_e_kit_ph_cols). The same camera
## API as NetrunSectionStage (frame, project), so the view lays, picks and marks the rooms the same way. View only.

## A placeholder piece's edge (px) and the cut frame's bright inner edge (px).
const PH_EDGE_PX := 1.5
const EDGE_PX := 2.0
## Glow rings in a placeholder glow's soft falloff.
const GLOW_RINGS := 5

var cfg: CityConfig = null
var kit: NetrunKitDef = null
var camera: Camera2D = null
var close: bool = false
var layout: Dictionary = {}
var _canvas: Node2D = null
var _glow: Node2D = null
var _pl: Array[Dictionary] = []
var _tex: Dictionary = {}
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
		if String(p["piece_id"]) == "glow":
			continue
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var id: String = String(p["piece_id"])
		var col: Color = p.get("col", Color.WHITE)
		var pc: NetrunKitPiece = kit.piece(id)
		var t: Texture2D = _texture(pc.file) if pc != null else null
		if t != null:
			_canvas.draw_texture_rect(t, r, bool(p.get("tile", false)), col if int(p["layer"]) == NetrunKitPlan.Layer.ROOM else Color.WHITE)
			continue
		if id == "cut_frame":
			_canvas.draw_rect(r, _ph("cut_frame"))
			_canvas.draw_rect(r.grow(-NetrunKitPlan.CUT_PX + EDGE_PX), _ph("cut_edge"), false, EDGE_PX)
			continue
		if int(p["layer"]) == NetrunKitPlan.Layer.ROOM and String(p.get("light_state", "")) != NetrunKitPlan.LIGHT_OFF:
			_ph_room(r, col)
			continue
		var c: Color = col if id == "sky_fill" else _ph(id)
		_canvas.draw_rect(r, c)
		if int(p["layer"]) > NetrunKitPlan.Layer.SKYLINE and int(p["layer"]) != NetrunKitPlan.Layer.STRATA:
			_canvas.draw_rect(r, c.darkened(0.45), false, PH_EDGE_PX)


## A room's placeholder: its lit back wall in its light (brighter up top), a darker floor band, a figure's silhouette.
func _ph_room(r: Rect2, col: Color) -> void:
	_canvas.draw_rect(r, col.darkened(0.25))
	_canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y * 0.55), col)
	_canvas.draw_rect(Rect2(r.position.x, r.end.y - r.size.y * 0.16, r.size.x, r.size.y * 0.16), col.darkened(0.55))
	var fh: float = minf(r.size.y, kit.storey_h) * cfg.zr_e_stage_figure_k
	var fx: float = r.position.x + r.size.x * 0.4
	_canvas.draw_rect(Rect2(fx - fh * 0.12, r.end.y - fh * 0.82, fh * 0.24, fh * 0.82), Palette.INK)
	_canvas.draw_circle(Vector2(fx, r.end.y - fh * 0.9), fh * 0.1, Palette.INK)


func _draw_glow() -> void:
	var gain: float = cfg.zr_e_kit_glow_gain
	for p: Dictionary in _pl:
		if String(p["piece_id"]) != "glow":
			continue
		var r := Rect2(float(p["x"]), float(p["y"]), float(p["w"]), float(p["h"]))
		var c: Color = p.get("col", Color.WHITE)
		for i in GLOW_RINGS:
			var k: float = float(i + 1) / float(GLOW_RINGS)
			var rr: Rect2 = r.grow(-minf(r.size.x, r.size.y) * 0.5 * (1.0 - k))
			_glow.draw_rect(rr, Color(c * (gain / float(GLOW_RINGS)), 1.0))
