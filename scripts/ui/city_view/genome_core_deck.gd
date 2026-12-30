class_name GenomeCoreDeck
extends RefCounted
## What stands on and at the plinth of THE GENOME CORE: stairs up beside each gate, a wall round the rim, a stepped middle, lamps and parked cars. One mesh in
## metres, its origin the middle of the plinth's top. The vertex colour is a piece's own; alpha 0: it burns with the lowest power. Pure geometry.

const STONE := Color(0.2, 0.235, 0.25)
const METAL := Color(0.05, 0.058, 0.07)
const GLASS := Color(0.02, 0.03, 0.04)
const PAINT: Array[Color] = [Color(0.16, 0.17, 0.19), Color(0.3, 0.32, 0.33), Color(0.05, 0.09, 0.12), Color(0.22, 0.05, 0.06)]
const LAMP := Color(1, 1, 1, 0)
const TAIL := Color(1.0, 0.08, 0.05, 0)

## The parking places that are taken, of twelve along each of two sides.
const TAKEN: Array[int] = [0, 1, 3, 4, 5, 8, 10, 13, 14, 16, 17, 20, 21, 22]

var _out := SurfaceTool.new()


## The mesh for `look`; the lamps stand at `lamps` (metres from the middle).
static func mesh(look: GenomeCoreLookData, lamps: PackedVector2Array) -> ArrayMesh:
	var d := GenomeCoreDeck.new()
	d._out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := look.wide * look.plinth.x * 0.5
	for turn in 4:
		var b := Basis(Vector3.UP, turn * PI * 0.5)
		d._box(b, Vector3(0, look.rim.y * 0.5, half - look.rim.x * 0.5), Vector3(half * 2.0, look.rim.y, look.rim.x), STONE)
		for side: float in [-1.0, 1.0]:
			d._stairs(b, side * look.stairs_at, half, look)
	for i in look.dais_steps:
		var high := look.dais_step.y * (i + 1)
		var wide := look.dais - look.dais_step.x * i * 2.0
		d._box(Basis.IDENTITY, Vector3(0, high * 0.5, 0), Vector3(wide, high, wide), STONE)
	for p in lamps:
		d._box(Basis.IDENTITY, Vector3(p.x, look.lamp_high * 0.5, p.y), Vector3(0.7, look.lamp_high, 0.7), METAL)
		d._box(Basis.IDENTITY, Vector3(p.x, look.lamp_high, p.y), Vector3(4.6, 0.8, 4.6), LAMP)
	for i in TAKEN:
		d._car(Vector3((i % 12 - 5.5) * look.bay.x, 0, look.bay.y * (1.0 if i < 12 else -1.0)), PAINT[i * 7 % 4], i % 3 == 0)
	return d._out.commit()


func _stairs(b: Basis, x: float, half: float, look: GenomeCoreLookData) -> void:
	var n := look.stairs
	var rise := look.plinth.y / n
	for i in n:
		var high := rise * (n - i)
		_box(b, Vector3(x, high * 0.5 - look.plinth.y, half + (i + 0.5) * rise * 1.3), Vector3(look.stairs_wide, high, rise * 1.3), STONE)
	for side: float in [-0.5, 0.5]:  # a light at the foot of each cheek
		_box(b, Vector3(x + side * look.stairs_wide, 1.6 - look.plinth.y, half + n * rise * 1.3), Vector3(1.2, 3.2, 1.2), LAMP)


func _car(at: Vector3, paint: Color, turned: bool) -> void:
	var b := Basis(Vector3.UP, PI if turned else 0.0)
	_box(b, b.inverse() * at + Vector3(0, 0.75, 0), Vector3(1.9, 0.8, 4.6), paint)
	_box(b, b.inverse() * at + Vector3(0, 1.45, 0.3), Vector3(1.6, 0.65, 2.3), GLASS)
	for x: float in [-0.65, 0.65]:
		_box(b, b.inverse() * at + Vector3(x, 0.85, 2.32), Vector3(0.45, 0.22, 0.06), TAIL)


func _box(b: Basis, at: Vector3, size: Vector3, colour: Color) -> void:
	for f in 6:
		var n := Vector3.ZERO
		n[f / 2] = 1.0 if f % 2 else -1.0
		if n.y < 0.0:
			continue  # nobody looks from below
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		_out.set_normal(b * n)
		_out.set_color(colour)
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_out.add_vertex(b * (at + (n + u * c.x + v * c.y) * size * 0.5))
