class_name CityViewGround
extends TextureRect
## The browser city from the city view's slant, lit by whose ground it is: a district map says whose each spot is, `set_ground`
## in what state each district is, so that a district's lights go on by one number. It also holds the camera all marks are placed with.

const SHADERS := {"soil": preload("res://shaders/city_view/city_view_soil.gdshader"), "road": preload("res://shaders/city_view/city_view_road.gdshader"),
	"mass": preload("res://shaders/city_view/city_view_mass.gdshader")}
const SKY := preload("res://shaders/city_view/night_sky.gdshader")
const SMOKE := preload("res://shaders/city_view/city_view_smoke.gdshader")
## How many districts, lamps and fires the shaders know (`city_view.gdshaderinc`, `raid_board.gdshaderinc`).
const MOST := 32
const LAMPS := 8
const FIRES := 12
## The nearest thing that is drawn, as a share of the way to what is looked at (low down, close to it).
const CLOSE := 0.05

var look: CityViewLookData
var camera := CityIsoCamera.new()
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _mats: Array[ShaderMaterial] = []


var _smoke := MultiMeshInstance3D.new()
var _sites: Dictionary = {}
var _map: Image
var _map_from := 0.0
var _map_wide := 1.0
var _fronts := PackedVector4Array()
var _reach: Dictionary = {}
## Their HQ.
var tower: CityViewTower


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	tower = CityViewTower.new(look)
	_fronts.resize(MOST)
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


## Shows the city in JSON file `path` on a screen of `screen` px; its meshes are borrowed from the session's holder. `map` = the district of every
## spot as grey level, laid over the square `from` to `to` (metres).
func open(path: String, map: Texture2D, from: float, to: float, screen: Vector2) -> void:
	camera.viewport = screen
	CityMeshes.of_session().open(path, RaidBoardView.LOOK)
	var far := CityMeshes.of_session().borrow_far()
	var meshes := {"soil": far.soil, "road": far.road, "mass": far.mass}
	_map = map.get_image()
	_map_from = from
	_map_wide = to - from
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
		node.mesh = meshes[key]
		node.material_override = m
		_view.add_child(node)
	_all(&"front_wide", look.front_edge * look.metre)
	_view.add_child(tower)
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


## Puts their HQ into the city as a building (`TheirHq`), in place of the small tower and of the houses on its ground.
func put_hq() -> TheirHq:
	var hq := TheirHq.new(look.metre)
	for m in hq.materials:
		for key: StringName in [&"district_map", &"map_from", &"map_wide", &"metre"]:
			m.set_shader_parameter(key, _mats[0].get_shader_parameter(key))
		_mats.append(m)
	var turn := TheirHq.TURN
	_all(&"hq_at", Vector4(TheirHq.FOOT.x * look.metre, TheirHq.FOOT.y * look.metre, cos(turn), sin(turn)))
	_all(&"hq_ground", Vector3(TheirHq.YARD, TheirHq.SIDE, TheirAvenueMesher.TO) * look.metre)
	tower.visible = false
	_view.add_child(hq)
	return hq


## Shows the city from `pose`, with a horizon: haze hides the more the nearer the street is, and the sky has clouds. `stand` ends it.
func stand_before_hq(pose: HqPose) -> void:
	var p := pose.city_pose(look.metre, camera.viewport.x / camera.viewport.y)
	p.put(camera)
	_eye.transform = camera.transform()
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE
	_eye.fov = p.lens
	_eye.near = clampf(pose.eye.y * look.metre * 0.2, 0.08, 400.0)
	_eye.far = pose.reach() * look.metre + 1600.0
	_eye.environment.fog_enabled = true
	_eye.environment.fog_light_color = look.haze
	_eye.environment.fog_density = look.haze_thick * pow(HqPose.face().eye.z / maxf(pose.eye.z, 1.0), 1.5)
	_eye.environment.fog_sky_affect = 0.0
	_night_sky()


func _night_sky() -> void:
	if _eye.environment.sky == null:
		_eye.environment.sky = Sky.new()
		var m := ShaderMaterial.new()
		m.shader = SKY
		_eye.environment.sky.sky_material = m
	_eye.environment.background_mode = Environment.BG_SKY


## A light that spreads from their tower: how far (metres) their light is out, how far ours has come; `keep`: our own ground stays lit.
func set_end_front(theirs_out: float, ours_come: float, keep := true) -> void:
	_all(&"end_front", Vector4(TheirHq.FOOT.x, TheirHq.FOOT.y, theirs_out, ours_come) * look.metre)
	_all(&"end_keep", 1.0 if keep else 0.0)


## The places of `model`, and smoke over our ground (thick and dark where it burns).
func set_places(model: CityViewModel) -> void:
	_sites = model.sites
	tower.position = Vector3(self.at(CityViewModel.THEIRS).x, 0, self.at(CityViewModel.THEIRS).y) * look.metre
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


## `state[id]` = (power, free, shut, 0), each 0 to 1, of the district with that id; power and shut are where its front has been (`set_front`).
func set_ground(state: Dictionary) -> void:
	var list := PackedVector4Array()
	list.resize(MOST)
	for id: int in state:
		list[id] = state[id]
	_all(&"ground_state", list)


## The power of district `id` as a front: it has run `share` (0 to 1) of the way from `from` (metres) to the district's farthest edge, with a
## torn edge that is brighter than what lies behind it. Less share: it runs back. `wakes`: the same front turns shut ground into theirs.
func set_front(id: int, from: Vector2, share: float, wakes: bool = false) -> void:
	run_front(id, from, share * (reach(id, from) + look.front_edge) if share < 1.0 else 1e7, wakes)


## The same, the front `metres` from where it started: districts that share a front share the number.
func run_front(id: int, from: Vector2, metres: float, wakes: bool = false) -> void:
	_fronts[id] = Vector4(from.x, from.y, metres, 0.0) * look.metre
	_fronts[id].w = 2.0 if wakes else 1.0
	_all(&"fronts", _fronts)


## Their tower: which of its bars of light are on, from the foot up, and how far its gate is open (0 to 1).
func set_tower(bars: Array[bool], gate: float) -> void:
	tower.show_state(bars, gate)


## How far (metres) district `id` reaches from `from`.
func reach(id: int, from: Vector2) -> float:
	var key := Vector3(id, from.x, from.y)
	if not _reach.has(key):
		var far := 0.0
		var step := _map_wide / _map.get_width()
		for y in range(0, _map.get_height(), 4):
			for x in range(0, _map.get_width(), 4):
				if roundi(_map.get_pixel(x, y).r * 255.0) == id:
					far = maxf(far, from.distance_to(Vector2(_map_from + x * step, _map_from + y * step)))
		_reach[key] = far
	return _reach[key]


## The spot of district `id` (metres) that is nearest to `p`.
func edge_towards(id: int, p: Vector2) -> Vector2:
	var best := at(id)
	var step := _map_wide / _map.get_width()
	for y in range(0, _map.get_height(), 4):
		for x in range(0, _map.get_width(), 4):
			var q := Vector2(_map_from + x * step, _map_from + y * step)
			if p.distance_squared_to(q) < p.distance_squared_to(best) and roundi(_map.get_pixel(x, y).r * 255.0) == id:
				best = q
	return best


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
	_smoke.visible = true
	camera.ortho = pose.z * look.metre
	camera.target = Vector3(pose.x, 0, pose.y) * look.metre
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.far = look.distance * 2.0
	if _eye.projection != Camera3D.PROJECTION_ORTHOGONAL:
		camera.fov_deg = 0.0
		camera.yaw_deg = look.yaw_deg
		camera.pitch_deg = look.pitch_deg
		_eye.transform = camera.transform()
		_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		_eye.near = 0.05
		_eye.environment.fog_enabled = false
		_eye.environment.background_mode = Environment.BG_COLOR


## Puts our house into the city as a building with a room in it, where our HQ is marked.
func put_home() -> OurHouse:
	var house := OurHouse.new(load(PracticeLookData.CONFIG_PATH), look.metre)
	var p := (at(CityViewModel.HOME) + house.look.stands) * look.metre
	house.position = Vector3(p.x, 0, p.y)
	for m in house.materials:
		m.set_shader_parameter(&"metre", look.metre)
		m.set_shader_parameter(&"home_tint", Palette.CELL_PINK)
		_mats.append(m)
	_view.add_child(house)
	return house


## Shows the city from any `pose`, also low down with a horizon: the air is thin, bluer with distance, and hides nothing. `air`: the distance
## (world units) its thickness is measured by, for a camera that comes close to something (0: the pose's own).
func stand_at(pose: CityPose, air: float = 0.0) -> void:
	if pose.lens <= 0.0:
		stand(Vector3(pose.target.x, pose.target.z, pose.wide) / look.metre)
		return
	pose.put(camera)
	_smoke.visible = false  # its puffs are made for the slant, low down one covers the picture
	_eye.transform = camera.transform()
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE
	_eye.fov = pose.lens
	_eye.near = minf(look.low_near, camera.eye_distance() * CLOSE)
	_eye.far = camera.eye_distance() + look.low_far
	var env := _eye.environment
	env.fog_enabled = true
	env.fog_light_color = look.haze
	env.fog_density = look.low_air * smoothstep(look.pitch_deg, 0.0, pose.pitch) / (air if air > 0.0 else camera.eye_distance())
	env.fog_sky_affect = 0.0
	_night_sky()


## The pose of `stand` as one that `CameraPath` can move from and to.
func as_pose(p: Vector3) -> CityPose:
	return CityPose.new(Vector3(p.x, 0, p.y) * look.metre, look.yaw_deg, look.pitch_deg, p.z * look.metre)


## Our light on the houses round our HQ: how far it reaches (metres) and how strong it is (0: out).
func set_home_light(metres: float, strength: float) -> void:
	var p := at(CityViewModel.HOME) * look.metre
	_all(&"home_light", Vector4(p.x, p.y, metres * look.metre, strength))
	_all(&"home_tint", Palette.CELL_PINK)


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
