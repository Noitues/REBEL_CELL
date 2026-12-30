class_name WorldCity
extends CityViewStage
## Lab (group "world"): one world for the city from its highest to its lowest look, drawn by one camera: masses, the houses round a place, the fronts of a street.
## Which one is seen where is a pure function of where the camera is (`show_from`), so every frame can be reached from both sides and stood still in.

const HAND := "#include \"res://tools/transition_lab/cityraid_hand.gdshaderinc\"\n#include \"res://tools/transition_lab/world_street.gdshaderinc\"\n#include \"res://tools/transition_lab/world_sink.gdshaderinc\"\n"
const HOUSES := "#include \"res://tools/transition_lab/world_house.gdshaderinc\"\n"
const PASSED := "\tcr_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;\n"
const MASS := "\tfloat cr = cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy);\n\tif (cr >= 1.0) VERTEX = vec3(0.0); else VERTEX.y *= 1.0 - cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z, CUSTOM1.w, ws_b);\n\tws_bowed = ws_b;\n"
const HOUSE := "\tfloat cr = cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy);\n\tif (cr <= 0.0) VERTEX = vec3(0.0); else VERTEX.y *= cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z * 10.0, CUSTOM1.w * 10.0, ws_b);\n\tws_bowed = ws_b;\n"
const LIGHT := "\tALBEDO = wh_from_up(at.xz - from_mid.xy * metre, at.xz, out_dir, UV, UV2.y, ws_number, up, tall, ALBEDO, stuff) * mix(1.0, 0.25, ws_bowed);\n"
const OPEN := "\tif (ws_open(cr_at)) discard;\n"
const HAZE := "\tALBEDO = ws_haze(ALBEDO, VERTEX.z, at.y * 10.0);\n"
const SOIL := "\tALBEDO = ws_haze(mix(ALBEDO, ws_paving(at.xz), street_front.w), VERTEX.z, 0.0);\n"
const ROAD := "\tALBEDO = ws_haze(mix(ALBEDO, ALBEDO * 0.13 + ws_paving(at.xz) * 0.5, street_front.w), VERTEX.z, 0.0);\n"
## Metres the light front goes until every house it means has changed.
const FULL := 2300.0

## The sky over the street: what the haze is at its thickest, high up.
const SKY := Color(0.115, 0.1, 0.215)

var far: CityFar
var near: CityNear
var street: WorldStreetPlan
var fronts: WorldStreetBuilder
var road := MeshInstance3D.new()
var took := {}
var _ink := MeshInstance3D.new()
var _ink_mat := ShaderMaterial.new()
var _state := {}
var _shared: Array[ShaderMaterial] = []


## Reads the city and builds what lies round `street_no` past `site` (metres).
func prepare(p_far: CityFar, site: Vector2, street_no: int, long: float, art_seed: int) -> void:
	far = p_far
	var t := Time.get_ticks_usec()
	street = WorldStreetPlan.of(far.city, street_no, site, long, look.metre)
	took["plan"] = _since(t)
	t = Time.get_ticks_usec()
	near = CityNear.of_spot(street.point((street.from_u + street.to_u) * 0.5, 0.0), long * 0.5 + 520.0, RaidBoardView.LOOK, far)
	took["houses"] = _since(t)
	t = Time.get_ticks_usec()
	fronts = WorldStreetBuilder.new()
	fronts.raise(street, art_seed, 8)
	took["fronts"] = _since(t)


static func _since(t: int) -> int:
	return roundi((Time.get_ticks_usec() - t) / 1000.0)


func _build(_city: RaidBoardCity) -> Dictionary:
	return {"mass": far.mass, "soil": far.soil, "road": far.road}


## Puts the houses, the fronts and the wet street into the world (after `open`).
func join() -> void:
	for m: ShaderMaterial in _mats.duplicate():
		var path := m.shader.resource_path
		if path.contains("mass"):
			_put(m, MASS, "", HAZE)
		else:
			_put(m, PASSED, OPEN, SOIL if path.contains("soil") else ROAD)
	var house := ShaderMaterial.new()
	house.shader = Shader.new()
	var code: String = RaidBoardStage.SHADERS["building"].code
	house.shader.code = code.replace("#include \"raid_board.gdshaderinc\"", "#include \"res://shaders/city_view/city_view.gdshaderinc\"").replace("uniform float metre = 0.1;\n", "")
	for key: StringName in [&"district_map", &"map_from", &"map_wide"]:
		house.set_shader_parameter(key, _mats[0].get_shader_parameter(key))
	_mats.append(house)
	for key: String in ["rust", "neon", "warm", "cool", "metre"]:
		if RaidBoardView.LOOK.get(key) != null:
			house.set_shader_parameter(key, RaidBoardView.LOOK.get(key))
	_put(house, HOUSE, "", LIGHT + HAZE)
	var node := MeshInstance3D.new()
	node.name = "Houses"
	node.mesh = near.houses
	node.material_override = house
	_view.add_child(node)
	_view.add_child(fronts.root)
	_shared.append_array(fronts.mats.all)
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://tools/transition_lab/world_road.gdshader")
	_shared.append(wet)
	road.name = "Wet"
	road.mesh = _ground()
	road.material_override = wet
	_view.add_child(road)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_ink.name = "Ink"
	_ink.mesh = quad
	_ink.extra_cull_margin = 16000.0
	_ink_mat.shader = preload("res://tools/transition_lab/world_ink.gdshader")
	_ink_mat.render_priority = 10
	_ink.material_override = _ink_mat
	_view.add_child(_ink)
	var m := look.metre
	_give(&"street_at", Vector4(street.at.x * m, street.at.y * m, street.along.x, street.along.y))
	_give(&"hand_quarter", near.texture())
	_give(&"hand_map", Vector4(CityBlockMap.FROM * m, CityBlockMap.FROM * m, CityBlockMap.WIDE * m, 1.0 / m))
	_give(&"block_map", far.blocks.texture())


func _give(key: StringName, value: Variant) -> void:
	for m in _shared:
		m.set_shader_parameter(key, value)


func _ground() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	for q: Vector2 in [Vector2(-900, 16), Vector2(900, 16), Vector2(900, -140), Vector2(-900, 16), Vector2(900, -140), Vector2(-900, -140)]:
		var c := street.point(q.x, q.y) * look.metre
		p.append(Vector3(c.x, 0.02, c.y))
		uv.append(q)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


func _put(m: ShaderMaterial, vertex: String, fragment: String, after: String) -> void:
	var sh := Shader.new()
	var code := m.shader.code
	for i in 2:  # a shader without a file cannot follow a relative include
		for found in RegEx.create_from_string("#include \"([a-z_]+\\.gdshaderinc)\"").search_all(code):
			code = code.replace(found.get_string(0), FileAccess.get_file_as_string(m.shader.resource_path.get_base_dir().path_join(found.get_string(1))))
	var head := "varying vec2 cr_at;\n" if vertex == PASSED else ""
	code = code.replace("void vertex() {\n", HAND + (HOUSES if vertex == HOUSE else "") + head + "void vertex() {\n" + vertex)
	code = code.replace("void fragment() {\n", "void fragment() {\n" + fragment)
	if code.contains("UV2.x"):  # a house's number, the same in every pixel of it: spread over a wall in perspective it is not quite one number any more
		code = code.replace("UV2.x", "ws_number").replace("void vertex() {\n", "varying flat float ws_number;\nvoid vertex() {\n\tws_number = UV2.x;\n")
	var end := code.rfind("}")
	sh.code = code.substr(0, end) + after + code.substr(end)
	m.shader = sh
	_shared.append(m)


## The camera stands at `pose`; everything else follows from it.
func show_from(pose: CityPose) -> void:
	pose.put(camera)
	_eye.transform = camera.transform()
	if pose.lens > 0.0:
		_eye.projection = Camera3D.PROJECTION_FRUSTUM  # a Camera3D takes no lens under 1 degree, a frustum does: so the slant opens into depth without a jerk
		_eye.near = maxf(0.1, camera.eye_distance() * 0.12)
		_eye.size = pose.wide * _eye.near / camera.eye_distance()
		_eye.far = camera.eye_distance() + 1400.0
	else:
		_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		_eye.size = pose.wide
		_eye.near = 0.05
		_eye.far = look.distance * 2.0
	var wide := pose.wide / look.metre  # metres across the picture
	var low := _falls(wide, 1300.0, 380.0)
	var ground := {}
	for id: int in _state:  # the light on the chosen place goes out as the eye comes down into it
		var q: Vector4 = _state[id]
		ground[id] = Vector4(q.x, q.y, q.z, q.w * (1.0 - _falls(wide, 4200.0, 1800.0)))
	super.set_ground(ground)
	var bow := _falls(wide, 2300.0, 750.0)
	var run := _falls(wide, 1000.0, 260.0)
	var site := street.point(0.0, 20.0) * look.metre
	_give(&"hand_site", Vector4(site.x, site.y, FULL * _falls(wide, 4300.0, 1500.0), 800.0))
	_give(&"stuff", _falls(wide, 1700.0, 700.0))
	_give(&"street_front", Vector4(1000.0 * run * run, 0.3, 0.0, low))
	_give(&"street_eye", Vector2(camera.eye_distance() if pose.lens > 0.0 else look.distance, 24.0))
	_give(&"street_near", lerpf(17.0, 120.0, _falls(wide, 800.0, 420.0)))
	_give(&"sight", Vector4(tan(deg_to_rad(pose.pitch)) * lerpf(1.0, 0.3, low), 6.0, bow, 15.0))
	_eye.environment.background_color = look.sky.lerp(SKY, low)
	fronts.root.visible = run > 0.0
	road.visible = run > 0.0
	_ink.visible = low > 0.0
	_ink_mat.set_shader_parameter(&"low", low)
	_ink_mat.set_shader_parameter(&"eye", camera.eye_distance())


func set_ground(state: Dictionary) -> void:
	_state = state
	super(state)


## 0 while the picture is wider than `a` metres, 1 when it is narrower than `b`; even in how often it halves.
static func _falls(wide: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, log(a / wide) / log(a / b))
