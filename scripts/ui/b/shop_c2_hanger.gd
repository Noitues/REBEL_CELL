class_name ShopC2Hanger
extends Control
## r5 shop C2: a sample card hung on the pegboard: the peg above it, the string down to the card, and the punched hole
## with its grommet near the card's top. Laid over the card's top-centre (`hang(card)` sizes and places it on the card's
## parent, above the card). View only. Look: ShopC2Look.

var look: ShopC2Look = ShopC2Look.shared()


## A hanger for `card` (a sample on the board), added to the card's parent just above it.
static func hang(card: Control) -> ShopC2Hanger:
	var L: ShopC2Look = ShopC2Look.shared()
	var h := ShopC2Hanger.new()
	var span: float = L.string_drop + L.hole_below + L.hole_px + L.peg_px
	h.size = Vector2(L.peg_px * 4.0, span)
	h.position = card.position + Vector2(card.size.x * 0.5 - h.size.x * 0.5, -L.string_drop - L.peg_px)
	var parent: Node = card.get_parent()
	# a label tape over the card's top (PROGRAMS, IMPLANT) keeps its lettering clear: the hanger moves right of it,
	# as far as the card's own width allows
	for t in tapes_over(card):
		if t.get_rect().grow(L.peg_px).intersects(h.get_rect()):
			h.position.x = minf(t.get_rect().end.x + L.peg_px * 2.0, card.get_rect().end.x - h.size.x - L.peg_px * 2.0)
	parent.add_child(h)
	parent.move_child(h, card.get_index() + 1)
	return h


## The board's label tapes standing over `card`'s top edge (its siblings that end above the card's top and are no card
## or hanger).
static func tapes_over(card: Control) -> Array[Control]:
	var out: Array[Control] = []
	for ch in card.get_parent().get_children():
		var t := ch as Control
		if t == null or t == card or t is ShopC2Hanger or not t.visible:
			continue
		var n: String = String(t.name)
		if n.begins_with("Sheet_") or n == "ImplantSample":
			continue
		if t.position.y < card.position.y and t.get_rect().end.y > card.position.y - ShopC2Look.shared().string_drop * 2.0:
			out.append(t)
	return out


## The grommet ring's segments.
const HOLE_SEGMENTS := 24


func _init() -> void:
	name = "ShopC2Hanger"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var cx: float = size.x * 0.5
	var peg := Vector2(cx, L.peg_px)
	var hole := Vector2(cx, L.peg_px + L.string_drop + L.hole_below)
	draw_line(peg, hole - Vector2(0, L.hole_px), L.string_ink, L.string_px, true)
	# PTK1 MF3: no black circles: the peg is steel and the sticker's hole is a steel ring (nothing dark inside it)
	draw_circle(peg, L.peg_px, L.grommet_ink)
	draw_circle(peg - Vector2.ONE * L.peg_px * 0.3, L.peg_px * 0.35, L.peg_light)
	draw_arc(hole, L.hole_px + L.grommet_px * 0.5, 0.0, TAU, HOLE_SEGMENTS, L.grommet_ink, L.grommet_px, true)
