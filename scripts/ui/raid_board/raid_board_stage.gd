class_name RaidBoardStage
extends TextureRect
## The real city under a slow-burn raid: the 3D ground, buildings and streets, dimmed so the marks lead, with the raid's
## own streets as a blueprint on the actual street grid. The raid changes its light: a BLACKOUT puts the windows out,
## a CAR FIRE lights the walls. It also holds the camera every mark is placed with.

## The camera stands somewhere new. Whoever draws the city in its place follows it.
signal aimed
## The board is held (`on`): nothing is drawn anew.
signal frozen(on: bool)

const SPOTS := 12
## So many shadows a fire throws at once (raid_board.gdshaderinc).
const FIRE_SHADES := 8
## As many places can make the streets round them shine.
## The steel of a gate is all there when the camera is so near (near()); its symbol goes there too.
const GATE_SEEN := 0.5
const AIR := preload("res://shaders/raid_board/raid_air.gdshader")
const SHADERS := {
	"ground": preload("res://shaders/raid_board/raid_ground.gdshader"), "building": preload("res://shaders/raid_board/raid_building.gdshader"),
	"shadow": preload("res://shaders/raid_board/raid_shadow.gdshader"), "street": preload("res://shaders/raid_board/raid_street.gdshader"),
	"plan": preload("res://shaders/raid_board/raid_plan.gdshader"), "road": preload("res://shaders/raid_board/raid_road.gdshader"),
	"mirror": preload("res://shaders/raid_board/raid_mirror.gdshader"),
}
## Camera width used to measure the raid before it is fitted.
const MEASURE := 1000.0
## The camera goes back by this much at a time until nobody stands under the big sticker.
const FURTHER := 1.1
## City drawn past the edges of the screen (metres), so a tower's foot off screen still shows its top.
const OVERDRAW := 160.0
## The blueprint is out of the picture when so much of the city is what it is made of.
const PLAN_GONE := 0.9
## From this much `stuff` on there are lights in the wet (`raid_mirror.gdshader`).
const WET_FROM := 0.01
## On the way in from the city the blueprint comes up in this last share of it.
const PLAN_RISES := 0.31
## In `hush_in` seconds the city is there but for e to the minus this.
const HUSH_FOLLOW := 3.0
const HUSH_COMES := 4.0  # a second, for a passing one

## City points where a part wants no lamp post before what it shows.
var bared := PackedVector2Array()
var look: RaidBoardLookData
var camera := CityIsoCamera.new()
## Where the camera of the city stood as the way in began; null: as the look says.
var arrive_pose: CityIsoCamera
var model: RaidBoardModel
## What the raid does to the city: foam and flames; the objects of the other traps; the units as models.
var effects: RaidBoardEffects
var props: RaidBoardProps
var works: RaidBoardWorks
var figures: RaidBoardFigures
var bits: RaidBoardBits
## The traps' stickers on the road, for when the camera is down there.
var stickers: RaidBoardFlatStickers
var _view := SubViewport.new()
var _place: Node = _view  # where what is in the city hangs: its own view, or the one world (`hang_in`)
var _eye := Camera3D.new()
var _mats: Dictionary = {}
var _meshes: Dictionary = {}
var _said: Dictionary = {}  # what `_all` told them last
var _home_ortho := MEASURE
var _home := Vector3.ZERO
var _whole_ortho := MEASURE  # the whole raid's picture; `_home` is the part of it the raid is about now (RaidBoardFraming)
var _whole := Vector3.ZERO
var _hush := Vector4.ZERO
var _hush_left := 0.0
## How far, how wide and round what a cue has the city step back, for as long as it wants to.
var _hush_goal := Vector4.ZERO
var _hush_kept := false
var _strike := Vector4.ZERO  # what was hit just now: x, z and reach of its light (world), what is left of it
var _strike_fades := 1.0  # in so many seconds
var _barred: RaidBoardShutWays  # and those nobody gets through
var _ways: RaidBoardLitWays  # the streets that may take what is in hand
var _ways_share := 0.0
var _ways_least := 0.0
## Which streets of the raid somebody uses.
var in_use: RaidBoardInUse
## So much less light the city under the map has now: they are in their last turn.
var dusk := 0.0
var _used: Dictionary = {}  # the frame `in_use` has seen
var _floor: RaidBoardFloor  # the light on the city under the map
var _shine := PackedFloat32Array()  # per street: the light it has now
var _shine_image: Image
var _shine_map: ImageTexture
## How far down in the street the camera is: 0 above the map, 1 all the way; and what things are of their size there.
var low := 0.0
var _sunk := Vector3.ZERO
var _fire_shaded := false
## The room of the screen the raid keeps to (px at 1080p): less than all of it while panels stand there.
var safe := Vector4.ZERO
var bulk := 1.0
## Warm lights in the street that parts put there and take away: key -> world x, z, how far each reaches (world units), how strong (as a fire's).
var lamps: Dictionary = {}
## Shots, and the light they throw.
var gunfire: RaidBoardGunfire
## How else than usual the camera stands down in the street (degrees): turned by x, lower by y.
var stand := Vector2.ZERO
var _air := ColorRect.new()


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	safe = look.safe
	name = "Stage"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.name = "City"
	PictureQuality.follow(_view)
	_view.own_world_3d = true
	add_child(_view)
	texture = _view.get_texture()
	_air.name = "Air"
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var air := ShaderMaterial.new()
	air.shader = AIR
	air.set_shader_parameter(&"haze", look.haze)
	air.set_shader_parameter(&"rain", look.rain)
	_air.material = air
	_air.visible = false
	add_child(_air)
	resized.connect(_sharpen)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	# what shines blooms: lamps, symbols, fire
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = look.bloom
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_WIDTH
	_view.add_child(_eye)
	for key: String in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = SHADERS[key]
		_mats[key] = m
		var node := MeshInstance3D.new()
		node.name = key.capitalize()
		node.material_override = m
		node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		_view.add_child(node)
		_meshes[key] = node
	(_mats["shadow"] as ShaderMaterial).render_priority = -1
	var mirror := _mats["mirror"] as ShaderMaterial
	mirror.render_priority = -2  # under every shadow and all that lies on the street
	mirror.set_shader_parameter(&"metre", look.metre)
	mirror.set_shader_parameter(&"road_half", look.road_lane)
	mirror.set_shader_parameter(&"walk_half", look.road_half)
	_all(&"torch_far", look.torch_far * look.metre)
	(_mats["plan"] as ShaderMaterial).render_priority = 1
	effects = RaidBoardEffects.new(look)
	_view.add_child(effects)
	props = RaidBoardProps.new(look)
	_view.add_child(props)
	props.boxes.drops.connect(_shadow)
	props.debris.lit.connect(_lit)
	stickers = RaidBoardFlatStickers.new(look)
	_view.add_child(stickers)
	works = RaidBoardWorks.new(look, props)
	_view.add_child(works)
	figures = RaidBoardFigures.new(look)
	bits = RaidBoardBits.new(look)
	figures.bits = bits
	figures.touched = effects.touch
	figures.pulled.connect(effects.tug)  # JOIN (acts): the foam stretches as one pulls at it
	_view.add_child(figures)
	figures.blows.debris = props.debris
	gunfire = RaidBoardGunfire.new(look)
	_view.add_child(gunfire)
	_view.add_child(bits)
	_all(&"far_light", look.far_light)
	_all(&"map_light", look.map_light)
	_all(&"map_hues", look.map_hues)
	_all(&"map_roads", look.map_roads)
	_all(&"focus_fall", look.far_fall * look.metre)
	_all(&"fire_color", look.fire)
	_all(&"quarter_map", CityQuarters.build().texture())  # the same quarters as the city view's
	_all(&"quarter_at", Vector2(CityBlockMap.FROM, CityBlockMap.WIDE) * look.metre)
	_all(&"hue_map", CityHues.picture((load(CityViewLookData.CONFIG_PATH) as CityViewLookData).our_hues, CityViewGround.MOST))  # and the same hues of ours
	_all(&"hue_at", CityHues.at(look.metre))
	(_mats["ground"] as ShaderMaterial).set_shader_parameter(&"hatch", look.border_dmz)
	(_mats["ground"] as ShaderMaterial).set_shader_parameter(&"metre", look.metre)
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"metre", look.metre)
	(_mats["building"] as ShaderMaterial).set_shader_parameter(&"metre", look.metre)
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"far_tone", look.asphalt)
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"road_half", look.road_lane)
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"lamp_step", look.lamp_step)
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"lamp_high", look.lamp_high)
	for key: String in ["street", "plan"]:
		(_mats[key] as ShaderMaterial).set_shader_parameter(&"asphalt", look.asphalt)
		(_mats[key] as ShaderMaterial).set_shader_parameter(&"plan_fill", look.plan_fill)


func _all(key: StringName, value: Variant) -> void:
	if _said.has(key) and typeof(_said[key]) == typeof(value) and _said[key] == value:
		return
	_said[key] = value
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter(key, value)


## The city is drawn at the window's own pixels, not at the canvas size it is laid out in.
func _sharpen() -> void:
	if is_inside_tree():
		_view.size = Vector2i((size * get_viewport().get_final_transform().get_scale()).max(Vector2(2, 2)))


## Builds the city round `p_model`'s raid and frames it for a screen of `screen` px; `near`: its houses and streets, built before (CityMeshes).
func show_raid(p_model: RaidBoardModel, screen: Vector2, near: CityNear = null) -> void:
	model = p_model
	safe = look.safe
	_sharpen()
	_fit(screen)
	var area := _seen(screen)
	var mesher := RaidBoardMesher.new(look)
	var houses: MeshInstance3D = _meshes["building"]
	for tile in houses.get_children():
		tile.free()
	if near != null:
		houses.mesh = null
		near.hang(houses, _mats["building"])  # in tiles: what is out of the picture is not drawn
		_fit_houses()
		mesher.lamps = near.lamps
		mesher.yard_cars = near.yard_cars
		var made := {"ground": near.ground, "shadow": near.shades, "street": near.streets, "plan": near.plan, "road": near.roads, "mirror": near.mirrors}
		for key: String in made:
			(_meshes[key] as MeshInstance3D).mesh = made[key]
	else:
		_build(mesher, area)
	var box: Array = model.data["box"]
	_all(&"focus_box", Vector4(box[0], box[1], box[2], box[3]) * look.metre)
	effects.open(model)
	_draw_at_once()
	props.open(model, mesher.yard_cars)
	figures.lamps = mesher.lamps
	works.open(model)
	figures.clear()
	gunfire.clear()
	lamps.clear()
	bits.clear()
	stickers.clear()
	unhush()
	if _ways != null:
		_ways.clear()
	shut_ways([])
	_ways_share = 0.0
	in_use = RaidBoardInUse.new(model)
	_used = {}
	_shine = in_use.light.duplicate()
	_shine_image = Image.create(maxi(1, _shine.size()), 1, false, Image.FORMAT_RF)
	_shine_map = ImageTexture.create_from_image(_shine_image)
	_all(&"in_use", _shine_map)
	_floor = RaidBoardFloor.new(model, look)
	_all(&"floor_map", _floor.texture)
	_all(&"floor_box", Vector4(_floor.box.position.x, _floor.box.position.y, _floor.box.size.x, _floor.box.size.y) * look.metre)
	_all(&"floor_strong", Vector4(look.floor_away, look.floor_ours, look.floor_alarm, 0.0 if Settings.reduce_motion else look.floor_beat))
	_all(&"floor_ours", look.border)
	_all(&"floor_warm", Color(look.floor_warm, look.floor_warmth))
	_all(&"plan_bed", look.plan_bed)
	_all(&"floor_play", look.floor_play)
	_all(&"floor_alarm", look.enemy)
	set_light({})


func _build(mesher: RaidBoardMesher, area: Rect2) -> void:
	(_meshes["ground"] as MeshInstance3D).mesh = mesher.ground(model, area)
	var b := mesher.buildings(model, area)
	(_meshes["building"] as MeshInstance3D).mesh = b[0]
	(_meshes["shadow"] as MeshInstance3D).mesh = b[1]
	(_meshes["street"] as MeshInstance3D).mesh = mesher.streets(model, area)
	(_meshes["plan"] as MeshInstance3D).mesh = mesher.plan(model, area)
	(_meshes["road"] as MeshInstance3D).mesh = mesher.roads(model)
	(_meshes["mirror"] as MeshInstance3D).mesh = mesher.mirrors.mesh()


## All that stands in this city hangs under `place` from now on, in another view with a camera of its own that follows `aimed`; the stage itself draws
## no city then. null: back in its own view.
func hang_in(place: Node3D) -> void:
	var to: Node = place if place != null else _view
	for node in _place.get_children():
		if node != _eye:
			node.reparent(to, false)
	_place = to
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if place != null else SubViewport.UPDATE_WHEN_VISIBLE
	texture = null if place != null else _view.get_texture()


## The camera stands at `pose` (a CityPose or a HeldPose), for whoever brings it here or takes it away.
func look_from(pose: RefCounted) -> void:
	pose.call(&"put", camera)
	_aim()


## The camera leaves the street with somebody else's path (`look_from`, after this): of what is different down there `left` (1 to 0) is left, from what it was at
## `was` (`sunk()` at the start).
func come_up(was: Vector3, left: float) -> void:
	_sink(was.x * left, was.y * left, was.z)


## How far it is down in the street: see `_sink`.
func sunk() -> Vector3:
	return _sunk


## Something of a part stands in the city from now on.
func add_to_city(node: Node3D) -> void:
	_place.add_child(node)


## The streets `streets` shine by `share` (0 to 1) and those at `corners` for `reach` metres from there; by the same share all others step back to `least`
## of their light. Share 0: the plan as it was.
func light_ways(corners: Array[int], streets: Array[int], share: float, least: float, reach: float) -> void:
	if _ways == null:
		if share <= 0.0:
			return
		_ways = RaidBoardLitWays.new(_mats["plan"])
		add_material(&"ways", _ways.material)
		add_to_city(_ways)
	_ways_share = clampf(share, 0.0, 1.0)
	_ways_least = least
	_ways.visible = share > 0.0
	if share > 0.0:
		_ways.lay(model, look, corners, streets, reach)


## The streets `streets` lose their light: nobody gets through.
func shut_ways(streets: Array[int]) -> void:
	if _barred == null:
		if streets.is_empty():
			return
		_barred = RaidBoardShutWays.new(_mats["plan"])
		add_material(&"barred", _barred.material_override)
		add_to_city(_barred)
	_barred.lay(model, look, streets)


## The city is in the very first picture too: "when visible" goes by what was on the screen a picture ago, and a board just opened was not.
## A view that rests (frozen, or the city is drawn elsewhere) is left at rest.
func _draw_at_once() -> void:
	if _view.render_target_update_mode != SubViewport.UPDATE_WHEN_VISIBLE:
		return
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.frame_post_draw.connect(_drawn_once, CONNECT_ONE_SHOT)


func _drawn_once() -> void:
	if _view.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## Material `m` of a part is lit as the city is: the light, the dark, the camera's distance come to it with everyone else's.
func add_material(key: StringName, m: ShaderMaterial) -> void:
	_mats[String(key)] = m
	_said.clear()  # it has not heard any of it


## The city is not drawn anew while something stands over the whole board (`on`).
func freeze(on: bool) -> void:
	if _place == _view:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_WHEN_VISIBLE
	frozen.emit(on)


## Units stand at `spots` (city metres), seen from the street, or none are to be made room for: foam, flames and lamp posts mind them.
## Foam stands deep round those of them that are in `tall`. At the spots `bare` only the lamp posts make room.
func stand_in(spots: Array, tall: Array = [], bare: Array = []) -> void:
	(_mats["road"] as ShaderMaterial).set_shader_parameter(&"stands", _standing(bare + spots, tall))
	var out := _standing(spots, tall)
	effects.stand_in(out, near() > 0.5)
	props.keep_off(out)
	_shade_by_fire(out if near() > 0.5 else PackedVector4Array())


func _standing(spots: Array, tall: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for p: Vector2 in spots.slice(0, SPOTS):
		out.append(Vector4(p.x * look.metre, p.y * look.metre, look.body_high * bulk * look.metre * 0.75, 1.0 if tall.has(p) else 0.0))
	while out.size() < SPOTS:
		out.append(Vector4.ZERO)
	return out


## Who of `stands` (world x, z, reach) is near a fire throws a shadow on the street, away from the one that lights them most.
func _shade_by_fire(stands: PackedVector4Array) -> void:
	var out := PackedVector4Array()
	for s in stands:
		var most := look.number(&"FIRE_SHADE_LEAST")
		var away := Vector2.ZERO
		for f in figures.fires:
			var off := Vector2(s.x - f.x, s.y - f.y)
			var lit := f.w * exp(-off.length() / maxf(f.z, 0.001)) if s.z > 0.0 and f.w > 0.0 else 0.0
			if lit > most and off.length() > s.z * 0.3:
				most = lit
				away = off.normalized()
		if away != Vector2.ZERO and out.size() < FIRE_SHADES:
			var far := away * s.z * look.number(&"FIRE_SHADE_LONG")
			out.append(Vector4(s.x, s.y, s.x + far.x, s.y + far.y))
	if out.is_empty() and not _fire_shaded:
		return
	_fire_shaded = not out.is_empty()
	out.resize(FIRE_SHADES)
	for what: String in ["road", "ground"]:
		(_mats[what] as ShaderMaterial).set_shader_parameter(&"fire_shades", out)
		(_mats[what] as ShaderMaterial).set_shader_parameter(&"fire_shade_wide", look.body_high * bulk * look.metre * look.number(&"FIRE_SHADE_WIDE") if _fire_shaded else 0.0)


## No house stands between the camera and the units drawn at `spots` (city metres): it sinks as one comes behind it.
func keep_in_sight(spots: Array[Vector2]) -> void:
	var out := PackedVector4Array()
	for p in spots.slice(0, SPOTS):
		out.append(Vector4(p.x * look.metre, p.y * look.metre, look.body_high * bulk * look.metre * 0.75, 0.0))
	while out.size() < SPOTS:
		out.append(Vector4.ZERO)
	for what: String in ["building", "mirror"]:  # a house that sank leaves no light in the wet
		(_mats[what] as ShaderMaterial).set_shader_parameter(&"shows", out)


## The torches of the units in a blackout: world x, z and the way they shine, each.
func set_torches(torches: PackedVector4Array) -> void:
	torches.resize(mini(torches.size(), SPOTS))
	while torches.size() < SPOTS:
		torches.append(Vector4.ZERO)
	_all(&"torches", torches)


## In a blackout `share` of the windows farther than `reach` metres from city point `at` stay lit, seen from the street; 0: none.
func spare(at: Vector2, reach: float, share: float) -> void:
	_all(&"spared", Vector4(at.x * look.metre, at.y * look.metre, reach * look.metre, share))


## The lamps and skylights on flat roofs are on (0 to 1), seen from the street.
func light_roofs(share: float) -> void:
	_all(&"roofs_lit", share)


## The part of the screen no panel covers.
func room() -> Rect2:
	return _room(camera.viewport)


func _room(screen: Vector2) -> Rect2:
	var k := screen.y / 1080.0
	return Rect2(safe.x * k, safe.y * k, screen.x - (safe.x + safe.z) * k, screen.y - (safe.y + safe.w) * k)


## The camera that shows every corner of the raid as large as the look's safe room allows.
func _fit(screen: Vector2) -> void:
	camera.yaw_deg = look.yaw_deg
	camera.pitch_deg = look.pitch_deg
	camera.distance = look.distance
	camera.viewport = screen
	camera.ortho = MEASURE
	camera.target = Vector3.ZERO
	var room := _room(screen)
	var pts := PackedVector2Array()
	for c in model.corners:
		pts.append(pixel(c))
	var box := PencilShapes.bounds(pts)
	camera.ortho = MEASURE * maxf(box.size.x / room.size.x, box.size.y / room.size.y)
	camera.target = camera.unproject(screen * 0.5)
	pts.clear()
	for c in model.corners:
		pts.append(pixel(c))
	camera.target = camera.unproject(screen * 0.5 + PencilShapes.bounds(pts).get_center() - room.get_center())
	_eye.far = look.distance * 2.0
	_whole_ortho = camera.ortho
	_whole = camera.target
	_home_ortho = camera.ortho
	_home = camera.target
	_sink(0.0, 0.0)
	_aim()


## The picture from above that has every corner of the raid: [camera target, how much it shows].
func whole() -> Array:
	return [_whole, _whole_ortho]


## The picture from above as it is now.
func home() -> Array:
	return [_home, _home_ortho]


## From now on the picture from above is this one; whoever calls it lets the camera follow (`push`, `arrive`).
func set_home(target: Vector3, ortho: float) -> void:
	_home = target
	_home_ortho = ortho


## The picture from above that has all of `pts` (city metres) and the air round them in the room beside the panels: no wider than the whole raid, no
## narrower than the look allows.
func framed(pts: PackedVector2Array) -> Array:
	var was := camera
	camera = _from_above(Vector3.ZERO, MEASURE)
	var air := look.frame_air * camera.viewport.y / 1080.0
	var room := _home_room()
	var free := Rect2(room.position + Vector2(air.x, air.y), room.size - Vector2(air.x + air.z, air.y + air.w))
	var box := _on_screen(pts)
	var ortho := MEASURE * maxf(box.size.x / free.size.x, box.size.y / free.size.y)
	var least := MEASURE * look.frame_least * look.metre / camera.bu_per_px() / room.size.x
	camera.ortho = clampf(ortho, minf(least, _whole_ortho), _whole_ortho)
	var out: Array = whole()
	if camera.ortho < _whole_ortho:
		out = [camera.unproject(camera.viewport * 0.5 + _on_screen(pts).get_center() - free.get_center()), camera.ortho]
	camera = was
	return out


## Whether all of `pts` are in the room beside the panels in picture `pose`.
func holds(pts: PackedVector2Array, pose: Array) -> bool:
	var was := camera
	camera = _from_above(pose[0], pose[1])
	var air := look.frame_air * 0.5 * camera.viewport.y / 1080.0
	var room := _home_room()
	var out := Rect2(room.position + Vector2(air.x, air.y), room.size - Vector2(air.x + air.z, air.y + air.w)).encloses(_on_screen(pts))
	camera = was
	return out


func _from_above(target: Vector3, ortho: float) -> CityIsoCamera:
	var out := camera.copy()
	out.yaw_deg = look.yaw_deg
	out.pitch_deg = look.pitch_deg
	out.distance = look.distance
	out.target = target
	out.ortho = ortho
	return out


func _home_room() -> Rect2:
	var k := camera.viewport.y / 1080.0
	return Rect2(look.safe.x * k, look.safe.y * k, camera.viewport.x - (look.safe.x + look.safe.z) * k, camera.viewport.y - (look.safe.y + look.safe.w) * k)


func _on_screen(pts: PackedVector2Array) -> Rect2:
	var on := PackedVector2Array()
	for p in pts:
		on.append(pixel(p))
	return PencilShapes.bounds(on)


## What stands on roofs and hangs on walls, and the lights in the wet, are drawn only as far down as their shaders show them.
func _fit_houses() -> void:
	var stuff: Variant = (_mats["building"] as ShaderMaterial).get_shader_parameter(&"stuff")
	var much: float = stuff if stuff is float else 0.0
	CityNear.fit(_meshes["building"], much)
	(_meshes["mirror"] as Node3D).visible = much >= WET_FROM


## The camera goes down into the street, `share` of the way; things are `small` of the way (0 to 1) to the size that fits
## it, and the city `stuff` of the way from the map's colours to what it is made of.
func _sink(share: float, small: float, stuff: float = 1.0) -> void:
	_sunk = Vector3(share, small, stuff)
	low = share
	bulk = lerpf(1.0, look.low_bulk, small)
	camera.yaw_deg = look.yaw_deg + (look.low_turn + stand.x) * share
	camera.pitch_deg = lerpf(look.pitch_deg, look.low_pitch - stand.y, share)
	_all(&"low", share)
	if _barred != null:
		_barred.visible = share * stuff < PLAN_GONE
	(_meshes["plan"] as Node3D).visible = share * stuff < PLAN_GONE  # down there no blueprint crosses the picture
	(_air.material as ShaderMaterial).set_shader_parameter(&"shade", look.edge_shade)
	_air.visible = share > 0.01
	(_air.material as ShaderMaterial).set_shader_parameter(&"rain", Color(look.rain, 0.0) if Settings.reduce_motion or Settings.reduce_effects else look.rain)
	(_air.material as ShaderMaterial).set_shader_parameter(&"low", share)
	(_air.material as ShaderMaterial).set_shader_parameter(&"size", size)
	_all(&"stuff", share * lerpf(look.stuff_least, 1.0, stuff))
	_fit_houses()
	props.low = share
	figures.low = share
	props.bulk = bulk
	works.bulk = bulk
	props.debris.bulk = bulk
	figures.bulk = bulk * lerpf(1.0, look.wide_figures, share * (1.0 - small))
	effects.set_bulk(bulk)


func _aim() -> void:
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	props.facing = _eye.basis
	figures.facing = _eye.basis
	aimed.emit()


## The city point in the middle of the room no panel covers, and how wide (metres) that room is now.
func room_centre() -> Vector2:
	return city_point(_room(camera.viewport).get_center())


func room_wide() -> float:
	return _room(camera.viewport).size.x / px(1.0)


## The city's rectangle `wide` metres across that has city point `at` on `to` of the room (0 to 1 across it).
func area_with(at: Vector2, wide: float, to: float) -> Rect2:
	var room := _room(camera.viewport)
	var right := (city_point(Vector2(1, 0)) - city_point(Vector2.ZERO)).normalized()
	var box := Vector2(wide, wide * room.size.y / room.size.x)
	return Rect2(at - right * wide * (to - 0.5) - box * 0.5, box)


## The city's rectangle that puts the middle of `pts` (city metres) on `to` of the picture (0 to 1 across and down it) with `wide` metres of city
## across the picture, or more when they would not all be in the room otherwise, for the camera down in the street. Nobody of `also` stands on
## screen rectangle `taken` then, where that costs none of `pts`. `from`: how it stands there, as `stand`.
func area_round(pts: PackedVector2Array, wide: float, to: Vector2, also: PackedVector2Array = [], taken: Rect2 = Rect2(), from: Vector2 = Vector2.ZERO) -> Rect2:
	var was := camera
	camera = was.copy()
	camera.yaw_deg = look.yaw_deg + look.low_turn + from.x
	camera.pitch_deg = look.low_pitch - from.y
	camera.ortho = wide * look.metre
	var free := _room(camera.viewport)
	var on := PackedVector2Array()
	for p in pts:
		on.append(pixel(p))
	var box := PencilShapes.bounds(on)
	var mid := to * camera.viewport
	var half := (mid - free.position).min(free.end - mid).max(Vector2.ONE)
	var more := maxf(1.0, maxf(box.size.x * 0.5 / half.x, box.size.y * 0.5 / half.y))
	camera.ortho *= more
	var there := city_point(box.get_center() if more <= 1.0 else camera.viewport * 0.5 + (box.get_center() - camera.viewport * 0.5) / more)
	there += city_point(free.get_center()) - city_point(mid)
	if taken.has_area():
		var off := _clear_of(taken, also, pts, free, free.get_center() - pixel(there))
		if off == Vector2.INF:  # not with this much city: a little further away
			camera = was
			return area_round(pts, wide * FURTHER, to, also, taken, from)
		there = city_point(pixel(there) - off)
	var unit := Rect2(there - Vector2(0.5, 0.5 * free.size.y / free.size.x), Vector2(1.0, free.size.y / free.size.x))
	on.clear()
	for p: Vector2 in [unit.position, Vector2(unit.end.x, unit.position.y), unit.end, Vector2(unit.position.x, unit.end.y)]:
		on.append(pixel(p))
	box = PencilShapes.bounds(on)
	camera = was
	var by := 1.0 / maxf(box.size.x / free.size.x, box.size.y / free.size.y)
	return Rect2(there - unit.size * by * 0.5, unit.size * by)


## The camera `share` of the way (0 to 1) from the whole raid to the city's rectangle `area` (metres) filling the screen.
func push(area: Rect2, share: float) -> void:
	var room := _room(camera.viewport)
	_sink(share * (1.0 - smoothstep(look.low_wide.x, look.low_wide.y, area.size.x)), share * (1.0 - smoothstep(look.bulk_wide.x, look.bulk_wide.y, area.size.x)), 1.0 - smoothstep(look.stuff_wide.x, look.stuff_wide.y, area.size.x))
	camera.ortho = _home_ortho
	camera.target = _home
	var on := PackedVector2Array()
	for p: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
		on.append(pixel(p))
	var box := PencilShapes.bounds(on)
	var closest := clampf(maxf(box.size.x / room.size.x, box.size.y / room.size.y), 0.0001, 1.0)  # nothing to look at yet: no share of the way there
	camera.ortho = _home_ortho * closest
	var there := camera.target + camera.unproject(pixel(area.get_center())) - camera.unproject(room.get_center())
	camera.ortho = _home_ortho * pow(closest, share)
	camera.target = _home.lerp(there, (1.0 - camera.ortho / _home_ortho) / maxf(0.001, 1.0 - closest))
	_aim()


## How far the picture moves (pixels) so that nobody of `also` stands on `taken`: to the left or up, whichever is less and leaves `pts` in `free`.
## `by`: how far everything lies from where it is in the camera now. INF: not from this near.
func _clear_of(taken: Rect2, also: PackedVector2Array, pts: PackedVector2Array, free: Rect2, by: Vector2) -> Vector2:
	var need := Vector2.ZERO
	for p in also:
		var at := pixel(p) + by
		if taken.has_point(at):
			need = need.max(at - taken.position)
	if need == Vector2.ZERO:
		return need
	var ways: Array[Vector2] = [Vector2(-need.x, 0.0), Vector2(0.0, -need.y)]
	if need.y < need.x:
		ways.reverse()
	for way in ways:
		if Array(pts).all(func(p: Vector2) -> bool: return free.has_point(pixel(p) + by + way)):
			return way
	return Vector2.INF if camera.ortho < MEASURE else Vector2.ZERO


## The way in from the city map: `share` 0 looks as the map's camera does, wider; 1 is the whole raid from above.
func arrive(share: float) -> void:
	var s := smoothstep(0.0, 1.0, share)
	var from := arrive_pose
	if from == null:
		from = camera.copy()
		from.yaw_deg = look.arrive_from.x
		from.pitch_deg = look.arrive_from.y
		from.ortho = _home_ortho * look.arrive_wide
		from.target = _home
	camera.yaw_deg = lerp_angle(deg_to_rad(from.yaw_deg), deg_to_rad(look.yaw_deg), s) * 180.0 / PI
	camera.pitch_deg = lerpf(from.pitch_deg, look.pitch_deg, s)
	camera.ortho = lerpf(from.ortho, _home_ortho, s)
	camera.target = from.target.lerp(_home, s)
	var plan := smoothstep(1.0 - PLAN_RISES, 1.0, share)  # the blueprint gives way to the city as it does down in the street
	(_meshes["plan"] as Node3D).visible = plan > 0.0
	if _barred != null:
		_barred.visible = plan > 0.0
		(_barred.material_override as ShaderMaterial).set_shader_parameter(&"stuff", 1.0 - plan)
	(_meshes["road"] as Node3D).visible = share >= 1.0  # its road bed is one dark tone from above: until then the city's own lit streets are seen
	(_mats["plan"] as ShaderMaterial).set_shader_parameter(&"stuff", 1.0 - plan)
	_said.erase(&"stuff")  # it has its own now
	_aim()


## How much closer the camera is than the whole raid.
func zoom() -> float:
	return _whole_ortho / camera.ortho


## How much closer the camera is than the picture from above it comes from.
func nearer() -> float:
	return _home_ortho / camera.ortho


## How many metres of the city lie between the panels in the picture from above.
func home_wide() -> float:
	return _home_room().size.x * camera.bu_per_px() * _home_ortho / camera.ortho / look.metre


## How close the camera is: 0 the map with its symbols, 1 the street with its models.
func near() -> float:
	return minf(smoothstep(look.near_zoom.x, look.near_zoom.y, nearer()), 1.0 - smoothstep(look.near_wide.y, look.near_wide.x, size.x / maxf(px(1.0), 0.0001)))


## What hides the event at `at` sinks to its foot `reach` metres round it, `share` of the way.
func open_up(at: Vector2, reach: float, share: float) -> void:
	_all(&"open_at", Vector4(at.x * look.metre, at.y * look.metre, reach * look.metre, share))


## The crossing at corner `n` is wet and mirrors its traffic light, which shows `tone` if it is `lit`. -1: none is.
func wet_crossing(n: int, lit: bool = false, tone: Color = look.asphalt) -> void:
	var road := _mats["road"] as ShaderMaterial
	if n < 0:
		road.set_shader_parameter(&"crossing", Vector4.ZERO)
		return
	var at := props.world(model.corners[n])
	road.set_shader_parameter(&"crossing", Vector4(at.x, at.z, look.number(&"JAM_WET") * look.metre, 1.0))
	road.set_shader_parameter(&"signal", Vector2(look.number(&"JAM_MIRROR_RIGHT"), look.number(&"JAM_MIRROR_NEAR")))
	road.set_shader_parameter(&"signal_tone", tone)
	road.set_shader_parameter(&"signal_lit", 1.0 if lit else 0.0)


## The city steps back from the event at `at`, `reach` metres round it, for `seconds`.
func quiet(at: Vector2, reach: float, seconds: float = look.hush_seconds) -> void:
	if _hush_kept:
		return
	_hush = Vector4(at.x * look.metre, at.y * look.metre, reach * look.metre, 0.0)
	_hush_left = seconds


## The same by `share`, until the next one or `unhush`.
func hush_round(at: Vector2, reach: float, share: float) -> void:
	_hush_goal = Vector4(at.x * look.metre, at.y * look.metre, reach * look.metre, share)
	if _hush.w <= 0.0:
		_hush = Vector4(_hush_goal.x, _hush_goal.y, _hush_goal.z, 0.0)
	_hush_kept = true


## What steps back for `hush_round` comes forth again: `left` (1 to 0) of it is left. For whoever holds the board and tells its last seconds.
func hush_left(left: float) -> void:
	_hush.w = _hush_goal.w * left
	_all(&"hush", _hush)


## Something is hit at city point `at`: its light, of colour `tone`, falls on the street, the walls and whoever stands within `reach` metres and is gone
## after `seconds`.
func strike(at: Vector2, reach: float, tone: Color, seconds: float) -> void:
	if Settings.reduce_effects or Settings.reduce_motion:
		return
	_strike = Vector4(at.x * look.metre, at.y * look.metre, reach * look.metre, 1.0)
	_strike_fades = maxf(0.01, seconds)
	figures.strike_color = tone
	_all(&"strike_color", tone)
	_all(&"strike", _strike)
	figures.strike = _strike


## A flash or sparks light what stands round them, if no greater light does.
func _lit(at: Vector3, reach: float, tone: Color, seconds: float) -> void:
	if _strike.w * _strike.z < reach * look.metre:
		strike(Vector2(at.x, at.z) / look.metre, reach, tone, seconds)


## The light of the last hit goes down.
func _fade_strike(delta: float) -> void:
	if _strike.w <= 0.0:
		return
	_strike.w = maxf(0.0, _strike.w - delta / _strike_fades * (look.peak_pace if props.debris.still and _strike.w < 1.0 - look.peak_age else 1.0))
	_all(&"strike", _strike)
	figures.strike = _strike


## The city comes back.
func unhush() -> void:
	if _hush_kept:
		_hush_goal.w = _hush.w
	_hush_kept = false
	_hush_left = 0.0


## What still falls throws its shadow on the city, the foam and the machines.
func _shadow(boxes: PackedVector4Array, ways: PackedVector4Array) -> void:
	_all(&"drop_box", boxes)
	_all(&"drop_way", ways)
	effects.shadow(boxes, ways)
	figures.shadow(boxes, ways)


func _process(delta: float) -> void:
	_turn_light(delta / look.use_seconds)
	works.seen = smoothstep(0.0, GATE_SEEN, near())
	works.advance(delta)
	gunfire.still = props.debris.still
	gunfire.advance(delta)
	_fade_strike(delta)
	if _hush_kept:
		var share := 1.0 if Settings.reduce_motion else 1.0 - exp(-delta * HUSH_FOLLOW / look.hush_in)
		_hush = _hush.lerp(_hush_goal, share)
		_all(&"hush", _hush)
		return
	if _hush_left <= 0.0 and _hush.w <= 0.0:
		return
	_hush_left -= delta
	_hush.w = move_toward(_hush.w, look.hush if _hush_left > 0.0 else 0.0, delta * (HUSH_COMES if _hush_left > 0.0 else maxf(_hush_goal.w, look.hush) / look.hush_out))
	_all(&"hush", _hush)


func _seen(screen: Vector2) -> Rect2:
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0), screen, Vector2(0, screen.y)]:
		var w := camera.unproject(p) / look.metre
		pts.append(Vector2(w.x, w.z))
	return PencilShapes.bounds(pts, OVERDRAW)


## Screen pixel of city point `p` (metres).
func pixel(p: Vector2) -> Vector2:
	return camera.project(Vector3(p.x, 0.0, p.y) * look.metre)


## City point (metres) under screen pixel `p`.
func city_point(p: Vector2) -> Vector2:
	var w := camera.unproject(p) / look.metre
	return Vector2(w.x, w.z)


## Screen pixels of `metres` across.
func px(metres: float) -> float:
	return metres * look.metre / camera.bu_per_px()


## The blueprint is there only within `reach` metres of city point `at`, over a border `soft` metres wide (0: all of it is there).
func plan_within(at: Vector2, reach: float, soft: float) -> void:
	_all(&"plan_out", Vector4(at.x, at.y, reach, soft) * look.metre)


## The light frame `f` leaves on the city: blackouts and fires, one spot per corner they cover.
func set_light(f: Dictionary) -> void:
	_all(&"dark_spots", _spots(f.get("dark", [])))
	_all(&"dark_block", look.number(&"DARK_BLOCK") * look.metre)
	_all(&"dark_house", look.number(&"DARK_HOUSE") * look.metre)
	_all(&"dark_runs", float((f.get("dark", []) as Array).any(func(z: Dictionary) -> bool: return props.dark_told.has(int(z["at"])) and props.dark_front(int(z["at"])) < reach_of(z))))
	figures.fires = _glow(f.get("fires", []))
	_all(&"fire_spots", figures.fires)
	if not is_same(f, _used) and not f.is_empty():
		var opened := _used.is_empty()
		_used = f
		in_use.see(f, look.use_way, look.use_turning, look.use_ours, look.use_red)
		var last := model.last_stand(f)
		_floor.see(in_use.light, last)
		dusk = look.floor_last if not last.is_empty() else 0.0
		_all(&"floor_last", dusk)
		aimed.emit()
		if opened or Settings.reduce_motion:
			_turn_light(1.0)
	_all(&"use_share", 1.0 - _ways_share)  # with a piece in hand the turn is about where it may go
	var least := lerpf(look.heed_least, _ways_least, _ways_share)
	_all(&"heed_least", least)
	if _ways != null:
		_ways.material.set_shader_parameter(&"heed_least", lerpf(least, 1.0, _ways_share))


## The streets go on, by `step` at most, to the light `in_use` has for them.
func _turn_light(step: float) -> void:
	if in_use == null or _shine == in_use.light:
		return
	for i in _shine.size():
		_shine[i] = move_toward(_shine[i], in_use.light[i], step)
		_shine_image.set_pixel(i, 0, Color(_shine[i] * look.use_all, 0, 0))
	_shine_map.update(_shine_image)


## How far (metres) effect `z` reaches from its corner: one round spot over every corner it covers.
func reach_of(z: Dictionary) -> float:
	var r := look.effect_radius
	for n: float in z["area"]:
		r = maxf(r, model.corners[int(n)].distance_to(model.corners[int(z["at"])]) + look.effect_radius)
	return r


## A fire lights each corner it burns on, as the flames reach it.
func _glow(list: Array) -> PackedVector4Array:
	var out := gunfire.lights()
	for lamp: Vector4 in lamps.values():
		if out.size() < SPOTS:
			out.append(lamp)
	for z: Dictionary in list:
		var from := model.corners[int(z["at"])]
		for n: float in z["area"]:
			var at := model.corners[int(n)]
			if out.size() < SPOTS:
				out.append(Vector4(at.x * look.metre, at.y * look.metre, look.effect_radius * look.fire_light * look.metre, look.fire_strength * effects.lit(int(z["at"]), at.distance_to(from))))
	for p in effects.running(SPOTS - out.size()) if not list.is_empty() else ([] as Array[Vector3]):  # and its front lights what it runs by
		out.append(Vector4(p.x * look.metre, p.y * look.metre, look.effect_radius * look.fire_light * look.metre, look.fire_strength * p.z))
	if effects.pyre != Vector2.INF and out.size() < SPOTS:
		out.append(Vector4(effects.pyre.x * look.metre, effects.pyre.y * look.metre, look.pyre_light * 0.75 * look.metre, look.fire_strength * 1.5))
	while out.size() < SPOTS:
		out.append(Vector4.ZERO)
	return out


## One spot per BLACKOUT of `list`, over all it covers, as far as it has run.
func _spots(list: Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for z: Dictionary in list:
		var at := model.corners[int(z["at"])]
		var r := minf(reach_of(z), props.dark_front(int(z["at"])))
		if out.size() < SPOTS and near() < 0.3:  # on the map whole blocks go
			out.append(Vector4(at.x * look.metre, at.y * look.metre, maxf(r * look.metre, 0.01), 2.0))
		elif out.size() < SPOTS:
			out.append(Vector4(at.x * look.metre, at.y * look.metre, maxf(r * look.metre, 0.01), 1.0 if r >= reach_of(z) or props.dark_told.has(int(z["at"])) or fmod(r, look.dark_blink) < look.dark_blink * 0.6 else 0.35))
	while out.size() < SPOTS:
		out.append(Vector4.ZERO)
	return out
