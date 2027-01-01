class_name World
extends CityViewGround
## The one city that is never left: one world, one camera, made once and kept for the session. Title, city, street, room, fight, raid and HQ are places in
## it; their screens are layers of drawing and input over it (docs/storyboards/WORLD.md). It is told where to look; what stands there, how the houses rise,
## bow and light up follows from the pose alone, so every picture can be reached from both sides. It never loads, saves or changes state.
##
## World units: 1 metre of city = `look.metre` (0.1), x east, z south, y up. Whatever is put in it (`add_place`) shines by itself: there is no lamp.

## The street of the run at `site` stands.
signal street_ready(site: int)

## Under every screen of the game.
const LAYER := -100
## The picture is the map while it is wider than this (metres), and no more of it is when it is narrower than that.
const MAP_ENDS := Vector2(4200, 2200)
const SKY := preload("res://shaders/world/world_sky.gdshader")
const INK := preload("res://shaders/world/world_ink.gdshader")
## Metres the light front runs until every house it means has changed.
const FULL := 2300.0
const GLOW_FROM := 0.95
const REACH := 800.0
## The render layer of all that is the city itself, and all layers there are.
const CITY := 1 << 19
const EVERYTHING := (1 << 20) - 1
## A block round HOME may have its middle so much farther out than `home_reach` (great blocks come whole).
const HOME_RIM := 400.0
## Metres the line of light runs along the street until it has climbed the highest front of the run.
const RUN_LIGHT := 1800.0
## Metres it climbs for one along the street: house after house lights up whole, no strip of them.
const STEEP := 12.0
## How far the street's haze lets see (world units): from the street, and from over the roofs, between these heights of the eye (metres).
const SEES := Vector2(24.0, 130.0)
const CLEARS := Vector2(38.0, 110.0)
## Between these shares of the way (`fronts`) the light climbs the street's fronts: late and quickly, or they stand there half made.
const CLIMBS := Vector2(0.14, 0.62)
## Light left where all is out: `NIGHT` in world_street.gdshaderinc.
const NIGHT := 0.13
## The city has wholly stepped back (`step_back`) once the camera is so far down at the street (share of `WorldLookData.low`).
const STEPS_BACK_BY := 0.2
## `set_street_power`: as ever.
const POWER_ALL := 1000000.0

const STREET := "res://scripts/ui/world/world_street.gd"
const RAID := "res://scripts/ui/world/world_raid.gd"

static var _session: World

var _path := ""  # of the city's file, once open

var numbers: WorldLookData = load(WorldLookData.CONFIG_PATH)
var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
var _board: RaidBoardLookData = load(RaidBoardLookData.CONFIG_PATH)
var core: GenomeCore
## The run's street (a `WorldStreet`), the raid (a `WorldRaid`) and, below, the hall (a `WorldRoom`): not said by type, or the title would read rooms and
## raid board before its first picture (docs/TECH_SPEC.md, "The start").
var street: Node3D
var raid: Node3D
var _far: CityFar
var _pose: WorldPose
var _before: TextureRect  # `show_before`
var _open := false
## The distance (world units) the air is measured by, for a camera that comes close to something: else the air would close round it. 0: how far the pose looks.
var air_from := 0.0
## The air of a run that climbs over the city.
var air := ClimbAir.new()
## Our own house, once `build_house` put it here.
var our_house: OurHouse
var _borrowers: Array[Node] = []
## A won city keeps the map's colours when it is seen from afar and low (`set_won`).
var _won := false
var _shared: Array[ShaderMaterial] = []  # all that take the World's numbers
var _house: ShaderMaterial
var _home_house: ShaderMaterial
var _home_node: Node3D
## The closed hall the camera may stand in (a `WorldRoom` puts itself here): from in there nothing of the city is drawn.
var hall: Node3D = null:
	set(v):
		hall = v
		_look_out()
var _harbour: ShaderMaterial
var _home := Vector2.INF
var _sky := ShaderMaterial.new()
var _ink := MeshInstance3D.new()
var _ink_mat := ShaderMaterial.new()
var _state := {}
var _spots: Array = []
var _spot_share := -1.0
var _been := {}  # sites whose street was seen before: the way down is shorter
var _run: CameraRun
var _power := POWER_ALL  # metres round the street's site that have light
## What is done while the camera stands, so that it does not have to be done in a flight. Null: all done, or there is no screen.
var _first: FirstUses = FirstUses.new(_view) if DisplayServer.get_name() != "headless" else null
var _stood: WorldPose
var _early := false  # it may be done before the city is open, too
var _out := 0.0  # how far the lights are out (`set_dark`)
var _stepped := 0.0  # how far the city behind the street has stepped back
var _down_at := 0.0  # how far the camera is down at the street
var _turned := 0.0  # degrees the picture has turned while the street was waited for


## The session's own, under every screen; made when it is first asked for.
static func of_session() -> World:
	if not is_instance_valid(_session):
		_session = World.new()
		var under := CanvasLayer.new()
		under.name = "World"
		under.layer = LAYER
		under.add_child(_session)
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(under)
		_session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_session.visible = false
	return _session


func _init(p_look: CityViewLookData = null) -> void:
	super(p_look if p_look != null else load(CityViewLookData.CONFIG_PATH) as CityViewLookData)


## Drawn as long as `screen`, or another one that borrowed it, is in the tree: under the screens that have not moved here yet it costs nothing.
func lend(screen: Node) -> void:
	if screen in _borrowers:
		return
	_borrowers.append(screen)
	screen.tree_exited.connect(_back.bind(screen), CONNECT_ONE_SHOT)
	visible = true


func _back(screen: Node) -> void:
	_borrowers.erase(screen)
	visible = not _borrowers.is_empty()


## See CityViewGround. The second screen that opens it finds it as it is.
func open(path: String, map: Texture2D, from: float, to: float, screen: Vector2) -> void:
	camera.viewport = screen
	if _open:
		return
	super(path, map, from, to, screen)
	_open = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_path = path
	self_modulate.a = 0.0  # what is in the picture before it was drawn once is not ours
	RenderingServer.frame_post_draw.connect(_drawn_once, CONNECT_ONE_SHOT)
	_far = CityMeshes.of_session().borrow_far()
	for part: String in SHADERS:
		var m := (_view.get_node(part.capitalize()) as MeshInstance3D).material_override as ShaderMaterial
		m.shader = WorldShaders.of(part)
		_shared.append(m)
	var puff := (_smoke.multimesh.mesh as QuadMesh).material as ShaderMaterial
	puff.shader = WorldShaders.of("smoke")
	_shared.append(puff)
	_house = _house_like(_mats[0])
	_home_house = _house_like(_mats[0])
	_home_house.set_shader_parameter(&"home_house", 1.0)
	_give([_house, _home_house] as Array[ShaderMaterial], &"their_life", look.their_life)
	_harbour = _house_like(_mats[0])
	_harbour.shader = WorldHarbour.SHADER
	add_place(WorldHarbour.build(layer.harbour, look.metre, _harbour, _far.yards))
	core = tower
	_shared.append_array(core.materials())
	for part: ShaderMaterial in [_mats[SHADERS.keys().find("mass")], _mats[SHADERS.keys().find("road")], _house, _home_house]:
		core.light_up(part)
	var env := _eye.environment
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = numbers.air_color
	env.fog_sky_affect = 0.0
	_sky.shader = SKY
	_sky.set_shader_parameter(&"plain", look.sky)
	_sky.set_shader_parameter(&"street", numbers.street_sky)
	_ink.name = "Ink"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_ink.mesh = quad
	_ink.extra_cull_margin = 16000.0
	_ink_mat.shader = INK
	_ink_mat.render_priority = 10
	_ink.material_override = _ink_mat
	add_place(_ink)
	for n in _view.get_children():
		if n is VisualInstance3D and n != _ink or n == core:
			outdoors(n)
	_give(_shared, &"block_map", _far.blocks.texture())
	_give(_shared, &"hand_map", _hand_map())


## All that `node` shows is city: it is left out while the camera stands in a closed hall. What nobody marked is always drawn.
static func outdoors(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = CITY
	for n in node.get_children():
		outdoors(n)


func _drawn_once() -> void:
	self_modulate.a = 1.0
	if _before != null:
		_before.queue_free()
		_before = null


## `picture` stands where the city will be until it has been drawn once: its first picture takes seconds on a cold card.
func show_before(picture: Texture2D) -> void:
	_before = TextureRect.new()
	_before.texture = picture
	_before.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_before.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_before.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_before.show_behind_parent = true
	add_child(_before)
	_before.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The city stands (somebody has opened it).
func is_open() -> bool:
	return _open


## Puts `node` into the world. It belongs to whoever puts it there, and goes when they free it.
func add_place(node: Node3D) -> void:
	_view.add_child(node)


## Near houses round `at` (metres), our own HQ, for good: the title and the wheel of `/root` stand there. They come when they are built.
func keep_home(at: Vector2) -> void:
	if _home == at:
		return
	_home = at
	_meshes_stand()
	CityMeshes.of_session().prepare_home(at, numbers.home_reach)


## The session's meshes may have been closed since we opened: they are opened again, and a street that waits for the old ones goes.
func _meshes_stand() -> void:
	if _path != "" and not CityMeshes.of_session().is_open():
		drop_street()
		CityMeshes.of_session().open(_path, _board)


## Starts to build the street of the run at `site`, whose place the city view has set (`set_places`); as soon as it is picked, not when it is needed.
## The one before goes, unless it is the same.
## `stretch`: which of the streets that share the place (0 to 2, `WorldCityLayerData.others`). A street with other rooms than the one that stands is built anew.
## `kinds`: what stands in the rooms, id ("r<step>_<lane>") -> {kind (StreetRoomKit), elite}; where the run has none the front stays whole. None at all: by column.
func prepare_street(site: int, art_seed: int, kinds: Dictionary = {}, stretch: int = 0) -> void:
	_meshes_stand()
	var which := layer.street_of(site, stretch)
	if which.x < 0 or street != null and street.site == site and street.stretch == stretch and (kinds.is_empty() or street.kinds == kinds):
		return
	drop_street()
	var plan := layer.plan_of(_far.city, site, at(site), numbers.run_long, look.metre, stretch)
	street = (load(STREET) as GDScript).new(site, plan, art_seed, _house, numbers, look.metre, kinds)
	street.stretch = stretch
	add_place(street)


## A hole in the street for a room behind the window of bay `id`, one at a time ("" = none). `into` takes a point of the world into the window's own box
## (x and y from its middle, z out of the house); `half`: half the window, half the hall behind the wall; `deep`: from where before the window, through
## the wall to here, to the hall's end (z). Front, signs and house draw nothing in it, and World's own shallow bay is not seen.
func open_bay(id: String, into := Transform3D.IDENTITY, half := Vector4.ZERO, deep := Vector3.ZERO) -> void:
	if street == null:
		return
	for one: String in street.fronts.rooms:
		(street.fronts.rooms[one] as MeshInstance3D).visible = one != id
	var lists: Array[Array] = [_shared, street.mats]
	for list: Array[ShaderMaterial] in lists:
		_give(list, &"street_hole", Projection(into))
		_give(list, &"hole_half", Vector4.ZERO if id == "" else half)
		_give(list, &"hole_deep", deep)


## The raid that `stage` shows stands in the World from now on, with the houses of `near` (CityMeshes.borrow_near); its light front has not left the site yet
## (`WorldRaid.front`). A raid that stands already stays as it is. The stage's camera is the World's for so long. The one before leaves.
func open_raid(stage: Node, near: CityNear) -> Node3D:
	if raid != null and raid.stage == stage:
		return raid
	if raid != null:
		raid.leave()
	raid = (load(RAID) as GDScript).new(self, stage, near)
	return raid


## True when the street of `site` stands (its `stretch`-th).
func has_street(site: int, stretch: int = 0) -> bool:
	return street != null and street.site == site and street.stretch == stretch and street.is_done()


## The run is over and the camera is up again: its street goes.
func drop_street() -> void:
	if street == null:
		return
	CityMeshes.of_session().drop_spot(street.middle())
	street.queue_free()
	street = null
	_stepped = 0.0
	set_dark(0.0)
	open_bay("")
	_levels()


## The stand in the prepared street from which its house at `u` metres past the site is looked at.
func street_pose(u: float, across: float = 0.0) -> WorldPose:
	var s: WorldStreetPlan = street.plan
	var p := s.point(u, 12.0) * look.metre
	return WorldPose.new(Vector3(p.x, numbers.street_up * look.metre, p.y), rad_to_deg(atan2(-s.far.y, s.far.x)) + numbers.street_turn, numbers.street_pitch,
		(across if across > 0.0 else numbers.street_across) * look.metre, numbers.street_lens)


## Where the way down from the city ends: before the run's first rooms, with the next ones coming into the picture.
func first_pose() -> WorldPose:
	var columns: Array[Dictionary] = street.plan.columns
	return street_pose(numbers.first_stand + (float(columns[0]["u"]) if not columns.is_empty() else 0.0))


## The stand from which the whole run is seen.
func run_pose() -> WorldPose:
	return street_pose((street.plan.from_u + street.plan.to_u) * 0.5, numbers.run_across)


## Down from where the camera stands to `pose` in the prepared street: long the first time at a site, short from then on. A street that is not built yet is
## waited for high over it, where the picture turns slowly on; a press ends the move at once.
func descend(pose: WorldPose) -> CameraRun:
	var long := numbers.down_again if _been.has(street.site) else numbers.down_first
	_been[street.site] = true
	_turned = 0.0
	_run = CameraRun.start(self, CameraPath.new(shown()).to(pose, long), _down.bind(pose))
	return _run


## Builds what is left of the prepared street now, for who cannot wait for it (a press, a still).
func finish_street() -> void:
	if street != null and not street.is_done():
		street.finish()
		_joined()


## Only so many `metres` round the site of the prepared street have light: for a site that loses its power, and gets it back. POWER_ALL: as ever.
func set_street_power(metres: float) -> void:
	_power = metres
	_levels()


## Up out of the street to `pose` over the city, in `seconds` (none: as the World has it).
func ascend(pose: WorldPose, seconds: float = 0.0) -> CameraRun:
	return go(CameraPath.new(shown()).to(pose, seconds if seconds > 0.0 else numbers.up_seconds))


## The lights of the street and of all that is seen from it: 0 on, 1 out. What shines on its own: `WorldStreet.set_front_light`, `keep_sign`.
func set_dark(share: float) -> void:
	_out = share
	_dim_city()
	if street != null:
		_give(street.mats, &"street_dark", share)


## The city behind the prepared street steps back, 0 not at all, 1 by `WorldLookData.steps_back`; the street keeps its light. For whoever shows the
## whole run. It comes back by itself as the camera leaves the street for the city.
func step_back(share: float) -> void:
	if share != _stepped:
		_stepped = share
		_dim_city()


func _dim_city() -> void:
	var behind := _stepped * numbers.steps_back * smoothstep(0.0, STEPS_BACK_BY, _down_at) / (1.0 - NIGHT)
	_give(_shared, &"street_dark", maxf(_out, behind))


## Runs `path` (of `WorldPose`s) with the one camera; start it from `shown()`.
func go(path: CameraPath) -> CameraRun:
	_run = CameraRun.start(self, path, show_from)
	return _run


func _down(p: WorldPose, goal: WorldPose) -> void:
	if not street.is_done() and p.wide < numbers.wait_across * look.metre:
		if p.same_as(goal):  # a press, or no motion at all: the player's own cut
			finish_street()
		elif is_instance_valid(_run):
			_run.hold()
	if _turned > 0.0:
		p = WorldPose.from(p.leaned(1.0, _turned * smoothstep(goal.wide, numbers.wait_across * look.metre, p.wide)))
	show_from(p)


## Does what it can before it is open, under a screen that stands: the first uses of its shaders. Nobody sees it.
func warm_up() -> void:
	_early = _first != null and not _open


## Draws one picture nobody sees, of what is open now: what is drawn for the first time in it is not in the first one that is shown.
func draw_unseen() -> void:
	if visible:
		return
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## Nothing is left of what is done once while the camera stands, or before.
func is_warm() -> bool:
	return _first == null


func _process(delta: float) -> void:
	if not _open:
		if _early:
			_early = not _first.step()
			if not _early:
				_first = null
		return
	if _home_house != null and _home != Vector2.INF and CityMeshes.of_session().is_home_ready(_home) and not _view.has_node("Home"):
		_house_warming()
	if air.go(delta / numbers.air_seconds if DisplayServer.get_name() != "headless" and not Settings.reduce_effects else 1.0):
		_levels()
	if street == null or street.is_done():
		if _first != null and _stands() and _first.step():
			_first = null
		return
	if street.work(numbers.build_ms):
		_joined()
		if is_instance_valid(_run):
			_run.go_on()
	elif is_instance_valid(_run) and _run.running() and not _run.motion_running():  # it waits
		_turned += numbers.wait_turn * delta
		show_from(WorldPose.from(_pose.leaned(1.0, numbers.wait_turn * delta)))


## The camera is where it was a frame ago, whoever moves it.
func _stands() -> bool:
	var stood := _stood
	_stood = shown()
	return stood != null and _stood != null and stood.same_as(_stood)


## Our own house as a building with a room in it, by the spot of our HQ; made once, the title, the first night and practice share it.
func build_house() -> OurHouse:
	if our_house == null:
		our_house = OurHouse.new(load(PracticeLookData.CONFIG_PATH), look.metre)
		var p := (at(CityViewModel.HOME) + our_house.look.stands) * look.metre
		our_house.position = Vector3(p.x, 0, p.y)
		for m in our_house.materials:
			m.set_shader_parameter(&"metre", look.metre)
			m.set_shader_parameter(&"home_tint", Palette.CELL_PINK)
			_mats.append(m)
		add_place(our_house)
	return our_house


## Waits for the houses round our HQ, for who cannot do without them (a film, a still).
func finish_home() -> void:
	if _home != Vector2.INF and not _view.has_node("Home"):
		_house_warming()


func _house_warming() -> void:
	var near := CityMeshes.of_session().borrow_home(_home)
	_home_node = near.stand("Home", _home_house)
	outdoors(_home_node)
	add_place(_home_node)
	_give(_shared, &"home_quarter", near.texture())


func _joined() -> void:
	var s: WorldStreetPlan = street.plan
	var m := look.metre
	_give(street.mats, &"block_map", _far.blocks.texture())
	_give(street.mats, &"hand_map", _hand_map())
	for list: Array[ShaderMaterial] in [_shared, street.mats]:
		_give(list, &"street_at", Vector4(s.at.x * m, s.at.y * m, s.along.x, s.along.y))
		_give(list, &"hand_quarter", street.near.texture())
		_give(list, &"street_first", s.first_v())
	_levels()
	street_ready.emit(street.site)


func _hand_map() -> Vector4:
	return Vector4(CityBlockMap.FROM * look.metre, CityBlockMap.FROM * look.metre, CityBlockMap.WIDE * look.metre, 1.0 / look.metre)


## The raid's houses in the city view's light; they know the districts by what `like` knows.
func _house_like(like: ShaderMaterial) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WorldShaders.of("house")
	for key: StringName in [&"district_map", &"map_from", &"map_wide", &"front_wide", &"quarter_map", &"quarter_at", &"our_quarters"]:
		m.set_shader_parameter(key, like.get_shader_parameter(key))
	for key: String in ["rust", "neon", "warm", "cool"]:
		if _board.get(key) != null:
			m.set_shader_parameter(key, _board.get(key))
	m.set_shader_parameter(&"metre", look.metre)
	m.set_shader_parameter(&"roofs_lit", numbers.roofs_lit)
	_mats.append(m)
	_shared.append(m)
	return m


## The game ends, or a campaign was lost: from now on near houses go dark with the front of their ground as well. `share`: how dark; 0 takes it
## back, after a power cut that was not the end (the first night).
func end_of_lights(share: float = 1.0) -> void:
	_give([_house, _home_house] as Array[ShaderMaterial], &"lights_out", share)


## Whether the streets glow where a front runs, as they do when power comes; light that goes out for good does not.
func glow_front(on: bool) -> void:
	_all(&"front_hot", look.front_hot if on else 0.0)


## The edge of a front in `light`, for as long as it runs; without one white-hot again.
func tint_front(light: Variant = null) -> void:
	_all(&"front_first", null if light == null else Vector3((light as Color).r, (light as Color).g, (light as Color).b))


static func _give(list: Array[ShaderMaterial], key: StringName, value: Variant) -> void:
	for m in list:
		m.set_shader_parameter(key, value)


## The whole city is ours: also from afar with a horizon each of its quarters has the colour it has on the map. Until `drop_fronts`.
func set_won() -> void:
	_won = true
	_levels()


## See CityViewGround.
func drop_fronts(ids: Array[int]) -> void:
	super(ids)
	if _won:
		_won = false
		_levels()


func set_ground(state: Dictionary) -> void:
	_state = state
	super(state)


## See CityViewGround. The light on a place goes out as the eye comes down to it: from close by it would be pale slabs.
func set_spots(spots: Array) -> void:
	_spots = spots
	_spot_share = -1.0
	_fade_spots()


func _fade_spots() -> void:
	var share := 1.0 if _pose == null else 1.0 - falls(_pose.wide / look.metre, numbers.spot_out)
	if share == _spot_share:
		return
	_spot_share = share
	super.set_spots(_spots.map(func(s: Vector4) -> Vector4: return Vector4(s.x, s.y, s.z, s.w * share)))


## See CityViewGround: the city view's own stand, on the slant.
func stand(pose: Vector3) -> void:
	show_from(on_slant(pose))


## A stand of the city view (`rest`, `leaned`) as a pose of the World.
func on_slant(pose: Vector3) -> WorldPose:
	return WorldPose.new(Vector3(pose.x, 0, pose.y) * look.metre, look.yaw_deg, look.pitch_deg, pose.z * look.metre, 0.0)


## The stand the player sees now.
func shown() -> WorldPose:
	return _pose


## The picture stands still while a panel lies over all of it (`on`).
func freeze(on: bool) -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_WHEN_VISIBLE


## What shines blooms as the city view has it, `share` of the way to `intensity`, from `threshold` on.
func set_glow(share: float, intensity: float, threshold: float) -> void:
	_eye.environment.glow_intensity = lerpf(look.bloom, intensity, share)
	_eye.environment.glow_hdr_threshold = lerpf(GLOW_FROM, threshold, share)


## The camera stands at `pose`; everything else follows from it.
func show_from(pose: CityPose) -> void:
	_pose = pose if pose is WorldPose else WorldPose.from(pose)
	pose.put(camera)
	_eye.transform = camera.transform()
	if pose.lens > 0.0:
		_eye.projection = Camera3D.PROJECTION_FRUSTUM  # a Camera3D takes no lens under 1 degree, a frustum does
		_eye.near = maxf(0.1, camera.eye_distance() * 0.02)
		_eye.size = pose.wide * _eye.near / camera.eye_distance()
		_eye.far = camera.eye_distance() + (CityBlockMap.WIDE * look.metre if pose.pitch < 30.0 else 1400.0)
	else:
		_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		_eye.size = pose.wide
		_eye.near = 0.05
		_eye.far = look.distance * 2.0
	_look_out()
	_levels()


func _look_out() -> void:
	var within: bool = is_instance_valid(hall) and _pose != null and _pose.lens > 0.0 and hall.holds(_eye.position, _eye.near)
	_eye.cull_mask = EVERYTHING & ~CITY if within else EVERYTHING


## What stands where the camera looks (WORLD.md 3).
func _levels() -> void:
	if _pose == null or not _open:
		return
	var wide := _pose.wide / look.metre
	var here := 0.0
	if street != null and street.is_done():
		var off := (Vector2(_pose.target.x, _pose.target.z) / look.metre).distance_to(street.plan.at)
		here = 1.0 - smoothstep(wide * numbers.at_street.x + numbers.at_street.y + numbers.run_long, wide * numbers.off_street.x + numbers.off_street.y + numbers.run_long, off)
		if air.is_there():
			here = 1.0
	var deep := smoothstep(34.0, 12.0, _pose.pitch) if _pose.lens > 0.0 else 0.0
	var low := falls(wide, numbers.low) * here
	var run := falls(wide, numbers.fronts) * here
	_eye.environment.fog_density = numbers.air * deep * (1.0 - low) / air.reach_now(air_from if air_from > 0.0 else camera.eye_distance())
	_sky.set_shader_parameter(&"deep", deep)
	_give(_shared, &"low_eye", deep)
	_give(_shared, &"low_fronts", low)
	if low != _down_at:
		_down_at = low
		_dim_city()
	set_on_map((1.0 - falls(wide, MAP_ENDS)) * (1.0 - (1.0 - smoothstep(numbers.won_map.x, numbers.won_map.y, camera.eye().y / look.metre) if _won else deep)))
	_give(_shared, &"won_far", map_share if _won and _pose.lens > 0.0 else 0.0)
	neon.visible = not _won  # its words are laid out for the map
	_give(_shared, &"from_low", deep)
	_sky.set_shader_parameter(&"low", low)
	_ink.visible = low > 0.0
	_ink_mat.set_shader_parameter(&"low", low)
	_ink_mat.set_shader_parameter(&"eye", camera.eye_distance())
	_home_house.set_shader_parameter(&"stuff", deep)
	_house.set_shader_parameter(&"stuff", falls(wide, numbers.stuff))
	if _home_node != null:
		CityNear.fit(_home_node, deep)
	if street != null and street.houses != null:
		CityNear.fit(street.houses, falls(wide, numbers.stuff))
	if _home != Vector2.INF:
		var eye := _eye.position.y / look.metre if _pose.lens > 0.0 else INF
		var share := 1.0 if eye <= numbers.home_eye.y else (0.0 if eye >= numbers.home_eye.x else falls(eye, numbers.home_eye))
		if _home_node != null:
			_home_node.visible = share > 0.0
		_give(_shared, &"hand_home", Vector4(_home.x * look.metre, _home.y * look.metre, (numbers.home_reach + HOME_RIM + numbers.home_turn) * share, numbers.home_turn))
	var lists: Array[Array] = [_shared]
	if street != null:
		street.visible = here > 0.0
		if street.is_done():
			street.fronts.root.visible = run > 0.0
			street.road.visible = run > 0.0
			var high := _eye.position.y / look.metre
			street.fronts.show_seen(falls(wide, numbers.wet) * here > 0.0 and high < numbers.mirrors_to, high < numbers.cars_to)
			lists.append(street.mats)
			var foot: Vector2 = street.plan.point(0.0, 20.0) * look.metre
			var rises := falls(wide, numbers.houses) * here * smoothstep(numbers.houses_to.y, numbers.houses_to.x, high)
			street.houses.visible = rises > 0.0  # all of them lie flat in the ground
			_give(_shared, &"hand_site", Vector4(foot.x, foot.y, FULL * rises, REACH))
	var sees := lerpf(SEES.x, SEES.y, smoothstep(CLEARS.x, CLEARS.y, _eye.position.y / look.metre))
	var far := air.haze_now(Vector2(0.0, sees))
	for list: Array[ShaderMaterial] in lists:
		_give(list, &"street_front", Vector4(RUN_LIGHT * pow(smoothstep(CLIMBS.x, CLIMBS.y, run), 2.0) if run < 1.0 else RUN_LIGHT, STEEP, 0.0, low))
		_give(list, &"street_power", _power)
		_give(list, &"lead", Vector3(air.lead.x * air.share, air.lead.y, air.lead.z))
		_give(list, &"street_eye", Vector2(maxf(camera.eye_distance(), far.x) if _pose.lens > 0.0 else look.distance, far.y))
		_give(list, &"street_near", lerpf(17.0, 400.0, falls(wide, numbers.wet)))
		_give(list, &"street_wet", RUN_LIGHT * pow(falls(wide, numbers.wet) * here, 2.0))
		_give(list, &"sight", Vector4(tan(deg_to_rad(_pose.pitch)) * lerpf(1.0, 0.3, low), 6.0, falls(wide, numbers.bow) * here * smoothstep(0.0, 4.0, _pose.pitch) * _across(), 15.0))
	_fade_spots()
	if low > 0.0 or wide < numbers.spot_out.x:
		var ground := {}
		for id: int in _state:  # the light on the chosen place goes out as the eye comes down into it
			var q: Vector4 = _state[id]
			ground[id] = Vector4(q.x, q.y, q.z, q.w * maxf(air.spot * air.share, 1.0 - falls(wide, numbers.spot_out)))
		super.set_ground(ground)


## How much the houses of the street's near side stand in the way: when the camera looks across the street (1) and not along it (0), or down on it.
func _across() -> float:
	if street == null or not street.is_done():
		return 1.0
	var yaw := deg_to_rad(_pose.yaw)
	return maxf(smoothstep(numbers.bow_across.x, numbers.bow_across.y, Vector2(cos(yaw), -sin(yaw)).dot(street.plan.far)),
			smoothstep(numbers.bow_steep.x, numbers.bow_steep.y, _pose.pitch))


## 0 while the picture is wider than `pair.x` metres, 1 when it is narrower than `pair.y`; even in how often it halves.
static func falls(wide: float, pair: Vector2) -> float:
	return smoothstep(0.0, 1.0, log(pair.x / wide) / log(pair.x / pair.y))


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if _first != null:
		_first.stop()
	if _session == self:
		_session = null
		CityMeshes.of_session().rest()
	if is_instance_valid(_ink) and _ink.get_parent() == null:
		_ink.free()  # let go before it was ever on the screen
