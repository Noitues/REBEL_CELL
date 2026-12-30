class_name CityViewGround
extends TextureRect
## The browser city from the city view's slant, lit by whose ground it is: a district map says whose each spot is, `set_ground`
## in what state each district is, so that a district's lights go on by one number. It also holds the camera all marks are placed with.
## The finished meshes are kept for the session (`_kept`), until the one holder of the city's meshes exists (docs/storyboards/SHARED.md).

const SHADERS := {"soil": preload("res://shaders/city_view/city_view_soil.gdshader"), "road": preload("res://shaders/city_view/city_view_road.gdshader"),
	"mass": preload("res://shaders/city_view/city_view_mass.gdshader")}
const SMOKE := preload("res://shaders/city_view/city_view_smoke.gdshader")
## How many districts, lamps and fires the shaders know (`city_view.gdshaderinc`, `raid_board.gdshaderinc`).
const MOST := 32
const LAMPS := 8
const FIRES := 12
## The city drawn (metres).
const ALL := Rect2(-6500, -6500, 13000, 13000)

static var _kept: Dictionary = {}

var look: CityViewLookData
var camera := CityIsoCamera.new()
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _mats: Array[ShaderMaterial] = []


var _smoke := MultiMeshInstance3D.new()
var _sites: Dictionary = {}


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	name = "Stage"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.msaa_3d = Viewport.MSAA_4X
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	texture = _view.get_texture()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	env.glow_enabled = true
	env.glow_hdr_threshold = 0.95
	env.glow_intensity = look.bloom
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_WIDTH
	_view.add_child(_eye)
	camera.yaw_deg = look.yaw_deg
	camera.pitch_deg = look.pitch_deg
	camera.distance = look.distance
	resized.connect(sharpen)


## Builds `city` for a screen of `screen` px. `map` = the district of every spot as grey level, laid over the square `from` to `to` (metres).
func open(city: RaidBoardCity, map: Texture2D, from: float, to: float, screen: Vector2) -> void:
	camera.viewport = screen
	if _kept.get("city") != city:
		_kept = _build(city)
		_kept["city"] = city
	for key: String in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = SHADERS[key]
		m.set_shader_parameter(&"district_map", map)
		m.set_shader_parameter(&"map_from", from * look.metre)
		m.set_shader_parameter(&"map_wide", (to - from) * look.metre)
		m.set_shader_parameter(&"metre", look.metre)
		_mats.append(m)
		var node := MeshInstance3D.new()
		node.name = key.capitalize()
		node.mesh = _kept[key]
		node.material_override = m
		_view.add_child(node)
	var puff := QuadMesh.new()
	puff.size = look.smoke_size * look.metre
	puff.center_offset = Vector3(0, puff.size.y * 0.5, 0)
	var sm := ShaderMaterial.new()
	sm.shader = SMOKE
	puff.material = sm
	_smoke.multimesh = MultiMesh.new()
	_smoke.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.multimesh.use_custom_data = true
	_smoke.multimesh.mesh = puff
	_view.add_child(_smoke)


## Lets the kept meshes go.
static func forget() -> void:
	_kept = {}


func _build(city: RaidBoardCity) -> Dictionary:
	var ground := RaidBoardModel.new()
	ground.city = city
	var none := []
	none.resize(city.blocks.size())
	none.fill(0)
	ground.data = {"blocks": none}
	return {"soil": RaidBoardMesher.new(RaidBoardView.LOOK).ground(ground, ALL), "mass": CityViewMesher.new(look.metre).masses(city),
		"road": CityViewMesher.new(look.metre).streets(city, look.deck_height)}


## The places of `model`, and smoke over our ground (thick and dark where it burns).
func set_places(model: CityViewModel) -> void:
	_sites = model.sites
	var at: Array[Vector3] = []  # x, z in metres, how thick
	for id in model.fires:
		for i in 3:
			at.append(Vector3(self.at(id).x + 70.0 * (i - 1), self.at(id).y + 50.0 * (i % 2), 1.0))
	for i in look.smokes:
		if not model.ours.is_empty():
			var p := self.at(model.ours[i % model.ours.size()])
			var turn := RaidBoardEffects.luck(i + 5) * TAU
			p += Vector2.from_angle(turn) * lerpf(120.0, 480.0, RaidBoardEffects.luck(i + 61))
			at.append(Vector3(p.x, p.y, 0.4))
	_smoke.multimesh.instance_count = 0
	_smoke.multimesh.instance_count = at.size()
	var face := camera.transform().basis
	for i in at.size():
		var k := lerpf(0.6, 1.0, RaidBoardEffects.luck(i + 17)) * (1.5 if at[i].z > 0.9 else 1.0)
		_smoke.multimesh.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * k), Vector3(at[i].x, 40.0, at[i].y) * look.metre))
		_smoke.multimesh.set_instance_custom_data(i, Color(RaidBoardEffects.luck(i + 3), at[i].z, 0, 0))


## The city is drawn at the window's own pixels, not at the size it is laid out in.
func sharpen() -> void:
	if is_inside_tree():
		_view.size = Vector2i((size * get_global_transform_with_canvas().get_scale() * get_viewport().get_final_transform().get_scale()).max(Vector2(2, 2)))


## `state[id]` = (power, free, shut, picked), each 0 to 1, of the district with that id.
func set_ground(state: Dictionary) -> void:
	var list := PackedVector4Array()
	list.resize(MOST)
	for id: int in state:
		list[id] = state[id]
	_all(&"ground_state", list)


## Light on places: `spots` = (x, z in metres, reach in metres, strength), at most LAMPS.
func set_spots(spots: Array) -> void:
	var list := PackedVector4Array()
	for s: Vector4 in spots.slice(0, LAMPS):
		list.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	list.resize(LAMPS)
	_all(&"spots", list)


## Fires that still burn: `list` = (x, z in metres, reach in metres, strength), at most FIRES.
func set_fires(list: Array) -> void:
	var out := PackedVector4Array()
	for s: Vector4 in list.slice(0, FIRES):
		out.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	out.resize(FIRES)
	_all(&"fire_spots", out)


## All of the city `share` darker, but for what stands in a light.
func set_hush(share: float) -> void:
	_all(&"all_dark", share)


func _all(key: StringName, value: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, value)


## Shows the city from `pose`: the city point in the middle of the screen, and the metres across it.
func stand(pose: Vector3) -> void:
	camera.ortho = pose.z * look.metre
	camera.target = Vector3(pose.x, 0, pose.y) * look.metre
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.far = look.distance * 2.0


## The pose `share` of the way from `a` to `b`: a place slides on a straight line on the screen while the camera comes closer.
static func between(a: Vector3, b: Vector3, share: float) -> Vector3:
	var wide := exp(lerpf(log(a.z), log(b.z), share))
	var k := share if absf(b.z - a.z) < 1.0 else (wide - a.z) / (b.z - a.z)
	return Vector3(lerpf(a.x, b.x, k), lerpf(a.y, b.y, k), wide)


## REST: every place that counts in `model` inside the look's room.
func rest(model: CityViewModel) -> Vector3:
	var pts := PackedVector2Array()
	stand(Vector3(0, 0, look.least_wide))
	for id in model.in_sight():
		pts.append(pixel(at(id)))
	pts.append(pixel(at(CityViewModel.THEIRS)) - Vector2(0, look.tower_room))  # it stands clear of the Heat line
	var box := PencilShapes.bounds(pts)
	var wide := look.least_wide * maxf(1.0, maxf(box.size.x / look.room.size.x, box.size.y / look.room.size.y))
	return _on(box.get_center(), wide, look.room.get_center())


## PICKED: place `id` from pose `from`, closer, and part of the way to the middle.
func leaned(from: Vector3, id: int) -> Vector3:
	stand(from)
	var px := pixel(at(id))
	return _on(px, from.z * look.lean, px.lerp(look.pull_to, look.pull))


## The pose `wide` metres across that has what is now on screen px `now` on px `on`.
func _on(now: Vector2, wide: float, on: Vector2) -> Vector3:
	var p := camera.unproject(now)
	stand(Vector3(p.x / look.metre, p.z / look.metre, wide))
	var off := camera.target - camera.unproject(on)
	return Vector3((p.x + off.x) / look.metre, (p.z + off.z) / look.metre, wide)


## The px that city point `p` is seen on, `up` metres high.
func pixel(p: Vector2, up: float = 0.0) -> Vector2:
	return camera.project(Vector3(p.x, up, p.y) * look.metre)


## Where place `id` stands (metres).
func at(id: int) -> Vector2:
	return _sites[id]["at"]
