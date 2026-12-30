class_name CrewPrint
extends Polaroid
## One of the crew as a photo on a wall. A lost one is dim and crossed out in red pencil, as in the hand on the city (`CityHandPhoto`). View only.

const LOOK: HqEdgeLookData = preload("res://content/config/hq_edge_look.tres")
## The border round the picture, against the photo's width.
const BORDER := 0.075

var gone := false
var called := ""
var _pencil: PencilSet


func _init(who: Dictionary, p_size: Vector2, p_tilt: float, as_gone: bool) -> void:
	super("", "[PORTRAIT]", p_tilt)
	called = String(who.get("name", "")).to_upper()
	set_operative(StringName(who.get("class_id", &"")), StringName(who.get("id", &"")))
	gone = as_gone
	custom_minimum_size = Vector2.ZERO
	size = p_size
	pivot_offset = p_size * 0.5


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


## Hangs with its middle at `at`; `k` 0 to 1: how far it has come down on the wall, from `from` times its size.
func slap(at: Vector2, k: float, from: float, share := 1.0) -> void:
	visible = k > 0.0
	var fall := k * k
	position = at - size * 0.5
	scale = Vector2.ONE * lerpf(from, 1.0, fall) * share
	rotation_degrees = tilt * lerpf(2.2, 1.0, fall)
	modulate.a = clampf(k * 3.0, 0.0, 1.0)


func _draw() -> void:
	var edge := size.x * BORDER
	var hole := Rect2(edge, edge, size.x - edge * 2.0, size.x - edge * 2.0)
	draw_rect(Rect2(Vector2(5, 7), size), Palette.SHADOW)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER)
	PortraitArt.draw(self, hole, subject)
	if gone:
		draw_rect(hole, Color(Palette.INK, LOOK.lost_dim))
		_cross.call_deferred(hole)  # no node is made while drawing
	draw_rect(hole, Palette.INK, false, 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), edge_color(), false, edge_width())
	var f := Palette.marker()
	var px := roundi(size.y * LOOK.name_share)
	var wide := f.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	px = maxi(mini(px, floori(px * hole.size.x / maxf(wide, 1.0))), 1)
	var room := size.y - hole.end.y
	draw_string(f, Vector2(edge, hole.end.y + (room + f.get_ascent(px) - f.get_descent(px)) * 0.5), called, HORIZONTAL_ALIGNMENT_CENTER, hole.size.x, px, caption_ink())


func _cross(pic: Rect2) -> void:
	if _pencil == null:
		_pencil = PencilSet.under(self)
	_pencil.begin()
	_pencil.stroke("one", [PackedVector2Array([pic.position, pic.end])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 6)
	_pencil.stroke("two", [PackedVector2Array([Vector2(pic.end.x, pic.position.y), Vector2(pic.position.x, pic.end.y)])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 7)
	_pencil.end()
