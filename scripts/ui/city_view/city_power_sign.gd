class_name CityPowerSign
extends RefCounted
## The sign of one of their boss's five powers, on its red board as it hangs on their tower: 0 ring, 1 diamond, 2 cross, 3 chevrons,
## 4 triangle, from the foot up. The rules say which place takes which.

const COUNT := 5


## Power `power` at `at` on canvas `ci`, its board `r` high to each side; `struck`: crossed out by us.
static func paint(ci: CanvasItem, power: int, at: Vector2, r: float, struck: bool = false) -> void:
	var ink := Palette.PENCIL_THREAT
	var board := Rect2(at - Vector2(r * 1.25, r), Vector2(r * 2.5, r * 2.0))
	ci.draw_rect(board.grow(2.0), Palette.VINYL_EXTRUDE)
	ci.draw_rect(board, ink.darkened(0.7))
	ci.draw_rect(board, ink, false, 2.0)
	var s := r * 0.62
	var w := maxf(2.0, r * 0.24)
	match power:
		0:
			ci.draw_arc(at, s * 0.85, 0, TAU, 24, ink, w, true)
			ci.draw_circle(at, s * 0.28, ink, true, -1.0, true)
		1:
			ci.draw_polyline(_ring(at, [Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)]), ink, w, true)
		2:
			ci.draw_line(at - Vector2(s, 0), at + Vector2(s, 0), ink, w * 1.3)
			ci.draw_line(at - Vector2(0, s), at + Vector2(0, s), ink, w * 1.3)
		3:
			for y: float in [-0.5, 0.35]:
				ci.draw_polyline(PackedVector2Array([at + Vector2(-s, (y - 0.3) * s), at + Vector2(0, (y + 0.4) * s), at + Vector2(s, (y - 0.3) * s)]), ink, w, true)
		_:
			ci.draw_polyline(_ring(at, [Vector2(0, -s), Vector2(s, s * 0.8), Vector2(-s, s * 0.8)]), ink, w, true)

	if struck:
		var a := at + Vector2(-r * 1.6, r * 1.2)
		ci.draw_line(a, at * 2.0 - a, Palette.VINYL_EXTRUDE, w + 4.0, true)
		ci.draw_line(a, at * 2.0 - a, Palette.CELL_ACID, w, true)


static func _ring(at: Vector2, spots: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in spots:
		out.append(at + p)
	out.append(at + spots[0])
	out.append(at + spots[0].lerp(spots[1], 0.1))
	return out
