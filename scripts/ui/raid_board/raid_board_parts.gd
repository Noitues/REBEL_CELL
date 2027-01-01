class_name RaidBoardParts
extends RefCounted
## Builds the raid board's street pieces (signs, cars, barricades) from flat cut shapes with ink edges, and gives them and
## the units (RaidBoardFigures) the cel skin they share.
## Lengths are shares of the model's height; y is up, z towards the viewer.

## What a part's colour means to raid_body.gdshader, by its alpha.
const PAINT := 1.0
const LAMP := 0.0
const SIGN := 0.25
const SIGN_DIM := 0.5
const SIGN_CORE := 0.75
## A sharp corner moves out at most 1 / this as far as its sides do.
const MITER := 0.4
## A side that is no edge is this far off; sides of round cuts are shorter than SHORT and get no ink.
const NOT_NEAR := 1000.0
const SHORT := 0.16
## Half an ink line along an edge, and the one round the whole (world units).
const LINE := 0.032
const ROUND := 0.075
## A lit outline on the map is so many times as wide.
const LIT_EDGE := 2.6

var _st := SurfaceTool.new()
var _h: float


## A model `height` world units high.
func _init(height: float) -> void:
	_h = height
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)


func commit() -> ArrayMesh:
	return _st.commit()


static func ring(sides: int, r: float, turn: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.append(Vector2.UP.rotated(TAU * i / sides + turn) * r)
	return out


## A triangle: `far[i]` is true where its side opposite corner `i` is an edge that is inked. Corners are [place, way out].
func _tri(corners: Array, hard: Array[bool], n: Vector3, put: Transform3D, color: Color) -> void:
	for i in 3:
		var p: Vector3 = corners[i][0]
		var far := Color(NOT_NEAR, NOT_NEAR, NOT_NEAR, 1.0)
		for k in 3:
			if hard[k]:
				var a: Vector3 = corners[(k + 1) % 3][0]
				var b: Vector3 = corners[(k + 2) % 3][0]
				far[k] = p.distance_to(Geometry3D.get_closest_point_to_segment_uncapped(p, a, b)) * _h if i == k else 0.0
		_st.set_color(color)
		_st.set_normal((put.basis * n).normalized())
		var o: Vector3 = put.basis * (corners[i][1] as Vector3)
		_st.set_uv(Vector2(o.x, o.y))
		_st.set_uv2(Vector2(o.z, 0))
		_st.set_custom(0, far)
		_st.add_vertex(put * p * _h)


func _quad(q: Array, sides: Array[bool], n: Vector3, put: Transform3D, color: Color) -> void:
	_tri([q[0], q[1], q[2]], [sides[1], false, sides[0]], n, put, color)
	_tri([q[0], q[2], q[3]], [sides[2], sides[3], false], n, put, color)


func _wall(a: Vector2, b: Vector2, oa: Vector2, ob: Vector2, z: float, put: Transform3D, color: Color, inward: bool = false) -> void:
	var n2 := (b - a).orthogonal().normalized()
	if n2.dot((oa + ob) * (-1.0 if inward else 1.0)) < 0.0:
		n2 = -n2
	_quad([[Vector3(a.x, a.y, z), Vector3(oa.x, oa.y, 1)], [Vector3(b.x, b.y, z), Vector3(ob.x, ob.y, 1)], [Vector3(b.x, b.y, -z), Vector3(ob.x, ob.y, -1)], [Vector3(a.x, a.y, -z), Vector3(oa.x, oa.y, -1)]],
		[true, a.distance_to(b) > SHORT, true, a.distance_to(b) > SHORT], Vector3(n2.x, n2.y, 0), put, color)


## A plate cut along `poly`, `deep` thick, at `put`.
func plate(poly: PackedVector2Array, deep: float, put: Transform3D, color: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(poly)
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	for t in range(0, tris.size(), 3):
		var q := []
		var hard: Array[bool] = []
		for k in 3:
			var at := poly[tris[t + k]]
			var o := (at - mid).normalized() * 1.3
			q.append([Vector3(at.x, at.y, deep * 0.5), Vector3(o.x, o.y, 0)])
			var gap := absi(tris[t + (k + 1) % 3] - tris[t + (k + 2) % 3])
			hard.append(gap == 1 or gap == poly.size() - 1)
		_tri(q, hard, Vector3.BACK, put, color)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		_wall(poly[i], poly[j], (poly[i] - mid).normalized(), (poly[j] - mid).normalized(), deep * 0.5, put, color)


## A band along `poly`, from `outer` outside its line to `inner` (both shares of the height; less than 0 = inside it).
func band(poly: PackedVector2Array, outer: float, inner: float, deep: float, put: Transform3D, color: Color) -> void:
	var o := grown(poly, outer)
	var n := grown(poly, inner)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		var q := []
		for v: Vector2 in [o[i], o[j], n[j], n[i]]:
			var out := v.normalized() * (1.0 if q.size() < 2 else 0.0)
			q.append([Vector3(v.x, v.y, deep * 0.5), Vector3(out.x, out.y, 0)])
		_quad(q, [true, false, true, false], Vector3.BACK, put, color)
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


## A thin sheet with corners `q` in order; `inked[i]`: its side from corner i to the next is an edge. `over` = the way up out of it.
func sheet(q: PackedVector3Array, inked: Array[bool], over: Vector3, color: Color) -> void:
	var corners: Array = []
	for p in q:
		corners.append([p, Vector3.ZERO])
	_quad(corners, inked, over, Transform3D.IDENTITY, color)


## The two shaders a model wears: its worn paint and its ink. `height` = how many world units a length of 1 on it is; `scaled` when its
## node is that big and its mesh is 1. `order` = when it is drawn.
## A thing of `skin` has a lit outline in `color` on the map (`near` 0), behind all of its own lines; it is gone as the camera comes down (1). `size`: how
## large the thing is (world units), so that no part of it is before another's outline.
static func light_edge(mat: ShaderMaterial, color: Color, near: float, width: float, size: float) -> void:
	var ink := mat.next_pass as ShaderMaterial
	var lit := ink.next_pass as ShaderMaterial
	if lit == null:
		lit = ink.duplicate()
		lit.render_priority = ink.render_priority - 1
		lit.set_shader_parameter(&"back", size)
		ink.next_pass = lit
	lit.set_shader_parameter(&"ink", color)
	lit.set_shader_parameter(&"width", width * LIT_EDGE)
	lit.set_shader_parameter(&"seen", 1.0 - smoothstep(0.1, 0.5, near))


static func skin(height: float, order: int, scaled: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardFigures.BODY
	mat.set_shader_parameter(&"high", 1.0 if scaled else height)
	mat.set_shader_parameter(&"line", LINE / height)
	var edge := ShaderMaterial.new()
	edge.shader = RaidBoardFigures.INK
	edge.set_shader_parameter(&"width", ROUND / (height if scaled else 1.0))
	edge.set_shader_parameter(&"back", ROUND * 2.0)
	mat.render_priority = order + 1
	edge.render_priority = order
	mat.next_pass = edge
	return mat
