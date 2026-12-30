class_name EdgeCarryView
extends Control
## Draws what crosses an edge (`EdgeCarry`), above its cover. View only.

const LOOK: EdgeLook = preload("res://content/config/edge_look.tres")
## A lit block from the slant has six corners; so have the rings of its light: cut hard, no circles.
const CORNERS := 6
## Its three faces: roof, left wall, right wall (how far towards white or ink).
const FACES: Array[float] = [0.45, 0.0, -0.4]

var carries: Array[EdgeCarry] = []
## 0 on its screen, 1 lifted off.
var lifted := 0.0
var _live := {}


func _init() -> void:
	name = "EdgeCarries"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `list` from now on (empty: nothing).
func carry(list: Array[EdgeCarry]) -> void:
	for n: Node in _live.values():
		n.queue_free()
	_live.clear()
	carries = list
	lifted = 0.0
	for c in list:
		if c.kind == EdgeCarry.Kind.LIVE and c.build.is_valid():
			var node: Control = c.build.call()
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_live[c] = node
			add_child(node)
	refresh()


## Draws them where they are now.
func refresh() -> void:
	visible = not carries.is_empty()
	for c: EdgeCarry in _live:
		var node: Control = _live[c]
		node.position = c.now.position
		node.size = c.now.size
		node.modulate.a = c.seen
	queue_redraw()


func _draw() -> void:
	for c in carries:
		if c.seen <= 0.0:
			continue
		if c.kind == EdgeCarry.Kind.PICTURE:
			_picture(c)
		elif c.kind == EdgeCarry.Kind.PLACE:
			_place(c)


func _picture(c: EdgeCarry) -> void:
	var half := c.now.size * 0.5 * lerpf(1.0, LOOK.lift, lifted)
	var on := Transform2D(c.now_turn, c.now.get_center())
	var quad := on * PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	if lifted > 0.0:
		var under := Transform2D(0.0, LOOK.lift_shadow * lifted * _scale()) * quad
		draw_colored_polygon(under, Color(Palette.INK, 0.8 * c.seen))
	if c.texture != null:
		draw_polygon(quad, PackedColorArray([Color(Palette.NO_TINT, c.seen)]), c.uv, c.texture)
	else:
		draw_colored_polygon(quad, Color(Palette.PAPER, c.seen))


func _place(c: EdgeCarry) -> void:
	var size := c.now.size.max(Vector2.ONE * LOOK.place_least * _scale())
	var at := c.now.get_center()
	for i in 3:
		draw_colored_polygon(_block(at, size * LOOK.place_rings[i]), Color(LOOK.place_light, LOOK.place_rings_seen[i] * c.seen * lifted))
	var b := _block(at, size)
	for i in 3:
		var tone := LOOK.place_light.lerp(Palette.NO_TINT if FACES[i] > 0.0 else Palette.INK, absf(FACES[i]))
		var first := 3 - i * 2 + (6 if i == 2 else 0)
		draw_colored_polygon(PackedVector2Array([at, b[first % 6], b[(first + 1) % 6], b[(first + 2) % 6]]), Color(tone, c.seen))


func _block(at: Vector2, size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in CORNERS:
		out.append(at + Vector2.from_angle(TAU * (i + 0.5) / CORNERS) * size * 0.5)
	return out


func _scale() -> float:
	return size.y / 720.0
