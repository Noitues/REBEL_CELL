class_name RaidBoardBazaar
extends Node3D
## What the stall of a MARKET DAY does to whoever stands nearest to it: strings of bulbs shoot from it across the road, small stands fold out all round
## the machine, one after another, and at last the strings snap tight round its chest. Then the lights go out one by one, and the stands fold away.
## Nobody works them: no people in the city (A-213). RaidBoardMarket has the clock. Numbers: content/config/raid_shots/above.tres. View only.

## A small stand, 1 = its height: how wide and deep it is, how high its counter is, how many stripes its cloth has.
const STAND := Vector2(1.25, 0.8)
const COUNTER := 0.42
const STRIPES := 5
const POLE := 0.045
## The cloth hangs down before it opens (radians); how much of its swing past the end is left when it is open.
const HANGS := 1.75
const SPRING := 0.35
## Where they stand round the machine (turns: 0 to the right of the picture, a quarter towards us), in the order they open: each from the other side.
const ROUND: Array[float] = [0.02, 0.5, 0.88, 0.64, 0.36, 0.14]
## Every other one is a cart on wheels that rolls out of the stall to its place; the others fold out where they stand, with a lit sign on top.
const WHEEL := 0.17
const SIGN := Vector3(0.62, 0.3, 0.08)
## Crates that come down stacked in the gaps between them (turns round the machine), and how many are in a stack.
const GAPS: Array[float] = [0.94, 0.57, 0.22]
const STACK := 3
const CRATE := 0.3
## Bulbs on each string from stand to stand, and on each of the belts round the machine, which lie so high (shares of its height).
const ON_STRING := 11
const ON_BELT := 18
const BELTS: Array[float] = [0.56, 0.82]
## The bulb and its wire, in metres: how thick, and how far the bulb hangs under it.
const WIRE := 0.42
const HUNG := 1.1
## All its lamps are out when so much of its end is over (share); then it folds away.
const LAMPS_OUT := 0.6

var look: RaidBoardLookData
## Which way each stand is from the machine (city, 1 long), in the order they open.
var sides := PackedVector2Array()
var _stands: Array[Dictionary] = []  # {node, cloth, at, mat}
var _crates: Array[Dictionary] = []  # {node, at}
var _from := Vector2.ZERO  # the stall
var _strings: Array[Dictionary] = []  # {a, b: world ends, from: seconds it sets off, takes, sag, tone, late: how late it goes out (0 to 1)}
var _bulbs: MultiMesh
var _wires: MultiMesh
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
	var cloths: Array[Color] = [Palette.CELL_PINK, look.lamp]
	for i in ROUND.size():
		var way := right * cos(TAU * ROUND[i]) + near * sin(TAU * ROUND[i])
		var at := spot + way * _n(&"BAZAAR_ROUND")
		if at.distance_to(stall) < _n(&"BAZAAR_CLEAR"):
			continue  # the stall itself stands there
		sides.append(way)
		_stands.append(_stand(at, near.rotated((0.5 - RaidBoardEffects.luck(i + 5)) * 0.9), cloths[i % 2], i))
	for i in GAPS.size():
		var at := spot + (right * cos(TAU * GAPS[i]) + near * sin(TAU * GAPS[i])) * _n(&"BAZAAR_ROUND") * 1.05
		if at.distance_to(stall) >= _n(&"BAZAAR_CLEAR"):
			_crates.append(_stack(at, i))
	var tall := _n(&"BAZAAR_HIGH")
	var order := range(sides.size())
	order.sort_custom(func(a: int, b: int) -> bool: return right.angle_to(sides[a]) < right.angle_to(sides[b]))
	var from := _up(stall, _n(&"BAZAAR_FROM"))
	for k in order.size():  # every stand hangs on the one beside it, and every other one on the stall
		var to := _up(_stands[order[k]]["at"], tall)
		if k % 2 == 0:
			_strings.append({"a": from + _up(right * (k - 2) * _n(&"BAZAAR_FAN"), 0.0), "b": to, "from": 0.0, "takes": _n(&"STRING_SHOOTS"), "sag": 0.09, "late": 0.0, "tone": k / 2 % 2})
		if order.size() > 2:
			_strings.append({"a": to, "b": _up(_stands[order[(k + 1) % order.size()]]["at"], tall), "from": _n(&"STRING_SHOOTS"), "takes": _n(&"STRING_SHOOTS"), "sag": 0.14, "late": 0.5, "tone": (k + 1) % 2})
	_bulbs = _many(_bulb_mesh(), _strings.size() * ON_STRING + BELTS.size() * ON_BELT, true)
	_wires = _many(_wire_mesh(), _bulbs.instance_count, false)
	for i in _bulbs.instance_count:
		var tone := int(_strings[floori(float(i) / ON_STRING)]["tone"]) if i < _strings.size() * ON_STRING else i % 2
		_bulbs.set_instance_color(i, cloths[tone].lerp(Palette.NO_TINT, 0.35))


func _up(at: Vector2, metres: float) -> Vector3:
	return Vector3(at.x, metres, at.y) * look.metre


## Seconds after the strings set off that stand `i` springs open.
func opens(i: int) -> float:
	return _n(&"STRING_SHOOTS") * 0.6 + i * _n(&"STAND_EACH")


## Seconds after the strings set off that they snap tight.
func snaps() -> float:
	return opens(maxi(0, sides.size() - 1)) + _n(&"STAND_TAKES") + _n(&"SNAP_AFTER")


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
		var open := sprung((t - opens(i)) / _n(&"STAND_TAKES")) * (1.0 - smoothstep(out, out + 0.3, folds))
		var node: Node3D = _stands[i]["node"]
		node.visible = open > 0.01
		node.scale = Vector3(0.35 + 0.65 * open, maxf(0.01, open), 0.35 + 0.65 * open) * _n(&"BAZAAR_HIGH") * look.metre
		if _stands[i]["rolls"]:
			var came := clampf((t - opens(i) + _n(&"CART_ROLLS")) / _n(&"CART_ROLLS"), 0.0, 1.0)
			var at := _from.lerp(_stands[i]["at"], 1.0 - pow(1.0 - came, 2.0))
			node.position = _up(at, RaidBoardFigures.ROAD)
			node.visible = came > 0.05 and folds < out + 0.3
			node.scale = Vector3.ONE * _n(&"BAZAAR_HIGH") * look.metre * smoothstep(0.0, 0.3, came) * (1.0 - smoothstep(out, out + 0.3, folds)) + Vector3.ONE * 0.001
		(_stands[i]["cloth"] as Node3D).rotation.x = lerpf(HANGS, 0.0, open)
		(_stands[i]["mat"] as ShaderMaterial).set_shader_parameter(&"flash", 1.0 if t > opens(i) and t - opens(i) < look.hit_hold else 0.0)
	for i in _crates.size():
		var falls := clampf((t - opens(i + 1)) / _n(&"CRATES_FALL"), 0.0, 1.0)
		var node: Node3D = _crates[i]["node"]
		node.visible = falls > 0.0 and folds < 0.5
		node.position = _up(_crates[i]["at"], RaidBoardFigures.ROAD + _n(&"CRATES_FROM") * (1.0 - falls * falls))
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
	var tight := sprung((t - snaps() + _n(&"SNAP_TAKES")) / _n(&"SNAP_TAKES"))
	for k in BELTS.size():
		var wide := lerpf(_n(&"BAZAAR_ROUND") * 0.9, _high * _n(&"BELT_WIDE"), tight)
		var points := PackedVector3Array()
		for j in ON_BELT + 1:
			var way := Vector2.RIGHT.rotated(TAU * j / ON_BELT)
			points.append(_up(_spot + way * wide, lerpf(_n(&"BAZAAR_HIGH"), _high * BELTS[k] + way.x * 1.5 * (1.0 if k == 0 else -1.0), tight)))
		n = _lay(points, n, tight > 0.0, 1.01 - dark, folds < 0.4)


## The machine is at city point `at` now: the belts are round it.
func follows(at: Vector2) -> void:
	_spot = at


## Bulbs and wire along `points`, from number `n` on; `lit`: so much of the string still burns, from its beginning; `hangs`: the wire is still there. The number after the last.
func _lay(points: PackedVector3Array, n: int, there: bool, lit: float, hangs: bool) -> int:
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		if there and hangs and a.distance_squared_to(b) > 0.000001:
			var along := (b - a).normalized()
			var side := along.cross(Vector3.UP).normalized() if absf(along.y) < 0.99 else Vector3.RIGHT
			_wires.set_instance_transform(n, Transform3D(Basis(side * WIRE * look.metre, side.cross(along) * WIRE * look.metre, b - a), (a + b) * 0.5))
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


func _wire_mesh() -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _flat_skin(Palette.VINYL_INK)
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
	var rolls := i % 2 == 0
	if rolls:
		for x: float in [-w * 0.75, w * 0.75]:
			body.plate(RaidBoardParts.ring(10, WHEEL), 0.06, Transform3D(Basis.IDENTITY, Vector3(x, WHEEL, STAND.y * 0.4)), look.asphalt.lightened(0.1))
			body.plate(RaidBoardParts.ring(6, WHEEL * 0.4), 0.08, Transform3D(Basis.IDENTITY, Vector3(x, WHEEL, STAND.y * 0.4)), look.pavement)
	else:  # a sign over its back edge
		var frame := Vector3(0.0, 1.0 + SIGN.y * 0.7, -d)
		body.box(frame, SIGN + Vector3(0.08, 0.08, -0.02), wood.darkened(0.6))
		var face := look.plan_line
		face.a = RaidBoardParts.LAMP
		body.box(frame + Vector3(0.0, SIGN.y * 0.18, 0.02), Vector3(SIGN.x * 0.86, SIGN.y * 0.26, SIGN.z), face)
		body.box(frame + Vector3(-SIGN.x * 0.14, -SIGN.y * 0.22, 0.02), Vector3(SIGN.x * 0.55, SIGN.y * 0.2, SIGN.z), tube)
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
	return {"node": node, "cloth": top, "at": at, "mat": skin, "rolls": rolls}


## Crates stacked at city point `at`.
func _stack(at: Vector2, i: int) -> Dictionary:
	var parts := RaidBoardParts.new(1.0)
	var wood := look.rust.lerp(look.pavement, 0.4)
	for k in STACK:
		var turn := (RaidBoardEffects.luck(i * 5 + k) - 0.5) * 0.9
		parts.box(Vector3((RaidBoardEffects.luck(i + k * 3) - 0.5) * 0.08, CRATE * (k + 0.5), 0.0), Vector3.ONE * CRATE, wood.darkened(0.12 * k), Vector3(0, turn, 0))
		parts.box(Vector3(0.0, CRATE * (k + 0.5), 0.0), Vector3(CRATE * 1.04, CRATE * 0.16, CRATE * 1.04), look.bins[(i + k) % look.bins.size()].lightened(0.25), Vector3(0, turn, 0))
	var node := MeshInstance3D.new()
	node.mesh = parts.commit()
	node.material_override = RaidBoardParts.skin(_n(&"BAZAAR_HIGH") * look.metre, RaidBoardFigures.ORDER, true)
	node.scale = Vector3.ONE * _n(&"BAZAAR_HIGH") * look.metre
	node.visible = false
	add_child(node)
	return {"node": node, "at": at}
