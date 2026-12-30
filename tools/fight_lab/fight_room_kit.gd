class_name FightRoomKit
extends RefCounted
## Builds one low-poly mesh for the fight's room (docs/storyboards/transitions/group_fight.md): boxes, plates and rings with flat faces,
## big faces cut into crooked triangles. Paint is the vertex colour; alpha 0.3 makes it a lamp (fight_room_surface.gdshader). Lab only.

const LAMP := 0.3

var _tool := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 5) -> void:
	_rng.seed = seed_value
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## The mesh of everything put in so far.
func commit() -> ArrayMesh:
	return _tool.commit()


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, jitter: float) -> void:
	var n := (b - a).cross(c - a).normalized()
	var k := 1.0 + _rng.randf_range(-jitter, jitter)
	for p: Vector3 in [a, c, b]:
		_tool.set_color(Color(col.r * k, col.g * k, col.b * k, col.a))
		_tool.set_normal(n)
		_tool.add_vertex(p)


## A face a, b, c, d (counter-clockwise seen from its front), cut into `nx` by `ny` crooked pairs of triangles.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, nx: int = 1, ny: int = 1, jitter: float = 0.09) -> void:
	var grid: Array = []
	for y in range(ny + 1):
		var row: Array[Vector3] = []
		for x in range(nx + 1):
			var u := float(x) / nx
			var v := float(y) / ny
			if x > 0 and x < nx:
				u += _rng.randf_range(-0.28, 0.28) / nx
			if y > 0 and y < ny:
				v += _rng.randf_range(-0.28, 0.28) / ny
			row.append(a.lerp(b, u).lerp(d.lerp(c, u), v))
		grid.append(row)
	for y in range(ny):
		for x in range(nx):
			var p: Vector3 = grid[y][x]
			var q: Vector3 = grid[y][x + 1]
			var r: Vector3 = grid[y + 1][x + 1]
			var s: Vector3 = grid[y + 1][x]
			if _rng.randf() < 0.5:
				_tri(p, q, r, col, jitter)
				_tri(p, r, s, col, jitter)
			else:
				_tri(p, q, s, col, jitter)
				_tri(q, r, s, col, jitter)


## A box of `size` round `at`, turned by `turn`.
func box(at: Vector3, size: Vector3, col: Color, turn: Basis = Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x * h.x, y * h.y, z * h.z)
	face(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), col)
	face(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), col)
	face(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), col)
	face(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), col)
	face(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), col)
	face(p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1), col)


## A ring in the plane of `put` (its z looks at us): from radius `r0` to `r1`, from z `z0` (back) to `z1` (front), over the angles `from` to `to`.
func ring(put: Transform3D, r0: float, r1: float, z0: float, z1: float, col: Color, sides: int = 48, from: float = 0.0, to: float = TAU) -> void:
	for i in range(sides):
		var a := lerpf(from, to, float(i) / sides)
		var b := lerpf(from, to, float(i + 1) / sides)
		var at := func(r: float, t: float, z: float) -> Vector3: return put * Vector3(cos(t) * r, sin(t) * r, z)
		face(at.call(r0, a, z1), at.call(r1, a, z1), at.call(r1, b, z1), at.call(r0, b, z1), col, 1, 1, 0.05)
		face(at.call(r1, a, z1), at.call(r1, a, z0), at.call(r1, b, z0), at.call(r1, b, z1), col * Color(0.8, 0.8, 0.8, 1.0), 1, 1, 0.05)
		if r0 > 0.0:
			face(at.call(r0, b, z1), at.call(r0, b, z0), at.call(r0, a, z0), at.call(r0, a, z1), col * Color(0.7, 0.7, 0.7, 1.0), 1, 1, 0.05)


## A pipe or cable along `way`, `thick` across, with `sides` sides.
func pipe(way: PackedVector3Array, thick: float, col: Color, sides: int = 6) -> void:
	for i in range(way.size() - 1):
		var d := (way[i + 1] - way[i]).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := d.cross(u)
		for k in range(sides):
			var a := TAU * k / sides
			var b := TAU * (k + 1) / sides
			var oa := (u * cos(a) + v * sin(a)) * thick * 0.5
			var ob := (u * cos(b) + v * sin(b)) * thick * 0.5
			face(way[i] + ob, way[i] + oa, way[i + 1] + oa, way[i + 1] + ob, col, 1, 1, 0.12)


## The points of a cable that hangs or lies from `a` over `b` to `c`.
static func bow(a: Vector3, b: Vector3, c: Vector3, n: int = 9) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(n + 1):
		var t := float(i) / n
		out.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return out
