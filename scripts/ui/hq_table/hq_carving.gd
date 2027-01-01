class_name HqCarving
extends RefCounted
## Our signs cut into the wood of the HQ table with a knife: straight cuts only (`HqTableLook`, group Carvings). A cut is a groove with one wall in the
## dark, one thin edge the lamp catches, ends that taper and a few splinters along the grain. An old one is worn and full of dirt, a fresh one pale.
## Painted once into the table's picture (`HqSurface`).

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")


## Cuts everything the look file has into `on`, and a stroke for each of the `held` raids we held off.
static func paint(on: CanvasItem, held: int) -> void:
	for c in LOOK.carved:
		sign_of(on, c["what"], c["at"], c["size"], c["turn"], c["fresh"])
	tally(on, held)


## One sign: `size` is half its height, `fresh` from 0 (worn, full of dirt) to 1 (cut today).
static func sign_of(on: CanvasItem, what: String, at: Vector2, size: float, turn: float, fresh: float) -> void:
	var points: PackedVector2Array = LOOK.carved_shapes[what]
	var put := Transform2D(deg_to_rad(turn), at)
	for i in range(0, points.size(), 2):
		var n := i / 2 + what.length()
		var a := put * (points[i] * size)
		var b := put * (points[i + 1] * size)
		var on_by := (b - a) * _of(LOOK.cut_runs_on, n)  # the knife ran on past the corner
		var deep := _of(LOOK.cut_depths, n)
		if n % LOOK.cut_twice == 0:  # once was not enough: a second time, not quite in the same place
			var off := (b - a).orthogonal().normalized() * LOOK.cut_wide * 1.3
			cut(on, a - on_by * 0.4 + off, b + on_by * 1.6 - off * 0.4, deep * 0.6, fresh, n + 3)
		cut(on, a - on_by * 0.5, b + on_by, deep, fresh, n)


## A stroke for each of `held`, every fifth across the four before it.
static func tally(on: CanvasItem, held: int) -> void:
	for i in mini(held, LOOK.tally_most):
		@warning_ignore("integer_division")
		var x := LOOK.tally_at.x + (i % 5 + i / 5 * 5.6) * LOOK.tally_step
		var lean := (_of(LOOK.cut_runs_on, i) - 0.05) * 40.0
		var a := Vector2(x + lean, LOOK.tally_at.y)
		var b := Vector2(x - lean, LOOK.tally_at.y + LOOK.tally_high)
		if i % 5 == 4:
			a = Vector2(x - LOOK.tally_step * 4.6, LOOK.tally_at.y + LOOK.tally_high * 0.8)
			b = Vector2(x - LOOK.tally_step * 0.2, LOOK.tally_at.y + LOOK.tally_high * 0.15)
		cut(on, a, b, _of(LOOK.cut_depths, i), 1.0 if i == held - 1 else 0.35, i)


## One cut from `a` to `b`, `deep` as deep as the deepest; `n` picks its small differences from the look file's rows.
static func cut(on: CanvasItem, a: Vector2, b: Vector2, deep: float, fresh: float, n: int) -> void:
	var way := (b - a).normalized()
	var side := way.orthogonal()
	if side.dot(LOOK.cut_light) < 0.0:
		side = -side  # now it points to the wall that the lamp reaches
	var wide := LOOK.cut_wide * lerpf(0.55, 1.0, deep)
	var lit := LOOK.wood_tones[3].lerp(LOOK.cut_pale, fresh)
	var groove := LOOK.wood_ink.lerp(LOOK.wood_tones[1], fresh * 0.55)
	on.draw_colored_polygon(_blade(a + side * LOOK.cut_edge, b + side * LOOK.cut_edge, wide), Color(lit, lerpf(0.5, 0.95, fresh)))
	on.draw_colored_polygon(_blade(a, b, wide), Color(groove, lerpf(0.8, 1.0, deep)))
	if fresh > 0.0:  # clean wood in the wall the lamp reaches
		on.draw_colored_polygon(_blade(a + side * wide * 0.4, b + side * wide * 0.4, wide * 0.5), Color(LOOK.cut_pale, fresh * 0.85))
	on.draw_colored_polygon(_blade(a - side * wide * 0.3, b - side * wide * 0.3, wide * 0.42), Color(LOOK.wood_ink, lerpf(0.75, 1.0, deep)))
	for k in 2:  # splinters: the wood tears along its grain, from left to right
		var t := _of(LOOK.cut_splinters, n * 2 + k)
		if t <= 0.0 or absf(way.x) > 0.93:
			continue
		var from := a.lerp(b, t) + side * wide * (0.7 if k == 0 else -0.7)
		var out := Vector2(signf((from - a.lerp(b, t)).x), 0.0) * wide * lerpf(1.0, 2.3, _of(LOOK.cut_depths, n + k * 2))
		on.draw_line(from, from + out + Vector2(0, 0.6), Color(lit, lerpf(0.35, 0.9, fresh)), 0.9, true)
		on.draw_line(from + Vector2(0, 1.1), from + out * 0.8 + Vector2(0, 1.7), Color(LOOK.wood_ink, 0.6), 0.7, true)


## The outline of a cut: the knife goes in quickly, is deepest early, and comes out slowly.
static func _blade(a: Vector2, b: Vector2, wide: float) -> PackedVector2Array:
	var way := b - a
	var side := way.orthogonal().normalized() * wide * 0.5
	return PackedVector2Array([a, a + way * 0.07 + side * 0.8, a + way * 0.3 + side, a + way * 0.75 + side * 0.72, b,
			a + way * 0.72 - side * 0.7, a + way * 0.28 - side, a + way * 0.06 - side * 0.7])


static func _of(row: PackedFloat32Array, n: int) -> float:
	return row[n % row.size()]
