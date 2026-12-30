class_name OurHouseMesher
extends RefCounted
## Builds the flat faces of our house (`OurHouse`): walls, boxes, bars and rings, in metres. Vertex data as `StreetRoomKit` has it, so that
## `route_room.gdshader` dresses them: UV = place on the face, CUSTOM0 = what it is, the face's width and height, which side of a box. All
## lengths of the data are divided by `unit` (metres in one of the shader's units). COLOR = its own light.

var unit := 1.0
var _p := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _f := PackedFloat32Array()


func _init(p_unit: float = 1.0) -> void:
	unit = p_unit


## All faces so far as a mesh.
func commit() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _p
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_CUSTOM0] = _f
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## A face from its lower left corner `o` along `right` and `up`. `part` = the piece of it that is there (shares of its width and height): the
## pieces round a window share one pattern.
func face(o: Vector3, right: Vector3, up: Vector3, what: int, col: Color, side: float = 0.0, part: Rect2 = Rect2(0, 0, 1, 1)) -> void:
	var size := Vector2(right.length(), up.length()) / unit
	var a := part.position
	var b := part.end
	for q: Vector2 in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
		_p.append(o + right * q.x + up * q.y)
		_c.append(col)
		_uv.append(q * size)
		_f.append_array(PackedFloat32Array([what, size.x, size.y, side]))


## The same face with a hole `hole` (shares) in it.
func face_with_hole(o: Vector3, right: Vector3, up: Vector3, what: int, col: Color, hole: Rect2) -> void:
	face(o, right, up, what, col, 0.0, Rect2(0, 0, hole.position.x, 1))
	face(o, right, up, what, col, 0.0, Rect2(hole.end.x, 0, 1.0 - hole.end.x, 1))
	face(o, right, up, what, col, 0.0, Rect2(hole.position.x, 0, hole.size.x, hole.position.y))
	face(o, right, up, what, col, 0.0, Rect2(hole.position.x, hole.end.y, hole.size.x, 1.0 - hole.end.y))


## A box from corner `lo` to corner `hi`, turned by `turn` round its middle.
func box(lo: Vector3, hi: Vector3, what: int, col: Color, turn: Basis = Basis.IDENTITY) -> void:
	var mid := (lo + hi) * 0.5
	var s := hi - lo
	var x := turn.x * s.x
	var y := turn.y * s.y
	var z := turn.z * s.z
	var c := mid - (x + y + z) * 0.5
	face(c + z, x, y, what, col, 0.0)
	face(c + x, -x, y, what, col, 1.0)
	face(c, z, y, what, col, 2.0)
	face(c + x + z, -z, y, what, col, 3.0)
	face(c, x, z, what, col, 4.0)
	face(c + y + z, x, -z, what, col, 5.0)


## A flat ring round `mid` that looks along z: from radius `r0` to `r1`, its face `deep` in front of the wall it lies on.
func ring(mid: Vector3, r0: float, r1: float, deep: float, what: int, col: Color, sides: int = 48) -> void:
	for i in sides:
		var a := Vector2.from_angle(TAU * i / sides)
		var b := Vector2.from_angle(TAU * (i + 1) / sides)
		var wide := (b - a) * r1
		var tall := TAU / sides
		for q: Array in [[a * r0, a * r1, b * r1, b * r0, 0.0], [a * r1, a * r1, b * r1, b * r1, 2.0]]:
			var z := [deep, deep, deep, deep] if q[4] == 0.0 else [deep, 0.0, 0.0, deep]
			var k: Array[Vector3] = []
			for n in 4:
				k.append(mid + Vector3(q[n].x, q[n].y, z[n]))
			var size := Vector2(maxf(r1 - r0, 0.01), wide.length()) / unit
			for n: int in [0, 1, 2, 0, 2, 3]:
				_p.append(k[n])
				_c.append(col)
				_uv.append(Vector2(0.0 if n == 0 or n == 3 else size.x, i * tall * r1 / unit + (0.0 if n < 2 else size.y)))
				_f.append_array(PackedFloat32Array([what, size.x, 100.0, q[4]]))


## A bar `thick` across along the points of `way` (a pipe, a cable).
func bar(way: PackedVector3Array, thick: float, what: int, col: Color) -> void:
	for i in way.size() - 1:
		var d := way[i + 1] - way[i]
		var u := d.cross(Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * thick
		var v := d.cross(u).normalized() * thick
		var o := way[i] - (u + v) * 0.5
		face(o, u, d, what, col, 2.0)
		face(o + u, v, d, what, col, 3.0)
		face(o + u + v, -u, d, what, col, 5.0)
		face(o + v, -v, d, what, col, 1.0)
