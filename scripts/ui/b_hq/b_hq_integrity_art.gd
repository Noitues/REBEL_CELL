class_name BHqIntegrityArt
extends Control
## Campaign B HQ (slice S8b): the placeholder for "HQ integrity shown as damage to the place" (ART_CANDIDATES 3.6).
## A flat building front whose lit windows go dark and crack as integrity falls; art replaces this node (the seam is
## `set_integrity`). Simple shapes in the style guide's tokens (STYLE_GUIDE 7).

## Window grid of the placeholder front (columns x rows), a drawing choice, not a rule.
const COLS := 6
const ROWS := 4
var hp: int = 0
var hp_max: int = 1


## The seam art keeps: integrity now and its most.
func set_integrity(p_hp: int, p_max: int) -> void:
	hp = p_hp
	hp_max = maxi(1, p_max)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Palette.NIGHT_BLOCK)
	draw_rect(r, PaletteSkins.chrome(Palette.NET_CYAN), false, 2.0)
	var n: int = COLS * ROWS
	var lit: int = int(round(float(n) * clampf(float(hp) / float(hp_max), 0.0, 1.0)))
	var cw: float = size.x / (COLS + 1)
	var rh: float = size.y / (ROWS + 1)
	var w := Vector2(cw * 0.55, rh * 0.5)
	for i in n:
		var cx: int = i % COLS
		var ry: int = floori(float(i) / COLS)
		var p := Vector2(cw * (cx + 1) - w.x * 0.5, rh * (ry + 1) - w.y * 0.5)
		# windows go dark from the top floor down as the raids hit the place
		var on: bool = (n - 1 - i) < lit
		draw_rect(Rect2(p, w), Palette.CRT_AMBER if on else Palette.NIGHT_SKY)
		if not on:
			draw_line(p, p + w, Palette.CORP_REBEL_CELL, 1.5)
