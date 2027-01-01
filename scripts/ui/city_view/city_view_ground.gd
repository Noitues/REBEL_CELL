class_name CityViewGround
extends TextureRect
## The browser city from the city view's slant, lit by whose ground it is: a district map says whose each spot is, `set_ground`
## in what state each district is, so that a district's lights go on by one number. It also holds the camera all marks are placed with.

const SHADERS := {"soil": preload("res://shaders/city_view/city_view_soil.gdshader"), "road": preload("res://shaders/city_view/city_view_road.gdshader"),
	"mass": preload("res://shaders/city_view/city_view_mass.gdshader")}
## How thick the smoke over our burning HQ is said to be: the mark that there is fire under it.
const FIRE := 2.0
## How far beside the middle of its picture a column of smoke has its foot (its widths), as in the shader.
const LEANS := 0.2
const SMOKE := preload("res://shaders/city_view/city_view_smoke.gdshader")
## How many districts, lamps and fires the shaders know (`city_view.gdshaderinc`, `raid_board.gdshaderinc`).
const MOST := 32
const LAMPS := 8
const FIRES := 12
## Into how many equal shares of its ground a district is cut for its front.
const SHARES := 20
## A front that has left its district behind (metres).
const FAR := 1e7

var look: CityViewLookData
var camera := CityIsoCamera.new()
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _mats: Array[ShaderMaterial] = []


var _smoke := MultiMeshInstance3D.new()
var _sites: Dictionary = {}
var _pins: PackedVector2Array = []
var _map: Image
var _map_from := 0.0
var _map_wide := 1.0
## Every fourth point of the district map (metres), by the district it is in.
var _ground: Dictionary[int, Array] = {}
## The same, only where houses are.
var _built: Dictionary[int, Array] = {}
var _fronts := PackedVector4Array()
var _quarters := PackedVector4Array()
var _columns: Dictionary[int, int] = {}  # scarred place -> its column of smoke
var _reach: Dictionary = {}
## How much of a map the picture is (`set_on_map`).
var map_share := 0.0
## The border of our ground.
var outline: CityOutline
## Their HQ.
var tower: GenomeCore
## The neon of nobody's ground, on the map.
var neon: CityNeon
var _lit_ids: Array[int] = []
var _outside := 0.0


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	tower = GenomeCore.new(look.metre)
	neon = CityNeon.new(look)
	_fronts.resize(MOST)
	name = "Stage"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PictureQuality.follow(_view)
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
	_view.add_child(tower)
	_view.add_child(neon)
	_view.add_child(_smoke)
	camera.yaw_deg = look.yaw_deg
	camera.pitch_deg = look.pitch_deg
	camera.distance = look.distance
	resized.connect(sharpen)


## Shows the city in JSON file `path` on a screen of `screen` px; its meshes are borrowed from the session's holder. `map` = the district of every
## spot as grey level less 1 (0: nobody's), laid over the square `from` to `to` (metres).
func open(path: String, map: Texture2D, from: float, to: float, screen: Vector2) -> void:
	camera.viewport = screen
	CityMeshes.of_session().open(path, load(RaidBoardLookData.CONFIG_PATH) as RaidBoardLookData)
	var far := CityMeshes.of_session().borrow_far()
	var meshes := {"soil": far.soil, "road": far.road}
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
		m.set_shader_parameter(&"quarter_map", far.quarters.texture())
		m.set_shader_parameter(&"quarter_at", Vector2(CityBlockMap.FROM, CityBlockMap.WIDE) * look.metre)
		_mats.append(m)
		var node := MeshInstance3D.new()
		node.name = key.capitalize()
		node.mesh = meshes.get(key)
		node.material_override = m
		_view.add_child(node)
		if key == "mass":
			for tile in far.masses:
				var part := MeshInstance3D.new()
				part.mesh = tile
				part.material_override = m
				node.add_child(part)
	_all(&"their_life", look.their_life)
	for key: StringName in [&"neon_life", &"traffic_life", &"bank_life", &"their_blocks", &"guide_life", &"water_life", &"our_gain", &"home_gain"]:
		_all(key, look.get(key))
	_quarters = _hues()
	_all(&"our_quarters", _quarters)
	_all(&"quarter_ink", look.quarter_ink * look.metre)
	outline = CityOutline.new(_map, from, to, far.blocks)
	set_on_map(1.0)
	_all(&"front_wide", look.front_edge * look.metre)
	_all(&"front_cluster", look.front_cluster * look.metre)
	_all(&"front_late", look.front_late)
	_all(&"front_hot", look.front_hot)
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


## The places of `model`, and smoke over our ground (thick and dark where it burns).
func set_places(model: CityViewModel) -> void:
	_sites = model.sites
	var small := 1.0 - clampf((model.ours.size() - 1.0) / (look.our_glow_until - 1.0), 0.0, 1.0)
	var home := self.at(CityViewModel.HOME) * look.metre
	_all(&"our_glow", Vector4(home.x, home.y, look.our_glow.x * look.metre, look.our_glow.y * small))
	for id in _quarters.size():
		_quarters[id].w = 1.0 if id in model.scars else 0.0
	_all(&"our_quarters", _quarters)
	_all(&"fresh", Vector4(model.newest(), look.fresh_edge.x * look.metre, look.fresh_edge.y, 0.0))
	tower.position = Vector3(self.at(CityViewModel.THEIRS).x, 0, self.at(CityViewModel.THEIRS).y) * look.metre
	var pins: PackedVector2Array = []  # round every place the city is quiet: its pin has to read
	for id: int in _sites:
		pins.append(self.at(id))
	if pins != _pins:
		_pins = pins
		_all(&"quarter_map", CityMeshes.of_session().borrow_far().quarters.texture(pins, look.calm_reach))
		neon.lay(CityMeshes.of_session().borrow_far().city, pins, self.at(CityViewModel.THEIRS), self.at(CityViewModel.HOME), camera.transform().basis.z)
		var list := PackedVector4Array()
		for g in neon.groups:
			list.append(Vector4(g.x * look.metre, g.y * look.metre, g.z * look.metre, g.w))
		list.resize(CityNeon.MOST)
		_all(&"neon_groups", list)
	_lit_ids = model.ours.duplicate()
	_show_neon()
	var at: Array[Vector3] = []  # x, z in metres, how thick
	for id in model.fires:
		for i in 3:
			at.append(Vector3(self.at(id).x + 70.0 * (i - 1), self.at(id).y + 50.0 * (i % 2), 1.0))
	_columns.clear()
	for id in model.scars:  # one column over what they have just burnt
		_columns[id] = at.size()
		at.append(Vector3(self.at(id).x, self.at(id).y, 1.0))
	var hurt := model.health <= look.home_low
	_all(&"home_hurt", Vector4(home.x, home.y, look.home_burnt * look.metre, 1.0 if hurt else 0.0))
	if hurt:
		at.append(Vector3(self.at(CityViewModel.HOME).x, self.at(CityViewModel.HOME).y, FIRE))
	for i in mini(look.smokes, model.ours.size() * 2):  # a small ground is not hidden by its smoke
		if not model.ours.is_empty():
			var p := self.at(model.ours[i % model.ours.size()])
			var turn := CityLuck.of(i + 5) * TAU
			p += Vector2.from_angle(turn) * lerpf(120.0, 480.0, CityLuck.of(i + 61))
			at.append(Vector3(p.x, p.y, 0.4))
	_smoke.multimesh.instance_count = 0
	GlLight.fill(_smoke.multimesh, at.size())
	var face := camera.transform().basis
	for i in at.size():
		var k := _thick(i) if at[i].z > 0.9 else _thick(i) / 1.5
		if at[i].z == FIRE:
			k = look.home_smoke
		var foot := Vector3(at[i].x, 40.0, at[i].y) * look.metre
		if at[i].z == FIRE:  # its foot is not the middle of the picture of it: that leans
			foot += face.x * look.smoke_size.x * look.metre * k * LEANS - Vector3.UP * 34.0 * look.metre
		_smoke.multimesh.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * k), foot))
		_smoke.multimesh.set_instance_custom_data(i, Color(CityLuck.of(i + 3), minf(at[i].z, 1.0), 1.0 if at[i].z == FIRE else 0.0, 0))


## How much of the scar of place `id` and of the smoke over it is there, 0 to 1 (`set_places` shows all of it).
func set_scar(id: int, share: float) -> void:
	_quarters[id].w = share
	_all(&"our_quarters", _quarters)
	if _columns.has(id):
		var i := _columns[id]
		var stands := _smoke.multimesh.get_instance_transform(i)
		_smoke.multimesh.set_instance_transform(i, Transform3D(stands.basis.orthonormalized().scaled(Vector3.ONE * _thick(i) * maxf(share, 0.001)), stands.origin))


## How large the thick column of smoke number `i` is.
func _thick(i: int) -> float:
	return lerpf(0.6, 1.0, CityLuck.of(i + 17)) * 1.5


## How much of what only the map shows is there: our quarters' hues, the line round our ground, the scars (0 to 1).
func set_on_map(share: float) -> void:
	map_share = share
	_all(&"on_map", share)
	_show_neon()


func _show_neon() -> void:
	neon.show_signs(map_share, func(p: Vector2) -> bool: return whose(p) in _lit_ids, _outside)


## The hue of each district as light.
func _hues() -> PackedVector4Array:
	var out := PackedVector4Array()
	for hue in CityHues.pick(_map, MOST, look.our_hues.size()):
		var c := look.our_hues[hue].srgb_to_linear()
		out.append(Vector4(c.r, c.g, c.b, 0.0))
	return out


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


## How much of the smoke over our ground is there, 0 to 1.
func set_smoke(share: float) -> void:
	_smoke.transparency = 1.0 - share
	_smoke.visible = share > 0.0


## The city's power is cut, 0 to 1: shut ground burns nothing at all.
func set_cut(share: float) -> void:
	_all(&"power_cut", share)


## The dark that runs out from their tower: how far (metres) it has come; 0: none.
func set_end_front(metres: float) -> void:
	_all(&"end_front", Vector3(GenomeCore.SITE.x, GenomeCore.SITE.y, metres) * look.metre)


## Our light on the houses round our HQ, seen from low down: how far it reaches (metres), how strong.
func set_home_light(metres: float, strength: float) -> void:
	var p := at(CityViewModel.HOME)
	_all(&"home_light", Vector4(p.x * look.metre, p.y * look.metre, metres * look.metre, strength))
	_all(&"home_tint", Palette.CELL_PINK)


## The power of district `id` as a front that runs out from `from` (metres): `share` (0 to 1) of the district's ground is lit, the nearest
## first. By ground and not by distance: a few far blocks would make it race past all that is seen. The streets go first, white-hot, then
## the houses, a cluster at a time. Less share: it runs back. `wakes`: the same front, without the heat, turns shut ground into theirs.
func set_front(id: int, from: Vector2, share: float, wakes: bool = false) -> void:
	var behind := look.front_edge * (1.5 + look.front_late)  # so that the last houses are lit at the end
	var far := FAR * look.metre if share >= 1.0 else (reach(id, from, share) + behind * share) * look.metre if share > 0.0 else 0.0
	run_front(id, from, far / look.metre, wakes)


## No front is still on its way over district `id`: all of it is as it will be.
func is_run_out(id: int) -> bool:
	return _fronts[id].w != 1.0 or _fronts[id].z >= FAR * look.metre


## The same, the front `metres` from where it started: districts that share a front share the number.
func run_front(id: int, from: Vector2, metres: float, wakes: bool = false) -> void:
	_fronts[id] = Vector4(from.x * look.metre, from.y * look.metre, metres * look.metre, 2.0 if wakes else 1.0)
	_all(&"fronts", _fronts)


## Whether anything of district `id` is lit by a front that has run there.
func has_front(id: int) -> bool:
	return _fronts[id].w == 1.0 and _fronts[id].z > 0.0


## One front over many districts: the power of all `ids` has come `metres` far from `from`. `rest`: also over the ground that is nobody's (the whole city is won);
## without it that stays dark (only what was ours goes out).
func set_wide_front(ids: Array[int], from: Vector2, metres: float, rest: bool = true) -> void:
	for id in ids:
		_fronts[id] = Vector4(from.x, from.y, metres, 0.0) * look.metre + Vector4(0, 0, 0, 1)
	_all(&"front_rest", Vector4(from.x, from.y, metres, 0.0) * look.metre + Vector4(0, 0, 0, 1) if rest else Vector4.ZERO)
	_all(&"fronts", _fronts)


## No front runs in `ids` any more: they are as `set_ground` says.
func drop_fronts(ids: Array[int]) -> void:
	for id in ids:
		_fronts[id] = Vector4.ZERO
	_all(&"front_rest", Vector4.ZERO)
	_all(&"fronts", _fronts)


## District `id` stays as bright as it is when all else goes dark (NOWHERE: none).
func keep(id: int) -> void:
	_all(&"keep_id", id)


## The ground within `metres` of place `id` is lit whatever the front does: the one block a run comes back to (NOWHERE: none).
func set_seed(id: int, metres: float = 0.0) -> void:
	var p := at(id) if id != CityViewModel.NOWHERE else Vector2.ZERO
	_all(&"seed_spot", Vector4(p.x * look.metre, p.y * look.metre, metres * look.metre, id))


## Their HQ: which of its five lengths burn, from the foot up, and how far its gate is open (0 to 1).
func set_tower(bars: Array[bool], gate: float) -> void:
	tower.show_state(bars, gate)
	var strong := lerpf(look.core_least, 1.0, tower.strength()) if tower.strength() > 0.0 else 0.0
	_all(&"core_quarter", Vector4(GenomeCore.SITE.x, GenomeCore.SITE.y, look.core_quarter.x, 0.0) * look.metre + Vector4(0, 0, 0, look.core_quarter.y * maxf(strong, gate * look.core_open)))


## How far (metres) from `from` a front stands when `share` of district `id`'s built ground lies behind it (1: all of it).
func reach(id: int, from: Vector2, share: float = 1.0) -> float:
	var key := Vector3(id, from.x, from.y)
	if not _reach.has(key):
		_read_map()
		var all := PackedFloat32Array()
		for q: Vector2 in _built.get(id, []):
			all.append(from.distance_to(q))
		all.sort()  # numbers, no ids
		var cuts := PackedFloat32Array()
		for i in SHARES + 1:
			cuts.append(0.0 if i == 0 or all.is_empty() else all[(all.size() - 1) * i / SHARES])
		_reach[key] = cuts
	var k := clampf(share, 0.0, 1.0) * SHARES
	var low := mini(int(k), SHARES - 1)
	return lerpf(_reach[key][low], _reach[key][low + 1], k - low)


## Whose ground the spot `p` (metres) is (below 0: nobody's).
func whose(p: Vector2) -> int:
	var at_map := Vector2i(((p - Vector2.ONE * _map_from) / _map_wide * _map.get_width()).floor())
	return CityHues.district(_map, at_map.x, at_map.y) if Rect2i(Vector2i.ZERO, _map.get_size()).has_point(at_map) else CityViewModel.NOWHERE


## The spot of district `id` (metres) that is nearest to `p`.
func edge_towards(id: int, p: Vector2) -> Vector2:
	_read_map()
	var best := at(id)
	var least := p.distance_squared_to(best)
	for q: Vector2 in _ground.get(id, []):
		if p.distance_squared_to(q) < least:
			least = p.distance_squared_to(q)
			best = q
	return best


func _read_map() -> void:
	if not _ground.is_empty():
		return
	var step := _map_wide / _map.get_width()
	for y in range(0, _map.get_height(), 4):
		for x in range(0, _map.get_width(), 4):
			var c := _map.get_pixel(x, y)
			var whose := roundi(c.r * 255.0) - 1
			var here := Vector2(_map_from + x * step, _map_from + y * step)
			(_ground.get_or_add(whose, []) as Array).append(here)
			if c.g > 0.5:
				(_built.get_or_add(whose, []) as Array).append(here)


## Light on places: `spots` = (x, z in metres, reach in metres, strength), at most LAMPS.
func set_spots(spots: Array) -> void:
	var list := PackedVector4Array()
	for s: Vector4 in spots.slice(0, LAMPS):
		list.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	list.resize(LAMPS)
	_all(&"spots", list)


## The red light on place `id`, which they want, `strength` of it (NOWHERE: none).
func set_alarm(id: int, strength: float) -> void:
	var p := at(id) if id != CityViewModel.NOWHERE else Vector2.ZERO
	_all(&"alarm_tint", Palette.SIGN_RED)
	_all(&"alarm", Vector4(p.x * look.metre, p.y * look.metre, look.alarm_reach * look.metre, strength if id != CityViewModel.NOWHERE else 0.0))


## Fires that still burn: `list` = (x, z in metres, reach in metres, strength), at most FIRES.
func set_fires(list: Array) -> void:
	var out := PackedVector4Array()
	for s: Vector4 in list.slice(0, FIRES):
		out.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	out.resize(FIRES)
	_all(&"fire_spots", out)


## The ground that is not ours `share` darker: one thing on the map counts now.
func set_outside(share: float) -> void:
	_all(&"outside_dark", share)
	_outside = share
	_show_neon()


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
	pts.append(pixel(at(CityViewModel.THEIRS)) - Vector2(0, look.finale_room if model.finale() else look.tower_room))  # it stands clear of the Heat line
	var box := PencilShapes.bounds(pts)
	var wide := look.least_wide * maxf(1.0, maxf(box.size.x / look.room.size.x, box.size.y / look.room.size.y))
	var pose := _clear(model, _on(box.get_center(), wide, look.room.get_center()))
	if model.raid.is_empty() or (model.raid.get("way", PackedVector2Array()) as PackedVector2Array).is_empty():
		return pose
	for i in 3:  # a raid at hand: where they start and the wanted place's name too, which keep their px when the picture grows
		stand(pose)
		pts = PackedVector2Array([pixel(model.raid["way"][0]) + Vector2(0, look.raid_room.x),
			pixel(at(CityViewModel.THEIRS)) - Vector2(0, look.finale_room if model.finale() else look.tower_room)])
		for id in model.in_sight():
			pts.append(pixel(at(id)))
		pts.append_array(_wanted(model))
		box = PencilShapes.bounds(pts)
		pose = _on(box.get_center(), pose.z * maxf(box.size.x / look.room.size.x, box.size.y / look.room.size.y), look.room.get_center())
	return _clear(model, pose)


## `pose` moved, and if that is not enough wider, until no place lies under what hangs over the city: the photos with the row above them, and the raid's verb.
func _clear(model: CityViewModel, pose: Vector3) -> Vector3:
	var over := look.over_city(model.crew.size(), not model.raid.is_empty())
	var ids := model.in_sight()
	ids.erase(CityViewModel.THEIRS)
	var high := look.finale_room if model.finale() else look.tower_room
	for w in look.clear_widths:
		var at := Vector3(pose.x, pose.y, pose.z * pow(look.clear_wider, w))
		stand(at)
		var pts := PackedVector2Array(ids.map(func(id: int) -> Vector2: return pixel(self.at(id))))
		pts.append_array(_wanted(model))
		var all := pts.duplicate()
		all.append(pixel(self.at(CityViewModel.THEIRS)))
		all.append(all[-1] - Vector2(0, high))
		for p in _starts(model):
			all.append(p)
		var box := PencilShapes.bounds(all)
		var best := Vector2.INF
		for x in range(-look.clear_steps, look.clear_steps + 1):
			for y in range(-look.clear_steps, look.clear_steps + 1):
				var by := Vector2(x, y) * look.clear_step
				if by.length_squared() >= best.length_squared() or (by != Vector2.ZERO and not look.room.grow(1.0).encloses(Rect2(box.position + by, box.size))):
					continue
				if not Array(pts).any(func(p: Vector2) -> bool: return over.any(func(r: Rect2) -> bool: return r.has_point(p + by))):
					best = by
		if best == Vector2.ZERO:
			return at
		if best.is_finite():
			return _on(box.get_center(), at.z, box.get_center() + best)
	return pose


## The feet of the names under the places the raid at hand wants (px).
func _wanted(model: CityViewModel) -> PackedVector2Array:
	var out := PackedVector2Array()
	for r in CityViewModel.wanted(model.raid):
		for x: float in [-look.raid_names, look.raid_names]:
			out.append(pixel(at(int(r["to"]))) + Vector2(x, look.raid_room.y))
	return out


## Where the raid at hand starts (px), if that is known.
func _starts(model: CityViewModel) -> PackedVector2Array:
	var way: PackedVector2Array = model.raid.get("way", PackedVector2Array())
	return PackedVector2Array() if way.is_empty() else PackedVector2Array([pixel(way[0]) + Vector2(0, look.raid_room.x)])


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
