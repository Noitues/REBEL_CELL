class_name StreetRoomKit
extends RefCounted
## NA-23: the room interiors of the street netrun (PIPELINE_SPEC 9.3 rule 1: each node type has its own room dressing, read by
## shape, not by colour only). A room is the derive's front / back quads (`rooms[id]`); its interior is a lit shell (back wall
## glow, floor, ceiling, side walls, a bright frame) with a few near-black props whose front silhouette is distinct per kind.
## Seven kinds: the four run-graph types (router, terminal, mainframe, server_rack; a router with `elite` gains a crown) and the
## three D4 kinds (rest, workshop, cache; provisional art-pass shapes). Anything else is refused (`is_kind`). Pure geometry and
## data: the rig puts the meshes in the scene.

## The room kinds (DressReader.ROOM_KINDS).
## Vertex alpha of the frame bars (a marker; every other surface is 1).
const FRAME_ALPHA := 0.5
const KINDS: Array[String] = ["router", "terminal", "mainframe", "server_rack", "rest", "workshop", "cache"]
## Art (lane A pass 4): kinds only the netrun street draws (not DressReader's): the BLOCK SERVER's bio lab (the designer, v5
## Q2 / v6 Q5: "an enhanced bio lab with a giant tank in the middle with wires leading off of it going to server racks around
## the edge of the room ... experimenting on something big"; no pipes going straight up; more detail on the specimen).
const STREET_KINDS: Array[String] = ["bio_lab"]

## Prop boxes per kind in the room's unit frame: [s0, s1, v0, v1, t0, t1, lit]. `s` -0.5..0.5 across the width, `v` 0..1 up
## the height, `t` 0 (the window) .. 1 (the back wall); `lit` 1 = glows in the kind colour (a screen, an indicator).
const PROPS: Dictionary = {
	"router": [
		[-0.40, -0.30, 0.0, 0.80, 0.55, 0.75, 0], [0.30, 0.40, 0.0, 0.80, 0.55, 0.75, 0], [-0.40, 0.40, 0.72, 0.82, 0.55, 0.75, 0],
		[-0.10, 0.10, 0.0, 0.30, 0.55, 0.75, 0],
	],
	"terminal": [
		[-0.42, 0.12, 0.0, 0.30, 0.45, 0.85, 0], [-0.22, -0.12, 0.30, 0.46, 0.55, 0.7, 0], [-0.40, 0.0, 0.46, 0.80, 0.55, 0.70, 0],
		[-0.36, -0.04, 0.50, 0.76, 0.52, 0.55, 1], [0.22, 0.40, 0.0, 0.40, 0.45, 0.8, 0], [0.34, 0.40, 0.40, 0.66, 0.45, 0.8, 0],
	],
	"mainframe": [
		[-0.44, -0.39, 0.0, 0.93, 0.6, 0.9, 0], [0.39, 0.44, 0.0, 0.93, 0.6, 0.9, 0], [-0.44, 0.44, 0.27, 0.32, 0.6, 0.9, 0],
		[-0.44, 0.44, 0.58, 0.63, 0.6, 0.9, 0], [-0.44, 0.44, 0.88, 0.93, 0.6, 0.9, 0], [-0.30, -0.12, 0.32, 0.50, 0.65, 0.85, 0],
		[0.08, 0.34, 0.63, 0.80, 0.65, 0.85, 0],
	],
	"server_rack": [
		[-0.42, -0.26, 0.0, 0.90, 0.5, 0.9, 0], [-0.20, -0.04, 0.0, 0.80, 0.5, 0.9, 0], [0.04, 0.20, 0.0, 0.92, 0.5, 0.9, 0],
		[0.26, 0.42, 0.0, 0.84, 0.5, 0.9, 0], [-0.38, -0.30, 0.22, 0.26, 0.48, 0.5, 1], [0.08, 0.16, 0.55, 0.59, 0.48, 0.5, 1],
	],
	"rest": [
		[-0.44, 0.22, 0.0, 0.20, 0.35, 0.9, 0], [-0.44, -0.30, 0.20, 0.32, 0.45, 0.8, 0], [0.30, 0.34, 0.0, 0.62, 0.6, 0.64, 0],
		[0.24, 0.40, 0.62, 0.72, 0.56, 0.68, 1],
	],
	"workshop": [
		[-0.42, -0.36, 0.0, 0.34, 0.5, 0.8, 0], [0.36, 0.42, 0.0, 0.34, 0.5, 0.8, 0], [-0.44, 0.44, 0.34, 0.41, 0.45, 0.85, 0],
		[0.18, 0.30, 0.41, 0.56, 0.55, 0.75, 0], [-0.42, -0.04, 0.58, 0.90, 0.78, 0.82, 0], [-0.30, -0.22, 0.62, 0.86, 0.7, 0.78, 1],
	],
	"bio_lab": [
		# the racks round the edge (left, right, back corners) and their lit indicators
		[-0.47, -0.37, 0.0, 0.86, 0.45, 0.9, 0], [0.37, 0.47, 0.0, 0.86, 0.45, 0.9, 0], [-0.36, -0.26, 0.0, 0.7, 0.82, 0.95, 0],
		[0.26, 0.36, 0.0, 0.7, 0.82, 0.95, 0], [-0.44, -0.40, 0.55, 0.58, 0.43, 0.45, 1], [0.40, 0.44, 0.30, 0.33, 0.43, 0.45, 1],
		[-0.33, -0.29, 0.45, 0.48, 0.80, 0.82, 1],
		# the giant tank in the middle: lit fluid between dark base and cap rings, no pipe up out of it
		[-0.2, 0.2, 0.0, 0.08, 0.4, 0.7, 0], [-0.17, 0.17, 0.08, 0.84, 0.42, 0.68, 1], [-0.2, 0.2, 0.84, 0.92, 0.4, 0.7, 0],
		# the specimen in the fluid (in front of its glow): a hunched body, a big head, long arms, legs folded, a tail
		[-0.06, 0.07, 0.3, 0.6, 0.40, 0.41, 0], [-0.05, 0.06, 0.6, 0.74, 0.40, 0.41, 0], [-0.12, -0.06, 0.36, 0.56, 0.40, 0.41, 0],
		[0.07, 0.13, 0.4, 0.58, 0.40, 0.41, 0], [-0.08, -0.02, 0.16, 0.3, 0.40, 0.41, 0], [0.03, 0.09, 0.14, 0.3, 0.40, 0.41, 0],
		[0.09, 0.15, 0.12, 0.16, 0.40, 0.41, 0],
		# the wires off the tank to the racks (two heights each side) and across the floor
		[-0.37, -0.2, 0.62, 0.64, 0.5, 0.52, 0], [0.2, 0.37, 0.7, 0.72, 0.5, 0.52, 0], [-0.37, -0.2, 0.3, 0.32, 0.55, 0.57, 0],
		[0.2, 0.37, 0.38, 0.4, 0.55, 0.57, 0], [-0.26, 0.26, 0.0, 0.02, 0.72, 0.76, 0],
	],
	"cache": [
		[-0.36, 0.08, 0.0, 0.46, 0.45, 0.85, 0], [0.10, 0.40, 0.0, 0.30, 0.45, 0.85, 0], [-0.26, 0.02, 0.46, 0.66, 0.5, 0.8, 0],
		[-0.30, -0.22, 0.20, 0.30, 0.43, 0.45, 1],
	],
}
## Netrun E9 (the dark E interior): a prop taller than LED_MIN_H (share of the room height) carries LED rows LED_H tall,
## LED_INSET of its width in from each side, LED_PROUD in front of its face; the ceiling strip is STRIP_W wide, STRIP_H deep
## under the ceiling, across STRIP_T of the depth.
const LED_MIN_H := 0.45
const LED_H := 0.025
const LED_INSET := 0.18
const LED_PROUD := 0.01
const STRIP_W := 0.7
const STRIP_H := 0.03
const STRIP_T := Vector2(0.15, 0.3)
## Extra boxes of an elite router (the crown): three spikes over the lintel.
const ELITE_CROWN: Array = [
	[-0.34, -0.28, 0.82, 1.0, 0.55, 0.75, 0], [-0.03, 0.03, 0.82, 1.0, 0.55, 0.75, 0], [0.28, 0.34, 0.82, 1.0, 0.55, 0.75, 0],
]


## Small things every room has, drawn but not part of its silhouette (`props`, `silhouette`): the lamp that lights it (housing, tube),
## the pipes under the ceiling, a vent and the clutter along the skirting. Same frame as `PROPS`.
const DETAILS: Array = [
	[-0.20, 0.20, 0.955, 0.985, 0.50, 0.60, 0], [-0.18, 0.18, 0.935, 0.955, 0.52, 0.58, 1],
	[-0.50, 0.50, 0.885, 0.905, 0.93, 0.97, 0], [-0.50, 0.50, 0.915, 0.925, 0.94, 0.97, 0],
	[0.455, 0.475, 0.0, 0.885, 0.93, 0.97, 0], [-0.47, -0.45, 0.10, 0.92, 0.05, 0.09, 0],
	[0.44, 0.50, 0.0, 0.06, 0.10, 0.30, 0], [-0.50, -0.46, 0.0, 0.09, 0.15, 0.35, 0],
]
## What a face of the mesh is (`CUSTOM0.x`; `route_room.gdshader` dresses each its own way). `CUSTOM0.yz` is the face's size in BU
## and `UV` the place on it in BU, so plates, rivets and scratches keep one size in every room.
## STEEL is the fight's lock (`RoomLock`), CLOTH a mattress or a chair.
enum Surface { WALL, FLOOR, CEILING, SIDE, PROP, LIT, FRAME, STEEL, CLOTH }


## True for a room kind the view can draw.
static func is_kind(kind: String) -> bool:
	return KINDS.has(kind) or STREET_KINDS.has(kind)


## The prop boxes of `kind` (an elite router adds the crown); empty for an unknown kind.
static func props(kind: String, elite: bool = false) -> Array:
	if not PROPS.has(kind):
		return []
	var out: Array = (PROPS[kind] as Array).duplicate()
	if elite and kind == "router":
		out.append_array(ELITE_CROWN)
	return out


## The front silhouette of `kind` rasterised to a `w` x `h` mask (1 = a prop covers the cell; row 0 on top). The shape tests
## compare these: every kind reads differently.
static func silhouette(kind: String, elite: bool = false, w: int = 14, h: int = 10) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	for b: Array in props(kind, elite):
		var x0: int = clampi(int(floorf((float(b[0]) + 0.5) * float(w))), 0, w - 1)
		var x1: int = clampi(int(ceilf((float(b[1]) + 0.5) * float(w))) - 1, 0, w - 1)
		var y0: int = clampi(int(floorf((1.0 - float(b[3])) * float(h))), 0, h - 1)
		var y1: int = clampi(int(ceilf((1.0 - float(b[2])) * float(h))) - 1, 0, h - 1)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				out[y * w + x] = 1
	return out


## The room's local frame from its derive quads: `{ok, origin (plan x, y), s (unit, along the window), t (unit, into the
## building), width, depth, z0, z1}` (z in plan units, `ground_z` added). Empty when the quads are degenerate.
static func frame_of(room: Dictionary) -> Dictionary:
	var gz: float = float(room.get("ground_z", 0.0))
	var f: Array = room["front"]
	var bk: Array = room["back"]
	var zmin := INF
	var zmax := -INF
	for p: Array in f:
		zmin = minf(zmin, float(p[2]))
		zmax = maxf(zmax, float(p[2]))
	var lo: Array = []
	for p: Array in f:
		if is_equal_approx(float(p[2]), zmin):
			lo.append(Vector2(float(p[0]), float(p[1])))
	if lo.size() < 2:
		return {}
	var a: Vector2 = lo[0]
	var b: Vector2 = lo[1]
	var width := a.distance_to(b)
	var mid := (a + b) * 0.5
	var bm := Vector2.ZERO
	for p: Array in bk:
		bm += Vector2(float(p[0]), float(p[1]))
	bm /= float(bk.size())
	var d := bm - mid
	var depth := d.length()
	if width < 0.01 or depth < 0.01 or zmax - zmin < 0.01:
		return {}
	var s := (b - a).normalized()
	var t := d / depth
	return {"origin": mid, "s": s, "t": t, "width": width, "depth": depth, "z0": zmin + gz, "z1": zmax + gz}


## The window volume the building shader cuts out of the route building's walls: `{box: Vector4(plan x0, y0, x1, y1), z: Vector2}`,
## the room grown `pad` BU toward the street (so the facade pixels are inside it).
static func volume(room: Dictionary, pad: float) -> Dictionary:
	var fr := frame_of(room)
	if fr.is_empty():
		return {}
	var o: Vector2 = fr["origin"]
	var s: Vector2 = fr["s"]
	var t: Vector2 = fr["t"]
	var hw: float = float(fr["width"]) * 0.5
	var dp: float = float(fr["depth"])
	var pts: Array[Vector2] = [o - s * hw - t * pad, o + s * hw - t * pad, o - s * hw + t * dp, o + s * hw + t * dp]
	var x0 := INF
	var y0 := INF
	var x1 := -INF
	var y1 := -INF
	for p in pts:
		x0 = minf(x0, p.x)
		y0 = minf(y0, p.y)
		x1 = maxf(x1, p.x)
		y1 = maxf(y1, p.y)
	return {"box": Vector4(x0, y0, x1, y1), "z": Vector2(float(fr["z0"]), float(fr["z1"]))}


## The interior mesh of `room` (derive dict) as a kind `kind` room of colour `col` in world space (x, z up, -y), or null when
## the kind is unknown or the quads are degenerate. `cfg` is `StreetRouteConfigData.rooms`.
## `bare` leaves its props and details out (a room whose door carries the fight's lock stands free before it).
## `ceiling` false leaves the ceiling
## out (art, the netrun street's underground rooms: seen from above grade through the cut ground).
## Art (netrun plate pass 4, the plate's lit interiors): `cfg.interior` (a Dictionary, see `interior_cfg`) turns the shell from a
## flat kind-colour fill into a lit room: a warm white back wall bright at the bottom, darker side walls and ceiling, a floor lit
## toward the window, near-black props, the kind colour in the light (the lit props, a wash on the back wall's foot) and a dark
## frame. Without it the shell is the NA-23 look.
static func build_mesh(room: Dictionary, kind: String, elite: bool, col: Color, cfg: Dictionary, ceiling: bool = true, bare: bool = false) -> ArrayMesh:
	if not is_kind(kind):
		return null
	var fr := frame_of(room)
	if fr.is_empty():
		return null
	var o: Vector2 = fr["origin"]
	var s: Vector2 = fr["s"]
	var t: Vector2 = fr["t"]
	var w: float = fr["width"]
	var d: float = fr["depth"]
	var z0: float = fr["z0"]
	var h: float = float(fr["z1"]) - z0
	var v := {"p": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "f": PackedFloat32Array(), "s": Surface.WALL}
	var wall := col * float(cfg["wall_gain"])
	wall.a = 1.0
	var floor_c := col * float(cfg["floor_gain"])
	floor_c.a = 1.0
	var ceil_c := col * float(cfg["ceil_gain"])
	ceil_c.a = 1.0
	var side_c := col * float(cfg["side_gain"])
	side_c.a = 1.0
	var prop := _rgb(cfg["prop"])
	var frame_c := _rgb(cfg["frame"]) * float(cfg["frame_gain"])
	frame_c.a = FRAME_ALPHA  # the marker the room shader scales with the zoom (`frame_k`)
	var at := func(ss: float, tt: float, vv: float) -> Vector3:
		var q: Vector2 = o + s * (ss * w) + t * (tt * d)
		return Vector3(q.x, z0 + vv * h, -q.y)
	# Each quad starts at its lower left corner seen from the window, so UV y runs up the walls and into the room on the floor.
	var inn: Dictionary = cfg.get("interior", {})
	if not inn.is_empty():
		_interior(v, at, kind, elite, col, inn, ceiling, w, h, d)
		return _commit(v)
	# Back wall (glow fades toward the top), floor, ceiling, the two side walls.
	_quad(v, at.call(-0.5, 1.0, 0.0), at.call(0.5, 1.0, 0.0), at.call(0.5, 1.0, 1.0), at.call(-0.5, 1.0, 1.0), wall, wall, wall * 0.55, wall * 0.55)
	v["s"] = Surface.FLOOR
	_quad(v, at.call(-0.5, 0.0, 0.0), at.call(0.5, 0.0, 0.0), at.call(0.5, 1.0, 0.0), at.call(-0.5, 1.0, 0.0), floor_c * 1.6, floor_c * 1.6, floor_c * 0.7, floor_c * 0.7)
	v["s"] = Surface.CEILING
	if ceiling:
		_quad(v, at.call(-0.5, 0.0, 1.0), at.call(0.5, 0.0, 1.0), at.call(0.5, 1.0, 1.0), at.call(-0.5, 1.0, 1.0), ceil_c, ceil_c, ceil_c, ceil_c)
	v["s"] = Surface.SIDE
	for sx: float in [-0.5, 0.5]:
		_quad(v, at.call(sx, 0.0, 0.0), at.call(sx, 1.0, 0.0), at.call(sx, 1.0, 1.0), at.call(sx, 0.0, 1.0), side_c * 0.8, side_c * 0.6, side_c * 0.45, side_c * 0.6)
	# In a hall deeper than a room (`prop_depth`) the things stand as near its back wall as in a room.
	var near := float(cfg.get("prop_depth", d)) / d
	for b: Array in ([] if bare or cfg.has("things") else props(kind, elite) + DETAILS):
		var c := col * 1.1 if int(b[6]) == 1 else prop
		c.a = 1.0
		v["s"] = Surface.LIT if int(b[6]) == 1 else Surface.PROP
		_box(v, at, float(b[0]), float(b[1]), float(b[2]), float(b[3]), 1.0 - (1.0 - float(b[4])) * near, 1.0 - (1.0 - float(b[5])) * near, c)
	# A hall with things of its own (`cfg.things`: [s0, s1, v0, v1, t0, t1, Surface, colour]) has them in place of its kind's.
	for b: Array in ([] if bare else cfg.get("things", [])):
		v["s"] = int(b[6])
		_box(v, at, b[0], b[1], b[2], b[3], b[4], b[5], b[7])
	# The frame round the window: four bars in the opening plane, flush with the room edges.
	var fb: float = float(cfg["frame_bu"])
	var fs: float = fb / w
	var fv: float = fb / h
	var ft: float = 0.04 / d
	v["s"] = Surface.FRAME
	_box(v, at, -0.5, 0.5, 1.0 - fv, 1.0, -ft, ft, frame_c)
	_box(v, at, -0.5, 0.5, 0.0, fv, -ft, ft, frame_c)
	_box(v, at, -0.5, -0.5 + fs, 0.0, 1.0, -ft, ft, frame_c)
	_box(v, at, 0.5 - fs, 0.5, 0.0, 1.0, -ft, ft, frame_c)
	return _commit(v)


## A window through a wall: its middle at plan x `x`, its frame in the plane plan y `y_out`, its reveal back to `y_in`, its foot at `z0`, `size` large;
## `bar` = how broad the frame is. Same axes and faces as `build_mesh`.
static func window_mesh(x: float, y_out: float, y_in: float, z0: float, size: Vector2, bar: float, cfg: Dictionary) -> ArrayMesh:
	var v := {"p": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "f": PackedFloat32Array(), "s": Surface.PROP}
	var d := y_in - y_out
	var at := func(ss: float, tt: float, vv: float) -> Vector3: return Vector3(x + ss * size.x, z0 + vv * size.y, -(y_out + tt * d))
	var dark := _rgb(cfg["prop"])
	var lit := _rgb(cfg["frame"]) * float(cfg["frame_gain"])
	lit.a = FRAME_ALPHA
	var fs := bar / size.x
	var fv := bar / size.y
	for side: Array in [[-0.5, 0.5, 1.0 - fv, 1.0], [-0.5, 0.5, 0.0, fv], [-0.5, -0.5 + fs, 0.0, 1.0], [0.5 - fs, 0.5, 0.0, 1.0]]:
		v["s"] = Surface.PROP
		_box(v, at, side[0], side[1], side[2], side[3], 0.02, 1.0, dark)
		v["s"] = Surface.FRAME
		_box(v, at, side[0], side[1], side[2], side[3], -0.02, 0.02, lit)
	return _commit(v)


static func _commit(v: Dictionary) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v["p"]
	arrays[Mesh.ARRAY_COLOR] = v["c"]
	arrays[Mesh.ARRAY_TEX_UV] = v["u"]
	arrays[Mesh.ARRAY_CUSTOM0] = v["f"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


## The lit-interior keys (all colours [r, g, b]): base (the lit wall's white), tint_k (base toward the kind colour), back
## [foot, top] (the back wall's light), wash (the kind colour's share at the back wall's foot), side [window, back], ceil, floor
## [window, back], prop (the furniture), lit_k (the lit props: the kind colour times this), frame (the frame bars' colour),
## frame_bu (their width, BU). Built from CityConfig by the caller: the kit itself holds no numbers.
static func interior_cfg(base: Color, tint_k: float, back: Vector2, wash: float, side: Vector2, ceil_k: float, floor_k: Vector2,
		prop: Color, lit_k: float, frame: Color, frame_bu: float) -> Dictionary:
	return {"base": [base.r, base.g, base.b], "tint_k": tint_k, "back": back, "wash": wash, "side": side, "ceil": ceil_k,
		"floor": floor_k, "prop": [prop.r, prop.g, prop.b], "lit_k": lit_k, "frame": [frame.r, frame.g, frame.b], "frame_bu": frame_bu}


static func _interior(v: Dictionary, at: Callable, kind: String, elite: bool, col: Color, inn: Dictionary, ceiling: bool,
		w: float, h: float, d: float) -> void:
	var lit: Color = _rgb(inn["base"]).lerp(Color(col, 1.0), float(inn["tint_k"]))
	var back: Vector2 = inn["back"]
	var side: Vector2 = inn["side"]
	var fl: Vector2 = inn["floor"]
	var foot: Color = (lit * back.x).lerp(Color(col, 1.0) * back.x, float(inn["wash"]))
	foot.a = 1.0
	var top: Color = Color(lit * back.y, 1.0)
	_quad(v, at.call(-0.5, 1.0, 0.0), at.call(0.5, 1.0, 0.0), at.call(0.5, 1.0, 1.0), at.call(-0.5, 1.0, 1.0), foot, foot, top, top)
	var fn: Color = Color(lit * fl.x, 1.0)
	var fb: Color = Color(lit * fl.y, 1.0)
	_quad(v, at.call(-0.5, 0.0, 0.0), at.call(0.5, 0.0, 0.0), at.call(0.5, 1.0, 0.0), at.call(-0.5, 1.0, 0.0), fn, fn, fb, fb)
	if ceiling:
		var cc: Color = Color(lit * float(inn["ceil"]), 1.0)
		_quad(v, at.call(-0.5, 0.0, 1.0), at.call(0.5, 0.0, 1.0), at.call(0.5, 1.0, 1.0), at.call(-0.5, 1.0, 1.0), cc, cc, cc, cc)
	var sw: Color = Color(lit * side.x, 1.0)
	var sb: Color = Color(lit * side.y, 1.0)
	for sx: float in [-0.5, 0.5]:
		_quad(v, at.call(sx, 0.0, 0.0), at.call(sx, 1.0, 0.0), at.call(sx, 1.0, 1.0), at.call(sx, 0.0, 1.0), sw, sb, Color(sb * 0.6, 1.0), Color(sw * 0.6, 1.0))
	var prop: Color = _rgb(inn["prop"])
	var led_k: float = float(inn.get("led_k", 0.0))
	var step: float = float(inn.get("led_step", 0.0))
	for b: Array in props(kind, elite):
		var c: Color = Color(col * float(inn["lit_k"]), 1.0) if int(b[6]) == 1 else prop
		_box(v, at, float(b[0]), float(b[1]), float(b[2]), float(b[3]), float(b[4]), float(b[5]), c)
		if led_k > 0.0 and step > 0.0 and int(b[6]) == 0 and float(b[3]) - float(b[2]) > LED_MIN_H:
			# netrun E9: a tall prop's LED rows on its front face, in the kind colour
			var led: Color = Color(col * led_k, 1.0)
			var s0: float = float(b[0]) + (float(b[1]) - float(b[0])) * LED_INSET
			var s1: float = float(b[1]) - (float(b[1]) - float(b[0])) * LED_INSET
			var y: float = float(b[2]) + step * 0.5
			while y + LED_H < float(b[3]):
				_box(v, at, s0, s1, y, y + LED_H, float(b[4]) - LED_PROUD, float(b[4]), led)
				y += step
	var strip_k: float = float(inn.get("strip_k", 0.0))
	if strip_k > 0.0 and ceiling:
		# netrun E9: one bright light strip along the ceiling
		_box(v, at, -STRIP_W * 0.5, STRIP_W * 0.5, 1.0 - STRIP_H, 1.0, STRIP_T.x, STRIP_T.y, Color(lit * strip_k, 1.0))
	var frame_c: Color = _rgb(inn["frame"])
	frame_c.a = FRAME_ALPHA
	var fs: float = float(inn["frame_bu"]) / w
	var fv: float = float(inn["frame_bu"]) / h
	var ft: float = 0.04 / d
	_box(v, at, -0.5, 0.5, 1.0 - fv, 1.0, -ft, ft, frame_c)
	_box(v, at, -0.5, 0.5, 0.0, fv * 0.5, -ft, ft, frame_c)
	_box(v, at, -0.5, -0.5 + fs, 0.0, 1.0, -ft, ft, frame_c)
	_box(v, at, 0.5 - fs, 0.5, 0.0, 1.0, -ft, ft, frame_c)


static func _rgb(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)


static func _quad(v: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var p: PackedVector3Array = v["p"]
	var col: PackedColorArray = v["c"]
	p.append_array(PackedVector3Array([a, b, c, a, c, d]))
	col.append_array(PackedColorArray([ca, cb, cc, ca, cc, cd]))
	v["p"] = p
	v["c"] = col
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	var u: PackedVector2Array = v["u"]
	u.append_array(PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, h), Vector2.ZERO, Vector2(w, h), Vector2(0.0, h)]))
	v["u"] = u
	var f: PackedFloat32Array = v["f"]
	for _i in 6:
		f.append_array(PackedFloat32Array([float(v["s"]), w, h, float(v.get("k", 0.0))]))
	v["f"] = f


## A box in the unit frame (`s0..s1`, `v0..v1`, `t0..t1`), all six faces one colour.
static func _box(v: Dictionary, at: Callable, s0: float, s1: float, v0: float, v1: float, t0: float, t1: float, c: Color) -> void:
	var p000: Vector3 = at.call(s0, t0, v0)
	var p100: Vector3 = at.call(s1, t0, v0)
	var p110: Vector3 = at.call(s1, t1, v0)
	var p010: Vector3 = at.call(s0, t1, v0)
	var p001: Vector3 = at.call(s0, t0, v1)
	var p101: Vector3 = at.call(s1, t0, v1)
	var p111: Vector3 = at.call(s1, t1, v1)
	var p011: Vector3 = at.call(s0, t1, v1)
	# The face's number (`CUSTOM0.w`): 0 the window side, 1 the back, 2 and 3 the sides, 4 below, 5 on top; each takes the lamp its own way.
	var faces: Array = [[p000, p100, p101, p001], [p010, p110, p111, p011], [p000, p010, p011, p001], [p100, p110, p111, p101],
		[p000, p100, p110, p010], [p001, p101, p111, p011]]
	for i in faces.size():
		var q: Array = faces[i]
		v["k"] = float(i)
		_quad(v, q[0], q[1], q[2], q[3], c, c, c, c)
	v["k"] = 0.0
