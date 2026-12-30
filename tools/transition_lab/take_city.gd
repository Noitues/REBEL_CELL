class_name TakeCity
extends CityViewGround
## Lab of the edges without a cut (docs/storyboards/transitions/group_doors.md, ruling 4 of 2026-12-30): the one city, borrowed from its holder, seen by a
## camera that goes anywhere; near houses round our HQ, THE GENOME CORE where the city has the corp's site.

const PATH := "res://tools/raid_board_lab/fixtures/city.json"
const COMPOUND := "res://assets/city/hq_compounds/solace/solace_compound.glb"
const M := 0.1
## How thick the air is from the eye to what it looks at, near the ground; from above there is none.
const AIR := 0.45
## Metres (x east, y south): our HQ, theirs.
const HOME := Vector2(373, -296)
## Where near houses stand: round the title's eye and our HQ.
const NEAR_AT := Vector2(720, -200)
const NEAR_REACH := 620.0
const THEIRS := Vector2(-3141, -950)
## The night over the city: haze over the horizon with the city's light in it, two torn banks of cloud lit from below, dark above. At the horizon it
## is the air's own colour, so that sea and sky meet without a line.
const SKY := """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec3 air : source_color;
varying vec3 way;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1, 0)), f.x), mix(rnd(i + vec2(0, 1)), rnd(i + vec2(1, 1)), f.x), f.y); }
void vertex() { way = VERTEX; }
void fragment() {
	vec3 d = normalize(way);
	float up = max(d.y, 0.0), turn = atan(d.z, d.x);
	vec3 col = mix(vec3(0.0035, 0.0055, 0.016), air, exp(-up * 7.0));
	float edge = soft(vec2(turn * 14.0, up * 30.0)) * 0.6 + soft(vec2(turn * 47.0, up * 90.0)) * 0.4;
	float low = smoothstep(0.02, 0.06, up) * (1.0 - smoothstep(0.10, 0.19, up + edge * 0.07));
	float high = smoothstep(0.17, 0.22, up - edge * 0.05) * (1.0 - smoothstep(0.26, 0.36, up + edge * 0.05));
	float lit = floor(edge * 4.0) / 4.0;
	col += vec3(0.020, 0.017, 0.022) * low * (0.35 + lit) + vec3(0.007, 0.009, 0.016) * high * (0.3 + lit);
	ALBEDO = col;
}"""
## The sea beyond the city's map.
const SEA := """shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() { ALBEDO = vec3(0.004, 0.009, 0.019); }"""
## The Core's light: on what stands round it, and straight up.
const GLOW := "uniform vec3 core_at; // x, z (world), reach\nuniform vec3 core_light : source_color;\n"
const GLOWS := "\tfloat cl = clamp(1.0 - distance(house.xy, core_at.xy) / core_at.z, 0.0, 1.0);\n\tALBEDO += core_light * floor(cl * cl * 5.0 + 0.5) / 5.0 * (roof ? 0.3 : 0.24);\n"
## Close to the eye a road is wet asphalt with the tubes' light drawn long in it, not a band of colour.
const WET := """
	float wl = 1.0 - smoothstep(60.0, 190.0, length(VERTEX));
	vec2 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz, we = normalize(wp - CAMERA_POSITION_WORLD.xz);
	vec2 wq = vec2(dot(wp, vec2(-we.y, we.x)) * 2.2, dot(wp, we) * 0.32);
	float ws = step(0.62, rb_noise(wq)) * 0.6 + step(0.74, rb_noise(wq * vec2(2.3, 1.7) + 9.0)) * 0.7;
	ALBEDO = mix(ALBEDO, vec3(0.006, 0.007, 0.013) + ALBEDO * (0.07 + ws * 0.75), wl);
"""
const BEAM := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 core_light : source_color;
void fragment() {
	float up = 1.0 - UV.y, wide = mix(0.16, 1.0, up), side = 1.0 - abs(UV.x * 2.0 - 1.0) / wide;
	float ray = step(0.8, side) * 0.55 + step(0.45, side) * 0.22 + step(0.0, side) * 0.16;
	ALBEDO = core_light * ray * pow(1.0 - up, 1.8) * 0.75;
}"""
const TEAL := Color("#35e6c0")
const AIR_COLOR := Color(0.085, 0.115, 0.2)
const INC := "#include \"res://tools/transition_lab/cityraid_hand.gdshaderinc\"\n"
## In the blocks that have near houses the masses are not drawn.
const GONE := "\tif (cr_quarter(CUSTOM1.xy) > 0.5) VERTEX = vec3(0.0);\n"

var far: CityFar
var near: CityNear
var helix: Node3D
var _houses: Array[ShaderMaterial] = []
var _took := {}
var _dome: MeshInstance3D
var _beam: MeshInstance3D


## Borrows and builds the picture; prints how long each part took.
func enter(screen: Vector2) -> void:
	var t := Time.get_ticks_msec()
	var holder := CityMeshes.of_session()
	holder.open(PATH, RaidBoardView.LOOK)
	far = holder.borrow_far()
	_took["far"] = Time.get_ticks_msec() - t
	near = CityNear.of_spot(NEAR_AT, NEAR_REACH, RaidBoardView.LOOK, far)  # wider than the holder's spot: it has to reach past the eye
	_took["near"] = Time.get_ticks_msec() - t
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/city_view_lab/districts.json"))
	open(PATH, CityLabCampaign.MAP, d["from"], d["to"], screen)
	tower.visible = false  # the Core stands there
	_masses()
	_wet()
	_near_houses()
	_core()
	_took["all"] = Time.get_ticks_msec() - t
	print("TAKE built, ms: ", _took)
	var ground := {}
	for s: Dictionary in d["sites"]:
		ground[int(s["id"])] = Vector4(1.0 if int(s["id"]) == 1 else 0.8, 0, 0, 0)
	set_ground(ground)
	set_spots([])


func _masses() -> void:
	var m := (_view.get_node("Mass") as MeshInstance3D).material_override as ShaderMaterial
	var sh := Shader.new()
	var code := m.shader.code.replace("\"city_view.gdshaderinc\"", "\"res://shaders/city_view/city_view.gdshaderinc\"")
	code = code.replace("void vertex() {\n", INC + GLOW + "void vertex() {\n" + GONE)
	var end := code.rfind("}")
	sh.code = code.substr(0, end) + GLOWS + code.substr(end)
	m.set_shader_parameter(&"core_at", Vector3(THEIRS.x * M, THEIRS.y * M, 95.0))
	m.set_shader_parameter(&"core_light", TEAL)
	m.shader = sh
	m.set_shader_parameter(&"block_map", far.blocks.texture())
	m.set_shader_parameter(&"hand_map", Vector4(CityBlockMap.FROM * M, CityBlockMap.FROM * M, CityBlockMap.WIDE * M, 1.0 / M))
	m.set_shader_parameter(&"hand_quarter", near.texture())


func _wet() -> void:
	var m := (_view.get_node("Road") as MeshInstance3D).material_override as ShaderMaterial
	var sh := Shader.new()
	var code := m.shader.code.replace("\"city_view.gdshaderinc\"", "\"res://shaders/city_view/city_view.gdshaderinc\"")
	var end := code.rfind("}")
	sh.code = code.substr(0, end) + WET + code.substr(end)
	m.shader = sh


func _near_houses() -> void:
	var raid := RaidBoardView.LOOK
	for q: Array in [["shadow", near.shades], ["building", near.houses]]:
		var m := ShaderMaterial.new()
		m.shader = RaidBoardStage.SHADERS[q[0]]
		m.set_shader_parameter(&"metre", M)
		m.set_shader_parameter(&"far_light", 1.0)
		m.set_shader_parameter(&"focus_fall", raid.far_fall * M)
		m.set_shader_parameter(&"focus_box", Vector4(-9000, -9000, 9000, 9000))
		var node := MeshInstance3D.new()
		node.name = "Near" + (q[0] as String).capitalize()
		node.mesh = q[1]
		node.material_override = m
		_view.add_child(node)
		_houses.append(m)


func _core() -> void:
	helix = (load(COMPOUND) as PackedScene).instantiate() as Node3D
	HqSolaceMaterials.apply(helix, &"solace", HqCompoundStage.manifest(&"solace"))
	helix.position = Vector3(THEIRS.x, 0, THEIRS.y) * M
	_view.add_child(helix)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var sky := ShaderMaterial.new()
	sky.shader = Shader.new()
	sky.shader.code = SKY
	sky.set_shader_parameter(&"air", AIR_COLOR)
	sky.render_priority = -10
	dome.mesh = ball
	dome.material_override = sky
	_view.add_child(dome)
	_dome = dome
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 40000.0
	sea.mesh = plane
	var wet := ShaderMaterial.new()
	wet.shader = Shader.new()
	wet.shader.code = SEA
	sea.material_override = wet
	sea.position.y = -1.5
	_view.add_child(sea)
	_beam = MeshInstance3D.new()
	var ray := QuadMesh.new()
	ray.size = Vector2(46, 420)
	ray.center_offset = Vector3(0, 210, 0)
	var shine := ShaderMaterial.new()
	shine.shader = Shader.new()
	shine.shader.code = BEAM
	shine.set_shader_parameter(&"core_light", TEAL)
	_beam.mesh = ray
	_beam.material_override = shine
	_beam.position = helix.position + Vector3(0, 86, 0)
	_view.add_child(_beam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 60, 0)
	key.light_color = Palette.TEXT_HI
	key.light_energy = 0.9
	_view.add_child(key)
	var env := _eye.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.75, 0.7)
	env.ambient_light_energy = 0.5
	# weather, not a curtain: what is far is bluer, never gone
	env.fog_enabled = true
	env.fog_light_color = AIR_COLOR
	env.background_color = Color(0.04, 0.07, 0.15)
	env.fog_sky_affect = 0.0


## Shows `pose`.
func show_pose(pose: CityPose) -> void:
	pose.put(camera)
	_eye.transform = camera.transform()
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE if pose.lens > 0.0 else Camera3D.PROJECTION_ORTHOGONAL
	if pose.lens > 0.0:
		_eye.fov = pose.lens
	else:
		_eye.size = pose.wide
	_dome.position = camera.eye()
	_dome.scale = Vector3.ONE * (camera.eye_distance() + 9000.0)  # always behind the city, however far a narrow lens stands off
	_dome.visible = pose.lens > 0.0
	_beam.rotation.y = atan2(-camera.forward().x, -camera.forward().z)
	_eye.near = 0.5
	# low down the near houses show what they are built of; from above whose ground it is
	for m in _houses:
		m.set_shader_parameter(&"stuff", smoothstep(30.0, 14.0, pose.pitch))
	_eye.environment.fog_density = AIR * smoothstep(34.0, 6.0, pose.pitch) / camera.eye_distance()
	_eye.far = camera.eye_distance() + 20000.0
