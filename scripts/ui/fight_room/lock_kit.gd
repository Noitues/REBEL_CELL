class_name LockKit
extends RefCounted
## The shapes of a room's lock (`RoomLock`), in the lock's own frame: BU, x to the right, y up from the floor, z from the back wall to the
## window. Surfaces, UV and CUSTOM0 are those of `StreetRoomKit`, so `route_room.gdshader` dresses them with the room. Pure geometry.

const STEEL := 7  ## the shader's surface: light in the vertex colour, rust and scratches on it
const BAR := 9.0  ## CUSTOM0.w of a bar's front: the store's light catches its edges (`bar_rim`)
const LEAF := 1.0  ## CUSTOM0.w of a leaf of the door
const DOOR_HALF := 0.46  ## the door's half width and its height, as `route_room.gdshader` draws it (shares of the wall)
const DOOR_TALL := 0.965
const TURNS := 72
const ALIVE := 12.0  ## CUSTOM0.w from here on: the one lit thing of a room (`RoomStory.HERO`); above it, how its corners move
## How a corner of the lit thing moves (`room_thing.gdshaderinc`, `rt_wave`): CUSTOM0.w is `ALIVE` and one of these, CUSTOM0.yz how far it goes at most.
enum Life {STILL, SHUTS, SWAYS, GROWS, GLOWS, SWAYS_AND_GLOWS, GROWS_LATER}
## The number a prop's face carries in CUSTOM0.w (`StreetRoomKit._box`): window side, top, below, the two sides.
const PROP_FACE: Array[float] = [0.0, 5.0, 4.0, 2.0, 3.0]

var _p := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _f := PackedFloat32Array()


## The mesh of everything added so far.
func commit() -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _p
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_CUSTOM0] = _f
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


## How many corners there are so far.
func count() -> int:
	return _p.size()


## Everything from corner `from` on changes sides, left for right.
func mirror(from: int) -> void:
	for i in range(from, _p.size()):
		_p[i].x = -_p[i].x
		if _f[i * 4 + 3] > ALIVE:
			_f[i * 4 + 1] = -_f[i * 4 + 1]


## The corners of the lit thing from `from` on live as `life` says: each goes as far as `by` (corner -> Vector2, BU) tells for it.
func stir(from: int, life: Life, by: Callable) -> void:
	for i in range(from, _p.size()):
		if _f[i * 4 + 3] >= ALIVE:
			var way: Vector2 = by.call(_p[i])
			_f[i * 4 + 1] = way.x
			_f[i * 4 + 2] = way.y
			_f[i * 4 + 3] = ALIVE + life


## The faces from corner `from` on that carry `mark` lie on one drawing, spread over `wide` and `high` over `foot`: UV 1 to 2 (below 1 a face has its ink rim).
func lay_over(from: int, mark: float, foot: Vector3, wide: float, high: float) -> void:
	for i in range(from, _p.size()):
		if _f[i * 4 + 3] >= mark:
			_u[i] = Vector2.ONE + Vector2((_p[i].x - foot.x) / wide + 0.5, (_p[i].y - foot.y) / high)


## What was added between corners `from` and `to` stands on the other side too, `back` further from the window and in `light` of its tone; nothing that lies on
## the floor (below `low`) or would stand further out than `front`.
func again(from: int, to: int, back: float, light: float, low: float, front: float) -> void:
	for i in range(from, to, 3):
		if maxf(_p[i].y, maxf(_p[i + 1].y, _p[i + 2].y)) < low or maxf(_p[i].z, maxf(_p[i + 1].z, _p[i + 2].z)) - back > front:
			continue
		for k: int in [i, i + 1, i + 2]:
			_p.append(Vector3(-_p[k].x, _p[k].y, _p[k].z - back))
			_c.append(Color(_c[k].r * light, _c[k].g * light, _c[k].b * light))
			_u.append(_u[k])
			_f.append_array(_f.slice(k * 4, k * 4 + 4))


## Nothing sticks out of `box`: what would is pressed flat against its side.
func keep_in(box: AABB) -> void:
	for i in _p.size():
		_p[i] = _p[i].clamp(box.position, box.end)


## Adds what is here to `mesh`, moved to `place`.
func add_to(mesh: ArrayMesh, place: Transform3D) -> void:
	_p = place * _p
	for i in _p.size():
		if _f[i * 4 + 3] > ALIVE:
			_f[i * 4 + 1] *= place.basis.x.x  # a window looks along the street or against it
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, commit().surface_get_arrays(0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


## A face from its lower left corner round; `uv` where that corner lies on a surface of `size`, `mark` the CUSTOM0.w.
func quad(q: PackedVector3Array, col: Array, surface: int, mark: float = 0.0, uv: Vector2 = Vector2.ZERO, size: Vector2 = Vector2.ZERO) -> void:
	var w := q[0].distance_to(q[1])
	var h := q[0].distance_to(q[3])
	var s := size if size != Vector2.ZERO else Vector2(w, h)
	var us: Array[Vector2] = [uv, uv + Vector2(w, 0.0), uv + Vector2(w, h), uv + Vector2(0.0, h)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_p.append(q[i])
		_c.append(col[i])
		_u.append(us[i])
		_f.append_array(PackedFloat32Array([float(surface), s.x, s.y, mark]))


## A steel box: lit on top, dark below. `front` = the CUSTOM0.w of its front.
func box(at: Vector3, size: Vector3, tone: Color, surface: int = STEEL, front: float = 0.0) -> void:
	var a := at - size * 0.5
	var b := at + size * 0.5
	var v := func(x: int, y: int, z: int) -> Vector3: return Vector3(b.x if x else a.x, b.y if y else a.y, b.z if z else a.z)
	var faces: Array = [[[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1], 1.0], [[0, 1, 1], [1, 1, 1], [1, 1, 0], [0, 1, 0], 1.9],
		[[0, 0, 0], [1, 0, 0], [1, 0, 1], [0, 0, 1], 0.3], [[0, 0, 0], [0, 0, 1], [0, 1, 1], [0, 1, 0], 0.6], [[1, 0, 1], [1, 0, 0], [1, 1, 0], [1, 1, 1], 0.6]]
	for n in faces.size():
		var f: Array = faces[n]
		var q := PackedVector3Array()
		for i in 4:
			q.append(v.call(f[i][0], f[i][1], f[i][2]))
		var k: float = f[4] if surface == STEEL else 1.0
		var c := Color(tone.r * k, tone.g * k, tone.b * k)
		quad(q, [c, c, c, c], surface, PROP_FACE[n] if surface != STEEL else (front if n == 0 else 0.0))


## Half of a flat ring round `mid` (`side` -1 left, 1 right) from `r0` to `r1`, its front at `z`, thick to the wall. `lit` = its tones follow
## the lamp above it in three hard steps; false = one flat tone.
func half_ring(mid: Vector3, side: float, r0: float, r1: float, z: float, tone: Color, lit: bool) -> void:
	var n := TURNS / 2
	for i in n:
		var a0 := PI * 0.5 - side * PI * float(i) / n
		var a1 := PI * 0.5 - side * PI * float(i + 1) / n
		var up := sin((a0 + a1) * 0.5)
		var k := 1.0 if not lit else (1.9 if up > 0.55 else (1.0 if up > -0.35 else 0.5))
		var c := Color(tone.r * k, tone.g * k, tone.b * k)
		var d0 := Vector3(cos(a0), sin(a0), 0.0)
		var d1 := Vector3(cos(a1), sin(a1), 0.0)
		var front := mid + Vector3(0.0, 0.0, z)
		quad(PackedVector3Array([front + d0 * r0, front + d1 * r0, front + d1 * r1, front + d0 * r1]), [c, c, c, c], STEEL, 0.0, Vector2(float(i) * 0.05, 0.0))
		var rim := Color(c.r * 0.35, c.g * 0.35, c.b * 0.35)
		quad(PackedVector3Array([front + d0 * r1, front + d1 * r1, mid + d1 * r1, mid + d0 * r1]), [rim, rim, rim, rim], STEEL)
