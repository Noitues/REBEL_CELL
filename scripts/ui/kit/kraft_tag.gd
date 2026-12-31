class_name KraftTag
extends Control
## A kraft price tag (STYLE_GUIDE 4A, the house spec: shop items hang on the pegboard with kraft price tags, a card's
## tag hangs from its foot). A shipping tag of kraft stock (fibres and blotches from KitNoise, as VinylSticker's kraft),
## its hole end's corners clipped, a punched hole with a paler reinforcing ring, a string from the hole up to its knot,
## and the price stamped in kraft ink (KraftTagLook.face: stamp or hand). It hangs from the knot, turned a little by
## its seed. States: OK, SHORT (the Cell can't pay: the tag fades, no red) and SOLD (the stamp box in the price's place).
## Bible 1.2: a value that changes is never on a sticker, so the item's verb sticker keeps its word and the price
## hangs here. View only: mouse ignored, no focus; `text` is what it reads (the caller's price words, e.g. "30 CR").
## Place it with its knot on the item's foot: `tag.position = foot - tag.tie_point()`.

enum State { OK, SHORT, SOLD }

var look: KraftTagLook = KraftTagLook.shared()
var text: String = "":
	set(v):
		text = v
		_refit()
var state: State = State.OK:
	set(v):
		state = v
		_refit()
## The tag's seed: its fibres and its hang (the same tag always looks the same).
var tag_seed: int = 0:
	set(v):
		tag_seed = v
		_refit()

## A tag that says what a press does (`BTakeTag`): this word stands before the price, stamped `word_px` large, and the pen writes the price a step larger.
## Too dear, such a tag does not fade: its price is written in grey and struck out in red.
var word: String = "":
	set(v):
		word = v
		_refit()
var word_px: int = 0
var pen_step: int = -1
const WORD_GAP := 12.0
const STRIKE_OUT := 7.0
const STRIKE_THIN := 0.42

## Where the knot sits in this control (local px), the body (tag frame: knot at the origin, unturned) and the turn.
var _tie: Vector2 = Vector2.ZERO
var _body: Rect2 = Rect2()
var _turn: float = 0.0


func _init(p_text: String = "", p_seed: int = 0, p_state: State = State.OK) -> void:
	name = "KraftTag"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	tag_seed = p_seed
	state = p_state
	text = p_text


func _ready() -> void:
	Settings.changed.connect(_refit)
	_refit()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_refit):
		Settings.changed.disconnect(_refit)


## The drawn object's growth with the text (capped at the look's scale_max).
func object_scale() -> float:
	return clampf(Settings.text_scale, 1.0, look.scale_max)


## The price's size (px; words keep growing with the text).
func price_px() -> int:
	return roundi(look.price_px * Settings.text_scale)


## PTC1 RW13 + PTK2 CR1/CR2: the price as the pen writes it: "$" and the number ("30 CR" -> "$30"; FREE -> "$0"), red grease pen over
## the tag (BCostPen), never stamped.
func price_words() -> String:
	var digits := ""
	for ch in text:
		if ch >= "0" and ch <= "9":
			digits += ch
	return BCostPen.credit_text(int(digits) if digits != "" else 0)


## The price's width as lettered (px, with the look's letter spacing).
func price_width() -> float:
	var f := look.font()
	var w := 0.0
	for ch in price_words():
		w += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, price_px()).x + look.letter_spacing
	return maxf(0.0, w - look.letter_spacing)


## The knot (local px): put it on the item's foot.
func tie_point() -> Vector2:
	return _tie


## The tag's turn as it hangs (radians, from its seed).
func turn() -> float:
	return _turn


## The tag's body in the tag frame (the knot at the origin, unturned).
func body_rect() -> Rect2:
	return _body


## The hole's centre in the tag frame (straight under the knot).
func hole_center() -> Vector2:
	return Vector2(0.0, _body.get_center().y)


## The price's rect in the tag frame (its line box).
func price_rect() -> Rect2:
	var k := object_scale()
	var h := look.font().get_height(price_px())
	var x := _body.position.x + look.hole_room * k + look.pad.x * k + word_room()
	return Rect2(Vector2(x, _body.get_center().y - h * 0.5), Vector2(price_width(), h))


## How much of the tag its word takes with the gap after it (px).
func word_room() -> float:
	return Palette.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x + WORD_GAP if word != "" else 0.0


## The SOLD stamp's width with its box (px).
func sold_width() -> float:
	var w := look.font().get_string_size(String(look.sold_word), HORIZONTAL_ALIGNMENT_LEFT, -1, price_px()).x
	return w + look.sold_box_px * 4.0


## The stock's outline in the tag frame: a rect with the hole end's two corners clipped.
func body_polygon() -> PackedVector2Array:
	var r := _body
	var c := minf(look.corner_cut * object_scale(), r.size.y * 0.5)
	return PackedVector2Array([Vector2(r.position.x + c, r.position.y), Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)])


## The tag frame -> this control's local px.
func tag_transform() -> Transform2D:
	return Transform2D(_turn, _tie)


func _refit() -> void:
	if look == null:
		return
	var k := object_scale()
	var h := look.font().get_height(price_px()) + look.pad.y * 2.0 * k
	var words := sold_width() if state == State.SOLD else price_width() + word_room()
	var w := look.hole_room * k + look.pad.x * 2.0 * k + words
	var hole_x := look.hole_room * k * 0.5
	_body = Rect2(Vector2(-hole_x, look.string_len * k), Vector2(w, h))
	_turn = deg_to_rad(look.tilt_deg) * (KitNoise.h01(tag_seed, 1, 0) * 2.0 - 1.0)
	# The control holds the turned body, its shadow and the knot.
	var t := Transform2D(_turn, Vector2.ZERO)
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	for p in body_polygon():
		box = box.expand(t * p)
		box = box.expand(t * p + look.shadow_offset)
	box = box.grow(look.edge_px)
	_tie = -box.position
	custom_minimum_size = box.size.ceil()
	size = custom_minimum_size
	_lay_pen()
	queue_redraw()


## PTC1 RW13: the price circled in grease pen over the tag's price room (a SOLD tag keeps its stamp, no pen).
func _lay_pen() -> void:
	var old: Node = get_node_or_null(BCostPen.NODE_NAME)
	if state == State.SOLD or text == "":
		if old != null:
			remove_child(old)
			old.free()
		return
	var pr := price_rect()
	var r: float = maxf(pr.size.y * look.pen_loop_k, pr.size.x * 0.5 + look.pen_loop_pad)
	var out: bool = word != "" and state == State.SHORT
	var pen: BCostPen = BCostPen.attach(self, price_words(), tag_transform() * pr.get_center(), r, GreasePencilMark.Ink.GRAY if out else GreasePencilMark.Ink.CREDIT, pen_step)
	pen.rotation = _turn
	if out:
		var by := Vector2(pr.size.x * 0.5 + STRIKE_OUT, pr.size.y * 0.22)
		var across: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-by.x, by.y), Vector2(0.0, -1.0), Vector2(by.x, -by.y)])]
		var strike := PencilSet.under(pen)
		strike.begin()
		strike.stroke("out", across, GreasePencilMark.Ink.THREAT, PencilSet.AUTO, 0.0, false, 1, false, STRIKE_THIN)
		strike.end()
		return
	pen.modulate.a = look.short_alpha if state == State.SHORT else 1.0


func _draw() -> void:
	var a := look.short_alpha if state == State.SHORT and word == "" else 1.0
	var k := object_scale()
	draw_set_transform_matrix(tag_transform())
	var poly := body_polygon()
	# the drop shadow falls down-right on the board whatever the turn
	var back := tag_transform().affine_inverse().basis_xform(look.shadow_offset)
	var sh := PackedVector2Array()
	for p in poly:
		sh.append(p + back)
	draw_colored_polygon(sh, Color(Palette.CLEAR, look.shadow_alpha * a))
	draw_colored_polygon(poly, Color(Palette.KRAFT, a))
	_draw_fibres(a)
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, Color(Palette.KRAFT_FIBRE, look.edge_alpha * a), look.edge_px, true)
	# the hole: its reinforcing ring, the punched hole, the string looped through it and up to the knot
	var hc := hole_center()
	draw_circle(hc, (look.hole_r + look.ring_w) * k, Color(Palette.KRAFT.lightened(look.ring_lighten), a))
	draw_circle(hc, look.hole_r * k, Color(Palette.KRAFT_INK, look.hole_alpha * a))
	var sc := Color(look.string_color, a)
	var top := hc - Vector2(0.0, look.hole_r * k)
	var sw := look.string_w * k
	draw_line(top - Vector2(sw, 0.0), Vector2(-sw * 0.5, 0.0), sc, sw, true)
	draw_line(top + Vector2(sw, 0.0), Vector2(sw * 0.5, 0.0), sc, sw, true)
	if state == State.SOLD:
		_draw_sold()
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if word != "":
		var f := Palette.display()
		draw_string(f, Vector2(_body.position.x + (look.hole_room + look.pad.x) * k, _body.get_center().y + (f.get_ascent(word_px) - f.get_descent(word_px)) * 0.5), word,
			HORIZONTAL_ALIGNMENT_LEFT, -1, word_px, Color(Palette.KRAFT_INK, look.ink_alpha if state == State.OK else look.short_alpha))
	# PTC1 RW13: the price is not drawn here: it is circled grease pen (`_lay_pen`)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Kraft stock: fibres and blotches from KitNoise (VinylSticker's kraft), inside the stock.
func _draw_fibres(a: float) -> void:
	var r := _body.grow(-look.edge_px * 2.0)
	var n := int(r.size.x * r.size.y / look.fibre_area)
	for i in n:
		var p := r.position + Vector2(KitNoise.h01(tag_seed, i, 11) * r.size.x, KitNoise.h01(tag_seed, i, 12) * r.size.y)
		var ang := KitNoise.h01(tag_seed, i, 13) * PI
		var l := lerpf(look.fibre_len.x, look.fibre_len.y, KitNoise.h01(tag_seed, i, 14))
		var q := p + Vector2(cos(ang), sin(ang)) * l
		if r.has_point(q):
			var fa := lerpf(look.fibre_alpha.x, look.fibre_alpha.y, KitNoise.h01(tag_seed, i, 15))
			draw_line(p, q, Color(Palette.KRAFT_FIBRE, fa * a), 1.0, true)
	for i in int(n / maxi(1, look.blotch_share)):
		var p := r.position + Vector2(KitNoise.h01(tag_seed, i, 21) * r.size.x, KitNoise.h01(tag_seed, i, 22) * r.size.y)
		var rad := lerpf(look.blotch_r.x, look.blotch_r.y, KitNoise.h01(tag_seed, i, 23))
		if r.grow(-rad).has_point(p):
			var c := Palette.KRAFT.lightened(look.ring_lighten) if KitNoise.h01(tag_seed, i, 24) > 0.5 else Palette.KRAFT_FIBRE
			draw_circle(p, rad, Color(c, look.blotch_alpha * a))


## The SOLD stamp's centre in the tag frame (the middle of the price's room, past the hole end).
func sold_center() -> Vector2:
	var room := look.hole_room * object_scale()
	return Vector2(_body.position.x + room + (_body.size.x - room) * 0.5, _body.get_center().y)


## SOLD: the stamp word in a ruled box in the price's place, turned.
func _draw_sold() -> void:
	var f := look.font()
	var px := price_px()
	var word := String(look.sold_word)
	var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h := f.get_height(px)
	draw_set_transform_matrix(tag_transform() * Transform2D(deg_to_rad(look.sold_turn_deg), sold_center()))
	var ink := Color(Palette.KRAFT_INK, look.ink_alpha)
	var b := look.sold_box_px
	draw_rect(Rect2(Vector2(-w * 0.5 - b * 2.0, -h * 0.5), Vector2(w + b * 4.0, h)), ink, false, b)
	draw_string(f, Vector2(-w * 0.5, -h * 0.5 + f.get_ascent(px)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	draw_set_transform_matrix(tag_transform())
