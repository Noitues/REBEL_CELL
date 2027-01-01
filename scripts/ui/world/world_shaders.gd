class_name WorldShaders
extends RefCounted
## The city view's and the raid's own shaders with what the World adds: the hand-over from masses to houses, the bow out of the line of sight, the light
## of the city view on the raid's houses, the haze of the street. The originals stay as they are; `missing` tells when one no longer has a place to add to.

const HAND := "#include \"res://shaders/world/world_hand.gdshaderinc\"\n#include \"res://shaders/world/world_street.gdshaderinc\"\n#include \"res://shaders/world/world_sink.gdshaderinc\"\n"
const HOUSES := "#include \"res://shaders/world/world_house.gdshaderinc\"\n"
const PASSED := "\tcr_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;\n"
const MASS := "\tfloat cr = max(cr_turn(CUSTOM1.xy) * max(cr_quarter(CUSTOM1.xy), ws_strip(CUSTOM1.xy)), cr_home(CUSTOM1.xy));\n\tcr = max(cr, wr_house(CUSTOM1.xy));\n\tif (cr >= 1.0) VERTEX = vec3(0.0); else VERTEX.y *= 1.0 - cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z, CUSTOM1.w, ws_b);\n\tws_bowed = ws_b;\n"
const HOUSE := "\tfloat cr = home_house > 0.5 ? cr_home(CUSTOM1.xy) : cr_turn(CUSTOM1.xy) * cr_quarter(CUSTOM1.xy) * (1.0 - cr_home(CUSTOM1.xy));\n\tcr *= 1.0 - wr_house(CUSTOM1.xy);\n\tif (cr <= 0.0 || stuff < 0.1 && UV2.y > 3.5 && UV2.y < 8.5) VERTEX = vec3(0.0); else VERTEX.y *= cr;\n\tfloat ws_b = 0.0;\n\tVERTEX = ws_bow(VERTEX, CUSTOM1.xy, CUSTOM1.z * 10.0, CUSTOM1.w * 10.0, ws_b);\n\tws_bowed = ws_b;\n"
const CORE := "#include \"res://shaders/city_view/genome_core_glow.gdshaderinc\"\n#include \"res://shaders/world/world_low.gdshaderinc\"\n"
## From the slant their light only touches the walls round the Core: the Core itself is what one should see.
const CORE_MASS := "\tALBEDO = wl_house(ALBEDO, UV, wall.xy, (at.xz - house.xy) / metre, house.z, up, seed, roof, street, power, wl_core(house.xy), wl_fronts(house.xy)) + core_glow(at, way) * (roof ? mix(0.1, 0.2, low_eye) : mix(0.4, mix(0.34, 0.8, smoothstep(30.0, 4.0, up)), low_eye));\n\tALBEDO *= mix(1.0, raid_round, wr_turn(house.xy));\n"
## What lies in the water is drawn towards the eye: on the slant that is the direction it was made for; low down it is drawn longer.
const WATER := "vec2 to_eye = normalize(vec2(-1.0, 1.0));"
const WATER_LOW := "vec2 to_eye = normalize(INV_VIEW_MATRIX[2].xz);"
const LONG := "float along = dot(m, to_eye),"
const LONG_LOW := "float along = dot(m, to_eye) * mix(1.0, 0.3, low_eye),"
## What the bank throws on the water: faint, and only close by the bank, so that the streets stay the brightest thing.
const BANK := "* near * 0.6;"
const BANK_CALM := "* near * near * near * 0.2;"
const LOW_ROAD := "\tALBEDO = wl_road(ALBEDO, UV, at.xz, CAMERA_POSITION_WORLD.xz, number, big, mix(mix(vec3(0.95, 0.42, 0.1), cv_tube(at.xz, 0.5), 0.75), cold, burns), max(power, 0.8 * burns), wl_core(at.xz));\n"
const CORE_HOUSE := "\tALBEDO += core_glow(at, out_dir);\n\tif (stuff > 0.0 && UV2.y < 3.5) ALBEDO = mix(ALBEDO, wh_theirs(ALBEDO, UV2.y, UV2.y < 0.75 ? vec2((UV2.y - 0.25) * fwidth(UV.x) / max(fwidth(UV2.y), 0.00001), 0.0) : from_mid.xy, top, from_mid.z, tall, ws_number, wl_core(at.xz - from_mid.xy * metre)), stuff);\n"
const LIGHT := "\tALBEDO = wh_from_up(at.xz - from_mid.xy * metre, at.xz, out_dir, UV, UV2.y, ws_number, up, tall, ALBEDO, stuff) * mix(1.0, 0.25, ws_bowed);\n"
const POWER := "\tALBEDO *= ws_power(at.xz);\n"
## Our own light round our HQ (the first night).
const OURS := "\tALBEDO = cv_home(at.xz, ALBEDO, 0.8, up);\n"
## What the raid board leaves out of a house pixel by pixel. Which face it is on is known at its corners (HOUSE does it there), and nothing of a raid
## happens before the World's own houses: a card draws a wall faster when no pixel of it can be missing.
const OUT_BY_FACE := "\tif ((UV2.y > 3.5 && UV2.y < 9.5 && sunk > 0.15 && rb_unseen(FRAGCOORD.xy, 1.0 - smoothstep(0.15, 0.35, sunk))) || (stuff < 0.1 && UV2.y > 3.5 && UV2.y < 8.5)) discard; // nothing stands on a foot; its awnings stay, or its tube would hang there without a shop\n"
const OUT_BEFORE := "\tif (stuff > 0.5 && UV2.y > 8.5 && UV2.y < 9.5 && hush.w > 0.02 && distance(at.xz, hush.xy) < hush.z * 0.6) discard; // no billboard before what happens\n"
## Its lit rooms, seen from near: each has its own light and its own things (`wh_room`).
const ROOMS := "\t\tcol += lamp * on * (1.0 - unlit) * mix(1.5, (f.y > 0.62 ? 1.12 : (f.y > 0.4 ? 0.8 : 0.52)) * (1.0 - 0.6 * blind) * (1.0 - 0.55 * things) * neon, stuff);\n"
const ROOMS_LIVE := "\t\tcol += mix(lamp * on * 1.5, wh_room((f - vec2(0.2, 0.25)) / vec2(0.6, 0.55), fract(h * 91.7 + hue), pitch.x / pitch.y, far) * step(1.0 - rooms_lit, h) * pane * neon, stuff) * (1.0 - unlit);\n"
const HOLE := "\tif (ws_hole(at, CAMERA_POSITION_WORLD)) discard;\n"
const OPEN := "\tif (ws_open(cr_at) || wr_ground(cr_at) >= 0.5) discard;\n"
const HAZE := "\tALBEDO = ws_haze(ws_night(ALBEDO, 0.0), VERTEX.z, at.y * 10.0);\n"
const SOIL := "\tALBEDO = ws_haze(ws_night(mix(ALBEDO, ws_paving(at.xz), UV2.x > 2.5 && UV2.x < 3.5 ? pow(ws_paved(at.xz), 4.0) : ws_paved(at.xz)), 0.0), VERTEX.z, 0.0) * mix(1.0, 0.5 + raid_round, wr_turn(at.xz));\n\tALBEDO += ws_stream(ws_uv(at.xz), rc_time(TIME), fwidth(ws_uv(at.xz).x)) * lead.x * 0.5;\n"
const ROAD := "\tALBEDO = ws_haze(ws_night(mix(ALBEDO, ALBEDO * 0.7 + ws_paving(at.xz) * 0.25, ws_paved(at.xz)), 0.0), VERTEX.z, 0.0) * mix(1.0, raid_round * 0.6, wr_turn(at.xz));\n\tALBEDO += wl_stream(at.xz, UV) + ws_stream(ws_uv(at.xz), rc_time(TIME), fwidth(ws_uv(at.xz).x)) * lead.x * 0.5;\n"

## The raid's own shaders: a house comes up out of the ground, all flat things begin where the front has been, the blueprint can sink into its streets.
const RAID_HOUSE := "\tfloat cr = wr_house(CUSTOM1.xy);\n\tif (cr <= 0.0) VERTEX = vec3(0.0); else VERTEX.y *= cr;\n"
## What of a raid's house is left out, by its corners too: the depth pass would else work out every pixel of every wall once more. A billboard before what
## happens goes as a whole, by where its house stands; what stands in a yard by where it is. A house that is cut down keeps its awnings (from 9.5 on).
const RAID_PLACED := "\tat = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n"
const RAID_LEFT_OUT := "\tvec2 of_house = CUSTOM1.z > 0.0 ? CUSTOM1.xy : VERTEX.xz;\n\tif (UV2.y > 3.5 && ((UV2.y < 9.5 && sunk > 0.25) || (stuff < 0.1 && UV2.y < 8.5) || (stuff > 0.5 && UV2.y > 8.5 && UV2.y < 9.5 && hush.w > 0.02 && distance(of_house, hush.xy) < hush.z * 0.6))) VERTEX = vec3(0.0);\n"
const RAID_GROUND := "\tif (wr_ground(cr_at) < 0.5) discard;\n"
const RAID_FLAT := "\tif (wr_turn(cr_at) < 0.5) discard;\n"
## Our own near houses beside a raid's quarters go down as the masses do.
const ROUND_HOUSE := "\tALBEDO *= mix(1.0, raid_round, wr_turn(at.xz));\n"
const RAID_PLAN := "\tALPHA *= raid_plan;\n"
const SMOKE := "\tVERTEX *= 1.0 - wr_turn(MODEL_MATRIX[3].xz);\n"

static var _made := {}
## What was looked for in a shader and not found.
static var missing: Array[String] = []


## The shader for `part` of the city: "mass", "soil", "road" (the city view's) "smoke", "house" (the raid's in the World's light) or "raid_" and the name of one of the raid board's.
static func of(part: String) -> Shader:
	if not _made.has(part):
		match part:
			"mass":
				_made[part] = _with(CityViewGround.SHADERS["mass"], MASS, "", CORE_MASS + HAZE)
			"soil":
				_made[part] = _with(CityViewGround.SHADERS["soil"], PASSED, OPEN, SOIL)
			"road":
				_made[part] = _with(CityViewGround.SHADERS["road"], PASSED, OPEN, LOW_ROAD + ROAD)
			"house":
				_made[part] = _with(RaidBoardShaders.ALL["building"], HOUSE, HOLE, LIGHT + OURS + POWER + CORE_HOUSE + HAZE + ROUND_HOUSE)
			"smoke":
				_made[part] = _with(CityViewGround.SMOKE, SMOKE, "", "")
			"raid_building":
				_made[part] = _with(RaidBoardShaders.ALL["building"], RAID_HOUSE, "", "")
			_:
				_made[part] = _with(RaidBoardShaders.ALL[part.trim_prefix("raid_")], PASSED, RAID_GROUND if part in ["raid_ground", "raid_street"] else RAID_FLAT, RAID_PLAN if part == "raid_plan" else "")
	return _made[part]


static func _with(shader: Shader, vertex: String, fragment: String, after: String) -> Shader:
	var code := GlLight.source(shader)
	var folder := shader.resource_path.get_base_dir()
	if vertex == HOUSE:  # it needs the districts too
		code = _swap(code, ROOMS, ROOMS_LIVE, shader)
		code = _swap(_swap(code, OUT_BY_FACE, "", shader), OUT_BEFORE, "", shader)
		code = _swap(code, "#include \"raid_board.gdshaderinc\"", "#include \"res://shaders/city_view/city_view.gdshaderinc\"", shader)
		code = _swap(code, "uniform float metre = 0.1;\n", "", shader)
	if vertex == RAID_HOUSE:
		code = _swap(_swap(code, OUT_BY_FACE, "", shader), OUT_BEFORE, "", shader)
		code = _swap(code, RAID_PLACED, RAID_LEFT_OUT + RAID_PLACED, shader)
	if after == SOIL:
		code = _swap(_swap(_swap(code, WATER, WATER_LOW, shader), LONG, LONG_LOW, shader), BANK, BANK_CALM, shader)
	for i in 2:  # a shader without a file cannot follow a relative include
		for found in RegEx.create_from_string("#include \"([a-z_]+\\.gdshaderinc)\"").search_all(code):
			code = code.replace(found.get_string(0), FileAccess.get_file_as_string(folder.path_join(found.get_string(1))))
	var head := "varying vec2 cr_at;\n" if vertex == PASSED else ""
	code = _swap(code, "void vertex() {\n", HAND + (CORE if vertex in [MASS, HOUSE] or after.begins_with(LOW_ROAD) or after == SOIL else "") + (HOUSES + "uniform float home_house = 0.0;\n" if vertex == HOUSE else "") + head + "void vertex() {\n" + vertex, shader)
	code = _swap(code, "void fragment() {\n", "void fragment() {\n" + fragment, shader)
	if vertex == HOUSE:  # a house's number, the same in every pixel of it: spread over a wall in depth it is not quite one number any more
		code = _swap(code, "UV2.x", "ws_number", shader)
		code = _swap(code, "void vertex() {\n", "varying flat float ws_number;\nvoid vertex() {\n\tws_number = UV2.x;\n", shader)
	var end := code.rfind("}")
	var out := Shader.new()
	out.code = GlLight.fit(code.substr(0, end) + after + code.substr(end), folder)
	return out


static func _swap(code: String, what: String, by: String, shader: Shader) -> String:
	if not code.contains(what):
		missing.append("%s: %s" % [shader.resource_path, what.strip_edges()])
	return code.replace(what, by)
