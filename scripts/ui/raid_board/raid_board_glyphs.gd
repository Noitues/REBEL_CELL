class_name RaidBoardGlyphs
extends RefCounted
## The slow-burn raid's drawn marks: units (shape = kind), traps, sites, features. Shapes only, no words, each told
## apart without colour. Static helpers that draw on any CanvasItem, round `at`, `r` px in radius.

## A sign across a street that is shorter than this, or farther out of the picture (px), is not drawn: on the way down to the street they shrink to nothing
## and most of them lie far outside, where so small a shape cannot be filled.
const LEAST_PX := 4.0
const FAR_PX := 2560.0
## A sign smaller than this (px), or this far out of the picture, is not drawn: it has no shape there.
const LEAST := 1.0
const AWAY := 8000.0
const RIM := 0.2
## The chevron's back is cut in so far (share of its length).
const NOTCH := 0.26
## The bike's 8: how far its wheels stand from its middle, their radius (shares of the symbol's), points round each.
const WHEEL_AT := 0.72
const WHEEL_R := 0.8
const WHEEL_STEPS := 15
const HUB := 0.26
## The lit edge of a hollow symbol (share of its radius).
const HOLLOW_RIM := 0.36
const HELD_RIM := 0.42
## The solid signs (raid_signs.py). Held here: a texture that is only drawn is freed before it is shown.
const SIGNS := {
	"BONFIRE": preload("res://assets/raid/signs/bonfire.png"),
	"BOX": preload("res://assets/raid/signs/box.png"),
	"DOOR": preload("res://assets/raid/signs/door.png"),
	"DOUBLE": preload("res://assets/raid/signs/double.png"),
	"FIXER": preload("res://assets/raid/signs/fixer.png"),
	"GAS": preload("res://assets/raid/signs/gas.png"),
	"GHOST": preload("res://assets/raid/signs/ghost.png"),
	"GLUE": preload("res://assets/raid/signs/glue.png"),
	"GUNNER": preload("res://assets/raid/signs/gunner.png"),
	"HACKER": preload("res://assets/raid/signs/hacker.png"),
	"KILL": preload("res://assets/raid/signs/kill.png"),
	"LIFT": preload("res://assets/raid/signs/lift.png"),
	"LIGHTS": preload("res://assets/raid/signs/lights.png"),
	"LOOSE": preload("res://assets/raid/signs/loose.png"),
	"MINUTE": preload("res://assets/raid/signs/minute.png"),
	"NIGHT": preload("res://assets/raid/signs/night.png"),
	"OVERCLOCK": preload("res://assets/raid/signs/overclock.png"),
	"PASS": preload("res://assets/raid/signs/pass.png"),
	"REWIRE": preload("res://assets/raid/signs/reroute.png"),
	"ROADS": preload("res://assets/raid/signs/roads.png"),
	"SAPPER": preload("res://assets/raid/signs/sapper.png"),
	"SPIKE": preload("res://assets/raid/signs/spike.png"),
	"STICKY": preload("res://assets/raid/signs/sticky.png"),
	"TALK": preload("res://assets/raid/signs/talk.png"),
	"WIRES": preload("res://assets/raid/signs/wires.png"),
}


## Unit `kind`: SCOUT triangle, TROOPER an upturned trapezoid (a disc looked like the BIKE's 8 from afar), TRUCK block, BIKE a figure 8 on its side (its two wheels), COMMANDER star.
static func unit_shape(kind: String, at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	match kind:
		"SCOUT":
			for i in 3:
				out.append(at + Vector2.UP.rotated(TAU * i / 3.0) * r * 1.2)
		"TRUCK":
			out = [at + Vector2(-r, -r * 0.85), at + Vector2(r, -r * 0.85), at + Vector2(r, r * 0.85), at + Vector2(-r, r * 0.85)]
		"BIKE":
			# two circles that cross: the waist is where they meet
			var half := PI - acos(WHEEL_AT / WHEEL_R)
			for side: float in [1.0, -1.0]:
				for i in WHEEL_STEPS - 1:
					var a := lerpf(-half, half, i / float(WHEEL_STEPS - 1))
					out.append(at + Vector2(side * (WHEEL_AT + cos(a) * WHEEL_R), side * sin(a) * WHEEL_R) * r)
		"COMMANDER":
			for i in 10:
				out.append(at + Vector2.UP.rotated(TAU * i / 10.0) * r * (1.3 if i % 2 == 0 else 0.62))
		_:
			out = [at + Vector2(-r * 1.15, -r * 0.8), at + Vector2(r * 1.15, -r * 0.8), at + Vector2(r * 0.5, r * 0.9), at + Vector2(-r * 0.5, r * 0.9)]
	return out


## The chevron of the way `point` (px: its tip, two, and its foot, two): with a notch in its back, unless it is blunt.
static func chevron(point: PackedVector2Array) -> PackedVector2Array:
	var out := point.duplicate()
	if point[0].distance_to(point[1]) < point[2].distance_to(point[3]) * 0.5:
		out.insert(3, ((point[2] + point[3]) * 0.5).lerp((point[0] + point[1]) * 0.5, NOTCH))
	return out


## How far (px) from `at` along `d` the shape `ring` reaches, for something `half` wide to each side.
static func reach(ring: PackedVector2Array, at: Vector2, d: Vector2, half: float) -> float:
	var out := 0.0
	for share: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var from := at + d.orthogonal() * half * share
		for i in ring.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(from, from + d * AWAY, ring[i], ring[(i + 1) % ring.size()])
			if hit != null:
				out = maxf(out, ((hit as Vector2) - at).dot(d))
	return out


## The chevron `point` (px) by a symbol `r` big. `dark`: its dark edge too.
static func tip(ci: CanvasItem, point: PackedVector2Array, r: float, fill: Color, dark: bool = true) -> void:
	var shape := chevron(point)
	if dark:
		outline(ci, shape, Palette.VINYL_EXTRUDE, r * RIM * 3.0)
	outline(ci, shape, Palette.STICKER_DIE_CUT, r * RIM)
	ci.draw_colored_polygon(shape, fill)


## `hollow`: only its edge is lit, dark inside: it was turned round and walks the wrong way. `held`: what holds it, as its edge (a small one has no beads). `point`: the chevron beside it (px) that says where it goes.
static func unit(ci: CanvasItem, kind: String, at: Vector2, r: float, fill: Color, hollow: bool = false, held: Color = Palette.CLEAR, point: PackedVector2Array = PackedVector2Array()) -> void:
	var ring := unit_shape(kind, at, r)
	if not point.is_empty():
		outline(ci, chevron(point), Palette.VINYL_EXTRUDE, r * RIM * 3.0)
	var under := PackedVector2Array()
	for p in ring:
		under.append(p + Vector2(0, r * 0.22))
	ci.draw_colored_polygon(under, Palette.VINYL_EXTRUDE)
	outline(ci, under, Palette.VINYL_EXTRUDE, r * RIM * 3.0)
	outline(ci, ring, Palette.VINYL_EXTRUDE, r * RIM * 3.0)
	ci.draw_colored_polygon(ring, Palette.VINYL_INK if hollow else fill)
	outline(ci, ring, fill if hollow else Palette.STICKER_DIE_CUT, r * (HOLLOW_RIM if hollow else RIM))
	if held.a > 0.0:
		outline(ci, unit_shape(kind, at, r * 1.12), held, r * HELD_RIM)
	if not point.is_empty():
		tip(ci, point, r, fill, false)
	if kind == "BIKE":
		for side: float in [-1.0, 1.0]:
			ci.draw_circle(at + Vector2(side * WHEEL_AT * r, 0), r * HUB, fill if hollow else Palette.VINYL_EXTRUDE, true, -1.0, true)


static func outline(ci: CanvasItem, ring: PackedVector2Array, color: Color, w: float) -> void:
	var l := ring.duplicate()
	l.append(ring[0])
	l.append(ring[1])
	ci.draw_polyline(l, color, w, true)


## Trap `kind` as the vinyl sticker it is until it is sprung: white die-cut, gloss, a slight tilt. `lift` (0 down, 1 in
## hand) raises it off the street; `curl` (0 to 1) peels its corner up on the way off.
static func trap_sticker(ci: CanvasItem, kind: String, at: Vector2, r: float, color: Color, lift: float = 0.0, curl: float = 0.0, alpha: float = 1.0) -> void:
	var tilt := -0.09 + 0.12 * lift
	var ring := PackedVector2Array()
	for i in 4:
		for k in 6:
			ring.append(Vector2.ONE.rotated(TAU * i / 4.0) * r * 0.66 + Vector2.RIGHT.rotated(TAU * i / 4.0 + PI * 0.5 * k / 5.0) * r * 0.34)
	var fold := Vector2(1, 1).normalized()
	var keep := r * lerpf(1.5, -0.9, curl)  # how far along the fold the sticker still lies flat
	var flat := PackedVector2Array()
	var flap := PackedVector2Array()
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var da := a.dot(fold) - keep
		var db := b.dot(fold) - keep
		(flat if da <= 0.0 else flap).append(a)
		if da * db < 0.0:
			var x := a.lerp(b, da / (da - db))
			flat.append(x)
			flap.append(x)
	var put := func(poly: PackedVector2Array, shift: Vector2, grow: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in poly:
			out.append(at + shift + (p * grow).rotated(tilt))
		return out
	if flat.size() >= 3:
		var drop := Vector2(0.1, 0.16 + 0.5 * lift) * r
		ci.draw_colored_polygon(put.call(flat, drop, 1.24), Color(Palette.VINYL_EXTRUDE, 0.6 * alpha))
		ci.draw_colored_polygon(put.call(flat, Vector2.ZERO, 1.2), Color(Palette.STICKER_DIE_CUT, alpha))
		ci.draw_colored_polygon(put.call(flat, Vector2.ZERO, 0.96), Color(color, alpha))
		if curl < 0.6:
			piece(ci, kind, at, r * 0.62, Color(Palette.VINYL_INK, alpha))
		if curl <= 0.0:
			ci.draw_colored_polygon(put.call(PackedVector2Array([Vector2(-0.9, -0.3) * r, Vector2(-0.62, -0.94) * r, Vector2(-0.1, -0.94) * r, Vector2(-0.9, 0.35) * r]), Vector2.ZERO, 0.96), Color(Palette.STICKER_DIE_CUT, 0.28 * alpha))
	if curl > 0.0 and flap.size() >= 3:
		var over := PackedVector2Array()
		for p in flap:
			over.append(p - fold * 2.0 * (p.dot(fold) - keep) * 0.8)
		var under: PackedVector2Array = put.call(over, Vector2(0.08, 0.12) * r, 1.2)
		var back: PackedVector2Array = put.call(over, Vector2.ZERO, 1.2)
		for q: Array in [[under, Color(Palette.VINYL_EXTRUDE, 0.5 * alpha)], [back, Color(Palette.PAPER_ALT.darkened(0.3), alpha)]]:
			if not Geometry2D.triangulate_polygon(q[0]).is_empty():  # it has hardly begun to curl
				ci.draw_colored_polygon(q[0], q[1])
		var up := fold.rotated(tilt)
		for band: Vector2 in [Vector2(0.0, 0.42), Vector2(0.24, 0.5)]:  # it rolls: darker in two hard steps towards the fold
			var dark := PackedVector2Array()
			for p in back:
				var far := (p - at).dot(up) - keep * 1.2
				dark.append(p if far > -r * (0.55 - band.x) else p - up * (far + r * (0.55 - band.x)))
			if dark.size() >= 3 and not Geometry2D.triangulate_polygon(dark).is_empty():
				ci.draw_colored_polygon(dark, Color(Palette.VINYL_EXTRUDE, band.y * 0.5 * alpha))
		back.append(back[0])
		ci.draw_polyline(back, Color(Palette.VINYL_INK, alpha), maxf(1.5, r * 0.05), true)


## The glyph of trap `kind` alone: JAM three stacked lights, FOAM bubbles, ORDERS a turn-back arrow, FIRE a flame,
## DARK a crescent.
static func trap_glyph(ci: CanvasItem, kind: String, at: Vector2, r: float, ink: Color) -> void:
	if r < LEAST or maxf(absf(at.x), absf(at.y)) > AWAY:
		return
	match kind:
		"JAM":
			for i in 3:
				ci.draw_circle(at + Vector2(0, (i - 1) * r * 0.72), r * 0.3, ink, true, -1.0, true)
			ci.draw_rect(Rect2(at - Vector2(r * 0.5, r * 1.12), Vector2(r, r * 2.24)), ink, false, r * 0.16, true)
		"FOAM":
			for q: Vector3 in [Vector3(-0.42, 0.3, 0.52), Vector3(0.45, 0.38, 0.42), Vector3(0.08, -0.45, 0.5)]:
				ci.draw_arc(at + Vector2(q.x, q.y) * r, q.z * r, 0, TAU, 20, ink, r * 0.2, true)
		"ORDERS":
			var pts := PackedVector2Array([at + Vector2(0.55, 0.95) * r])
			for i in 11:
				pts.append(at + Vector2(0, -0.3) * r + Vector2.RIGHT.rotated(-PI * i / 10.0) * r * 0.55)
			pts.append(at + Vector2(-0.55, 0.4) * r)
			ci.draw_polyline(pts, ink, r * 0.26, true)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-1.0, 0.3) * r, at + Vector2(-0.1, 0.3) * r, at + Vector2(-0.55, 0.95) * r]), ink)
		"FIRE":
			var f := PackedVector2Array()
			for q: Vector2 in [Vector2(0.05, -1.1), Vector2(0.55, -0.35), Vector2(0.72, 0.3), Vector2(0.45, 0.85), Vector2(0, 1.0), Vector2(-0.45, 0.85), Vector2(-0.72, 0.3), Vector2(-0.5, -0.2), Vector2(-0.22, 0.02)]:
				f.append(at + q * r)
			ci.draw_colored_polygon(f, ink)
		_:
			var m := PackedVector2Array()
			for i in 15:
				m.append(at + Vector2.RIGHT.rotated(PI * 0.3 + PI * 1.4 * i / 14.0) * r)
			for i in 11:
				m.append(at + Vector2(0.42, 0) * r + Vector2.RIGHT.rotated(PI * 1.6 - PI * 1.2 * i / 10.0) * r * 0.82)
			ci.draw_colored_polygon(m, ink)


## The glyph of a site: HQ house, FREIGHT crates, HARBOR anchor, MARKET awning, POWER bolt, GARAGE wrench-door, RADIO mast.
static func site(ci: CanvasItem, kind: String, at: Vector2, r: float, ink: Color) -> void:
	if r < LEAST or maxf(absf(at.x), absf(at.y)) > AWAY:
		return
	var w := r * 0.2
	match kind:
		"HQ":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.9, -0.05) * r, at + Vector2(0, -0.95) * r, at + Vector2(0.9, -0.05) * r, at + Vector2(0.62, -0.05) * r, at + Vector2(0.62, 0.8) * r, at + Vector2(-0.62, 0.8) * r, at + Vector2(-0.62, -0.05) * r]), ink)
		"FREIGHT":
			for q: Vector2 in [Vector2(-0.48, 0.42), Vector2(0.48, 0.42), Vector2(0, -0.48)]:
				ci.draw_rect(Rect2(at + q * r - Vector2(0.4, 0.36) * r, Vector2(0.8, 0.72) * r), ink, false, w, true)
		"HARBOR":
			ci.draw_arc(at + Vector2(0, -0.68) * r, r * 0.22, 0, TAU, 16, ink, w, true)
			ci.draw_line(at + Vector2(0, -0.45) * r, at + Vector2(0, 0.85) * r, ink, w, true)
			ci.draw_line(at + Vector2(-0.4, -0.2) * r, at + Vector2(0.4, -0.2) * r, ink, w, true)
			ci.draw_arc(at + Vector2(0, 0.1) * r, r * 0.75, 0.15, PI - 0.15, 20, ink, w, true)
		"MARKET":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.7, -0.8) * r, at + Vector2(0.7, -0.8) * r, at + Vector2(0.95, -0.1) * r, at + Vector2(-0.95, -0.1) * r]), ink)
			ci.draw_rect(Rect2(at + Vector2(-0.7, 0.05) * r, Vector2(1.4, 0.75) * r), ink, false, w, true)
		"POWER":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0.25, -1.0) * r, at + Vector2(-0.6, 0.15) * r, at + Vector2(-0.05, 0.15) * r, at + Vector2(-0.25, 1.0) * r, at + Vector2(0.6, -0.2) * r, at + Vector2(0.05, -0.2) * r]), ink)
		"GARAGE":
			ci.draw_rect(Rect2(at + Vector2(-0.85, -0.7) * r, Vector2(1.7, 1.5) * r), ink, false, w, true)
			for i in 3:
				ci.draw_line(at + Vector2(-0.6, -0.25 + 0.35 * i) * r, at + Vector2(0.6, -0.25 + 0.35 * i) * r, ink, w * 0.8, true)
		_:
			ci.draw_line(at + Vector2(0, -0.4) * r, at + Vector2(-0.5, 0.9) * r, ink, w, true)
			ci.draw_line(at + Vector2(0, -0.4) * r, at + Vector2(0.5, 0.9) * r, ink, w, true)
			for i in 2:
				ci.draw_arc(at + Vector2(0, -0.4) * r, r * (0.42 + 0.38 * i), -PI * 0.3, PI * 0.3, 10, ink, w, true)
				ci.draw_arc(at + Vector2(0, -0.4) * r, r * (0.42 + 0.38 * i), PI * 0.7, PI * 1.3, 10, ink, w, true)


## Whether a sign `length` px long at `at`, across a street that runs along `dir`, is worth drawing.
static func is_seen(at: Vector2, dir: Vector2, length: float) -> bool:
	return length >= LEAST_PX and not dir.is_zero_approx() and maxf(absf(at.x), absf(at.y)) <= FAR_PX


## A roadblock across a street that runs along `dir`: a striped barrier, `length` px long. See `is_seen`.
static func barrier(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, color: Color) -> void:
	if not is_seen(at, dir, length):
		return
	var a := dir.orthogonal() * length * 0.5
	var t := dir * length * 0.16
	var box := PackedVector2Array([at - a - t, at + a - t, at + a + t, at - a + t])
	outline(ci, PackedVector2Array([box[0] + Vector2(0, 4), box[1] + Vector2(0, 4), box[2] + Vector2(0, 4), box[3] + Vector2(0, 4)]), Palette.VINYL_EXTRUDE, 5.0)
	outline(ci, box, Palette.STICKER_DIE_CUT, 5.0)
	ci.draw_colored_polygon(box, color)
	for i in 4:
		var q := at - a + a * 2.0 * (i + 0.25) / 4.0
		ci.draw_colored_polygon(PackedVector2Array([q - t, q + a * 0.25 - t, q + a * 0.45 + t, q + a * 0.2 + t]), Palette.VINYL_INK)


## A lasting work as a square sticker: a gate, a wall, stones, one way, cars.
static func work(ci: CanvasItem, kind: String, at: Vector2, r: float, color: Color) -> void:
	var box := Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)
	ci.draw_rect(Rect2(box.position + Vector2(0, r * 0.2), box.size).grow(r * 0.16), Palette.VINYL_EXTRUDE)
	ci.draw_rect(box.grow(r * 0.16), Palette.STICKER_DIE_CUT)
	ci.draw_rect(box, color)
	var ink := Palette.VINYL_INK
	var w := r * 0.2
	match kind:
		"STEEL":
			for x: float in [-0.6, -0.2, 0.2, 0.6]:
				ci.draw_line(at + Vector2(x, -0.6) * r, at + Vector2(x, 0.65) * r, ink, w)
			ci.draw_line(at + Vector2(-0.75, -0.6) * r, at + Vector2(0.75, -0.6) * r, ink, w)
			ci.draw_line(at + Vector2(-0.75, 0.1) * r, at + Vector2(0.75, 0.1) * r, ink, w)
		"DEAD":
			for row in 3:
				for i in 2:
					ci.draw_rect(Rect2(at + Vector2(-0.72 + i * 0.76 + (0.0 if row % 2 == 0 else -0.14 + 0.14 * i), -0.6 + row * 0.44) * r, Vector2(0.64, 0.32) * r), ink)
		"RUBBLE":
			for c: Vector3 in [Vector3(-0.42, 0.35, 0.34), Vector3(0.36, 0.32, 0.4), Vector3(-0.02, -0.3, 0.36)]:
				var m := at + Vector2(c.x, c.y) * r
				ci.draw_colored_polygon(PackedVector2Array([m + Vector2(-c.z, c.z * 0.7) * r, m + Vector2(-c.z * 0.5, -c.z) * r, m + Vector2(c.z * 0.7, -c.z * 0.7) * r, m + Vector2(c.z, c.z * 0.7) * r]), ink)
		"ONEWAY":
			ci.draw_line(at + Vector2(-0.7, 0) * r, at + Vector2(0.3, 0) * r, ink, w * 1.6)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0.15, -0.5) * r, at + Vector2(0.78, 0) * r, at + Vector2(0.15, 0.5) * r]), ink)
		_:
			for c: Vector2 in [Vector2(-0.38, -0.42), Vector2(0.4, -0.2), Vector2(-0.3, 0.2), Vector2(0.34, 0.5)]:
				ci.draw_rect(Rect2(at + (c - Vector2(0.32, 0.16)) * r, Vector2(0.64, 0.32) * r), ink)


## The solid sign `id`: a class or an upgrade.
static func solid(ci: CanvasItem, id: String, at: Vector2, r: float, color: Color) -> void:
	var tex: Texture2D = SIGNS.get(id)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


## What is in hand besides roadblocks and traps, by its sign.
const PIECE_SIGN := {"DOUBLE": "DOUBLE", "WIRE": "WIRES", "YARD": "BOX", "REROUTE": "REWIRE"}


## The glyph of `kind` in hand: a trap's own or the sign of an extra piece.
static func piece(ci: CanvasItem, kind: String, at: Vector2, r: float, ink: Color) -> void:
	if PIECE_SIGN.has(kind):
		solid(ci, PIECE_SIGN[kind], at, r * 1.25, ink)
	else:
		trap_glyph(ci, kind, at, r, ink)


## Why a piece may not go there, as a small sign (A-129): near = one of them is too close, taken, closed, far, seal = no way left,
## corp = their ground, full = no more in the DMZ, site, used.
static func why(ci: CanvasItem, code: String, at: Vector2, r: float, look: RaidBoardLookData) -> void:
	ci.draw_circle(at + Vector2(0, 3), r, Palette.VINYL_EXTRUDE, true, -1.0, true)
	ci.draw_circle(at, r, Palette.STICKER_DIE_CUT, true, -1.0, true)
	ci.draw_circle(at, r * 0.86, Palette.NET_BG_OUTER, true, -1.0, true)
	var w := r * 0.16
	match code:
		"near":
			unit(ci, "TROOPER", at, r * 0.42, look.enemy)
		"corp":
			for x: float in [-0.42, 0.0, 0.42]:
				var h := 0.95 if x == 0.0 else 0.6
				ci.draw_rect(Rect2(at + Vector2(x - 0.18, 0.5 - h) * r, Vector2(0.36, h) * r), look.building[0].lightened(0.45))
		"full":
			for i in 3:
				var x := (i - 1) * 0.42
				ci.draw_line(at + Vector2(x - 0.2, 0.45) * r, at + Vector2(x + 0.2, -0.45) * r, look.border_dmz, w * 1.4, true)
		"seal":
			ci.draw_arc(at, r * 0.5, 0, TAU, 20, look.plan_line, w, true)
			ci.draw_line(at - Vector2(0.5, 0) * r, at + Vector2(0.5, 0) * r, look.enemy, w * 1.3, true)
		"site":
			ci.draw_circle(at, r * 0.4, look.border, true, -1.0, true)
		"far":
			ci.draw_line(at - Vector2(0.55, 0) * r, at + Vector2(0.55, 0) * r, look.border, w, true)
			for x: float in [-0.55, 0.55]:
				ci.draw_line(at + Vector2(x, -0.3) * r, at + Vector2(x, 0.3) * r, look.border, w, true)
		_:
			ci.draw_rect(Rect2(at + Vector2(-0.4, -0.4) * r, Vector2(0.8, 0.8) * r), look.border if code == "taken" else Palette.TEXT_MID, false, w)
			ci.draw_line(at + Vector2(-0.4, 0.4) * r, at + Vector2(0.4, -0.4) * r, look.border if code == "taken" else Palette.TEXT_MID, w, true)


## A street feature: a BRIDGE that can be raised, an OVERPASS with a container to drop. `used` crosses it out.
static func feature(ci: CanvasItem, kind: String, at: Vector2, r: float, color: Color, used: bool) -> void:
	var ink := Color(color, 0.35) if used else color
	ci.draw_circle(at, r * 1.25, Color(Palette.NET_BG_OUTER, 0.85), true, -1.0, true)
	ci.draw_arc(at, r * 1.25, 0, TAU, 24, ink, r * 0.14, true)
	if kind == "BRIDGE":
		ci.draw_line(at + Vector2(-0.8, 0.45) * r, at + Vector2(-0.12, -0.45) * r, ink, r * 0.24, true)
		ci.draw_line(at + Vector2(0.8, 0.45) * r, at + Vector2(0.12, -0.45) * r, ink, r * 0.24, true)
	else:
		ci.draw_rect(Rect2(at + Vector2(-0.55, -0.75) * r, Vector2(1.1, 0.7) * r), ink, true)
		ci.draw_line(at + Vector2(0, 0.1) * r, at + Vector2(0, 0.75) * r, ink, r * 0.18, true)
		ci.draw_polyline(PackedVector2Array([at + Vector2(-0.35, 0.42) * r, at + Vector2(0, 0.8) * r, at + Vector2(0.35, 0.42) * r]), ink, r * 0.18, true)
	if used:
		ci.draw_line(at + Vector2(-0.9, 0.9) * r, at + Vector2(0.9, -0.9) * r, Palette.TEXT_LO, r * 0.16, true)


## A heart at `at`, `r` big; whole when `whole`, else with a crack.
static func heart(ci: CanvasItem, at: Vector2, r: float, color: Color, whole: bool) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(at + Vector2(pow(sin(a), 3) * 0.95, -(0.8125 * cos(a) - 0.3125 * cos(2 * a) - 0.125 * cos(3 * a) - 0.0625 * cos(4 * a))) * r)
	outline(ci, pts, Palette.VINYL_EXTRUDE, 4.0)
	ci.draw_colored_polygon(pts, color)
	if not whole:
		ci.draw_polyline(PackedVector2Array([at + Vector2(0.05, -0.6) * r, at + Vector2(-0.25, -0.15) * r, at + Vector2(0.2, 0.15) * r, at + Vector2(-0.05, 0.75) * r]), Palette.VINYL_EXTRUDE, 2.0, true)
