class_name RaidHoloPencil
extends Control
## RV5 marks in grease pencil (RaidHoloLook.marks_style "pencil"; STYLE_GUIDE 5.6 "routes and marks are grease
## pencil"): the same facts as the glow board, laid in the kit's materials. The route legs, the corp lanes and the
## stop / cell building outlines are wax (PencilSet, the one wax material); the stop pins, the lane count chips and the
## crew post are vinyl stickers (VinylSticker: a disc with the stop's glyph, word stickers for "B x1" and "URSA POST").
## Stickers sit under the wax (PencilLint: no UI covers pencil). Full-rect over the view, the view's last child.
## `lay` takes everything in view px; marks and stickers no longer laid are wiped / freed. View only.

const STICKERS := "Stickers"
const PENCIL := "PencilHost"
## Seeds of the wax hand (one per mark family, + its index).
const SEED_LEG := 7100
const SEED_LANE := 7200
const SEED_LOOP := 7300
const SEED_STEM := 7400

var pen: PencilSet = null
var _stickers: Control = null
var _host: Control = null
## key -> VinylSticker (made once; moved each lay).
var _made: Dictionary = {}
## The look of the last `lay` (its wax brightening, A-218).
var _look: RaidHoloLook = null


func _init() -> void:
	name = "RaidHoloPencil"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stickers = Control.new()
	_stickers.name = STICKERS
	_stickers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stickers)
	_host = Control.new()
	_host.name = PENCIL
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_host)
	pen = PencilSet.under(_host)


## The wax ink of stop colour `c` on `look` (TARGET = the threat red, THEN = the note white, END . HQ = home pink,
## as RaidStopMarks.pencil_ink rings them).
static func ink_of(look: RaidHoloLook, c: Color) -> GreasePencilMark.Ink:
	if c.is_equal_approx(look.target):
		return GreasePencilMark.Ink.THREAT
	if c.is_equal_approx(look.then):
		return GreasePencilMark.Ink.NOTE
	return GreasePencilMark.Ink.HOME


## One pass. `legs` [{pts, ink: Color}], `lanes` [PackedVector2Array] (board edge -> target), `loops` [{pts, ink: Color}]
## (closed outlines), `pins` [{at, mark, ink}], `chips` [{key, text, at, fill: VinylSticker.Fill}], all view px;
## `pin_px` / `lift_px` the pin's disc and stem (px), `step` the stickers' type step. The wax is kept inside `clip` and
## off `keep_out` (the HUD's reserved rects) and off every sticker (no UI under pencil reads as covered, and a sticker's
## word is never struck through).
func lay(look: RaidHoloLook, legs: Array, lanes: Array, loops: Array, pins: Array, chips: Array, pin_px: float,
		lift_px: float, step: int, clip: Rect2 = Rect2(), keep_out: Array[Rect2] = [], core: PackedVector2Array = PackedVector2Array()) -> void:
	_look = look
	var used: Dictionary = {}
	var outs: Array[Rect2] = keep_out.duplicate()
	var tops: Array[Vector2] = []
	var shown: Array[bool] = []
	for m in pins.size():
		var pn: Dictionary = pins[m]
		var top: Vector2 = (pn["at"] as Vector2) - Vector2(0.0, lift_px)
		tops.append(top)
		# B5 (sweep 5: the END . HQ heart sat on the supply tray's MINE price): a pin whose disc leaves the open board
		# (`clip`) or touches a HUD rect (`keep_out`) is not laid; the stop strip names every stop
		shown.append(pin_shown(top, pin_px, clip, keep_out))
		if not shown[m]:
			continue
		var key: String = "pin_%s" % String(pn["mark"])
		used[key] = true
		var d: VinylSticker = _disc(key, String(pn["mark"]), pin_px, pn["ink"])
		d.place_center(top)
		used[key + "_glyph"] = true
		var gl: Control = _made.get(key + "_glyph")
		if gl != null:
			gl.position = top - gl.size * 0.5
		outs.append(Rect2(top - Vector2(pin_px, pin_px) * 0.5, Vector2(pin_px, pin_px)))
	for ch: Dictionary in chips:
		var key2: String = "chip_%s_%s" % [String(ch["key"]), String(ch["text"])]
		used[key2] = true
		var ws: VinylSticker = _word(key2, String(ch["text"]), ch["fill"], ch.get("stock", VinylSticker.Stock.GLOSS), step)
		ws.place_center(ch["at"])
		# the sticker's die-cut body (its control also holds the shadow and curl room)
		outs.append(Rect2(ws.position + ws.body_rect.position, ws.body_rect.size) if ws.body_rect.has_area()
			else Rect2(ch["at"] - Vector2(step, step), Vector2(step, step) * 2.0))
	var w: float = look.pencil_width_px / GreasePencilMark.LOOK.mark_width_1080
	pen.begin()
	for i in legs.size():
		var lg: Dictionary = legs[i]
		_lay("leg_%d" % i, [lg["pts"] as PackedVector2Array], ink_of(look, lg["ink"]), lg["ink"], w, SEED_LEG + i, clip, outs)
	for j in lanes.size():
		var ln: PackedVector2Array = lanes[j]
		if ln.size() >= 2:
			_lay("lane_%d" % j, PencilShapes.arrow(ln, pin_px * 0.45, SEED_LANE + j), GreasePencilMark.Ink.THREAT_ROUTE, Palette.HARM,
				w * look.pencil_lane_k, SEED_LANE + j, clip, outs)
	for k in loops.size():
		var lp: Dictionary = loops[k]
		_lay("loop_%d" % k, [lp["pts"] as PackedVector2Array], ink_of(look, lp["ink"]), lp["ink"], w * look.pencil_loop_k,
			SEED_LOOP + k, clip, outs)
	if core.size() >= 3:
		var hexl: PackedVector2Array = core.duplicate()
		hexl.append(core[0])
		_lay("core", [hexl], GreasePencilMark.Ink.PLAN, look.pencil_core, w * look.pencil_core_k, SEED_STEM + 99, clip, outs)
	for m2 in pins.size():
		if not shown[m2]:
			continue
		var pn2: Dictionary = pins[m2]
		_lay("stem_%d" % m2, [PackedVector2Array([pn2["at"], tops[m2] + Vector2(0.0, pin_px * 0.5)])], ink_of(look, pn2["ink"]),
			pn2["ink"], w * look.pencil_loop_k, SEED_STEM + m2, Rect2(), [])
	pen.end()
	for key3: String in _made.keys():
		if not used.has(key3):
			(_made[key3] as Node).queue_free()
			_made.erase(key3)


## B5: whether a pin whose disc (`pin_px` across) is centred on `top` is laid: wholly inside `clip` (when it has area)
## and clear of every rect of `keep_out`.
static func pin_shown(top: Vector2, pin_px: float, clip: Rect2, keep_out: Array[Rect2]) -> bool:
	var r := Rect2(top - Vector2(pin_px, pin_px) * 0.5, Vector2(pin_px, pin_px))
	if clip.has_area() and not clip.encloses(r):
		return false
	for o in keep_out:
		if o.intersects(r):
			return false
	return true


## Lays mark `key` in the wax of `ink` coloured `col` at `width_share` of the kit's width: `strokes` cut to `clip` (when
## it has area) and cut off every rect of `outs`.
func _lay(key: String, strokes: Array[PackedVector2Array], ink: GreasePencilMark.Ink, col: Color, width_share: float, seed: int,
		clip: Rect2, outs: Array[Rect2]) -> void:
	var cut: Array[PackedVector2Array] = clip_strokes(strokes, clip, outs)
	if not cut.is_empty():
		var m: GreasePencilMark = pen.stroke(key, cut, ink, PencilSet.AUTO, 0.0, false, seed, false, width_share)
		m.ink_override = Color(_look.pencil_ink(col), 1.0) if _look != null else Color(col, 1.0)


## `strokes` kept inside `clip` (no clip when it has no area) and outside each rect of `outs`; pieces under 2 points go.
static func clip_strokes(strokes: Array[PackedVector2Array], clip: Rect2, outs: Array[Rect2]) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	for st in strokes:
		if st.size() < 2:
			continue
		if clip.has_area():
			for q in Geometry2D.intersect_polyline_with_polygon(st, _rect_poly(clip)):
				pieces.append(q)
		else:
			pieces.append(st)
	for r in outs:
		var next: Array[PackedVector2Array] = []
		for pc in pieces:
			for q2 in Geometry2D.clip_polyline_with_polygon(pc, _rect_poly(r)):
				next.append(q2)
		pieces = next
	var out: Array[PackedVector2Array] = []
	for pc2 in pieces:
		if pc2.size() >= 2:
			out.append(pc2)
	return out


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Clears every mark and sticker (the board is off or in glow).
func clear() -> void:
	lay(RaidHoloLook.shared(), [], [], [], [], [], 1.0, 0.0, UiTheme.LABEL)


## A word sticker (a lane chip on white vinyl, the crew post on kraft paper; v6gP).
func _word(key: String, text: String, fill: VinylSticker.Fill, stock: VinylSticker.Stock, step: int) -> VinylSticker:
	var s: VinylSticker = _made.get(key)
	if s == null or not is_instance_valid(s):
		s = VinylSticker.new()
		s.name = key
		s.shape = VinylSticker.Shape.WORD
		s.fill = fill
		s.stock = stock
		s.font_step = step
		s.text = text
		s.seed = absi(hash(key)) % 997 + 1
		_stickers.add_child(s)
		_made[key] = s
	return s


## A stop pin: a white vinyl disc with the stop's glyph in its colour `ink` (v6gP).
func _disc(key: String, mark: String, px: float, ink: Color) -> VinylSticker:
	var s: VinylSticker = _made.get(key)
	if s == null or not is_instance_valid(s):
		s = VinylSticker.new()
		s.name = key
		s.shape = VinylSticker.Shape.CIRCLE
		s.stock = VinylSticker.Stock.GLOSS
		s.fill = VinylSticker.Fill.WHITE
		s.body_size = Vector2(px, px)
		s.seed = absi(hash(key)) % 997 + 1
		_stickers.add_child(s)
		_made[key] = s
		# the glyph on the disc: its own node over the sticker (still under the wax), centred on the disc
		var art := Control.new()
		art.name = key + "_glyph"
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.size = Vector2(px, px)
		art.draw.connect(func() -> void: glyph(art, art.size * 0.5, mark, ink.darkened(0.55), px * 0.42))
		_stickers.add_child(art)
		_made[key + "_glyph"] = art
	return s


## A stop's glyph on `ci` at `at` (radius `r`): TARGET a reticle, THEN a flag, the HQ end a heart (RaidNoirTags' marks).
static func glyph(ci: CanvasItem, at: Vector2, mark: String, ink: Color, r: float) -> void:
	match mark:
		RaidStopMarks.TARGET:
			ci.draw_arc(at, r * 0.6, 0.0, TAU, 24, ink, 2.5, true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				ci.draw_line(at + d * r * 0.25, at + d * r * 0.95, ink, 2.5, true)
		RaidStopMarks.THEN:
			ci.draw_line(at + Vector2(-r * 0.35, r * 0.75), at + Vector2(-r * 0.35, -r * 0.75), ink, 2.5, true)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.35, -r * 0.75), at + Vector2(r * 0.7, -r * 0.4),
				at + Vector2(-r * 0.35, -r * 0.05)]), ink)
		_:
			var h: float = r * 0.42
			ci.draw_circle(at + Vector2(-h, -h * 0.5), h, ink)
			ci.draw_circle(at + Vector2(h, -h * 0.5), h, ink)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-h * 1.95, -h * 0.25), at + Vector2(h * 1.95, -h * 0.25),
				at + Vector2(0.0, h * 1.9)]), ink)


## The screen outlines of the buildings `prisms` (indices into `all`, the city model's prisms: poly in world X/Z, y0 and
## h in BU) through `cam`: each building's screen hull grown `grow` px, neighbours that touch merged, one closed loop per
## cluster (the hand circles the block, not each massing part), in `ink`. Ordered by building key (rule 7).
static func building_loops(all: Array[Dictionary], prisms: PackedInt32Array, cam: CityIsoCamera, ink: Color, grow: float,
		merge: bool = true) -> Array:
	var by_key: Dictionary = {}
	for n in prisms:
		var pr: Dictionary = all[n]
		var key: int = int(pr.get("key", -1 - n))
		var pts: PackedVector2Array = by_key.get(key, PackedVector2Array())
		var y0: float = float(pr.get("y0", 0.0))
		var y1: float = y0 + float(pr.get("h", 0.0))
		for q: Vector2 in pr["poly"]:
			for y in [y0, y1]:
				var p: Vector2 = cam.project(Vector3(q.x, y, q.y))
				if p != Vector2.INF:
					pts.append(p)
		by_key[key] = pts
	var keys: Array = by_key.keys()
	IdSort.sort_ids(keys)
	var blobs: Array[PackedVector2Array] = []
	for k in keys:
		var hull: PackedVector2Array = Geometry2D.convex_hull(by_key[k])
		if hull.size() < 4:
			continue
		var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(hull, grow, Geometry2D.JOIN_ROUND)
		var blob: PackedVector2Array = grown[0] if not grown.is_empty() else hull
		# merge with every blob it touches (repeat until it touches none)
		var merged: bool = merge
		while merged:
			merged = false
			for i in blobs.size():
				var u: Array[PackedVector2Array] = Geometry2D.merge_polygons(blobs[i], blob)
				var outer: Array[PackedVector2Array] = []
				for pg in u:
					if not Geometry2D.is_polygon_clockwise(pg):
						outer.append(pg)
				if outer.size() == 1:
					blob = outer[0]
					blobs.remove_at(i)
					merged = true
					break
		blobs.append(blob)
	var out: Array = []
	for bl in blobs:
		var loop: PackedVector2Array = bl.duplicate()
		loop.append(loop[0])
		out.append({"pts": loop, "ink": ink})
	return out
