class_name TornTape
extends RefCounted
## A strip of paper tape with torn ends and a little shadow: what the cell sticks its numbers on (the Heat line, the tags at HQ).

## How far each tooth of a torn edge falls short (px).
const TORN: Array[float] = [0.0, 3.5, 1.0, 5.0, 2.0, 4.0, 0.5, 3.0]
const TEETH := 7


## Draws the strip over `r`; `turn` begins the teeth elsewhere, so that two strips do not look torn alike.
static func draw(on: CanvasItem, r: Rect2, paper: Color, rib: Color, turn: int = 0) -> void:
	var ring := PackedVector2Array()
	for i in TEETH + 1:
		ring.append(Vector2(r.end.x - TORN[(i + turn) % TORN.size()], lerpf(r.position.y, r.end.y, float(i) / TEETH)))
	for i in TEETH + 1:
		ring.append(Vector2(r.position.x + TORN[(i * 3 + 2 + turn) % TORN.size()], lerpf(r.end.y, r.position.y, float(i) / TEETH)))
	var under := PackedVector2Array()
	for p in ring:
		under.append(p + Vector2(2, 4))
	on.draw_colored_polygon(under, Palette.SHADOW)
	on.draw_colored_polygon(ring, paper)
	for i in 4:  # the paper's ribs
		var y := lerpf(r.position.y, r.end.y, (i + 0.7) / 4.4)
		on.draw_line(Vector2(r.position.x + 6.0, y), Vector2(r.end.x - 6.0, y + 0.8), rib, 1.0, true)
