class_name RaidBoardBrokenStall
extends Node3D
## The stall a BIKE runs into (SPILL): one post is hit and bends, breaks, and its striped cloth comes down over whoever hit it; the post before that
## one stays and sticks through the cloth. It stands in for the stall of RaidBoardMarket as long as the camera is there. View only, no clock of its own:
## `show_at` says how it is. Lengths are own heights of a machine; x = to the camera, z = the way the machine came.

## How wide (across the road), how high and how deep it stands, and how far its cloth hangs over.
const STANDS := Vector3(1.45, 1.22, 0.84)
const OVER := 0.13
const HEM := 0.12
const STRIPES := 7
const PIECES := 8
const POST := 0.09
const COUNTER := Vector3(1.12, 0.46, 0.44)
const WARES := 4
const WARE := 0.24
## Its cloth is higher where the machine comes from.
const SLOPE := 0.2
## In so many steps the cloth comes down.
const STEPS := 9
## Its stripes over the machine tear off ragged: what is left of them begins so far behind it, each a little elsewhere; the torn ends stand up so high.
const TORN_FROM := 0.05
const TORN := 0.16
const RAGGED := 0.2
const CURLS := 0.12
## Its crates fly: how many, how fast to the camera, up and on (own heights a second; least and most), how fast they fall, and how long before a name holds them.
const CRATES := 7
const FLY_FROM := Vector3(0.0, 1.7, -2.6)
const FLY_TO := Vector3(2.4, 4.2, 2.2)
const FALL := 5.0
const HIGHEST := 0.28
## Under a name they go on so slowly (share). Their shadow lies on the road under them; so many streaks, so long (seconds of their flight), show where they come from.
const HANGS_PACE := 0.09
const SHADE := 0.7
const THROWN := 0.5
const STREAKS := 3
const STREAK := 0.075
## How high it lies on the machine, how long the machine is under it, how high on the road, and where across it begins to come down and is all down.
const ON_IT := 0.54
const UNDER_IT := 0.42
const ON_ROAD := 0.05
const DOWN := Vector2(-0.45, 0.5)
## The post that is hit breaks so high; so far (radians) it is bent when it breaks, and lies when it is broken.
const BREAKS := 0.36
const BENT := 0.5
const BROKEN := 1.0
## So far all of it is shoved along.
const SHOVED := 0.12

## Its lamps hang on the side to the camera and on the one the machine comes from: how many, how big, how far under the cloth.
const LAMPS := Vector2i(4, 5)
const LAMP := 0.042
const HANGS := 0.13
## Those that come down with the cloth go out when it is so far down; the others swing so far (radians).
const OUT_AT := 0.45
const SWINGS := 0.5

static var _cloths: Array[ArrayMesh] = []

var _mat: ShaderMaterial
var _look: RaidBoardLookData
var _cloth := MeshInstance3D.new()
var _low := Node3D.new()  # the post that is hit, up to where it breaks; the rest hangs on it
var _high := Node3D.new()
var _rest := Node3D.new()
var _lamps: Array[Dictionary] = []  # {node: it hangs there, at: over the road, off: its dark one}
var _down := 0.0
var _crates: Array[Node3D] = []
var _shades: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _flown := 0.0  # seconds since its crates fly


func _init(look: RaidBoardLookData) -> void:
	_look = look
	_mat = RaidBoardParts.skin(look.body_high * look.low_bulk * look.metre, RaidBoardProps.ORDER, true)
	_mat.set_shader_parameter(&"wear", look.number(&"STALL_WEAR"))
	if _cloths.is_empty():
		for i in STEPS:
			_cloths.append(_cloth_at(i / float(STEPS - 1)))
	var wood := _wood()
	for q: Node3D in [_cloth, _low, _rest]:
		add_child(q)
	_low.add_child(_high)
	_cloth.material_override = _mat
	_low.position = post()
	_high.position = Vector3.UP * BREAKS
	var parts := RaidBoardParts.new(1.0)
	parts.box(Vector3.UP * BREAKS * 0.5, Vector3(POST, BREAKS, POST), wood)
	_piece(_low, parts)
	parts = RaidBoardParts.new(1.0)
	var over := STANDS.y + SLOPE * 0.3 - BREAKS
	parts.box(Vector3.UP * over * 0.5, Vector3(POST, over, POST), wood)
	_piece(_high, parts)
	parts = RaidBoardParts.new(1.0)
	for at: Vector3 in [Vector3(post().x, 0, -post().z), Vector3(-post().x, 0, -post().z), Vector3(-post().x, 0, post().z)]:
		parts.box(at + Vector3.UP * STANDS.y * 0.5, Vector3(POST, STANDS.y, POST), wood)
	parts.box(Vector3(-0.08, COUNTER.y * 0.5, 0.04), COUNTER, wood.darkened(0.25))
	parts.box(Vector3(-0.08, COUNTER.y, 0.04), Vector3(COUNTER.x * 1.08, 0.05, COUNTER.z * 1.15), wood.lightened(0.15))
	_piece(_rest, parts)
	for i in CRATES:
		var crate := Node3D.new()
		add_child(crate)
		_crates.append(crate)
		parts = RaidBoardParts.new(1.0)
		parts.box(Vector3.ZERO, Vector3(WARE, WARE * 0.6, WARE), wood.lightened(0.1))
		parts.box(Vector3.UP * WARE * 0.34, Vector3(WARE * 0.8, WARE * 0.2, WARE * 0.8), look.bins[i % look.bins.size()].lightened(0.3))
		_piece(crate, parts)
		_shades.append(_flat(Color(Palette.INK, SHADE)))
		for k in STREAKS:
			_streaks.append(_flat(Color(Palette.PAPER, 0.5 - 0.1 * k)))
	fly(0.0, false)
	_hang_lamps()
	show_at(0.0, 0.0)


## A flat card of `tone`, 1 by 1.
func _flat(tone: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = PlaneMesh.new()
	(node.mesh as PlaneMesh).size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = tone
	mat.render_priority = RaidBoardProps.ORDER - 1
	node.material_override = mat
	add_child(node)
	return node


## Its crates have flown for `delta` seconds more; while a name stands (`held`) they all but hang in the air.
func fly(delta: float, held: bool) -> void:
	_flown += delta * (HANGS_PACE if held and _flown > HIGHEST else 1.0)
	var aside := Vector3.ZERO  # to the lower right of the picture, as the city's shadows
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		aside = global_basis.orthonormalized().inverse() * (camera.global_basis.x + camera.global_basis.z * 0.3)
		aside = Vector3(aside.x, 0.0, aside.z).normalized()
	for i in CRATES:
		var luck := Vector3(RaidBoardEffects.luck(i + 3), RaidBoardEffects.luck(i + 21), RaidBoardEffects.luck(i + 47))
		var v := FLY_FROM + (FLY_TO - FLY_FROM) * luck
		var from := Vector3(-0.08 + COUNTER.x * lerpf(-0.38, 0.38, (i % WARES) / float(WARES - 1)), COUNTER.y + WARE * (0.35 + 0.8 * floorf(i / float(WARES))), 0.02)
		var fell := (v.y + sqrt(v.y * v.y + 4.0 * FALL * (from.y - WARE * 0.3))) / (2.0 * FALL)  # then it lies on the road
		var t := minf(_flown, fell)
		_crates[i].position = from + v * t + Vector3.DOWN * FALL * t * t
		var goes := v + Vector3.DOWN * 2.0 * FALL * t
		var air := _crates[i].position.y - WARE * 0.3
		_shades[i].position = Vector3(_crates[i].position.x, 0.05, _crates[i].position.z) + aside * THROWN * air
		_shades[i].scale = Vector3.ONE * WARE * 1.1
		_shades[i].rotation.y = luck.z * 9.0 * t
		_shades[i].visible = _flown > 0.0
		for k in STREAKS:
			var line := _streaks[i * STREAKS + k]
			var long := goes * STREAK * lerpf(0.6, 1.0, RaidBoardEffects.luck(i * 5 + k))
			line.visible = _flown > 0.05 and t < fell and long.length() > 0.02
			if line.visible:
				var across := goes.cross(Vector3.UP if absf(goes.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
				var off := across * WARE * (k - 1) * 0.4 + Vector3.UP * WARE * 0.15 * (k % 2)
				line.transform = Transform3D(Basis(across * 0.018, goes.cross(across).normalized(), long), _crates[i].position + off - goes.normalized() * WARE * 0.65 - long * 0.5)
		_crates[i].rotation = Vector3(luck.y - 0.3, luck.z, luck.x - 0.5) * 9.0 * t if t < fell else Vector3(0.0, luck.z * 9.0, 0.0)


## How much (0 to 1) of its light is still on.
func lit() -> float:
	return 1.0 - 0.2 * smoothstep(OUT_AT, 1.0, _down)


func _hang_lamps() -> void:
	var warm := _look.lamp
	warm.a = RaidBoardParts.LAMP
	var wide := STANDS.x * 0.5 + OVER * 0.6
	var deep := STANDS.z * 0.5 + OVER * 0.6
	var spots: Array[Vector2] = []
	for i in LAMPS.x:
		spots.append(Vector2(wide, lerpf(deep, -deep, i / float(LAMPS.x - 1))))
	for i in LAMPS.y:
		spots.append(Vector2(lerpf(wide, -wide, (i + 1.0) / LAMPS.y), -deep))
	for at in spots:
		var node := Node3D.new()
		add_child(node)
		var bulbs: Array[Node3D] = []
		for tone: Color in [warm, _look.pavement]:
			var parts := RaidBoardParts.new(1.0)
			parts.box(Vector3.DOWN * HANGS * 0.5, Vector3(0.015, HANGS, 0.015), _wood().darkened(0.5))
			parts.box(Vector3.DOWN * HANGS, Vector3.ONE * LAMP * 2.0, tone, Vector3(0.6, 0.7, 0.0))
			_piece(node, parts)
			bulbs.append(node.get_child(-1))
		_lamps.append({"node": node, "at": at, "on": bulbs[0], "off": bulbs[1]})


## The lamps hang on the cloth as it is; those that have come down are out.
func _swing(bent: float, down: float) -> void:
	for i in _lamps.size():
		var q := _lamps[i]
		var at: Vector2 = q["at"]
		var node: Node3D = q["node"]
		var high := cloth_high(at.x, at.y, down)
		node.position = Vector3(at.x, high, at.y + _cloth.position.z)
		node.rotation.x = SWINGS * (bent * 0.4 + sin(PI * down)) * (0.5 + 0.5 * RaidBoardEffects.luck(i))
		var out := down > OUT_AT and high < STANDS.y * 0.75 and i % 3 == 1  # some of them burn on
		if _torn(i, at.x, down) > at.y:  # the cloth it hung on is torn off
			node.visible = false
		(q["on"] as Node3D).visible = not out
		(q["off"] as Node3D).visible = out


func _wood() -> Color:
	return _look.rust.lerp(_look.pavement, 0.25)


## Where the post stands that is hit.
static func post() -> Vector3:
	return Vector3(STANDS.x * 0.5, 0.0, -STANDS.z * 0.5)


## The post is bent by `bent` (0 to 1, then it breaks), and the cloth has come down by `down` (0 to 1).
func show_at(bent: float, down: float) -> void:
	_cloth.mesh = _cloths[roundi(clampf(down, 0.0, 1.0) * (STEPS - 1))]
	_low.rotation.x = lerpf(BENT * bent, BROKEN, down)
	_high.rotation.x = -BENT * bent * 1.35
	_high.visible = down < 0.3  # then it is under the cloth
	var shoved := SHOVED * (bent * 0.35 + down * 0.65)
	_rest.position.z = shoved
	_cloth.position.z = shoved
	_rest.rotation.x = 0.06 * down
	_down = down
	_swing(bent, down)


func _piece(under: Node3D, parts: RaidBoardParts) -> void:
	var node := MeshInstance3D.new()
	node.mesh = parts.commit()
	node.material_override = _mat
	under.add_child(node)


## How high the cloth is over (x, z), `down` (0 to 1) of the way down.
static func cloth_high(x: float, z: float, down: float) -> float:
	var up := STANDS.y + 0.04 - SLOPE * z / STANDS.z * 0.6
	var near := smoothstep(DOWN.x, DOWN.y, x)
	var on := ON_IT * smoothstep(UNDER_IT, 0.0, z) * smoothstep(0.0, 0.42, x)
	var lies := maxf(ON_ROAD, on)
	var falls := clampf(down * 1.35 - 0.35 * (1.0 - near), 0.0, 1.0)  # its loose corner first
	return lerpf(up, lerpf(up - 0.1, lies, near), falls * falls)


func _cloth_at(down: float) -> ArrayMesh:
	var parts := RaidBoardParts.new(1.0)
	var tones: Array[Color] = [Palette.STICKER_DIE_CUT, _look.rust.lightened(0.12)]
	var wide := STANDS.x + OVER * 2.0
	var deep := STANDS.z + OVER * 2.0
	for i in STRIPES:
		var a := (-0.5 + i / float(STRIPES)) * wide
		var b := (-0.5 + (i + 1.0) / STRIPES) * wide
		var torn := Vector2(_torn(i, (a + b) * 0.5, down), _torn(i + STRIPES, (a + b) * 0.5, down))
		for k in PIECES:
			var c := (-0.5 + k / float(PIECES)) * deep
			var d := (-0.5 + (k + 1.0) / PIECES) * deep
			if d <= minf(torn.x, torn.y):
				continue
			if c < maxf(torn.x, torn.y):  # it ends here, ragged
				var ends := Vector2(maxf(c, torn.x), maxf(c, torn.y)).min(Vector2.ONE * (d - 0.01))
				var rag := PackedVector3Array([Vector3(a, cloth_high(a, ends.x, down) + CURLS, ends.x), Vector3(b, cloth_high(b, ends.y, down) + CURLS * 0.4, ends.y), Vector3(b, cloth_high(b, d, down), d), Vector3(a, cloth_high(a, d, down), d)])
				parts.sheet(rag, [true, true, false, true], (rag[2] - rag[0]).cross(rag[1] - rag[3]).normalized(), tones[i % 2])
				continue
			var q := PackedVector3Array([Vector3(a, cloth_high(a, c, down), c), Vector3(b, cloth_high(b, c, down), c), Vector3(b, cloth_high(b, d, down), d), Vector3(a, cloth_high(a, d, down), d)])
			parts.sheet(q, [k == 0, true, k == PIECES - 1, true], (q[2] - q[0]).cross(q[1] - q[3]).normalized(), tones[i % 2])
		for z: float in [-deep * 0.5, deep * 0.5]:  # its hem hangs down
			if z < maxf(torn.x, torn.y):
				continue
			var hem := PackedVector3Array([Vector3(a, cloth_high(a, z, down), z), Vector3(b, cloth_high(b, z, down), z)])
			hem.append_array([Vector3(b, maxf(0.01, hem[1].y - HEM), z * 1.03), Vector3(a, maxf(0.01, hem[0].y - HEM), z * 1.03)])
			parts.sheet(hem, [false, true, true, true], Vector3(0.0, 0.0, signf(z)), tones[i % 2])
	return parts.commit()


## Where the cloth begins (z) at edge `n` of its stripes, at `x`, when it has come down by `down`: it is torn off over the machine.
static func _torn(n: int, x: float, down: float) -> float:
	if down <= 0.0 or x < TORN_FROM:
		return -INF
	return TORN + RAGGED * (RaidBoardEffects.luck(n * 5 + 2) - 0.5)
