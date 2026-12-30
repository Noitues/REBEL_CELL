class_name RootSign
extends RefCounted
## The signs of the twelve stickers /root can carry, each a plain solid shape on its own colour.

const TONES := {"OPEN": Palette.NET_CYAN, "SUPPLY": Palette.STICKER_DIE_CUT, "BUDGET": Palette.CELL_ACID, "HARDLINE": Palette.NOTE_YELLOW, "EARLY": Palette.HEAT_FLAGGED, "LEAK": Palette.NET_CYAN,
	"DISCIPLINE": Palette.NOTE_YELLOW, "BENCH": Palette.CELL_ACID, "SAFEHOUSE": Palette.CELL_PINK, "SCORCHED": Palette.HEAT_FLAGGED, "ENTRENCH": Palette.NOTE_YELLOW, "GHOST": Palette.STICKER_DIE_CUT}


## The colour of sticker `id`.
static func tone(id: String) -> Color:
	return TONES.get(id, Palette.CELL_PINK)


## Sticker `id`'s sign at `at`, `r` px from its middle to its edge.
static func draw(on: CanvasItem, id: String, at: Vector2, r: float, ink: Color) -> void:
	var w := r * 0.2
	match id:
		"OPEN":  # </>
			for x: float in [-1.0, 1.0]:
				on.draw_polyline(PackedVector2Array([at + Vector2(x * 0.42, -0.55) * r, at + Vector2(x * 0.98, 0) * r, at + Vector2(x * 0.42, 0.55) * r]), ink, w * 1.3, true)
			on.draw_line(at + Vector2(0.18, -0.6) * r, at + Vector2(-0.18, 0.6) * r, ink, w, true)
		"SUPPLY":  # a crate under a parachute
			on.draw_colored_polygon(_arc(at + Vector2(0, -0.2) * r, r * 0.85, PI, TAU), ink)
			for x: float in [-0.8, 0.8]:
				on.draw_line(at + Vector2(x, -0.2) * r, at + Vector2(x * 0.3, 0.5) * r, ink, w * 0.5, true)
			on.draw_rect(Rect2(at + Vector2(-0.38, 0.4) * r, Vector2(0.76, 0.56) * r), ink)
		"BUDGET":  # two coins
			for q: Vector2 in [Vector2(-0.35, 0.3), Vector2(0.35, -0.3)]:
				on.draw_circle(at + q * r, r * 0.52, ink, true, -1.0, true)
				on.draw_arc(at + q * r, r * 0.34, 0, TAU, 20, tone(id), w * 0.5, true)
		"HARDLINE":  # a plug and its cable
			on.draw_rect(Rect2(at + Vector2(-0.5, -0.4) * r, Vector2(1.0, 0.6) * r), ink)
			for x: float in [-0.28, 0.28]:
				on.draw_line(at + Vector2(x, -0.9) * r, at + Vector2(x, -0.35) * r, ink, w, true)
			on.draw_line(at + Vector2(0, 0.15) * r, at + Vector2(0, 0.95) * r, ink, w * 1.3, true)
		"EARLY":  # a siren with its light
			on.draw_colored_polygon(_arc(at + Vector2(0, 0.35) * r, r * 0.5, PI, TAU), ink)
			on.draw_rect(Rect2(at + Vector2(-0.7, 0.42) * r, Vector2(1.4, 0.3) * r), ink)
			for a: float in [-0.75, 0.0, 0.75]:
				var d := Vector2.UP.rotated(a) * r
				on.draw_line(at + Vector2(0, 0.35) * r + d * 0.72, at + Vector2(0, 0.35) * r + d * 1.15, ink, w, true)
		"LEAK":  # a drop
			var drop := _arc(at + Vector2(0, 0.28) * r, r * 0.62, -0.35, PI + 0.35)
			drop.append(at + Vector2(0, -1.0) * r)
			on.draw_colored_polygon(drop, ink)
			for x: float in [-1.0, 1.0]:
				on.draw_line(at + Vector2(x * 0.72, 0.78) * r, at + Vector2(x * 0.98, 0.62) * r, ink, w * 0.8, true)
		"DISCIPLINE":  # three stripes of rank
			for y: float in [-0.7, -0.1, 0.5]:
				on.draw_polyline(PackedVector2Array([at + Vector2(-0.7, y + 0.35) * r, at + Vector2(0, y - 0.2) * r, at + Vector2(0.7, y + 0.35) * r]), ink, w * 1.5, true)
		"BENCH":  # one more head
			_head(on, at + Vector2(-0.3, 0.05) * r, r * 0.8, ink)
			on.draw_line(at + Vector2(0.4, -0.3) * r, at + Vector2(1.0, -0.3) * r, ink, w, true)
			on.draw_line(at + Vector2(0.7, -0.6) * r, at + Vector2(0.7, 0.0) * r, ink, w, true)
		"SAFEHOUSE":  # a house with its door
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -0.9) * r, at + Vector2(0.9, -0.1) * r, at + Vector2(0.65, -0.1) * r, at + Vector2(0.65, 0.8) * r, at + Vector2(-0.65, 0.8) * r,
				at + Vector2(-0.65, -0.1) * r, at + Vector2(-0.9, -0.1) * r]), ink)
			on.draw_rect(Rect2(at + Vector2(-0.2, 0.15) * r, Vector2(0.4, 0.65) * r), tone(id))
		"SCORCHED":  # a flame
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(0.05, -1.0) * r, at + Vector2(0.62, -0.1) * r, at + Vector2(0.62, 0.42) * r, at + Vector2(0.3, 0.88) * r, at + Vector2(-0.3, 0.88) * r,
				at + Vector2(-0.62, 0.42) * r, at + Vector2(-0.55, -0.1) * r, at + Vector2(-0.25, -0.4) * r, at + Vector2(-0.12, -0.05) * r]), ink)
			on.draw_circle(at + Vector2(0, 0.5) * r, r * 0.22, tone(id), true, -1.0, true)
		"ENTRENCH":  # sandbags
			for q: Vector2 in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0, 0.0), Vector2(0, -0.5)]:
				var bag := StyleBoxFlat.new()
				bag.bg_color = ink
				bag.set_corner_radius_all(roundi(r * 0.2))
				on.draw_style_box(bag, Rect2(at + (q - Vector2(0.45, 0.21)) * r, Vector2(0.9, 0.42) * r))
		"GHOST":  # a ghost
			var g := _arc(at + Vector2(0, -0.2) * r, r * 0.66, PI, TAU)
			for x: float in [0.66, 0.33, 0.0, -0.33, -0.66]:
				g.append(at + Vector2(x, 0.88 if g.size() % 2 == 1 else 0.58) * r)
			on.draw_colored_polygon(g, ink)
			for x: float in [-0.24, 0.24]:
				on.draw_circle(at + Vector2(x, -0.2) * r, r * 0.13, tone(id), true, -1.0, true)


static func _arc(at: Vector2, r: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 17:
		out.append(at + Vector2.RIGHT.rotated(lerpf(from, to, i / 16.0)) * r)
	return out


static func _head(on: CanvasItem, at: Vector2, r: float, ink: Color) -> void:
	on.draw_circle(at + Vector2(0, -0.45) * r, r * 0.42, ink, true, -1.0, true)
	on.draw_colored_polygon(_arc(at + Vector2(0, 0.95) * r, r * 0.8, PI, TAU), ink)
