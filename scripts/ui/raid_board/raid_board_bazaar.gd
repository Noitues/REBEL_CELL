class_name RaidBoardBazaar
extends Node3D
## What the stall of a MARKET DAY does to whoever stands nearest to it: two carts roll out of it, one of them throws its cable round a leg of the
## machine, the cable winds itself tight, and the cart pulls the leg from under it. Then the lights go out, and the carts fold away.
## Nobody works them: no people in the city (A-213). RaidBoardMarket has the clock. Numbers: content/config/raid_shots/above.tres. View only.

## A small stand, 1 = its height: how wide and deep it is, how high its counter is, how many stripes its cloth has.
const STAND := Vector2(1.25, 0.8)
const COUNTER := 0.42
const STRIPES := 5
const POLE := 0.045
## The cloth hangs down before it opens (radians); how much of its swing past the end is left when it is open.
const HANGS := 1.75
const SPRING := 0.35
## Where the carts may stand round the machine (turns: 0 to the right of the picture, a quarter towards us; its rifle points to the right): the first that
## is clear of the stall pulls,
## the other stands on the far side, behind.
const PULLS: Array[float] = [0.49, 0.54, 0.98, 0.04]
const LOOKS_ON: Array[float] = [0.9, 0.6]
## And a third closes in where there is room left.
const COMES_TOO: Array[float] = [0.72, 0.8, 0.68, 0.1]
## The cable goes on to its other leg, so many turns round that, with so many bulbs between the two.
const OTHER_TURNS := 2
const ON_LINK := 3
const WHEEL := 0.26
const HANDLE := Vector3(0.5, 0.05, 0.05)
## Bulbs on each string from the stall, and on the cable, which goes so many turns round the leg, so wide and so far apart (own heights), in so many pieces a turn.
const ON_STRING := 11
const ON_CABLE := 5
const TURNS := 3
const ROUND_LEG := 0.105
const APART := 0.075
const PIECES := 8
## The bulb and its wire, in metres: how thick, and how far the bulb hangs under it.
const WIRE := 0.42
const CABLE := 0.36
const HUNG := 1.1
## All its lamps are out when so much of its end is over (share); then it folds away.
const LAMPS_OUT := 0.6

var look: RaidBoardLookData
## Which way each stand is from the machine (city, 1 long), in the order they open.
var sides := PackedVector2Array()
var _stands: Array[Dictionary] = []  # {node, cloth, at, mat}
var _from := Vector2.ZERO  # the stall
var _strings: Array[Dictionary] = []  # {a, b: world ends, from: seconds it sets off, takes, sag, tone, late: how late it goes out (0 to 1)}
var _bulbs: MultiMesh
var _wires: MultiMesh
var _cable: MultiMesh  # pale: it is seen on the wet road
var _tied := Vector3.INF  # where the leg is it goes round (world)
var _knee := Vector3.INF  # its knee
var _other := Vector3.INF  # and the other leg and its knee
var _other_knee := Vector3.INF
var _pull := Vector2.RIGHT
var _spot := Vector2.ZERO
var _high := 0.0


func _n(key: StringName) -> float:
	return look.number(key)


## Builds it round the machine at `spot` (city metres, `high` metres tall) that the stall at `stall` has; `right` and `near` = the ways across the picture
## and towards us on the ground.
func raise(p_look: RaidBoardLookData, spot: Vector2, stall: Vector2, high: float, right: Vector2, near: Vector2) -> void:
	look = p_look
	name = "Bazaar"
	visible = false  # until play() has it for the first time
	_spot = spot
	_high = high
	_from = stall
	var cloths: Array[Color] = [Palette.CELL_PINK, look.lamp, look.border]
	for from: Array[float] in [PULLS, LOOKS_ON, COMES_TOO]:
		for turn in from:
			var way := right * cos(TAU * turn) + near * sin(TAU * turn)
			var at := spot + way * _n(&"BAZAAR_ROUND")
			if at.distance_to(stall) < _n(&"BAZAAR_CLEAR") or (sides.size() == 1 and way.dot(sides[0]) > 0.0) or (sides.size() == 2 and maxf(way.dot(sides[0]), way.dot(sides[1])) > 0.55):
				continue  # the stall itself stands there, or another cart
			var i := sides.size()
			sides.append(way)
			_stands.append(_stand(at, near.rotated((0.5 - RaidBoardEffects.luck(i + 5)) * 0.5), cloths[i], i))
			break
	if not sides.is_empty():
		_pull = sides[0]
	var tall := _n(&"BAZAAR_HIGH")
	for i in range(1, sides.size()):  # none before the machine
		_strings.append({"a": _up(stall, _n(&"BAZAAR_FROM")), "b": _up(_stands[i]["at"], tall), "from": 0.0, "takes": _n(&"STRING_SHOOTS"), "sag": 0.09, "late": 0.0, "tone": i})
	_bulbs = _many(_bulb_mesh(), _strings.size() * ON_STRING + ON_CABLE + ON_LINK, true)
	_wires = _many(_wire_mesh(Palette.VINYL_INK), _strings.size() * ON_STRING, false)
	_cable = _many(_wire_mesh(Palette.STICKER_DIE_CUT), 2 + (TURNS + OTHER_TURNS) * PIECES, false)
	for i in _bulbs.instance_count:
		var tone := int(_strings[floori(float(i) / ON_STRING)]["tone"]) if i < _strings.size() * ON_STRING else i % 2
		_bulbs.set_instance_color(i, cloths[tone].lerp(Palette.NO_TINT, 0.35).darkened(_n(&"BAZAAR_LOOSE") if i < _strings.size() * ON_STRING else 0.0))


func _up(at: Vector2, metres: float) -> Vector3:
	return Vector3(at.x, metres, at.y) * look.metre


## Seconds after the strings set off that stand `i` springs open.
func opens(i: int) -> float:
	return _n(&"STRING_SHOOTS") * 0.6 + i * _n(&"STAND_EACH")


## Seconds after the strings set off that the cable is tight round the leg, and that the cart pulls it from under it.
func snaps() -> float:
	return opens(maxi(0, sides.size() - 1)) + _n(&"STAND_TAKES") + _n(&"SNAP_AFTER")


func yanks() -> float:
	return snaps() + _n(&"SNAP_HOLDS")


## How far (0 to 1) the cart has pulled `t` seconds after the strings set off: at once, and a little back.
func pulled(t: float) -> float:
	return sprung((t - yanks()) / _n(&"YANK_TAKES"))


## As it is `t` seconds after the strings set off, `gone` (0 to 1) of it over again: first all lamps go out, one by one, then what is dark folds away.
func play(t: float, gone: float) -> void:
	visible = t > 0.0 and gone < 1.0
	if not visible:
		return
	var dark := gone / LAMPS_OUT
	var folds := clampf((gone - LAMPS_OUT) / (1.0 - LAMPS_OUT), 0.0, 1.0)
	for i in _stands.size():
		var out := 0.7 * (1.0 - float(i + 1) / _stands.size())  # the last that came goes first
		(_stands[i]["mat"] as ShaderMaterial).set_shader_parameter(&"dark", 1.0 if dark > out + 0.15 else 0.0)
		var open := sprung((t - opens(i)) / _n(&"STAND_TAKES"))
		var node: Node3D = _stands[i]["node"]
		var came := clampf((t - opens(i) + _n(&"CART_ROLLS")) / _n(&"CART_ROLLS"), 0.0, 1.0)
		var stands: Vector2 = _stands[i]["at"]
		var past := _spot.distance_to(Geometry2D.get_closest_point_to_segment(_spot, _from, stands)) < _n(&"BAZAAR_ROUND") * 0.7  # not through the machine
		var at := (stands + sides[i] * _n(&"CART_COMES") if past else _from).lerp(stands, 1.0 - pow(1.0 - came, 2.0))
		var yank := pulled(t) if i == 0 else 0.0
		node.position = _up(at + _pull * _n(&"CART_JERKS") * yank, RaidBoardFigures.ROAD)
		node.position.y += sin(_n(&"CART_TIPS") * absf(yank)) * STAND.x * 0.5 * _n(&"BAZAAR_HIGH") * look.metre  # it tips over its wheel, that stays on the road
		node.basis = Basis(_stands[i]["stands"]) * Basis(Vector3.BACK, -_n(&"CART_TIPS") * yank * signf((_stands[i]["stands"] as Basis).x.dot(Vector3(_pull.x, 0.0, _pull.y))))
		node.visible = came > 0.05 and folds < out + 0.3
		node.scale = Vector3.ONE * _n(&"BAZAAR_HIGH") * look.metre * smoothstep(0.0, 0.3, came) * (1.0 - smoothstep(out, out + 0.3, folds)) + Vector3.ONE * 0.001
		(_stands[i]["cloth"] as Node3D).rotation.x = lerpf(HANGS, 0.0, open)
		(_stands[i]["mat"] as ShaderMaterial).set_shader_parameter(&"flash", 1.0 if t > opens(i) and t - opens(i) < look.hit_hold else 0.0)
	var n := 0
	for q in _strings:
		var ran := clampf((t - float(q["from"])) / float(q["takes"]), 0.0, 1.0)
		var points := PackedVector3Array()
		var a: Vector3 = q["a"]
		var b: Vector3 = q["b"]
		for k in ON_STRING + 1:
			var s := float(k) / ON_STRING * ran
			points.append(a.lerp(b, s) - Vector3.UP * a.distance_to(b) * float(q["sag"]) * 4.0 * s * (1.0 - s))
		n = _lay(points, n, ran > 0.0, 1.01 - dark * 1.3 + 0.3 * float(q["late"]), folds < 0.4)
	_tie(t, n, 1.01 - dark, folds < 0.4 and dark < 1.0)


## The cable: it flies from the cart to the leg, winds round it and is tight at `snaps`; it stays fast to both. Its bulbs begin at number `n`; `lit`: so much of them burns.
func _tie(t: float, n: int, lit: float, there: bool) -> void:
	var throws := (t - snaps() + _n(&"SNAP_TAKES")) / _n(&"SNAP_TAKES")
	for i in _cable.instance_count:
		_cable.set_instance_transform(i, _nowhere())
	for i in ON_CABLE + ON_LINK:
		_bulbs.set_instance_transform(n + i, _nowhere())
	if _tied == Vector3.INF or _stands.is_empty() or throws <= 0.0 or not there:
		return
	var high := _high * look.metre
	var cart: Node3D = _stands[0]["node"]
	var side := -signf(cart.basis.x.dot(Vector3(_pull.x, 0.0, _pull.y)))
	var from := cart.transform * Vector3(STAND.x * 0.47 * side, COUNTER * 0.8, STAND.y * 0.2)
	var out := Vector3(_pull.x, 0.0, _pull.y) * ROUND_LEG * high
	var to := from.lerp(_tied + out, clampf(throws * 2.0, 0.0, 1.0))
	_wire(_cable, 0, from, to, CABLE)
	var up := (_knee - _tied).normalized() if _knee != Vector3.INF else Vector3.UP
	var turns := roundi(clampf(throws * 2.0 - 1.0, 0.0, 1.0) * TURNS * PIECES)
	_coil(1, turns, _tied - up * TURNS * 0.5 * APART * high, up, APART * high, ROUND_LEG * high)
	for i in ON_CABLE:
		if float(i) / ON_CABLE < lit and throws >= 0.5:
			_bulbs.set_instance_transform(n + i, Transform3D(Basis.from_scale(Vector3.ONE * _n(&"CABLE_BULB") * look.metre), from.lerp(to, (i + 0.7) / (ON_CABLE + 0.4)) - Vector3.UP * HUNG * 1.5 * look.metre))


	_wind(t, n + ON_CABLE, lit)


## `count` pieces of the cable from number `first` on are wound tight round a limb: from `at` along `up`, `step` a turn, `wide` from its middle.
func _coil(first: int, count: int, at: Vector3, up: Vector3, step: float, wide: float) -> void:
	for k in count:
		_wire(_cable, first + k, _on_coil(k, at, up, step, wide), _on_coil(k + 1.0, at, up, step, wide), CABLE)


static func _on_coil(k: float, at: Vector3, up: Vector3, step: float, wide: float) -> Vector3:
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return at + (side * cos(TAU * k / PIECES) + up.cross(side) * sin(TAU * k / PIECES)) * wide + up * step * k / PIECES


## The cable goes on to its other leg and round that: both are in the snare. Its bulbs hang on the piece between them.
func _wind(t: float, n: int, lit: float) -> void:
	var share := clampf((t - snaps() + _n(&"SNAP_TAKES") * 0.4) / (_n(&"SNAP_TAKES") * 0.8), 0.0, 1.0)
	if _other == Vector3.INF or share <= 0.0:
		return
	var high := _high * look.metre
	var first := 1 + TURNS * PIECES
	var up := (_other_knee - _other).normalized() if _other_knee != Vector3.INF else Vector3.UP
	var to := _tied.lerp(_other, minf(1.0, share * 2.0))
	_wire(_cable, first, _tied, to, CABLE)
	_coil(first + 1, roundi(clampf(share * 2.0 - 1.0, 0.0, 1.0) * OTHER_TURNS * PIECES), _other - up * OTHER_TURNS * 0.5 * APART * high, up, APART * high, ROUND_LEG * high)
	for i in ON_LINK:
		if share >= 0.5 and float(i) / ON_LINK < lit:
			_bulbs.set_instance_transform(n + i, Transform3D(Basis.from_scale(Vector3.ONE * _n(&"CABLE_BULB") * look.metre), _tied.lerp(_other, (i + 1.0) / (ON_LINK + 1.0)) - Vector3.UP * HUNG * 1.5 * look.metre))


## Piece `i` of `mm` goes from `a` to `b` (world), `thick` metres.
func _wire(mm: MultiMesh, i: int, a: Vector3, b: Vector3, thick: float) -> void:
	if a.distance_squared_to(b) < 0.000001:
		return
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP).normalized() if absf(along.y) < 0.99 else Vector3.RIGHT
	mm.set_instance_transform(i, Transform3D(Basis(side * thick * look.metre, side.cross(along) * thick * look.metre, b - a), (a + b) * 0.5))


## The leg it goes round first is at world point `at` now, its knee at `knee`; the other leg at `other`, `other_knee` (Vector3.INF: it has none).
func ties(at: Vector3, knee: Vector3, other: Vector3, other_knee: Vector3) -> void:
	_tied = at
	_knee = knee
	_other = other
	_other_knee = other_knee


## Where the cart that pulls stands (city metres).
func puller() -> Vector2:
	return _spot + _pull * _n(&"BAZAAR_ROUND")


## Bulbs and wire along `points`, from number `n` on; `lit`: so much of the string still burns, from its beginning; `hangs`: the wire is still there. The number after the last.
func _lay(points: PackedVector3Array, n: int, there: bool, lit: float, hangs: bool) -> int:
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		if there and hangs and a.distance_squared_to(b) > 0.000001:
			_wire(_wires, n, a, b, WIRE)
			_bulbs.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * _n(&"BAZAAR_BULB") * look.metre), b - Vector3.UP * HUNG * look.metre) if float(k) / points.size() < lit else _nowhere())
		else:
			_wires.set_instance_transform(n, _nowhere())
			_bulbs.set_instance_transform(n, _nowhere())
		n += 1
	return n


static func _nowhere() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.DOWN * 50.0)


## 0 to 1 as a spring goes: a little over, and back.
static func sprung(share: float) -> float:
	if share <= 0.0:
		return 0.0
	return 1.0 if share >= 2.0 else 1.0 - exp(-share * 5.0) * cos(share * PI * 1.5) * (1.0 - share * SPRING)


func _many(mesh: Mesh, count: int, colored: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colored
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, _nowhere())
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return mm


## A bulb of glass, 1 in radius, under its dark socket.
func _bulb_mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	var glass := SphereMesh.new()
	glass.radial_segments = 8
	glass.rings = 4
	glass.radius = 1.0
	glass.height = 2.4
	var socket := CylinderMesh.new()
	socket.radial_segments = 6
	socket.rings = 0
	socket.top_radius = 0.45
	socket.bottom_radius = 0.6
	socket.height = 0.9
	var a := socket.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += Vector3.UP * 1.5
	a[Mesh.ARRAY_VERTEX] = v
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, glass.get_mesh_arrays())
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var lit := _flat_skin(Palette.NO_TINT * _n(&"BAZAAR_SHINE"))
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	out.surface_set_material(0, lit)
	out.surface_set_material(1, _flat_skin(Palette.VINYL_INK))
	return out


func _wire_mesh(tone: Color) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _flat_skin(tone)
	return box


static func _flat_skin(tone: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # drawn after the blueprint, as all that stands in the streets
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	mat.albedo_color = Color(tone, 1.0)
	mat.render_priority = RaidBoardFigures.ORDER + 2
	return mat


## One small stand at city point `at` that faces `to`, its cloth in `tone`.
func _stand(at: Vector2, to: Vector2, tone: Color, i: int) -> Dictionary:
	var wood := look.rust.lerp(look.pavement, 0.3)
	var w := STAND.x * 0.5
	var d := STAND.y * 0.5
	var body := RaidBoardParts.new(1.0)
	body.box(Vector3(0, COUNTER * 0.5, 0), Vector3(STAND.x * 0.9, COUNTER, STAND.y * 0.7), wood.darkened(0.3))
	body.box(Vector3(0, COUNTER, 0.02), Vector3(STAND.x, 0.06, STAND.y * 0.85), wood)
	for x: float in [-w, w]:
		body.box(Vector3(x, 0.5, -d), Vector3(POLE, 1.0, POLE), wood.darkened(0.5))
	for k in 3:  # what it sells
		body.box(Vector3(lerpf(-w * 0.6, w * 0.6, k / 2.0), COUNTER + 0.1, 0.0), Vector3(0.24, 0.16, 0.24), look.bins[(k + i) % look.bins.size()].lightened(0.35), Vector3(0, 0.3 * (k - 1), 0))
	var tube := tone
	tube.a = RaidBoardParts.LAMP
	body.box(Vector3(0, COUNTER - 0.1, STAND.y * 0.38), Vector3(STAND.x * 0.86, 0.05, 0.05), tube)
	for x: float in [-w * 0.62, w * 0.62]:  # its wheels, before and behind it
		for z: float in [-STAND.y * 0.42, STAND.y * 0.42]:
			body.plate(RaidBoardParts.ring(10, WHEEL), 0.06, Transform3D(Basis.IDENTITY, Vector3(x, WHEEL, z)), wood.lightened(0.1))
			body.plate(RaidBoardParts.ring(8, WHEEL * 0.66), 0.08, Transform3D(Basis.IDENTITY, Vector3(x, WHEEL, z)), look.pavement)
			body.plate(RaidBoardParts.ring(6, WHEEL * 0.25), 0.1, Transform3D(Basis.IDENTITY, Vector3(x, WHEEL, z)), wood)
	var away := -signf(Basis(Vector3.UP, atan2(to.x, to.y)).x.dot(Vector3(_spot.x - at.x, 0.0, _spot.y - at.y)))  # its shafts, clear of the cable
	for z: float in [-STAND.y * 0.3, STAND.y * 0.3]:
		body.box(Vector3((w + HANDLE.x * 0.5) * away, COUNTER * 0.9, z), HANDLE, wood)
	var cloth := RaidBoardParts.new(1.0)
	var wide := STAND.x * 1.1 / STRIPES
	for k in STRIPES:  # it hangs on its back edge
		var x := (k - (STRIPES - 1) * 0.5) * wide
		var paint := (tone if k % 2 == 0 else Palette.STICKER_DIE_CUT).darkened(_n(&"BAZAAR_CLOTH"))
		cloth.box(Vector3(x, -0.1, STAND.y * 0.6), Vector3(wide, 0.05, STAND.y * 1.2), paint, Vector3(0.2, 0, 0))
		cloth.box(Vector3(x, -0.27, STAND.y * 1.18), Vector3(wide, 0.14, 0.04), paint)
	var skin := RaidBoardParts.skin(_n(&"BAZAAR_HIGH") * look.metre, RaidBoardFigures.ORDER, true)
	skin.set_shader_parameter(&"wear", _n(&"STALL_WEAR"))
	var node := Node3D.new()
	var top := MeshInstance3D.new()
	for q: Array in [[MeshInstance3D.new(), body], [top, cloth]]:
		var part: MeshInstance3D = q[0]
		part.mesh = (q[1] as RaidBoardParts).commit()
		part.material_override = skin
		node.add_child(part)
	top.position = Vector3(0, 1.0, -d)
	node.position = _up(at, RaidBoardFigures.ROAD)
	node.rotation.y = atan2(to.x, to.y)
	add_child(node)
	return {"node": node, "cloth": top, "at": at, "mat": skin, "stands": node.basis}
