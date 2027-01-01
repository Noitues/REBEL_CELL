class_name FwPenLayer
extends Node2D
## FW2 lab: the wheel still's grease pen (refs/wheel/<still>_pen.json) drawn with the port's grease-pen kit
## (scripts/ui/kit/materials/grease_pencil_mark.gd, GreasePencilMark: wax shader, under-shadow, dropouts). Polyline strokes become one
## mark each (colour = the stroke's, width as a share of the kit's one width); captions come back as items for the view to
## write in Permanent Marker. The kit works in 1280x720 canvas px, the stills are 1920x1080 frames, so the layer scales by 1/BOARD_TO_CANVAS.
## Contexts left to the SVG roles / out of the wheel box are skipped (SKIP_CONTEXTS).

const SKIP_CONTEXTS: Array[String] = ["ui"]
const WAX_SEED_BASE := 11
## The reference pen runs through wvKnock (dilate radius 3.6, the filters note in _pen.json): the dark under-stroke is that outline;
## the wax itself keeps the stroke's own width (OUTLINES.md: yellow pen 3.9 to 6.4 px, FW2 drew it 3.6 px too wide).
const KNOCK_PX := 3.6
const KNOCK_INK := "#0b0a10"
const KNOCK_ALPHA := 0.8
const INK_RING_CONTEXT := "wedge_inkPen"
const INK_RING_ALPHA := 0.55

var _marks: Array[GreasePencilMark] = []
var _captions: Array[Dictionary] = []


## Builds the marks for one still. Returns the number of polyline marks added.
func build(still: String) -> int:
	return build_data(FwKit.json("wheel/%s_pen.json" % still))


## FWB7: builds the marks from pen data in the kit pen.json shape ({"strokes": [...]}): the kit's file or a live wheel's generated
## pen (FwWheelPen.build()["strokes"]). Returns the number of polyline marks added.
func build_data(data: Dictionary) -> int:
	scale = Vector2.ONE / GreasePencilMark.BOARD_TO_CANVAS
	var n: int = 0
	for s: Dictionary in data.get("strokes", []):
		if SKIP_CONTEXTS.has(String(s.get("context", ""))):
			continue
		if String(s.get("kind", "")) == "caption":
			_captions.append(s)
			continue
		for sub: Variant in s.get("subpaths", []):
			var pts := PackedVector2Array()
			for p: Variant in sub:
				pts.append(Vector2(float((p as Array)[0]), float((p as Array)[1])) * GreasePencilMark.BOARD_TO_CANVAS)
			if pts.size() < 2:
				continue
			var w: float = float(s.get("width", 4.0))
			var a: float = float(s.get("opacity", 1.0))
			var dashed: bool = s.get("dash") != null
			if String(s.get("context", "")) == INK_RING_CONTEXT:
				# the ink loop round a circled value (state number): a thin waxy dark ring, no knock-out (ink on ink read as a slab)
				_marks.append(_add_mark(pts, Color(String(s.get("colour", KNOCK_INK))), w, n, a * INK_RING_ALPHA, dashed))
				n += 1
				continue
			# the knock-out: a dark under-stroke wider than the wax by the filter's dilate radius each side
			_add_mark(pts, Color(KNOCK_INK), w + KNOCK_PX, n, a * KNOCK_ALPHA, false)
			_marks.append(_add_mark(pts, Color(String(s.get("colour", "#ffffff"))), w + KNOCK_PX, n, a, dashed))
			n += 1
	return n


func _add_mark(pts: PackedVector2Array, colour: Color, width_px: float, seed_: int, alpha: float, dashed: bool) -> GreasePencilMark:
	var m := GreasePencilMark.new()
	m.auto_write = false
	m.ink_override = colour
	m.seed = WAX_SEED_BASE + seed_
	m.dashed = dashed
	m.wax_alpha = alpha * GreasePencilMark.WAX_ALPHA
	m.laid_at = 1.0 / GreasePencilMark.BOARD_TO_CANVAS  # as in the fight at 1920 x 1080, at any size of the window and on a door
	add_child(m)
	var kit_w: float = m.width() / GreasePencilMark.BOARD_TO_CANVAS
	m.width_share = width_px / maxf(kit_w, 0.01)
	m.add_stroke(pts)
	m.complete_motion()
	return m


## Number of marks (tests).
func mark_count() -> int:
	return _marks.size()


## The caption strokes (text, font size, rotation, anchor, fill, outline) for the view to draw.
func captions() -> Array[Dictionary]:
	return _captions
