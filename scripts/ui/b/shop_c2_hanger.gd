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
	parent.add_child(h)
	parent.move_child(h, card.get_index() + 1)
	return h


func _init() -> void:
	name = "ShopC2Hanger"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var cx: float = size.x * 0.5
	var peg := Vector2(cx, L.peg_px)
	var hole := Vector2(cx, L.peg_px + L.string_drop + L.hole_below)
	draw_line(peg, hole - Vector2(0, L.hole_px), L.string_ink, L.string_px, true)
	draw_circle(peg, L.peg_px, L.peg_ink)
	draw_circle(peg - Vector2.ONE * L.peg_px * 0.3, L.peg_px * 0.35, L.peg_light)
	draw_circle(hole, L.hole_px + L.grommet_px, L.grommet_ink)
	draw_circle(hole, L.hole_px, L.hole_ink)
