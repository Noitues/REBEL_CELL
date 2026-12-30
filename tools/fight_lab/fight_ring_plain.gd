class_name FightRingPlain
extends Control
## The ring's face as a plain diagram, for trying how it STANDS in the room (docs/storyboards/transitions/group_fight.md). NOT a look:
## ours light, theirs dark, kind as a letter-sized sign, health as a number, and nothing styled. Drawn into a texture of 1000 x 1000.

const SIZE := 1000.0
const OUTER := 490.0
const INNER := 262.0
## The wheel of docs/storyboards/plates/browser_four_wedge_fight.jpg, clockwise from the top: side, kind, health.
const WHEEL: Array = [["us", "attack", 8], ["them", "attack", 12], ["us", "defend", 8], ["them", "defend", 12], ["us", "heal", 8],
	["them", "attack", 12], ["us", "attack", 8], ["them", "heal", 12], ["us", "status", 8], ["them", "attack", 12], ["us", "defend", 8],
	["them", "defend", 12]]

## How many of the twelve are ours in the picture; -1 = as in WHEEL.
var ours: int = -1


func _draw() -> void:
	var mid := Vector2(SIZE, SIZE) * 0.5
	draw_circle(mid, OUTER, Color(0.1, 0.12, 0.15))
	var font := get_theme_default_font()
	for i in range(WHEEL.size()):
		var w: Array = WHEEL[i]
		var us: bool = w[0] == "us" if ours < 0 else i < ours
		var a := deg_to_rad(-90.0 + 30.0 * i)
		var pts := PackedVector2Array()
		for k in range(9):
			pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(-14.2, 14.2, k / 8.0))) * OUTER * 0.97)
		for k in range(9):
			pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(13.6, -13.6, k / 8.0))) * INNER)
		draw_colored_polygon(pts, Color(0.86, 0.85, 0.82) if us else Color(0.27, 0.31, 0.36))
		var ink := Color(0.08, 0.08, 0.1) if us else Color(0.88, 0.9, 0.93)
		_sign(String(w[1]), mid + Vector2.from_angle(a) * 408.0, 27.0, ink)
		draw_string(font, mid + Vector2.from_angle(a) * 325.0 + Vector2(-50.0, 19.0), str(w[2]), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 54, ink)
	draw_circle(mid, INNER * 0.62, Color(0.2, 0.23, 0.28))
	draw_string(font, mid + Vector2(-120.0, 24.0), "HUB", HORIZONTAL_ALIGNMENT_CENTER, 240.0, 60, Color(0.6, 0.65, 0.7))


func _sign(kind: String, at: Vector2, r: float, ink: Color) -> void:
	match kind:
		"heal":
			draw_rect(Rect2(at - Vector2(r, r * 0.32), Vector2(r * 2.0, r * 0.64)), ink)
			draw_rect(Rect2(at - Vector2(r * 0.32, r), Vector2(r * 0.64, r * 2.0)), ink)
		"attack":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, r * 0.8), at + Vector2(-r, r * 0.8)]), ink)
		"defend":
			draw_rect(Rect2(at - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), ink)
		_:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), ink)
