class_name IndexCardPaper
extends Control
## Reward r4: SC5g's next-page index card (`FlipTab`, a Panel build lays out) as taped paper on the notebook: the card
## stock with its red head rule and blue rules, a dog-ear folded at its foot corner, and the soft shadow it lays on the
## page; build's tape strip is drawn as torn translucent tape (PaperTape) over it. `dress(card)` restyles the card in
## place: it never moves, sizes or re-orders build's content (the paper goes under it, the tape over it). View only.
## Look: NotebookLook (Index card group).

var look: NotebookLook = NotebookLook.shared()


## Dresses SC5g's index card `card` (its panel box steps aside for the drawn paper; its `Tape` child becomes PaperTape).
static func dress(card: Control) -> void:
	if card.has_node(^"IndexCardPaper"):
		return
	card.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var paper := IndexCardPaper.new()
	paper.size = card.size
	card.add_child(paper)
	card.move_child(paper, 0)
	var tape: Control = card.get_node_or_null(^"Tape") as Control
	if tape != null:
		var strip := PaperTape.new()
		strip.position = tape.position
		strip.size = tape.size
		strip.pivot_offset = tape.pivot_offset
		strip.rotation = tape.rotation
		tape.visible = false
		card.add_child(strip)


func _init() -> void:
	name = "IndexCardPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var w: float = size.x
	var h: float = size.y
	var e: float = L.dog_ear_px
	var shape := PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h - e), Vector2(w - e, h), Vector2(0, h)])
	# the soft shadow on the page: a few passes, each larger and fainter
	var n: int = maxi(1, L.card_shadow_passes)
	for i in n:
		var grow: float = L.card_shadow_blur * float(i + 1) / float(n)
		var col: Color = L.card_shadow
		col.a /= float(n)
		for p in Geometry2D.offset_polygon(shape, grow, Geometry2D.JOIN_ROUND):
			var moved := PackedVector2Array()
			for v in p:
				moved.append(v + L.card_shadow_offset)
			draw_colored_polygon(moved, col)
	draw_colored_polygon(shape, L.card_paper)
	# the rules: red under the head, blue below it, stopping short of the dog-ear
	draw_line(Vector2(0, L.card_rule_first), Vector2(w, L.card_rule_first), L.card_rule_red, 1.4, true)
	var y: float = L.card_rule_first + L.card_rule_pitch
	while y < h - 2.0:
		var x1: float = w if y < h - e else w - e + (y - (h - e))
		draw_line(Vector2(0, y), Vector2(x1, y), L.card_rule_blue, 1.0, true)
		y += L.card_rule_pitch
	# the dog-ear: the corner folded over (its back a little darker), its crease
	var fold := PackedVector2Array([Vector2(w, h - e), Vector2(w - e, h), Vector2(w - e, h - e)])
	draw_colored_polygon(fold, L.card_paper.darkened(0.12))
	draw_line(Vector2(w, h - e), Vector2(w - e, h), Color(L.card_shadow, 0.5), 1.2, true)
	var ring := PackedVector2Array(shape)
	ring.append(shape[0])
	draw_polyline(ring, Color(L.card_shadow, 0.35), 1.0, true)
