class_name WorldShaders
extends RefCounted
## The city view's and the raid's own shaders with what the World adds: the hand-over from masses to houses, the bow out of the line of sight, the light
## of the city view on the raid's houses, the haze of the street. The originals stay as they are; `missing` tells when one no longer has a place to add to.

const HAND := "#include \"res://shaders/world/world_hand.gdshaderinc\"\n#include \"res://shaders/world/world_street.gdshaderinc\"\n#include \"res://shaders/world/world_sink.gdshaderinc\"\n"
const HOUSES := "#include \"res://shaders/world/world_house.gdshaderinc\"\n"
const PASSED := "\tcr_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;\n"
const MASS := "\tfloat cr = max(cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy), cr_home(CUSTOM1.xy));\n\tif (cr >= 1.0) VERTEX = vec3(0.0); else VERTEX.y *= 1.0 - cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z, CUSTOM1.w, ws_b);\n\tws_bowed = ws_b;\n"
const HOUSE := "\tfloat cr = home_house > 0.5 ? 1.0 : cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy) * (1.0 - cr_home(CUSTOM1.xy));\n\tif (cr <= 0.0) VERTEX = vec3(0.0); else VERTEX.y *= cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z * 10.0, CUSTOM1.w * 10.0, ws_b);\n\tws_bowed = ws_b;\n"
const CORE := "#include \"res://shaders/city_view/genome_core_glow.gdshaderinc\"\n"
const CORE_MASS := "\tALBEDO += core_glow(at, way);\n"
const CORE_HOUSE := "\tALBEDO += core_glow(at, out_dir);\n"
const LIGHT := "\tALBEDO = wh_from_up(at.xz - from_mid.xy * metre, at.xz, out_dir, UV, UV2.y, ws_number, up, tall, ALBEDO, stuff) * mix(1.0, 0.25, ws_bowed);\n"
## Our own light round our HQ; and the houses there, near for good, go dark with their district.
const OURS := "\tif (home_house > 0.5) ALBEDO = mix(min(ALBEDO * 0.16, vec3(0.009, 0.011, 0.022)), ALBEDO, cv_state(from_mid.xy * metre).x);\n\tALBEDO = cv_home(at.xz, ALBEDO, 0.8, up);\n"
const OPEN := "\tif (ws_open(cr_at)) discard;\n"
const HAZE := "\tALBEDO = ws_haze(ALBEDO, VERTEX.z, at.y * 10.0);\n"
const SOIL := "\tALBEDO = ws_haze(mix(ALBEDO, ws_paving(at.xz), street_front.w), VERTEX.z, 0.0);\n"
const ROAD := "\tALBEDO = ws_haze(mix(ALBEDO, ALBEDO * 0.13 + ws_paving(at.xz) * 0.5, street_front.w), VERTEX.z, 0.0);\n"

static var _made := {}
## What was looked for in a shader and not found.
static var missing: Array[String] = []


## The shader for `part` of the city: "mass", "soil", "road" (the city view's) or "house" (the raid's).
static func of(part: String) -> Shader:
	if not _made.has(part):
		match part:
			"mass":
				_made[part] = _with(CityViewGround.SHADERS["mass"], MASS, "", CORE_MASS + HAZE)
			"soil":
				_made[part] = _with(CityViewGround.SHADERS["soil"], PASSED, OPEN, SOIL)
			"road":
				_made[part] = _with(CityViewGround.SHADERS["road"], PASSED, OPEN, ROAD)
			"house":
				_made[part] = _with(RaidBoardStage.SHADERS["building"], HOUSE, "", LIGHT + OURS + CORE_HOUSE + HAZE)
	return _made[part]


static func _with(shader: Shader, vertex: String, fragment: String, after: String) -> Shader:
	var code := shader.code
	var folder := shader.resource_path.get_base_dir()
	if vertex == HOUSE:  # it needs the districts too
		code = _swap(code, "#include \"raid_board.gdshaderinc\"", "#include \"res://shaders/city_view/city_view.gdshaderinc\"", shader)
		code = _swap(code, "uniform float metre = 0.1;\n", "", shader)
	for i in 2:  # a shader without a file cannot follow a relative include
		for found in RegEx.create_from_string("#include \"([a-z_]+\\.gdshaderinc)\"").search_all(code):
			code = code.replace(found.get_string(0), FileAccess.get_file_as_string(folder.path_join(found.get_string(1))))
	var head := "varying vec2 cr_at;\n" if vertex == PASSED else ""
	code = _swap(code, "void vertex() {\n", HAND + (CORE if vertex in [MASS, HOUSE] else "") + (HOUSES + "uniform float home_house = 0.0;\n" if vertex == HOUSE else "") + head + "void vertex() {\n" + vertex, shader)
	code = _swap(code, "void fragment() {\n", "void fragment() {\n" + fragment, shader)
	if vertex == HOUSE:  # a house's number, the same in every pixel of it: spread over a wall in depth it is not quite one number any more
		code = _swap(code, "UV2.x", "ws_number", shader)
		code = _swap(code, "void vertex() {\n", "varying flat float ws_number;\nvoid vertex() {\n\tws_number = UV2.x;\n", shader)
	var end := code.rfind("}")
	var out := Shader.new()
	out.code = code.substr(0, end) + after + code.substr(end)
	return out


static func _swap(code: String, what: String, by: String, shader: Shader) -> String:
	if not code.contains(what):
		missing.append("%s: %s" % [shader.resource_path, what.strip_edges()])
	return code.replace(what, by)
