class_name TheirHqBuild
extends RefCounted
## Faces, boxes, beams and cables for their tower and its avenue (`GenomeCoreMesher`, `TheirAvenueMesher`), in metres in the tower's own
## frame: z runs from its front down the avenue, x to the right as one looks at the gate from the street. Pure geometry.
##
## Vertex data (`their_hq.gdshader`): UV = metres along the face and up; UV2 = part (`Part`), seed; CUSTOM0 = the face's length and height,
## storey (0 to 4; -1 the tower outside its storeys; -2 the avenue), metres up of its lower edge; CUSTOM1 = the middle of its house (x, z),
## the house's height; COLOR = its own colour (lamps, tubes) or tone.

enum Part { WALL, METAL, BOARD, LAMP, BANNER, GATE, BAND, CREST, VENT, SHOP, ROOF, SIGN }

const TOWER := -1
const AVENUE := -2

var metre := 0.1
## What the next faces belong to.
var storey := TOWER
var middle := Vector3.ZERO
var seed_of := 0.0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()


func _init(p_metre: float) -> void:
	metre = p_metre


## Everything built so far as one mesh.
func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _c0
	a[Mesh.ARRAY_CUSTOM1] = _c1
	var kind := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (kind << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (kind << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return out


## A face from corner `at` along `along` and up `up` (both with their lengths).
func face(at: Vector3, along: Vector3, up: Vector3, part: Part, tint := Palette.NO_TINT) -> void:
	var size := Vector2(along.length(), up.length())
	var normal := along.cross(up).normalized()
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		_point(at + along * q.x + up * q.y, normal, q * size, part, size, at.y, tint)


## A triangle; its UV are metres from `a`.
func facet(a: Vector3, b: Vector3, c: Vector3, part: Part, tint := Palette.NO_TINT) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var x := (b - a).normalized()
	var y := normal.cross(x)
	var size := Vector2((b - a).length(), absf((c - a).dot(y)))
	for p: Vector3 in [a, b, c]:
		_point(p, normal, Vector2((p - a).dot(x), (p - a).dot(y)), part, size, a.y, tint)


## A box about (x, z), `half` wide each way, from `low` to `up`; `sides` and `top` are the parts of its faces. `turn`: round its middle.
func box(at: Vector2, half: Vector2, low: float, up: float, sides := Part.METAL, top := Part.METAL, tint := Palette.NO_TINT, turn := 0.0) -> void:
	var r := Vector2(half.x, 0).rotated(turn)
	var f := Vector2(0, half.y).rotated(turn)
	var x := Vector3(r.x, 0, r.y)
	var z := Vector3(f.x, 0, f.y)
	var m := Vector3(at.x, low, at.y)
	var y := Vector3(0, up - low, 0)
	face(m - x + z, x * 2.0, y, sides, tint)
	face(m + x + z, z * -2.0, y, sides, tint)
	face(m + x - z, x * -2.0, y, sides, tint)
	face(m - x - z, z * 2.0, y, sides, tint)
	face(m - x + z + y, x * 2.0, z * -2.0, top, tint)
	face(m - x - z, x * 2.0, z * 2.0, Part.METAL, tint)


## A beam of four sides from `a` to `b`, `thick` metres.
func beam(a: Vector3, b: Vector3, thick: float, part := Part.METAL, tint := Palette.NO_TINT) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * thick * 0.5
	var over := side.cross(way).normalized() * thick * 0.5
	for k in 4:
		var p: Vector3 = [side + over, -side + over, -side - over, side - over][k]
		var q: Vector3 = [-side + over, -side - over, side - over, side + over][k]
		face(a + p, q - p, b - a, part, tint)


## A cable that hangs `sag` metres through between `a` and `b`.
func cable(a: Vector3, b: Vector3, sag: float, thick: float, links := 8) -> void:
	var before := a
	for i in range(1, links + 1):
		var s := float(i) / links
		var p := a.lerp(b, s) - Vector3(0, sag * 4.0 * s * (1.0 - s), 0)
		beam(before, p, thick)
		before = p


## A wedge that leans on a wall: `half` wide at x, from `near` (its foot) to `wall` (metres down the avenue), `high` at the wall.
func wedge(x: float, half: float, wall: float, near: float, low: float, high: float) -> void:
	var a := Vector3(x - half, low, near)
	var b := Vector3(x + half, low, near)
	var c := Vector3(x + half, high, wall)
	var d := Vector3(x - half, high, wall)
	face(a, b - a, d - a, Part.WALL)
	facet(b, Vector3(x + half, low, wall), c, Part.WALL)
	facet(Vector3(x - half, low, wall), a, d, Part.WALL)


## An even number from 0 to 1 for `n`, always the same.
static func luck(n: int) -> float:
	return RaidBoardEffects.luck(n)


func _point(at: Vector3, normal: Vector3, uv: Vector2, part: Part, size: Vector2, low: float, tint: Color) -> void:
	_v.append(at * metre)
	_n.append(normal)
	_c.append(tint)
	_uv.append(uv)
	_uv2.append(Vector2(part, seed_of))
	_c0.append_array(PackedFloat32Array([size.x, size.y, storey, low]))
	_c1.append_array(PackedFloat32Array([middle.x * metre, middle.z * metre, middle.y, 0.0]))
