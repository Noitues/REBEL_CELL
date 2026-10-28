class_name CityFacadeLook
extends RefCounted
## G1: builds the plates hero facades and signs as emissive quads laid just off the walls of the 3D city (shaders/city/hero_facade.gdshader, sign_facade.gdshader),
## drawn after the post pass so the grade does not recolour them and depth tested so buildings in front hide them. A view builder: no game state.

const HERO_SHADER := preload("res://shaders/city/hero_facade.gdshader")
const SIGN_SHADER := preload("res://shaders/city/sign_facade.gdshader")
const SET_PATH := "res://content/look/city_facades.tres"

static var _set: CityFacadeSet = null


## The shared facade set (loaded once).
static func facade_set() -> CityFacadeSet:
	if _set == null:
		_set = load(SET_PATH) as CityFacadeSet
	return _set


## The facades node for `city_seed`, or null when the set was picked for another seed or the grade is off.
static func build(city_seed: int, tier: int) -> Node3D:
	var fs := facade_set()
	var g := CityGradeLook.config()
	if fs == null or fs.seed != city_seed or not CityGradeLook.active(tier) or not g.facades_on:
		return null
	var root := Node3D.new()
	root.name = "GradeFacades"
	for w in fs.heroes:
		root.add_child(_quad(w, HERO_SHADER, g, float(w["u0"]), float(w["u1"]), float(w["v0"]), float(w["v1"]), g.facade_ink_bu))
	for w in fs.signs:
		var hero_wall: bool = bool(w["hero"])
		var u0 := float(w["u0"]) if hero_wall else float(w["uc"]) - float(w["sw"]) * 0.5
		var u1 := float(w["u1"]) if hero_wall else float(w["uc"]) + float(w["sw"]) * 0.5
		var v0 := float(w["v0"]) if hero_wall else float(w["vc"]) - float(w["sh"]) * 0.5
		var v1 := float(w["v1"]) if hero_wall else float(w["vc"]) + float(w["sh"]) * 0.5
		var mi := _quad(w, SIGN_SHADER, g, u0, u1, v0, v1, 0.0)
		var m := mi.material_override as ShaderMaterial
		m.set_shader_parameter(&"sign_rect", Vector4(float(w["uc"]) - float(w["sw"]) * 0.5, float(w["uc"]) + float(w["sw"]) * 0.5, float(w["vc"]) - float(w["sh"]) * 0.5, float(w["vc"]) + float(w["sh"]) * 0.5))
		m.set_shader_parameter(&"sign_typ", int(w["typ"]))
		m.set_shader_parameter(&"sign_hero", hero_wall)
		var c: Color = w["color"]
		m.set_shader_parameter(&"sign_color", Vector3(c.r, c.g, c.b))
		root.add_child(mi)
	return root


static func _quad(w: Dictionary, shader: Shader, g: CityGradeConfig, u0: float, u1: float, v0: float, v1: float, border: float) -> MeshInstance3D:
	var kind := int(w["kind"])
	var plane := float(w["plane"]) + g.facade_lift_bu
	var a := u0 - border
	var b := u1 + border
	var c := v0 - border
	var d := v1 + border
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	for uv: Vector2 in [Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, d)]:
		pts.append(Vector3(uv.x, uv.y, plane) if kind == 0 else Vector3(plane, uv.y, uv.x))
		uvs.append(uv)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = g.facade_priority
	mat.set_shader_parameter(&"wall", Vector4(float(w["u0"]), float(w["u1"]), float(w["v0"]), float(w["v1"])))
	mat.set_shader_parameter(&"idx", float(w["idx"]))
	for k: StringName in g.facade_uniforms():
		mat.set_shader_parameter(k, g.facade_uniforms()[k])
	var mi := MeshInstance3D.new()
	mi.name = "%s_%d" % ["Hero" if shader == HERO_SHADER else "Sign", int(w["idx"])]
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
	return mi
