class_name ChoiceMark
extends RefCounted
## The one sign for "here you may choose": two lime chevrons, a small sticker cut to their own shape (never on a disc). The same wherever it stands: at a photo, at our HQ, at an
## open slot, on a tab.

const LINE := 3.6
## How far the black body and the white cut reach past the lime, both sides together.
const BODY := 5.0
const CUT := 9.0


## Draws the sign at `at`, `k` times its usual size.
static func draw(on: CanvasItem, at: Vector2, k: float = 1.0) -> void:
	for coat: Array in [[Palette.STICKER_DIE_CUT, CUT], [Palette.VINYL_EXTRUDE, BODY], [Palette.CELL_ACID, 0.0]]:
		var more: float = coat[1]
		var out := more * 0.35  # the ends reach out too, or the cut would be open there
		for y: float in [-3.5, 4.5]:
			on.draw_polyline(PackedVector2Array([at + Vector2(-7 - out, y + 3 + out) * k, at + Vector2(0, y - 4) * k, at + Vector2(7 + out, y + 3 + out) * k]),
				coat[0], (LINE + more) * k, true)


## The dashed frame of a slot that is open, with the sign on it.
static func slot(on: CanvasItem, r: Rect2) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		on.draw_dashed_line(c[i], c[(i + 1) % 4], Palette.CELL_ACID, 3.0, 9.0, true, true)
	draw(on, r.get_center())


## The same for a round slot; `ink` is the ring's (grey: open, but asleep).
static func round_slot(on: CanvasItem, at: Vector2, r: float, ink: Color = Palette.CELL_ACID) -> void:
	for i in 12:
		on.draw_arc(at, r, TAU * i / 12.0, TAU * (i + 0.6) / 12.0, 6, ink, 3.0, true)
	draw(on, at, maxf(1.0, r / 26.0))
