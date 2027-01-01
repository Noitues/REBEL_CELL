class_name RaidBoardHouse
extends Node3D
## The house a raid is about, on its corner of the street: a site of ours with its shop, or the HQ, the tallest house near it with our
## pink sign. Its windows say how a raid ends: amber = still ours, cold white = they are inside, orange = we burned it. Only a picture:
## no rule knows of it. Its front looks along +z, its middle is the node; it is built in metres.

enum Light { AMBER, COLD, FIRE, OFF }

const SKIN := preload("res://shaders/raid_board/raid_house.gdshader")
const GROUND_LIGHT := preload("res://shaders/raid_board/raid_house_light.gdshader")
const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
const HQ := "HQ"
## The word of our sign on the HQ.
const HQ_WORD := "REBEL CELL"
## The ground before it lies over the pavement, its light over that (metres).
const PAD_Y := 1.5
const LIGHT_Y := 1.75

var _shone := false  # its cold light has been on them
var kind := ""
## How wide its front is, how deep it is, how high its roof is (metres).
var size := Vector3.ZERO
var skin := ShaderMaterial.new()
var ground_light := ShaderMaterial.new()
## Its flames and smoke, once it has burned.
var fire: RaidHouseFire
var _windows: Array[Array] = []
var _kit: RaidHouseKit
var _floors := 0
var _floor := Vector2.ZERO
var _wall := Palette.NO_TINT
var _was := Light.AMBER
var _now := Light.AMBER
var _share := 1.0
var _wide_bays := 0
var _side := 1.0  # the side wall that shows: 1 = the one along +x


## How much ground a house of `p_kind` takes: front, depth (metres).
static func ground_of(p_kind: String) -> Vector2:
	return LOOK.hq_size if p_kind == HQ else LOOK.site_size


## Builds the house of the site `p_kind` called `called`; `side`: which of its side walls shows (1 or -1).
func build(p_kind: String, called: String, side: float = 1.0) -> void:
	kind = p_kind
	name = "House"
	_side = side
	var hq := kind == HQ
	var foot := ground_of(kind)
	_floor = LOOK.hq_floor if hq else LOOK.site_floor
	_floors = LOOK.hq_floors if hq else LOOK.site_floors
	_wall = LOOK.wall_hq if hq else LOOK.wall.lerp((LOOK.trade.get(kind, LOOK.trade["GARAGE"]) as Array)[1], 0.28)
	size = Vector3(foot.x, _floor.x + _floor.y * _floors, foot.y)
	_kit = RaidHouseKit.new(LOOK.wobble)
	_shell()
	_shop()
	_stairs()
	_roof()
	if hq:
		_hq_roof()
	else:
		_crown()
	_wires()
	_pad()
	skin.shader = SKIN
	skin.set_shader_parameter(&"high", size.y + 12.0)
	skin.set_shader_parameter(&"line", LOOK.ink_line)
	skin.set_shader_parameter(&"amber", LOOK.amber)
	skin.set_shader_parameter(&"cold", LOOK.cold)
	skin.set_shader_parameter(&"flame", LOOK.flame)
	var edge := ShaderMaterial.new()
	edge.shader = RaidBoardFigures.INK
	edge.set_shader_parameter(&"width", LOOK.ink_round)
	edge.set_shader_parameter(&"back", 0.05)
	skin.next_pass = edge
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _kit.commit()
	body.material_override = skin
	add_child(body)
	_signs(called)
	_lay_light()
	_windows = _kit.windows
	_kit = null
	light(Light.AMBER)


## All its windows are `what`, at once.
func light(what: Light) -> void:
	turn(what, what, 1.0)


## `share` (0 to 1) of its windows have turned from `was` to `now`: from the door on, and floor by floor from the street up.
func turn(was: Light, now: Light, share: float) -> void:
	_was = was
	_now = now
	_share = share
	skin.set_shader_parameter(&"was", was)
	skin.set_shader_parameter(&"now", now)
	skin.set_shader_parameter(&"share", share * 1.001)
	ground_light.set_shader_parameter(&"before", _color(was))
	ground_light.set_shader_parameter(&"after", _color(now))
	ground_light.set_shader_parameter(&"share", share)
	ground_light.set_shader_parameter(&"restless", 1.0 if now == Light.FIRE and share > 0.0 else 0.0)
	ground_light.set_shader_parameter(&"strength", lerpf(_spill(was), _spill(now), share))
	var burns := (share if now == Light.FIRE else 0.0) if was != Light.FIRE else (1.0 if now == Light.FIRE else 1.0 - share)
	skin.set_shader_parameter(&"charred", burns)
	if burns > 0.0 and fire == null and is_inside_tree():
		fire = RaidHouseFire.new()
		add_child(fire)
		fire.build(_windows, size, global_transform)
	if fire != null:
		fire.grow(burns)


## How strong the light of windows `what` is on the street.
func _spill(what: Light) -> float:
	return [1.0, LOOK.cold_spill, 2.2, 0.0][what]


## Its cold light falls on the units under `figures` (everything drawn with the board's body), as much as of it has turned.
func shine_on(figures: Node) -> void:
	var cold := (_share if _now == Light.COLD else 0.0) if _was != Light.COLD else (1.0 if _now == Light.COLD else 1.0 - _share)
	if cold == 0.0 and not _shone:
		return  # it has none, and had none
	_shone = cold != 0.0
	var metre := global_transform.basis.get_scale().x
	var door := global_transform * Vector3(0, 6.0, 0)
	for n: Node in figures.find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m != null and m.shader == BODY:
			m.set_shader_parameter(&"door_at", Vector4(door.x, door.y, door.z, LOOK.cold_far * metre))
			m.set_shader_parameter(&"door_color", Vector3(LOOK.cold.r, LOOK.cold.g, LOOK.cold.b) * LOOK.cold_on_units * cold)


## Of its floors this share is out since an earlier raid, from the street up; it never rounds to none or to all.
func set_lost(share: float) -> void:
	skin.set_shader_parameter(&"dark_share", floor_share(share))


## `share` of its floors as whole floors, never none and never all unless it is so.
func floor_share(share: float) -> float:
	var all := _floors + 1
	return float(roundi(share * all) if share <= 0.0 or share >= 1.0 else clampi(roundi(share * all), 1, all - 1)) / all


## Its panes are out, or whole.
func blow(out: bool) -> void:
	skin.set_shader_parameter(&"blown", 1.0 if out else 0.0)


## Its sign and its tubes shine, or not.
func set_sign(on: bool) -> void:
	for m: ShaderMaterial in _skins():
		m.set_shader_parameter(&"sign_on", 1.0 if on else 0.0)


## The raid is over: a blackout that lies on the street no longer hides what its windows, sign and light say.
func end_dark(over: bool) -> void:
	hear(&"raid_over", 1.0 if over else 0.0)


## The corners of the box it stands in, in the city (world units).
func corners() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		out.append(global_transform * Vector3((float(i & 1) - 0.5) * size.x, size.y * float((i >> 1) & 1), -size.z * float(i >> 2)))
	return out


## The city's light on it: every material that reads the board's uniforms (blackouts, fires, how close the camera is).
func _skins() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = [skin]
	for c in find_children("Sign*", "MeshInstance3D", false, false):
		out.append((c as MeshInstance3D).material_override)
	return out


## Passes `value` on to every material of it, as the stage does to the city's.
func hear(key: StringName, value: Variant) -> void:
	for m in _skins():
		m.set_shader_parameter(key, value)
	ground_light.set_shader_parameter(key, value)


func _color(what: Light) -> Color:
	return [LOOK.amber, LOOK.cold, LOOK.flame.lerp(LOOK.amber, LOOK.flame_pale), LOOK.amber][what]  # red on the road would be theirs


# --- its walls ------------------------------------------------------------------------------

## Its walls with their windows. A window's order: its floor first, then how far it is from the door.
func _shell() -> void:
	var hq := kind == HQ
	_wide_bays = maxi(3, roundi(size.x / LOOK.bay))
	var deep_bays := maxi(2, roundi(size.z / LOOK.bay))
	var half := size.x * 0.5
	var sides := [[Vector3(-half, 0, 0), Vector3.RIGHT, Vector3.BACK, size.x, _wide_bays], [Vector3(half, 0, 0), Vector3.FORWARD, Vector3.RIGHT, size.z, deep_bays],
		[Vector3(-half, 0, -size.z), Vector3.BACK, Vector3.LEFT, size.z, deep_bays], [Vector3(half, 0, -size.z), Vector3.LEFT, Vector3.FORWARD, size.x, _wide_bays]]
	var all := _floors + 1
	for s in sides.size():
		var q: Array = sides[s]
		var count: int = q[4]
		var wide: float = float(q[3]) / count
		for i in count:
			var foot: Vector3 = q[0] + (q[1] as Vector3) * wide * i
			if s > 0:
				_kit.plain(foot, q[1], q[2], wide, _floor.x, _wall.darkened(0.25))
			for f in _floors:
				var at := foot + Vector3.UP * (_floor.x + f * _floor.y)
				if s == 3:
					_kit.plain(at, q[1], q[2], wide, _floor.y, _wall)
					continue
				var along: float = (float(i) + 0.5) / count
				var late := (along if s == 0 else 0.5 + 0.5 * along) * 0.94
				var luck := RaidBoardEffects.luck(s * 100 + f * 13 + i * 7 + 3)
				var pane := Vector2(wide * (0.56 if hq else 0.6), _floor.y * 0.55)
				if not hq and s == 0 and f == 0 and i % 2 == 1:
					pane.x = wide * 0.72
				_kit.window(at, q[1], q[2], wide, _floor.y, pane, _floor.y * 0.22, (f + 1.0 + late) / all, luck, _wall, LOOK.trim)
				_kit.use(RaidHouseKit.Part.IRON, luck)
				var mid := at + (q[1] as Vector3) * wide * 0.5
				if luck > 0.72:  # a cooler under the window, its pipe down the wall
					_kit.box(mid + (q[1] as Vector3) * wide * 0.12 + Vector3.UP * _floor.y * 0.06 + (q[2] as Vector3) * 0.9, Vector3(3.0, 2.0, 1.8) if s == 0 else Vector3(1.8, 2.0, 3.0), LOOK.trim.darkened(0.2))
				elif luck < 0.2 and s == 0:  # washing on a line
					for k in 4:
						_kit.use(RaidHouseKit.Part.WALL, luck)
						_kit.box(mid + Vector3(-2.4 + k * 1.6, _floor.y * 0.13 - 0.3 * (k % 2), 1.5), Vector3(1.1, 1.7 + 0.5 * (k % 2), 0.12), [LOOK.paint.wash_red, LOOK.paint.wash_grey, LOOK.paint.wash_sand, LOOK.paint.wash_blue][k])
	_kit.use(RaidHouseKit.Part.WALL)
	for x: float in [-half, half]:  # its corners, and a band over the shop and under the roof
		for z: float in [0.0, -size.z]:
			_kit.box(Vector3(x, size.y * 0.5, z), Vector3(1.5, size.y, 1.5), _wall.darkened(0.12))
	for y: float in [_floor.x, size.y - 0.4]:
		_kit.box(Vector3(0, y, 0.25), Vector3(size.x + 1.8, 1.0, 1.4), LOOK.trim.darkened(0.15))
		for x: float in [-half, half]:
			_kit.box(Vector3(x + signf(x) * 0.25, y, -size.z * 0.5), Vector3(1.4, 1.0, size.z + 0.8), LOOK.trim.darkened(0.25))
	_kit.use(RaidHouseKit.Part.IRON)
	for x: float in [-half + 2.0, half - 1.6]:  # rain pipes
		_kit.bar(Vector3(x, 0.5, 0.7), Vector3(x, size.y - 1.0, 0.7), 0.55, LOOK.iron)
	var edge := _side * (half + 0.7)
	_kit.bar(Vector3(edge, 0.5, -size.z * 0.86), Vector3(edge, size.y, -size.z * 0.86), 0.7, LOOK.iron)


## The ground floor: the door with its steps and lamp, shop windows, a shutter half down, an awning, the board for its name.
func _shop() -> void:
	var half := size.x * 0.5
	var wide := size.x / _wide_bays
	var all := _floors + 1
	var trade: Array = LOOK.trade.get(kind, LOOK.trade["GARAGE"])
	for i in _wide_bays:
		var foot := Vector3(-half + wide * i, 0, 0)
		var order := (0.04 + 0.9 * float(i) / _wide_bays) / all
		var luck := RaidBoardEffects.luck(i * 11 + 5)
		if i == 0:  # the door: they come in here
			_kit.window(foot, Vector3.RIGHT, Vector3.BACK, wide, _floor.x, Vector2(3.6, 7.2), PAD_Y + 0.3, order, luck, _wall.darkened(0.3), LOOK.trim)
			_kit.use(RaidHouseKit.Part.WALL)
			_kit.box(foot + Vector3(wide * 0.5, PAD_Y + 0.35, 1.4), Vector3(5.4, 0.8, 2.6), LOOK.trim)
			_kit.box(foot + Vector3(wide * 0.5, PAD_Y, 2.4), Vector3(6.6, 0.7, 3.6), LOOK.trim.darkened(0.15))
			_kit.use(RaidHouseKit.Part.IRON)
			_kit.box(foot + Vector3(wide * 0.5, 9.4, 1.5), Vector3(5.6, 0.4, 3.0), LOOK.iron)
			_kit.use(RaidHouseKit.Part.LAMP)
			_kit.box(foot + Vector3(wide * 0.5, 9.0, 2.1), Vector3(1.6, 0.5, 0.8), LOOK.amber)
		elif i == _wide_bays - 1 or (kind in ["GARAGE", "FREIGHT", "POWER"] and i == _wide_bays - 2):  # a gate, not all the way down
			_kit.window(foot, Vector3.RIGHT, Vector3.BACK, wide, _floor.x, Vector2(wide - 1.6, 7.6), PAD_Y, order, luck, _wall.darkened(0.3), LOOK.trim)
			_kit.use(RaidHouseKit.Part.SHUTTER, luck)
			var shut := 0.55 + 0.3 * luck
			_kit.box(foot + Vector3(wide * 0.5, PAD_Y + 7.6 - 3.8 * shut, -0.25), Vector3(wide - 1.7, 7.6 * shut, 0.3), (trade[1] as Color).lightened(0.12))
			_kit.use(RaidHouseKit.Part.IRON)
			_kit.box(foot + Vector3(wide * 0.5, 9.4, 0.5), Vector3(wide - 1.0, 1.1, 1.3), LOOK.iron)
		else:
			_kit.window(foot, Vector3.RIGHT, Vector3.BACK, wide, _floor.x, Vector2(wide - 1.4, 5.6), PAD_Y + 1.4, order, luck, _wall.darkened(0.3), LOOK.trim)
			_kit.use(RaidHouseKit.Part.CLOTH, luck)
			var a := foot + Vector3(0.4, 9.3, 0.4)
			var b := a + Vector3(wide - 0.8, 0, 0)
			var drop := Vector3(0, -2.3, 3.6)
			_kit.quad([a, b, b + drop, a + drop], Vector3(0, 0.8, 0.6), trade[1], [true, true, true, true], [Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(1, -1, 1), Vector3(-1, -1, 1)])
			_kit.quad([a + drop, b + drop, b + drop + Vector3(0, -0.9, 0), a + drop + Vector3(0, -0.9, 0)], Vector3.BACK, (trade[1] as Color).darkened(0.3))
			_kit.use(RaidHouseKit.Part.IRON)
			for x: float in [a.x, b.x]:
				_kit.bar(Vector3(x, 6.4, 0.2), Vector3(x, 7.0, 4.0), 0.22, LOOK.iron)
	_kit.use(RaidHouseKit.Part.IRON)
	if kind != HQ:  # the board its name hangs on
		_kit.box(Vector3(size.x * 0.04, _floor.x + 1.1, 1.2), Vector3(size.x * 0.8, 4.8, 0.5), LOOK.iron.darkened(0.55))
	# what stands before it: bins, crates, a bench
	var x := -half + wide * 1.35
	for k in 3:
		_kit.box(Vector3(x + k * 2.2, PAD_Y + 1.1, 1.3), Vector3(1.9, 2.2, 1.7), [LOOK.paint.bin_green, LOOK.paint.bin_brown, LOOK.paint.bin_blue][k], Vector3(0, 0.12 * (k - 1), 0))
	_kit.box(Vector3(half - 1.0, PAD_Y + 1.5, 2.2), Vector3(2.0, 3.0, 2.0), LOOK.paint.crate, Vector3(0, 0.3, 0))
	_kit.box(Vector3(half - 1.3, PAD_Y + 3.8, 2.1), Vector3(1.5, 1.5, 1.5), LOOK.paint.crate_top, Vector3(0, -0.2, 0))


## Iron stairs up the side wall that shows, landing by landing.
func _stairs() -> void:
	_kit.use(RaidHouseKit.Part.IRON)
	var x := _side * (size.x * 0.5 + 1.9)
	var mid := -size.z * 0.42
	for f in _floors:
		var y := _floor.x + f * _floor.y + 1.0
		_kit.box(Vector3(x, y, mid), Vector3(3.4, 0.35, 11.0), LOOK.iron)
		for z: float in [-5.4, -1.8, 1.8, 5.4]:
			_kit.bar(Vector3(x + _side * 1.6, y, mid + z), Vector3(x + _side * 1.6, y + 3.0, mid + z), 0.22, LOOK.iron)
		for rail: float in [1.6, 3.0]:
			_kit.bar(Vector3(x + _side * 1.6, y + rail, mid - 5.5), Vector3(x + _side * 1.6, y + rail, mid + 5.5), 0.26, LOOK.iron)
		var way := 1.0 if f % 2 == 0 else -1.0
		var low := y - (_floor.y if f > 0 else _floor.x - 2.0)
		for side: float in [-0.9, 0.9]:
			_kit.bar(Vector3(x + side, low, mid - 4.6 * way), Vector3(x + side, y, mid + 4.0 * way), 0.4, LOOK.iron.darkened(0.1))
		for k in 6:
			var s := (k + 0.5) / 6.0
			_kit.box(Vector3(x, lerpf(low, y, s), lerpf(mid - 4.6 * way, mid + 4.0 * way, s)), Vector3(2.0, 0.22, 0.8), LOOK.iron.lightened(0.12))


# --- its roof -------------------------------------------------------------------------------

func _roof() -> void:
	var half := size.x * 0.5
	var felt: Color = LOOK.paint.felt
	_kit.use(RaidHouseKit.Part.ROOF)
	var nx := 4
	var nz := 3
	for i in nx:
		for k in nz:
			var a := Vector3(-half + size.x * i / nx, size.y, -size.z * k / nz)
			_kit.rough([a, a + Vector3(size.x / nx, 0, 0), a + Vector3(size.x / nx, 0, -size.z / nz), a + Vector3(0, 0, -size.z / nz)], Vector3.UP, felt)
	_kit.use(RaidHouseKit.Part.WALL)
	var up := size.y + 0.9
	for q: Array in [[Vector3(0, up, -0.2), Vector3(size.x + 1.0, 2.4, 1.1)], [Vector3(0, up, -size.z + 0.2), Vector3(size.x + 1.0, 2.4, 1.1)], [Vector3(-half + 0.2, up, -size.z * 0.5), Vector3(1.1, 2.4, size.z)], [Vector3(half - 0.2, up, -size.z * 0.5), Vector3(1.1, 2.4, size.z)]]:
		_kit.box(q[0], q[1], _wall.lightened(0.06))
	# the hut of the stairs, its door lit
	var hut := Vector3(-_side * half * 0.5, size.y, -size.z * 0.66)
	_kit.box(hut + Vector3(0, 3.2, 0), Vector3(7.0, 6.4, 6.0), _wall.darkened(0.1))
	_kit.box(hut + Vector3(0, 6.6, 0.3), Vector3(8.0, 0.6, 7.2), LOOK.trim.darkened(0.3))
	_kit.use(RaidHouseKit.Part.LAMP)
	_kit.box(hut + Vector3(1.0, 2.5, 3.05), Vector3(2.2, 4.4, 0.1), LOOK.amber.darkened(0.35))
	_kit.use(RaidHouseKit.Part.IRON)
	# coolers and a duct
	var cool := Vector3(-_side * half * 0.35, size.y, -size.z * 0.24)
	_kit.box(cool + Vector3(0, 1.9, 0), Vector3(5.0, 3.6, 4.2), LOOK.trim.darkened(0.25))
	_kit.drum(cool + Vector3(0, 3.7, 0), 1.7, 1.7, 0.4, LOOK.iron, 8)
	_kit.box(cool + Vector3(_side * 5.5, 1.2, -0.4), Vector3(6.4, 1.3, 1.5), LOOK.trim.darkened(0.35))
	_kit.box(cool + Vector3(_side * 8.6, 1.5, -2.2), Vector3(1.5, 2.6, 5.0), LOOK.trim.darkened(0.35))
	_tank(Vector3(_side * half * 0.52, size.y, -size.z * 0.62), 4.0 if kind != HQ else 4.8)


## A water tank of staves on iron legs.
func _tank(at: Vector3, r: float) -> void:
	var legs := r * 1.15
	_kit.use(RaidHouseKit.Part.IRON)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_kit.bar(at + Vector3(q.x, 0, q.y) * r * 0.72, at + Vector3(q.x * r * 0.62, legs, q.y * r * 0.62), 0.55, LOOK.iron)
	_kit.bar(at + Vector3(-r * 0.7, 0.4, r * 0.7), at + Vector3(r * 0.62, legs, r * 0.62), 0.25, LOOK.iron)
	_kit.bar(at + Vector3(r * 0.7, 0.4, r * 0.7), at + Vector3(-r * 0.62, legs, r * 0.62), 0.25, LOOK.iron)
	_kit.box(at + Vector3(0, legs, 0), Vector3(r * 1.9, 0.5, r * 1.9), LOOK.iron)
	_kit.use(RaidHouseKit.Part.WALL, 0.3)
	var wood: Color = LOOK.paint.tank
	_kit.drum(at + Vector3(0, legs + 0.2, 0), r, r * 0.94, r * 1.9, wood, 12)
	_kit.use(RaidHouseKit.Part.IRON)
	for y: float in [0.35, 1.0, 1.6]:
		_kit.drum(at + Vector3(0, legs + r * y, 0), r * 1.03, r * 1.03, 0.35, LOOK.iron, 12)
	_kit.drum(at + Vector3(0, legs + r * 1.95, 0), r * 1.12, 0.2, r * 0.8, LOOK.trim.darkened(0.3), 12)


## What its trade puts on the roof of a site.
func _crown() -> void:
	var half := size.x * 0.5
	var on := Vector3(_side * half * 0.05, size.y, -size.z * 0.7)
	_kit.use(RaidHouseKit.Part.IRON)
	match kind:
		"RADIO":
			_mast(on, 24.0)
			_dish(on + Vector3(1.4, 9.0, 1.2), 2.6)
		"GARAGE":  # somebody's old van, up there for years
			_kit.use(RaidHouseKit.Part.WALL, 0.6)
			_kit.box(on + Vector3(0, 2.2, 1.0), Vector3(9.5, 3.0, 4.6), LOOK.paint.rust, Vector3(0, 0.2, 0))
			_kit.box(on + Vector3(-0.7, 4.5, 1.0), Vector3(6.4, 2.0, 4.2), LOOK.paint.rust_top, Vector3(0, 0.2, 0))
			_kit.use(RaidHouseKit.Part.IRON)
			for x: float in [-3.0, 3.0]:
				_kit.box(on + Vector3(x, 0.8, 3.1), Vector3(2.0, 1.6, 0.8), LOOK.iron.darkened(0.4), Vector3(0, 0.2, 0))
		"FREIGHT":  # a container and the jib that brought it up
			_kit.use(RaidHouseKit.Part.SHUTTER, 0.4)
			_kit.box(on + Vector3(0, 2.6, 0.5), Vector3(13.0, 5.0, 5.0), LOOK.paint.container, Vector3(0, 0.12, 0))
			_kit.use(RaidHouseKit.Part.IRON)
			_jib(on + Vector3(-_side * 9.0, 0, 3.0), 15.0, 15.0)
		"HARBOR":
			_jib(on + Vector3(0, 0, 2.0), 13.0, 19.0)
			for k in 3:  # buoys
				_kit.use(RaidHouseKit.Part.WALL, 0.2 * k)
				_kit.drum(on + Vector3(-5.0 + k * 3.0, 0, 5.0 - k * 0.8), 1.2, 0.5, 2.6, [LOOK.paint.barrel, LOOK.paint.barrel_yellow, LOOK.paint.barrel][k], 8)
		"MARKET":  # glass houses with their lamps on
			for k in 2:
				var g := on + Vector3(-3.6 + k * 7.0, 0, 1.0)
				_kit.use(RaidHouseKit.Part.LAMP)
				_kit.box(g + Vector3(0, 1.6, 0), Vector3(5.2, 2.6, 6.0), LOOK.paint.stall.darkened(0.45))
				_kit.use(RaidHouseKit.Part.IRON)
				for z: float in [-3.1, -1.0, 1.0, 3.1]:
					_kit.box(g + Vector3(0, 1.7, z), Vector3(5.6, 3.4, 0.3), LOOK.iron)
				_kit.box(g + Vector3(0, 3.4, 0), Vector3(1.0, 0.5, 6.8), LOOK.iron)
		"POWER":
			for k in 3:
				var g := on + Vector3(-6.0 + k * 5.4, 0, 0.6)
				_kit.box(g + Vector3(0, 2.4, 0), Vector3(3.8, 4.8, 3.8), LOOK.trim.darkened(0.3))
				for ring in 3:
					_kit.drum(g + Vector3(0, 4.8 + ring * 0.9, 0), 0.9, 0.5, 0.7, LOOK.paint.insulator, 6)
				_kit.use(RaidHouseKit.Part.LAMP)
				_kit.box(g + Vector3(0, 3.0, 1.95), Vector3(0.9, 0.5, 0.1), LOOK.paint.warning)
				_kit.use(RaidHouseKit.Part.IRON)


## A lattice mast with a red lamp.
func _mast(at: Vector3, up: float) -> void:
	var steps := 7
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_kit.bar(at + Vector3(q.x, 0, q.y) * 1.9, at + Vector3(q.x * 0.35, up, q.y * 0.35), 0.4, LOOK.iron)
	for k in steps:
		var a := 1.0 - float(k) / steps
		var b := 1.0 - float(k + 1) / steps
		for s: float in [-1.0, 1.0]:
			_kit.bar(at + Vector3(-1.9 * a, up * k / steps, s * 1.9 * a), at + Vector3(1.9 * b, up * (k + 1) / steps, s * 1.9 * b), 0.24, LOOK.iron)
			_kit.bar(at + Vector3(s * 1.9 * a, up * k / steps, 1.9 * a), at + Vector3(s * 1.9 * b, up * (k + 1) / steps, -1.9 * b), 0.24, LOOK.iron)
	_kit.bar(at + Vector3(0, up, 0), at + Vector3(0, up + 4.0, 0), 0.24, LOOK.iron)
	_kit.use(RaidHouseKit.Part.NEON, 0.9)
	_kit.box(at + Vector3(0, up + 0.4, 0), Vector3(1.1, 1.1, 1.1), Palette.PENCIL_THREAT)
	_kit.use(RaidHouseKit.Part.IRON)


func _dish(at: Vector3, r: float) -> void:
	_kit.use(RaidHouseKit.Part.WALL, 0.1)
	_kit.drum(at, r * 0.4, r, r * 0.4, LOOK.trim.lightened(0.1), 10)
	_kit.use(RaidHouseKit.Part.IRON)
	_kit.bar(at, at + Vector3(0, r * 1.2, 0), 0.25, LOOK.iron)


## A crane's jib that leans out over the street, its hook down.
func _jib(at: Vector3, up: float, far: float) -> void:
	var tip := at + Vector3(0, up, far)
	_kit.bar(at, at + Vector3(0, up * 0.75, 0), 0.9, LOOK.paint.crane)
	for x: float in [-0.5, 0.5]:
		_kit.bar(at + Vector3(x, up * 0.35, 0), tip + Vector3(x * 0.4, 0, 0), 0.45, LOOK.paint.crane)
	_kit.bar(at + Vector3(0, up * 0.75, 0), tip, 0.2, LOOK.iron)
	_kit.bar(tip, tip - Vector3(0, up * 0.7, 0), 0.18, LOOK.iron)
	_kit.box(tip - Vector3(0, up * 0.7 + 0.6, 0), Vector3(1.2, 1.4, 0.8), LOOK.paint.crane)


## The HQ wears aerials and a dish behind the sign on its roof, and a storey set back.
func _hq_roof() -> void:
	_kit.use(RaidHouseKit.Part.IRON)
	var half := size.x * 0.5
	_mast(Vector3(-_side * half * 0.72, size.y, -size.z * 0.8), 15.0)
	_dish(Vector3(-_side * half * 0.2, size.y + 6.6, -size.z * 0.78), 3.0)
	for x: float in [-13.0, -4.5, 4.5, 13.0]:  # what holds the sign up
		_kit.bar(Vector3(x, size.y, -2.0), Vector3(x, size.y + 10.0, -1.6), 0.5, LOOK.iron)
		_kit.bar(Vector3(x, size.y, -6.0), Vector3(x, size.y + 8.0, -1.8), 0.35, LOOK.iron)
	for y: float in [3.0, 10.0]:
		_kit.bar(Vector3(-15.5, size.y + y, -1.5), Vector3(15.5, size.y + y, -1.5), 0.45, LOOK.iron)


## Wires from its roof over the street to houses out of the picture, and along its front.
func _wires() -> void:
	_kit.use(RaidHouseKit.Part.IRON)
	var half := size.x * 0.5
	var black := LOOK.iron.darkened(0.55)
	for x: float in [-half + 1.0, half - 1.0]:
		_kit.bar(Vector3(x, size.y, -1.2), Vector3(x, size.y + 5.5, -1.2), 0.4, LOOK.iron)
		_kit.box(Vector3(x, size.y + 4.8, -1.2), Vector3(3.0, 0.35, 0.35), LOOK.iron)
	for k in 3:
		var y := size.y + 4.9
		_kit.cable(Vector3(-half + k * 1.0, y, -1.2), Vector3(half - 2.0 + k * 1.0, y, -1.2), 1.6 + k * 0.5, 0.16, black)
	var up := _floor.x + _floor.y * 1.35
	for x: float in [-half - 3.4, half + 3.4]:  # the street's own poles, one at each end of it
		var top := Vector3(x, up, 4.6)
		_kit.bar(Vector3(x, 0.8, 4.6), top + Vector3(0, 1.4, 0), 0.75, LOOK.paint.pole)
		for y: float in [0.0, -2.2]:
			_kit.box(top + Vector3(0, y, 0), Vector3(4.6 + y * 0.5, 0.4, 0.4), LOOK.paint.pole)
		_kit.box(top + Vector3(0.9 * signf(x), -4.6, 0.3), Vector3(1.5, 2.4, 1.5), LOOK.trim.darkened(0.3))
		for k in 2:
			_kit.cable(top + Vector3(-1.6 + k * 3.0, 0.3, 0), Vector3(signf(x) * (half - 1.0), size.y + 4.9 if kind != HQ else up + 6.0, 0.8), 1.4 + k * 0.7, 0.15, black)
	_kit.cable(Vector3(-half + 0.4, _floor.x + 1.4, 1.0), Vector3(half - 0.4, _floor.x + 0.9, 1.0), 0.6, 0.2, black)


## The ground it stands on: its own old slabs, a step above the pavement.
func _pad() -> void:
	_kit.use(RaidHouseKit.Part.PAVING)
	var half := size.x * 0.5
	var slab: Color = LOOK.paint.slab
	for q: Array in [[Vector3(-half - 5.0, PAD_Y, 7.0), Vector3(size.x + 10.0, 0, -7.0)], [Vector3(half, PAD_Y, 0.0), Vector3(5.0, 0, -size.z - 2.0)], [Vector3(-half - 5.0, PAD_Y, 0.0), Vector3(5.0, 0, -size.z - 2.0)]]:
		var a: Vector3 = q[0]
		var d: Vector3 = q[1]
		_kit.quad([a, a + Vector3(d.x, 0, 0), a + d, a + Vector3(0, 0, d.z)], Vector3.UP, slab)


# --- its signs and its light ----------------------------------------------------------------

## Its name in tubes over the shop; on the HQ ours on the roof, and one down its corner.
func _signs(called: String) -> void:
	var trade: Array = LOOK.trade.get(kind, LOOK.trade["GARAGE"])
	if kind == HQ:
		_letters(HQ_WORD, 8.0, 31.0, Vector3(0, size.y + 6.4, -0.9), LOOK.hq_sign, true)
	else:
		_letters(String(called), 3.6, size.x * 0.74, Vector3(size.x * 0.04, _floor.x + 1.1, 1.75), trade[0], false)
	var kit := RaidHouseKit.new(0.0)
	kit.use(RaidHouseKit.Part.IRON)
	var x := -size.x * 0.5 - 0.4
	var low := _floor.x + 2.0
	var high := size.y - 1.5
	kit.box(Vector3(x, (low + high) * 0.5, 2.6), Vector3(0.7, high - low, 3.2), LOOK.iron.darkened(0.3))
	kit.use(RaidHouseKit.Part.NEON, 0.85)
	var steps := maxi(3, floori((high - low) / 3.2))
	for k in steps:
		for side: float in [-0.42, 0.42]:
			kit.box(Vector3(x + side, lerpf(low + 1.4, high - 1.4, float(k) / (steps - 1)), 2.6), Vector3(0.1, 1.3, 1.9), trade[0])
	for z: float in [1.15, 4.05]:
		kit.bar(Vector3(x, low + 0.3, z), Vector3(x, high - 0.3, z), 0.3, trade[0])
	var node := MeshInstance3D.new()
	node.name = "SignBlade"
	node.mesh = kit.commit()
	node.material_override = skin
	add_child(node)


## `word` in tubes `high` metres high, at most `wide`, its middle at `at`.
func _letters(word: String, high: float, wide: float, at: Vector3, color: Color, ours: bool) -> void:
	var text := TextMesh.new()
	text.font = Palette.display()
	text.font_size = UiTheme.HERO
	text.depth = 0.5
	text.text = word
	text.pixel_size = 0.05
	var box := text.get_aabb().size
	if box.x <= 0.0 or box.y <= 0.0:
		return  # no letters without a font (headless)
	var by := minf(high / box.y, wide / box.x)
	var node := MeshInstance3D.new()
	node.name = "SignName"
	node.mesh = text
	node.scale = Vector3(by, by, 1.0)
	node.position = at
	var mat := ShaderMaterial.new()
	mat.shader = SKIN
	mat.set_shader_parameter(&"as_part", float(RaidHouseKit.Part.SIGN if ours else RaidHouseKit.Part.NEON))
	mat.set_shader_parameter(&"as_color", color)
	node.material_override = mat
	add_child(node)


func _lay_light() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size.x * 0.5 + LOOK.light_far * 0.6
	var far := LOOK.light_far * 1.15
	for p: Vector2 in [Vector2(-half, 0), Vector2(half, 0), Vector2(half, far), Vector2(-half, 0), Vector2(half, far), Vector2(-half, far)]:
		st.set_uv(p)
		st.add_vertex(Vector3(p.x, LIGHT_Y, p.y))
	var node := MeshInstance3D.new()
	node.name = "Light"
	node.mesh = st.commit()
	ground_light.shader = GROUND_LIGHT
	ground_light.set_shader_parameter(&"reach", LOOK.light_far)
	ground_light.set_shader_parameter(&"wide", size.x * 0.5)
	ground_light.set_shader_parameter(&"bays", float(_wide_bays))
	node.material_override = ground_light
	add_child(node)
