class_name NetrunKitStage
extends NetrunStageBase

## Art lane A (netrun E13 / FASTPATH rev 2, the 2D E7 kit stage): the netrun street drawn as a 2D picture of the kit's
## pieces in its own SubViewport with a Camera2D. It only DRAWS: the placements come from the pure composer
## NetrunKitCompose (Signal Up, Call Down) in the kit proof's recorded form (proof_layout.json: op put / stretch / over /
## post, a source crop of the sprite at 1:1, a glow dest rect and its source in the glow file's px), drawn as the proof
## composes them: every put and stretch in order, then every glow added once over them all, then the over entries (a
## crewed figure-free room's figure) and the post entries (the rain). The kit is the read-only content NetrunKitDef
## (content/netrun_kit/netrun_kit.tres, sprites under res://art/netrun_kit/). The same camera API as NetrunSectionStage
## (frame, project), so the view lays, picks and marks the rooms the same way. View only.

## R2b / A-210: the plates' ground and ink, the captions' ink (plain in-world signage; strength from the composer).
const LABEL_BG := Color(0.04, 0.035, 0.07, 0.82)
const LABEL_INK := Color(0.93, 0.92, 0.86)
const LABEL_DIM := Color(0.78, 0.8, 0.86)

var cfg: CityConfig = null
var kit: NetrunKitDef = null
var camera: Camera2D = null
var close: bool = false
## The composed rooms' rects (id -> Rect2, composer px: x from the street's left edge, y down, grade at 0).
var rooms_px: Dictionary = {}
## The street's frame in composer px (its whole picture: width x (frame top .. section floor)).
var street_rect: Rect2 = Rect2()
var _canvas: Node2D = null
var _glow: Node2D = null
var _post: Node2D = null
var _ents: Array[Dictionary] = []
var _labels: Array[Dictionary] = []
## R2c: the hovered room (its hover plate shows; -1: none).
var hover_id: int = -1
var _ent_bg: Color = Color(0, 0, 0, 0)
var _ent_bg_rect: Rect2 = Rect2()
var _tex: Dictionary = {}
var _zoom: float = 1.0
## Debug only (the replay tool): an absolute folder to load sprite files the game's kit leaves out; "" in the game.
var art_fallback: String = ""


## Makes the stage's 2D world (camera, the picture, its glow and the over / post layer) for config `p_cfg`, with the kit.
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
	_canvas.draw.connect(_draw_entries)
	add_child(_canvas)
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Node2D.new()
	_glow.name = "KitGlow"
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # glow_scale's bilinear upscale
	_glow.material = gm
	_glow.draw.connect(_draw_entry_glows)
	add_child(_glow)
	_post = Node2D.new()
	_post.name = "KitPost"
	_post.draw.connect(_draw_post)
	add_child(_post)


## R2c: the hovered room `id` (-1: none): its hover plate shows.
func set_hover(id: int) -> void:
	if id != hover_id:
		hover_id = id
		if _post != null:
			_post.queue_redraw()


## Shows entry placements `ents` (NetrunKitCompose's `entries`, or a recorded layout's) over background `bg` filling
## `bg_rect` (stage px); `rooms` (id -> Rect2) are the composed rooms the camera frames.
func show_entries(ents: Array[Dictionary], bg: Color, bg_rect: Rect2, rooms: Dictionary = {},
		labels: Array[Dictionary] = []) -> void:
	_ents = ents
	_labels = labels
	_ent_bg = bg
	_ent_bg_rect = bg_rect
	street_rect = bg_rect
	rooms_px = rooms
	for ci: Node2D in [_canvas, _glow, _post]:
		ci.queue_redraw()


## The stage px (composer px) of stage point (x, y) metres: kit.px_per_m along and up (y up from grade). Pure.
static func px_of(p_kit: NetrunKitDef, x: float, y: float) -> Vector2:
	return Vector2(x * p_kit.px_per_m, -y * p_kit.px_per_m)


## Layout box `b` (NetrunSectionLayout) moved onto composed room rect `r` (px): its face's x and height in metres by
## px_of, its depth (z), sides and door's z kept. Pure.
static func box_on(p_kit: NetrunKitDef, b: Dictionary, r: Rect2) -> Dictionary:
	var o: Dictionary = b.duplicate(true)
	var k: float = maxf(p_kit.px_per_m, 0.001)
	var c: Vector3 = o["centre"]
	var h: Vector3 = o["half"]
	var base: float = -r.end.y / k
	var top: float = -r.position.y / k
	o["centre"] = Vector3(r.get_center().x / k, (base + top) * 0.5, c.z)
	o["half"] = Vector3(r.size.x * 0.5 / k, (top - base) * 0.5, h.z)
	o["base"] = base
	o["top"] = top
	if o.has("door"):
		o["door"] = Vector2(r.get_center().x / k, (o["door"] as Vector2).y)
	return o


## Points the camera: the overview the whole street across the frame (the kit proof's camera), the grade
## zr_e_kit_grade_y_k down; the close view on the current room and its forks (`focus_ids`), a storey zr_e_kit_close_room_k
## of the frame, the group within 1 / zr_e_kit_close_pad of it, the grade at least zr_e_kit_close_band_k down. `vis`
## (stage px): the part of the picture on screen; empty: the whole.
func frame(p_close: bool, focus_ids: Array = [], vis: Rect2 = Rect2()) -> void:
	close = p_close
	var vs := Vector2(size)
	if vs.x < 2.0 or vs.y < 2.0 or camera == null:
		return
	var fr: Rect2 = vis if vis.has_area() else Rect2(Vector2.ZERO, vs)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for id in focus_ids:
		if rooms_px.has(id):
			var r: Rect2 = rooms_px[id]
			lo = lo.min(r.position)
			hi = hi.max(r.end)
	if lo == Vector2.INF:
		lo = Vector2(street_rect.get_center().x, 0.0)
		hi = lo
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
		# R2b: no empty sky over the group: the frame's top at most zr_e_kit_close_top_k of it over the highest of the
		# focused rooms and the grade (a street / building sliver over rooms under grade), then the grade at least
		# zr_e_kit_close_band_k down
		var top_lim: float = minf(lo.y, 0.0) - fr.size.y * cfg.zr_e_kit_close_top_k / _zoom
		var top_at: float = centre.y - want_y / _zoom
		if top_at < top_lim:
			centre.y += top_lim - top_at
		var gy: float = want_y + (0.0 - centre.y) * _zoom
		var min_gy: float = fr.size.y * cfg.zr_e_kit_close_band_k
		if gy < min_gy:
			centre.y -= (min_gy - gy) / _zoom
	else:
		_zoom = fr.size.x / maxf(street_rect.size.x, 1.0)
		centre.x = street_rect.get_center().x
	var at := Vector2(fr.position.x + fr.size.x * 0.5, fr.position.y + want_y)
	camera.zoom = Vector2(_zoom, _zoom)
	camera.position = centre - (at - vs * 0.5) / _zoom
	if _post != null:
		_post.queue_redraw()  # R2b: the plates keep their least screen size at this zoom


## The stage pixel of stage point `w` (metres; its depth z is not drawn in 2D). Pure maths of the camera.
func project(w: Vector3) -> Vector2:
	if camera == null:
		return Vector2.INF
	return (px_of(kit, w.x, w.y) - camera.position) * _zoom + Vector2(size) * 0.5


func _texture(file: String) -> Texture2D:
	if file == "":
		return null
	if _tex.has(file):
		return _tex[file]
	var path: String = NetrunKitDef.ART_DIR + file
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if t == null and art_fallback != "":
		var img: Image = Image.load_from_file(art_fallback.path_join(file))
		if img != null and not img.is_empty():
			t = ImageTexture.create_from_image(img)
	_tex[file] = t
	return t


## Stage px rect of entry `e`'s sprite.
static func entry_rect(e: Dictionary) -> Rect2:
	return Rect2(float(e["x"]), float(e["y"]), float(e["w"]), float(e["h"]))


static func _rect_of(a: Variant) -> Rect2:
	var v: Array = a as Array
	return Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3]))


## Entry `e`'s glow modulate: its gain times its tint (0..255 per channel; none: white).
static func entry_glow_col(e: Dictionary) -> Color:
	var k: float = float(e.get("glow", 0.0))
	var t: Variant = e.get("tint", null)
	if t is Array and (t as Array).size() >= 3:
		var ta: Array = t as Array
		return Color(k * float(ta[0]) / 255.0, k * float(ta[1]) / 255.0, k * float(ta[2]) / 255.0, 1.0)
	return Color(k, k, k, 1.0)


## The entries' sprites (op put and stretch, in order), over the background.
func _draw_entries() -> void:
	if _ent_bg.a > 0.0:
		_canvas.draw_rect(_ent_bg_rect, _ent_bg)
	for e: Dictionary in _ents:
		var op: String = String(e.get("op", "put"))
		if op == "post" or op == "over":
			continue
		var t: Texture2D = _texture(String(e["file"]))
		if t != null:
			var k: float = float(e.get("value", 1.0))
			_canvas.draw_texture_rect_region(t, entry_rect(e), _rect_of(e["src"]), Color(k, k, k, 1.0))


## The entries' glows (additive; the glow layer filters linear for a glow_scale over 1).
func _draw_entry_glows() -> void:
	for e: Dictionary in _ents:
		if e.get("glow_rect", null) == null or float(e.get("glow", 0.0)) <= 0.0:
			continue
		var gt: Texture2D = _texture(String(e["glow_file"]))
		if gt != null:
			_glow.draw_texture_rect_region(gt, _rect_of(e["glow_rect"]), _rect_of(e["glow_src"]), entry_glow_col(e))


## The over entries (sprites over the light), then the post entries (the rain).
func _draw_post() -> void:
	for op: String in ["over", "post"]:
		for e: Dictionary in _ents:
			if String(e.get("op", "")) != op:
				continue
			var t: Texture2D = _texture(String(e["file"]))
			if t != null:
				_post.draw_texture_rect_region(t, entry_rect(e), _rect_of(e["src"]))
	_draw_labels()


## R2b / A-210: the composer's plates (plain dark signage with the name) and captions (the name alone), at their strength.
func _draw_labels() -> void:
	for l: Dictionary in _labels:
		if bool(l.get("hover", false)) and int(l.get("id", -1)) != hover_id:
			continue
		var font: Font = Palette.display() if String(l["style"]) == "plate" else Palette.body()
		# R2b: never under the plates' least screen size (the overview's zoom is small)
		var least: float = float(cfg.zr_e_kit_c_plates["screen_px"]) / maxf(_zoom, 0.01) if cfg != null else 0.0
		var px: int = int(maxf(float(l["px"]), least * (1.0 if String(l["style"]) == "plate" else 0.8)))
		var a: float = float(l["alpha"])
		var text: String = tr(String(l["text"]))
		var at: Vector2 = l["at"]
		var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px)
		var asc: float = font.get_ascent(px)
		if String(l["style"]) == "plate":
			var pad := Vector2(float(px) * 0.35, float(px) * 0.15)
			_post.draw_rect(Rect2(at, sz + pad * 2.0), Color(LABEL_BG, LABEL_BG.a * a))
			_post.draw_string(font, at + pad + Vector2(0.0, asc), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, Color(LABEL_INK, a))
		else:
			_post.draw_string(font, at + Vector2(0.0, asc), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, Color(LABEL_DIM, a))
