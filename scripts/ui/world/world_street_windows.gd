class_name WorldStreetWindows
extends RefCounted
## The windows of one front, in rows floor by floor, and its fire escape. The street rules give a house a few loose panes; a wall needs its rows. They
## keep clear of the run's rooms, the signs and the shop. Pure: the same house, seed and numbers give the same windows. Lengths in BU, `u` along the street.

## How far a window stands out of its wall (farther than the panels of any front), and the iron of the stairs (BU).
const OUT := 0.36
const STAIR_OUT := 0.8
const BOX := [0.3, 0.28, 0.33]
const IRON := [0.05, 0.05, 0.07]
## How a floor has its windows: one to a place, two close together, one over two places, or tall ones down to the floor with a rail. [windows for each two
## places, how wide of its place, how high of the plan's, how far they move to each other in places]
enum Floor { EVEN, PAIRS, WIDE, TALL }
const FLOORS := {Floor.EVEN: [2, 1.0, 1.0, 0.0], Floor.PAIRS: [2, 0.92, 1.06, 0.12], Floor.WIDE: [1, 2.5, 0.86, 0.0], Floor.TALL: [2, 0.74, 1.36, 0.0]}
const RAIL := 0.46
## What is seen behind the glass (`world_window.gdshader`); a dark one may be SHUT.
enum Inside { BARE, CURTAIN, PLANTS, SCREEN, SHELF, SOMEBODY, BLIND, TUBE, SHUT }

## {rect (u, up), light (Color, a = how lit), luck, inside (Inside), rail (whether one stands before it)}.
var list: Array[Dictionary] = []
## Where the fire escape goes up (u, up); no area = none.
var stairs := Rect2()

var _look: WorldLookData
var _face := 0.0


## The windows of house `r` (`WorldStreetPlan.record`); `keep`: what they stay clear of.
static func of(r: Dictionary, art_seed: int, floor_bu: float, look: WorldLookData, keep: Array[Rect2]) -> WorldStreetWindows:
	var out := WorldStreetWindows.new()
	out._look = look
	out._face = float(r["y0"])
	out._plan(r, StreetR2Rng.stream(art_seed, "windows", [r["uid"]]), floor_bu, keep)
	return out


func _plan(r: Dictionary, luck: StreetR2Rng, floor_bu: float, keep: Array[Rect2]) -> void:
	var from := float(r["x0"]) + 0.35
	var wide := float(r["x1"]) - 0.35 - from
	var cell := lerpf(_look.window_gap.x, _look.window_gap.y, luck.random()) / WorldStreetPlan.BU
	var n := int(wide / cell)
	if n < 1:
		return
	cell = wide / n
	var size := Vector2(cell * lerpf(0.5, 0.78, luck.random()), floor_bu * lerpf(0.46, 0.62, luck.random()))
	var own := _look.window_lights[int(luck.random() * _look.window_lights.size()) % _look.window_lights.size()]
	var floors := int((float(r["h"]) - 0.4) / floor_bu)
	stairs = _stairs(from, cell, n, floors, floor_bu, luck, keep)
	var was := -1
	for k in range(1, floors):
		var whole := luck.random() < _look.window_floor  # a floor where they work late
		var kind := int(luck.random() * FLOORS.size()) % FLOORS.size()
		if kind == was:  # no two rows alike
			kind = (kind + 1) % FLOORS.size()
		was = kind
		var of_floor: Array = FLOORS[kind]
		var each := int(of_floor[0])
		var one_size := Vector2(minf(size.x * float(of_floor[1]), cell * 2.0 / each - 0.2), minf(size.y * float(of_floor[2]), floor_bu * 0.74))
		for i in ceili(n * each / 2.0):
			var one := luck.random()
			var lit := whole or luck.random() < _look.window_lit
			var hue := luck.random()
			var strong := lerpf(_look.window_strong.x, _look.window_strong.y, luck.random())
			var inside := _inside(luck.random(), lit)
			var place := (i + 0.5) * 2.0 / each if each > 1 or i * 2 + 1 < n else n - 0.5  # the last of an odd row has one place only
			var wide_here := one_size.x if each > 1 or i * 2 + 1 < n else minf(one_size.x, cell - 0.2)
			var near := float(of_floor[3]) * (1.0 if i % 2 == 0 else -1.0) if i + 1 < n or i % 2 == 1 else 0.0
			var rect := Rect2(from + cell * (place + near) - wide_here * 0.5, floor_bu * (k + (0.1 if kind == Floor.TALL else 0.22)), wide_here, one_size.y)
			if keep.any(func(q: Rect2) -> bool: return q.intersects(rect)):
				continue
			var light := own if hue < _look.window_own else _look.window_lights[int(one * _look.window_lights.size()) % _look.window_lights.size()]
			light = light * strong
			light.a = 1.0 if lit else 0.0
			list.append({"rect": rect, "light": light, "luck": one, "inside": inside, "rail": kind == Floor.TALL})


## What is behind a window, by the shares of `window_inside`.
func _inside(luck: float, lit: bool) -> Inside:
	if not lit:
		return Inside.SHUT if luck < _look.window_shut else (Inside.CURTAIN if luck > 0.7 else Inside.BARE)
	for i in _look.window_inside.size():
		luck -= _look.window_inside[i]
		if luck < 0.0:
			return i as Inside
	return Inside.BARE


## A free strip for the stairs, from the first floor up; the nearest to where luck begins to look.
func _stairs(from: float, cell: float, n: int, floors: int, floor_bu: float, luck: StreetR2Rng, keep: Array[Rect2]) -> Rect2:
	var wide := _look.stair_wide / WorldStreetPlan.BU
	var start := int(luck.random() * n)
	if floors < 3 or luck.random() > _look.stair_share:
		return Rect2()
	for i in n:
		var rect := Rect2(from + cell * ((start + i) % n), floor_bu * 1.1, wide, floor_bu * (mini(floors, 9) - 1.2))
		if rect.end.x <= from + cell * n and not keep.any(func(q: Rect2) -> bool: return q.intersects(rect)):
			return rect
	return Rect2()


## The windows as one mesh (StreetR2Geometry's frame); null when there are none.
func mesh() -> ArrayMesh:
	if list.is_empty():
		return null
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for w in list:
		var q: Rect2 = w["rect"]
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var p := q.position + q.size * c
			points.append(StreetR2Geometry.world([p.x, _face - OUT, p.y]))
			colors.append(w["light"])
			uv.append(c)
			uv2.append(Vector2(float(w["inside"]) + minf(w["luck"], 0.99), q.size.x / q.size.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## The box each window sits in with its sill, and the fire escape: landings with rails, stairs to and fro between them.
func iron(floor_bu: float) -> Array:
	var out: Array = []
	var y := _face
	for w in list:
		var q: Rect2 = w["rect"]
		out.append_array(StreetR2Geometry.prim_faces(["box", q.position.x - 0.03, y - OUT + 0.02, q.position.y, q.end.x + 0.03, y, q.end.y + 0.04, BOX], 4))
		out.append_array(StreetR2Geometry.prim_faces(["box", q.position.x - 0.07, y - OUT - 0.09, q.position.y - 0.09, q.end.x + 0.07, y, q.position.y, BOX], 4))
		if w["rail"]:
			var top := q.position.y + RAIL
			out.append_array(StreetR2Geometry.beam_faces([q.position.x - 0.08, y - OUT - 0.16, top], [q.end.x + 0.08, y - OUT - 0.16, top], 0.05, IRON))
			for i in 6:
				var u := lerpf(q.position.x - 0.05, q.end.x + 0.05, i / 5.0)
				out.append_array(StreetR2Geometry.beam_faces([u, y - OUT - 0.16, q.position.y - 0.05], [u, y - OUT - 0.16, top], 0.03, IRON))
	if not stairs.has_area():
		return out
	var a := stairs.position.x
	var b := stairs.end.x
	var z := stairs.position.y
	var k := 0
	while z < stairs.end.y:
		out.append_array(StreetR2Geometry.prim_faces(["box", a, y - STAIR_OUT, z, b, y, z + 0.07, IRON], 4))
		out.append_array(StreetR2Geometry.beam_faces([a, y - STAIR_OUT, z + 0.62], [b, y - STAIR_OUT, z + 0.62], 0.06, IRON))
		for i in 7:
			var u := lerpf(a, b, i / 6.0)
			out.append_array(StreetR2Geometry.beam_faces([u, y - STAIR_OUT, z], [u, y - STAIR_OUT, z + 0.62], 0.035, IRON))
		if z + floor_bu < stairs.end.y:
			var up := [a + 0.15, b - 0.15] if k % 2 == 0 else [b - 0.15, a + 0.15]
			for d: float in [0.12, STAIR_OUT - 0.06]:
				out.append_array(StreetR2Geometry.beam_faces([up[0], y - d, z], [up[1], y - d, z + floor_bu], 0.07, IRON))
		z += floor_bu
		k += 1
	return out
