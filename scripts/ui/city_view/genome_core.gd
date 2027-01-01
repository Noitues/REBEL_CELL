class_name GenomeCore
extends Node3D
## THE GENOME CORE, Solace's HQ: the one double helix of the game, on a plinth over its cleared ground. Its origin is the middle of its foot, on the
## ground; put it at `SITE`. The boss's five powers are its five lengths, from the foot up. It shows what it is told and shines by itself.

const MODEL := preload("res://assets/city/hq_compounds/solace/solace_compound.glb")
const SHADER := preload("res://shaders/city_view/genome_core.gdshader")
const BEAM := preload("res://shaders/city_view/genome_core_beam.gdshader")
const POWERS := 5
## Where it stands in the browser city (metres: east, south).
const SITE := Vector2(-3141, -950)
## Metres from wall to wall, see `grown`.
const COMPOSED := 200.0
## What the model's materials are to the shader: 0 stone, 1 tube, 2 window, 3 dark metal.
## The model's own measures (`hq_preset.py`: plate units; `UNIT` is one of them in the model's file): two tubes `TUBE` thick round one axis, `STRAND` from it;
## a floor is `FLOOR` high and `TWIST` degrees on from the one below, the first at `START`; a floor's window is a level oval, `WINDOW` half its size, its middle
## `WINDOW_UP` over the slab, `WINDOW_OUT` before the tube's middle, and turned `WINDOW_TURN` degrees from the floor's front to the other tube.
const UNIT := 0.2375
const SLAB := 2.35125  # the model's own height of floor 0
const FLOORS := 27
const TUBE := 10.0
const STRAND := 40.0
const FLOOR := 12.5
const TWIST := 360.0 / 27.0
const START := 90.0
const WINDOW := Vector2(9.397, 4.2)
const WINDOW_UP := 5.4
const WINDOW_OUT := 3.12
const WINDOW_TURN := 55.0
## The most rooms a run has in it.
const MOST_ROOMS := 24
const KINDS := {"hq_sx_neon": 1, "hq_sx_win": 2, "hq_sx_office": 2, "hq_sx_metal": 3, "hq_sx_glass": 3}

var look: GenomeCoreLookData
var _metre := 0.1
var _high := 0.0
var _unit := 1.0  # metres of a plate unit
var _slab := 0.0  # metres above the ground: floor 0
var _levels := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])
var _ours := Vector2.ZERO  # how far our light has climbed the strands, and the bridges
var _near := Vector2.ONE  # how much more of its light falls on the houses, and how much farther, while it is seen from near
var _gate := 0.0
var _mats: Array[ShaderMaterial] = []
var _beam := ShaderMaterial.new()
var _lit: Array[ShaderMaterial] = []


## `metre`: how many units of the scene one metre is.
func _init(metre := 0.1, p_look: GenomeCoreLookData = null) -> void:
	name = "GenomeCore"
	look = p_look if p_look != null else load(GenomeCoreLookData.CONFIG_PATH) as GenomeCoreLookData
	_metre = metre
	position = Vector3(SITE.x, 0, SITE.y) * metre
	_add_helix()
	_add_plinth()
	_add_beam()
	set_notify_local_transform(true)
	set_levels([1.0, 1.0, 1.0, 1.0, 1.0])


## The ground of its square, in metres of the city: no house stands on it.
static func ground() -> PackedVector2Array:
	var own := load(GenomeCoreLookData.CONFIG_PATH) as GenomeCoreLookData
	var r := Rect2(SITE, Vector2.ZERO).grow(own.wide * own.plinth.x * 0.5)
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## How many times as large as `COMPOSED` it is: what is said in metres about pictures of it (where an eye stands before it, how high it looks) was measured there.
static func grown() -> float:
	return (load(GenomeCoreLookData.CONFIG_PATH) as GenomeCoreLookData).wide / COMPOSED


## Metres above the ground where its highest length ends.
func top() -> float:
	return look.plinth.y + _high


## The metres above the ground where length `i` (0 the lowest) begins and ends.
func length_of(i: int) -> Vector2:
	var each := _high / POWERS
	return Vector2(look.plinth.y + each * i, look.plinth.y + each * (i + 1))


## Which of the boss's five powers still burn, from the foot up.
func set_powers(burning: Array) -> void:
	var levels: Array[float] = []
	for i in POWERS:
		levels.append(1.0 if i < burning.size() and burning[i] else 0.0)
	set_levels(levels)


## The same level for each power.
static func even(level: float) -> Array[float]:
	var out: Array[float] = []
	out.resize(POWERS)
	out.fill(level)
	return out


## How far each power burns, from the foot up: 0 out, 1 as ever, between: it has run that far up its length; above 1: it flares.
func set_levels(levels: Array[float]) -> void:
	for i in POWERS:
		_levels[i] = maxf(0.0, levels[i]) if i < levels.size() else 0.0
	for m in _mats:
		m.set_shader_parameter(&"levels", _levels)
	_shine()


## Our light in it, once theirs is out: how far it has climbed both strands from the foot up, 0 to 1, and then the bridges between them. With the last
## bridge its beam is ours.
func set_ours(strands: float, bridges := 0.0) -> void:
	_ours = Vector2(strands, bridges)
	for m in _mats:
		m.set_shader_parameter(&"ours", _ours)
	_shine()


## How far our light has come: the strands, the bridges.
func ours() -> Vector2:
	return _ours


## Their alarm: how red each length burns that has power, 0 to 1, from the foot up.
func set_alarm(shares: Array[float]) -> void:
	var list := PackedFloat32Array()
	for i in POWERS:
		list.append(shares[i] if i < shares.size() else 0.0)
	for m in _mats:
		m.set_shader_parameter(&"alarm", list)


## Seen from near, by a run that climbs it: black glass with its light inside and lit rooms behind its windows; `shine` times as much of its light then falls
## on the houses, `far` times as far. Off by default: the city's own tones.
func set_glass(share: float, shine := 1.0, far := 1.0) -> void:
	_near = Vector2(lerpf(1.0, shine, share), lerpf(1.0, far, share))
	_shine()
	for m in _mats:
		m.set_shader_parameter(&"glass", share)
		m.set_shader_parameter(&"storey", Vector3(_slab, FLOOR * _unit, WINDOW.y * _unit) * _metre)
		m.set_shader_parameter(&"window_up", WINDOW_UP * _unit * _metre)
		m.set_shader_parameter(&"helix", Vector3(deg_to_rad(START), deg_to_rad(TWIST), STRAND * _unit * _metre))


## A pane of the crown's glass, `size` (metres) large, for whoever closes an opening of it while it is seen from near; `drop_pane` when it goes.
func pane(size: Vector2) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "Pane"
	var quad := QuadMesh.new()
	quad.size = size * _metre
	out.mesh = quad
	var m := _mats[0].duplicate() as ShaderMaterial
	m.set_shader_parameter(&"kind", 0)
	out.material_override = m
	_mats.append(m)
	return out


func drop_pane(node: MeshInstance3D) -> void:
	_mats.erase(node.material_override)
	node.queue_free()


## Metres of one plate unit of the model.
func unit() -> float:
	return _unit


## The middle of tube `t` (0, 1) at `floor` (a fraction: between two), `up` plate units over the slab, metres of the city.
func strand(floor: float, t: int, up := 0.0) -> Vector3:
	var f := floor + up / FLOOR
	return Vector3(SITE.x, _slab + f * FLOOR * _unit, SITE.y) + _out(START + TWIST * f + 180.0 * t) * STRAND * _unit


## Which way the front of `floor` looks: both its windows are seen from there.
func front(floor: float) -> Vector3:
	return _out(START + TWIST * floor + 90.0)


## The window of tube `t` at `floor` (a fraction: where one would be between two), metres of the city: its middle, x along it, y up, z out of it.
func window(floor: float, t: int) -> Transform3D:
	var out := _out(START + TWIST * (floor + WINDOW_UP / FLOOR) + 90.0 + WINDOW_TURN * (1.0 if t == 0 else -1.0))
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), strand(floor, t, WINDOW_UP) + out * WINDOW_OUT * _unit)


static func _out(degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a), 0, -cos(a))


## Rooms of a run stand open in it: `windows` (metres, x along, y up, z out, the middle of each), half the size of each and how deep its room goes (x, y, z;
## metres), and whether it is an oval. What the Core has there makes room, seen through that window. None: it is whole.
func open_rooms(windows: Array[Transform3D], sizes: PackedVector3Array, ovals: Array[bool]) -> void:
	var into: Array[Projection] = []
	var half := PackedVector4Array()
	for i in mini(windows.size(), MOST_ROOMS):
		into.append(Projection(Transform3D(windows[i].basis, windows[i].origin * _metre).affine_inverse()))
		half.append(Vector4(sizes[i].x, sizes[i].y, sizes[i].z, 0.0) * _metre + Vector4(0, 0, 0, 1.0 if ovals[i] else 0.0))
	for m in _mats:
		m.set_shader_parameter(&"rooms", into.size())
		if not into.is_empty():
			m.set_shader_parameter(&"room_into", into)
			m.set_shader_parameter(&"room_half", half)


## THE BLOOM climbs its strands: its front stands `high` metres above the ground, `full` metres below it all is overgrown; `strength` 0: there is none.
func set_bloom(high: float, full: float, strength: float) -> void:
	for m in _mats:
		m.set_shader_parameter(&"bloom_up", Vector3(high, full, strength))


## How far its gate is open, 0 to 1.
func set_gate(open: float) -> void:
	for m in _mats:
		m.set_shader_parameter(&"gate", open)
	_gate = open
	_shine()


## The same call as the city view's tower: which powers burn, how far the gate is open.
func show_state(bars: Array[bool], gate: float) -> void:
	set_powers(bars)
	set_gate(gate)


## Its beam and its light on the houses: theirs as far as their powers burn, ours as far as it has come.
func _shine() -> void:
	var own := maxf(_ours.x * look.ours_share, _ours.y)
	_beam.set_shader_parameter(&"power", maxf(maxf(strength(), _ours.y), _gate * look.open_beam))
	_beam.set_shader_parameter(&"light", look.light if _ours.y <= 0.0 else look.ours_light)
	for m in _lit:
		m.set_shader_parameter(&"core_light", look.light if own <= 0.0 else look.ours_light)
		_tell(m)


## How much of its light is left, 0 to 1: that of its beam and on the houses round it.
func strength() -> float:
	var sum := 0.0
	for l in _levels:
		sum += minf(l, 1.0)
	return sum / POWERS


## How much power there is `high` metres above the ground, 0 to 1.
func power_at(high: float) -> float:
	return minf(_levels[clampi(floori((high - look.plinth.y) / _high * POWERS), 0, POWERS - 1)], 1.0)


## Its light falls on what `material` draws, from now on. The material's shader includes `genome_core_glow.gdshaderinc` and adds `core_glow()`.
func light_up(material: ShaderMaterial) -> void:
	_lit.append(material)
	material.set_shader_parameter(&"core_light", look.light)
	_tell(material)


## The stalls on its square throw their light on the ground: where each stands (metres from the middle, 8 at most), its light, and how wide (x) and how long
## towards the eye (y) that lies there (metres). None: no stall, as ever.
func set_stalls(at := PackedVector2Array(), lights := PackedColorArray(), wide := Vector2.ONE) -> void:
	var tones := PackedVector3Array()
	for c in lights:
		tones.append(Vector3(c.r, c.g, c.b))
	for m in _mats:
		m.set_shader_parameter(&"stalls", at.size())
		m.set_shader_parameter(&"stall_at", at)
		m.set_shader_parameter(&"stall_light", tones)
		m.set_shader_parameter(&"stall_wide", wide)


## Its materials, for the numbers a whole world shares.
func materials() -> Array[ShaderMaterial]:
	return _mats


func _tell(material: ShaderMaterial) -> void:
	var at := Vector4(position.x, position.z, look.reach * _near.y * _metre, maxf(strength(), maxf(_ours.x * look.ours_share, _ours.y)) * look.on_houses * _near.x)
	material.set_shader_parameter(&"core_at", at)
	material.set_shader_parameter(&"core_ours", Vector2(_ours.y, look.city_ours))
	material.set_shader_parameter(&"core_high", top() * 0.5 * _metre)


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		for m in _mats:
			m.set_shader_parameter(&"middle", Vector2(position.x, position.z))
		for m in _lit:
			_tell(m)


func _add_helix() -> void:
	var helix := MODEL.instantiate() as Node3D
	var parts := helix.find_children("*", "MeshInstance3D", true, false)
	var box := (parts[0] as MeshInstance3D).get_aabb()
	for m: MeshInstance3D in parts:
		box = box.merge(m.get_aabb())
	var k := look.wide * _metre / maxf(box.size.x, box.size.z)
	_high = box.size.y * k / _metre
	_unit = UNIT * k / _metre
	_slab = look.plinth.y + (SLAB - box.position.y) * k / _metre
	helix.scale = Vector3.ONE * k
	helix.position.y = look.plinth.y * _metre - box.position.y * k
	for m: MeshInstance3D in parts:
		for s in m.mesh.get_surface_count():
			var from := m.mesh.surface_get_material(s)
			m.set_surface_override_material(s, _material(KINDS.get(from.resource_name if from != null else "", 0)))
	add_child(helix)


func _add_plinth() -> void:
	var plinth := MeshInstance3D.new()
	plinth.name = "Plinth"
	var slab := BoxMesh.new()
	slab.size = Vector3(look.wide * look.plinth.x, look.plinth.y, look.wide * look.plinth.x) * _metre
	plinth.mesh = slab
	plinth.position.y = slab.size.y * 0.5
	plinth.material_override = _material(3)
	add_child(plinth)
	var lamps := PackedVector2Array()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			lamps.append(Vector2(x, y) * look.lamp_at)
			lamps.append(Vector2(x * look.lamp_at.y, y * look.lamp_at.x))
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = GenomeCoreDeck.mesh(look, lamps)
	deck.scale = Vector3.ONE * _metre
	deck.position.y = slab.size.y
	deck.material_override = _material(4)
	add_child(deck)
	for m: ShaderMaterial in [plinth.material_override, deck.material_override]:
		m.set_shader_parameter(&"metre", _metre)
		m.set_shader_parameter(&"lamps", lamps)
		m.set_shader_parameter(&"deck_look", Vector4(look.lamp_pool, look.lamp_light, look.deck_burns, look.dais * 0.5))
		m.set_shader_parameter(&"bay", look.bay)


func _material(kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"kind", kind)
	m.set_shader_parameter(&"middle", Vector2(position.x, position.z))
	m.set_shader_parameter(&"inner", look.inner * look.wide * 0.5 * _metre)
	m.set_shader_parameter(&"foot", look.plinth.y * _metre)
	m.set_shader_parameter(&"high", _high * _metre)
	m.set_shader_parameter(&"gap", look.gap * _metre)
	m.set_shader_parameter(&"gap_px", look.gap_px)
	m.set_shader_parameter(&"far_from", look.far_from * _metre)
	m.set_shader_parameter(&"far_fill", look.far_fill)
	m.set_shader_parameter(&"edge", look.edge * _metre)
	m.set_shader_parameter(&"front", look.front)
	m.set_shader_parameter(&"burns", look.burns)
	_mats.append(m)
	return m


func _add_beam() -> void:
	var ray := QuadMesh.new()
	ray.size = look.beam_size * _metre
	ray.center_offset = Vector3(0, ray.size.y * 0.5, 0)
	_beam.shader = BEAM
	_beam.set_shader_parameter(&"light", look.light)
	_beam.set_shader_parameter(&"foot", look.beam_foot)
	_beam.set_shader_parameter(&"strength", look.beam_strength)
	var node := MeshInstance3D.new()
	node.name = "Beam"
	node.mesh = ray
	node.material_override = _beam
	node.position.y = top() * _metre
	node.extra_cull_margin = ray.size.x  # it turns to the eye in its shader
	add_child(node)
