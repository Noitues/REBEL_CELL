class_name RaidBoardParts
extends RefCounted
## Builds the raid board's small models from flat cut shapes with ink edges. A model carries its map symbol as a light:
## `sign()` cuts it from the very outline RaidBoardGlyphs draws on the map, so symbol and model never drift apart.
## Lengths are shares of the model's height; y is up, z towards the viewer.

## What a part's colour means to raid_body.gdshader, by its alpha.
const PAINT := 1.0
const LAMP := 0.0
const SIGN := 0.25
const SIGN_DIM := 0.5
const SIGN_CORE := 0.75
## A sharp corner moves out at most 1 / this as far as its sides do.
const MITER := 0.4

var _st := SurfaceTool.new()
var _h: float


## A model `height` world units high.
func _init(height: float) -> void:
	_h = height
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func commit() -> ArrayMesh:
	return _st.commit()


static func ring(sides: int, r: float, turn: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.append(Vector2.UP.rotated(TAU * i / sides + turn) * r)
	return out


## The outline of unit `kind`'s symbol, `r` in radius, y up.
static func symbol(kind: String, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in RaidBoardGlyphs.unit_shape(kind, Vector2.ZERO, r):
		out.append(Vector2(p.x, -p.y))
	return out


func _vert(p: Vector3, n: Vector3, out: Vector3, put: Transform3D, color: Color) -> void:
	_st.set_color(color)
	_st.set_normal((put.basis * n).normalized())
	var o := put.basis * out
	_st.set_uv(Vector2(o.x, o.y))
	_st.set_uv2(Vector2(o.z, 0))
	_st.add_vertex(put * p * _h)


func _wall(a: Vector2, b: Vector2, oa: Vector2, ob: Vector2, z: float, put: Transform3D, color: Color, inward: bool = false) -> void:
	var n2 := (b - a).orthogonal().normalized()
	if n2.dot((oa + ob) * (-1.0 if inward else 1.0)) < 0.0:
		n2 = -n2
	var n := Vector3(n2.x, n2.y, 0)
	var q := [[Vector3(a.x, a.y, z), Vector3(oa.x, oa.y, 1)], [Vector3(b.x, b.y, z), Vector3(ob.x, ob.y, 1)], [Vector3(b.x, b.y, -z), Vector3(ob.x, ob.y, -1)], [Vector3(a.x, a.y, -z), Vector3(oa.x, oa.y, -1)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_vert(q[i][0], n, q[i][1], put, color)


## A plate cut along `poly`, `deep` thick, at `put`.
func plate(poly: PackedVector2Array, deep: float, put: Transform3D, color: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	for i in tris:
		var o := (poly[i] - mid).normalized() * 1.3
		_vert(Vector3(poly[i].x, poly[i].y, deep * 0.5), Vector3.BACK, Vector3(o.x, o.y, 0), put, color)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		_wall(poly[i], poly[j], (poly[i] - mid).normalized(), (poly[j] - mid).normalized(), deep * 0.5, put, color)


## A band along `poly`, from `outer` outside its line to `inner` (both shares of the height; less than 0 = inside it).
func band(poly: PackedVector2Array, outer: float, inner: float, deep: float, put: Transform3D, color: Color) -> void:
	var o := grown(poly, outer)
	var n := grown(poly, inner)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		var q := [o[i], o[j], n[j], n[i]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			var v: Vector2 = q[k]
			var out := v.normalized() * (1.0 if k < 2 else 0.0)
			_vert(Vector3(v.x, v.y, deep * 0.5), Vector3.BACK, Vector3(out.x, out.y, 0), put, color)
		_wall(o[i], o[j], o[i].normalized(), o[j].normalized(), deep * 0.5, put, color)
		_wall(n[i], n[j], n[i].normalized() * 0.01, n[j].normalized() * 0.01, deep * 0.5, put, color, true)


## `poly` with its line moved out by `by` (in when it is less than 0), corner by corner.
static func grown(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	var out := PackedVector2Array()
	for i in poly.size():
		var a := (poly[i] - poly[i - 1]).normalized().orthogonal() * turn
		var b := (poly[(i + 1) % poly.size()] - poly[i]).normalized().orthogonal() * turn
		var n := (a + b).normalized()
		out.append(poly[i] + n * by / maxf(MITER, n.dot(a)))
	return out


## A box round `at`, `size` big, turned by `turn` (radians).
func box(at: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var s := size * 0.5
	var poly := PackedVector2Array([Vector2(-s.x, -s.y), Vector2(s.x, -s.y), Vector2(s.x, s.y), Vector2(-s.x, s.y)])
	var put := Transform3D(Basis.from_euler(turn), at)
	plate(poly, size.z, put, color)


## The symbol of unit `kind` as the light it wears. `lean` turns it to the camera. A bike's is its two wheels.
func sign(kind: String, r: float, at: Vector3, lean: float, housing: Color) -> void:
	if kind != "BIKE":
		light(symbol(kind, r), at, lean, housing)
		return
	for side: float in [-1.0, 1.0]:
		light(ring(26, r * RaidBoardGlyphs.WHEEL_R), at + Vector3(side * r * RaidBoardGlyphs.WHEEL_AT, 0, side * 0.004), lean, housing, false)


## Any outline as a light: a dark housing (solid, or an open band), the lit face, its rim and the bright line on it.
func light(poly: PackedVector2Array, at: Vector3, lean: float, housing: Color, filled: bool = true) -> void:
	var b := Basis(Vector3.RIGHT, lean)
	var put := func(z: float) -> Transform3D: return Transform3D(b, at + b * Vector3(0, 0, z))
	if filled:
		plate(grown(poly, 0.05), 0.08, put.call(-0.03), housing)
		plate(poly, 0.02, put.call(0.02), Color(Palette.STICKER_DIE_CUT, SIGN_DIM))
	else:
		band(poly, 0.05, -0.13, 0.1, put.call(-0.04), housing)
	band(poly, 0.012, -0.075, 0.03, put.call(0.035), Color(Palette.STICKER_DIE_CUT, SIGN))
	band(poly, -0.018, -0.045, 0.03, put.call(0.055), Color(Palette.STICKER_DIE_CUT, SIGN_CORE))


## The two shaders a model wears: its cel colours and, behind it, its ink. `order` = when it is drawn.
static func skin(height: float, order: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardFigures.BODY
	var edge := ShaderMaterial.new()
	edge.shader = RaidBoardFigures.INK
	edge.set_shader_parameter(&"width", height * 0.028)
	mat.render_priority = order + 1
	edge.render_priority = order
	mat.next_pass = edge
	return mat
