class_name CityRaidWorld
extends RefCounted
## Lab (group "cityraid"): both builds of the city in the raid's world, drawn by one camera, and the hand-over between them.
## `far` (CityViewMesher's masses, the city view's light) stands everywhere; `near` (the raid's houses) in the quarter only. The shaders are those of
## the two screens, unchanged on disk: a few lines are put in front of their `vertex` and `fragment` here.

const INC := "#include \"res://tools/transition_lab/cityraid_hand.gdshaderinc\"\n"
## Metres of the front in which a block changes.
const TURN := 800.0
const PASSED := "\tcr_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;\n"
## A mass goes down into the ground, a near house comes up out of it; where they stand together the higher one is seen, so no block is ever empty.
const MASS := "\tfloat cr = cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy);\n\tif (cr >= 1.0) VERTEX = vec3(0.0); else VERTEX.y *= 1.0 - cr;\n"
const HOUSE := "\tfloat cr = cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy);\n\tif (cr <= 0.0) VERTEX = vec3(0.0); else VERTEX.y *= cr;\n"
## Beyond the quarter the masses stay, also in the raid; there they take the raid's far light.
const DIM := "\tALBEDO *= mix(1.0, 0.3, cr_turn(house.xy));\n"
## The blueprint sinks into the dark of its streets.
const LEFT := "\tALPHA *= hand_plan;\n"
## Smoke is gone where the front has been.
const SMOKE := "\tVERTEX *= 1.0 - cr_turn(MODEL_MATRIX[3].xz);\n"
const OLD := "\tif (cr_turn(cr_at) >= 0.5) discard;\n"
const NEW := "\tif (cr_turn(cr_at) < 0.5) discard;\n"

var stage: RaidBoardStage
var mats: Array[ShaderMaterial] = []
var _metre := 0.1


## Puts the city view's three nodes (`city`, after `open`) into the world of `p_stage`, which shows its raid already.
func _init(city: CityRaidCity, p_stage: RaidBoardStage) -> void:
	stage = p_stage
	_metre = city.look.metre
	for key: String in ["Mass", "Soil", "Road"]:
		var node := city._view.get_node(key) as MeshInstance3D
		city._view.remove_child(node)
		node.name = "Far" + key
		stage._view.add_child(node)
		_put(node.material_override, MASS if key == "Mass" else PASSED, "" if key == "Mass" else OLD, DIM if key == "Mass" else "")
	city._view.remove_child(city.tower)
	stage._view.add_child(city.tower)
	city._view.remove_child(city._smoke)
	stage._view.add_child(city._smoke)
	_put((city._smoke.multimesh.mesh as QuadMesh).material, SMOKE, "", "")
	for key: String in stage._mats:
		_put(stage._mats[key], HOUSE if key == "building" else PASSED, "" if key == "building" else NEW, LEFT if key == "plan" else "")
	var near := city.near
	for q: Array in [["building", near.houses], ["shadow", near.shades], ["ground", near.ground], ["street", near.streets], ["plan", near.plan], ["road", near.roads]]:
		(stage._meshes[q[0]] as MeshInstance3D).mesh = q[1]
	_all(&"hand_quarter", near.texture())
	_all(&"hand_map", Vector4(CityBlockMap.FROM * _metre, CityBlockMap.FROM * _metre, CityBlockMap.WIDE * _metre, 1.0 / _metre))
	_all(&"block_map", city.far.blocks.texture())


func _put(m: ShaderMaterial, vertex: String, fragment: String, after: String) -> void:
	var sh := Shader.new()
	var code := m.shader.code
	for i in 2:  # a shader without a file cannot follow a relative include, and streets keep their functions in one
		for found in RegEx.create_from_string("#include \"([a-z_]+\\.gdshaderinc)\"").search_all(code):
			var text := FileAccess.get_file_as_string(m.shader.resource_path.get_base_dir().path_join(found.get_string(1)))
			code = code.replace(found.get_string(0), text)
	var head := "varying vec2 cr_at;\n" if vertex == PASSED else ""
	code = code.replace("void vertex() {\n", INC + head + "void vertex() {\n" + vertex)
	code = code.replace("void fragment() {\n", "void fragment() {\n" + fragment)
	var end := code.rfind("}")
	code = code.substr(0, end) + after + code.substr(end)
	if not code.contains(INC):
		push_error("no vertex() in %s" % m.shader.resource_path)
	sh.code = code
	m.shader = sh
	mats.append(m)


func _all(key: StringName, value: Variant) -> void:
	for m in mats:
		m.set_shader_parameter(key, value)


## The front is `metres` from `site` (metres).
func front(site: Vector2, metres: float) -> void:
	_all(&"hand_site", Vector4(site.x * _metre, site.y * _metre, metres, TURN))


## How much of the raid's blueprint is left (1 to 0). With less than all of it the raid's roads, black from this high up, are left out, so that what is left
## are streets like all others.
func plan(left: float) -> void:
	_all(&"hand_plan", left)
	(stage._meshes["plan"] as MeshInstance3D).visible = left > 0.0
	(stage._meshes["road"] as MeshInstance3D).visible = left >= 1.0
