class_name CityViewTower
extends MeshInstance3D
## Their HQ as a building over the whole city: a foot with a gate, five storeys that grow narrower, each with a bar of light for one power of
## their boss, a mast. UV = metres along a wall and up; UV2 = the storey (0 the foot, 6 the mast), 1 on a roof; CUSTOM0 = the wall's length and height.

const BARS := 5
const SHADER := preload("res://shaders/city_view/city_view_tower.gdshader")

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedFloat32Array()
var _mat := ShaderMaterial.new()


func _init(look: CityViewLookData) -> void:
	name = "Tower"
	var size := look.tower_size
	var foot := size.y * 0.16
	var step := (size.y - foot) / float(BARS)
	_box(size.x * 1.25, 0.0, foot, 0)
	for i in BARS:
		_box(size.x * lerpf(1.0, 0.58, float(i) / (BARS - 1)), foot + i * step, foot + (i + 1) * step, i + 1)
	_box(size.x * 0.09, size.y, size.y * 1.16, BARS + 1)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh = m
	scale = Vector3.ONE * look.metre
	_mat.shader = SHADER
	material_override = _mat
	show_state([true, true, true, true, true], 0.0)


## Which bars are lit, from the foot up, and how far the gate is open (0 to 1).
func show_state(bars: Array[bool], gate: float) -> void:
	var lit := PackedFloat32Array()
	for i in BARS:
		lit.append(1.0 if i < bars.size() and bars[i] else 0.0)
	_mat.set_shader_parameter(&"bars", lit)
	_mat.set_shader_parameter(&"gate", gate)


func _box(wide: float, low: float, up: float, storey: int) -> void:
	var h := wide * 0.5
	var c := [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]
	for k in 4:
		var a: Vector2 = c[k]
		var b: Vector2 = c[(k + 1) % 4]
		var out := (a + b).normalized()
		for q: Array in [[a, low, 0.0], [b, low, wide], [b, up, wide], [a, low, 0.0], [b, up, wide], [a, up, 0.0]]:
			_vertex(q[0], q[1], Vector3(out.x, 0, out.y), Vector2(q[2], float(q[1]) - low), storey, 0.0, wide, up - low)
	for k: int in [0, 1, 2, 0, 2, 3]:
		_vertex(c[k], up, Vector3.UP, (c[k] as Vector2) + Vector2(h, h), storey, 1.0, wide, wide)


func _vertex(p: Vector2, up: float, normal: Vector3, uv: Vector2, storey: int, roof: float, wide: float, high: float) -> void:
	_v.append(Vector3(p.x, up, p.y))
	_n.append(normal)
	_uv.append(uv)
	_uv2.append(Vector2(storey, roof))
	_c.append_array(PackedFloat32Array([wide, high, 0.0, 0.0]))
