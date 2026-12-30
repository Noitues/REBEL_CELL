class_name TakeCity
extends CityViewStage
## Lab of the edges without a cut (docs/storyboards/transitions/group_doors.md, ruling 4 of 2026-12-30): the one city, borrowed from its holder, seen by a
## camera that goes anywhere; near houses round our HQ, THE GENOME CORE where the city has the corp's site.

const PATH := "res://tools/raid_board_lab/fixtures/city.json"
const COMPOUND := "res://assets/city/hq_compounds/solace/solace_compound.glb"
const M := 0.1
## How thick the air is from the eye to what it looks at, near the ground; from above there is none.
const AIR := 0.45
## Metres (x east, y south): our HQ, theirs.
const HOME := Vector2(373, -296)
const THEIRS := Vector2(-3141, -950)
## The night over the city: its own light on the haze at the horizon, dark above.
const SKY := """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 d = normalize(way);
	float up = max(d.y, 0.0), side = 0.75 + 0.25 * sin(atan(d.z, d.x) * 3.0 + 1.0);
	float bank = 0.5 + 0.5 * sin(d.x * 9.0 + sin(d.z * 7.0) * 2.0 + up * 60.0);
	vec3 col = mix(vec3(0.0045, 0.0075, 0.021), vec3(0.018, 0.034, 0.075), exp(-up * 9.0));
	col += vec3(0.045, 0.03, 0.034) * exp(-up * 26.0) * side;
	if (d.y < 0.0) col = vec3(0.0042, 0.0115, 0.03); // the sea goes on where the city's map ends
	ALBEDO = col * (1.0 + 0.22 * floor(bank * 3.0) / 3.0 * exp(-up * 7.0));
}"""
const INC := "#include \"res://tools/transition_lab/cityraid_hand.gdshaderinc\"\n"
## In the blocks that have near houses the masses are not drawn.
const GONE := "\tif (cr_quarter(CUSTOM1.xy) > 0.5) VERTEX = vec3(0.0);\n"

var far: CityFar
var near: CityNear
var helix: Node3D
var _houses: Array[ShaderMaterial] = []
var _took := {}
var _dome: MeshInstance3D


## Borrows and builds the picture; prints how long each part took.
func enter(screen: Vector2) -> void:
	var t := Time.get_ticks_msec()
	var holder := CityMeshes.of_session()
	holder.open(PATH, RaidBoardView.LOOK)
	holder.prepare_spot(HOME)
	far = holder.borrow_far()
	_took["far"] = Time.get_ticks_msec() - t
	near = holder.borrow_spot(HOME)
	_took["near"] = Time.get_ticks_msec() - t
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/city_view_lab/districts.json"))
	open(far.city, CityLabCampaign.MAP, d["from"], d["to"], screen)
	_masses()
	_near_houses()
	_core()
	_took["all"] = Time.get_ticks_msec() - t
	print("TAKE built, ms: ", _took)
	var ground := {}
	for s: Dictionary in d["sites"]:
		ground[int(s["id"])] = Vector4(1.0 if int(s["id"]) == 1 else 0.8, 0, 0, 0)
	set_ground(ground)
	set_spots([])


func _build(_city: RaidBoardCity) -> Dictionary:
	return {"mass": far.mass, "soil": far.soil, "road": far.road}


func _masses() -> void:
	var m := (_view.get_node("Mass") as MeshInstance3D).material_override as ShaderMaterial
	var sh := Shader.new()
	var code := m.shader.code.replace("\"city_view.gdshaderinc\"", "\"res://shaders/city_view/city_view.gdshaderinc\"")
	sh.code = code.replace("void vertex() {\n", INC + "void vertex() {\n" + GONE)
	m.shader = sh
	m.set_shader_parameter(&"block_map", far.blocks.texture())
	m.set_shader_parameter(&"hand_map", Vector4(CityBlockMap.FROM * M, CityBlockMap.FROM * M, CityBlockMap.WIDE * M, 1.0 / M))
	m.set_shader_parameter(&"hand_quarter", near.texture())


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
	sky.render_priority = -10
	dome.mesh = ball
	dome.material_override = sky
	_view.add_child(dome)
	_dome = dome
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
	env.fog_light_color = Color(0.05, 0.085, 0.18)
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
	_dome.scale = Vector3.ONE * (camera.eye_distance() + 2500.0)  # always behind the city, however far a narrow lens stands off
	_dome.visible = pose.lens > 0.0
	_eye.near = 0.5
	_eye.environment.fog_density = AIR * smoothstep(34.0, 6.0, pose.pitch) / camera.eye_distance()
	_eye.far = camera.eye_distance() + 3000.0
