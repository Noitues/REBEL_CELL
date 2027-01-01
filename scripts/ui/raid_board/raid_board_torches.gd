class_name RaidBoardTorches
extends Node3D
## The torches of those who stand in a BLACKOUT as we see them: the light on the street is the street's own, this is the lamp itself, that flares when
## it swings into our eyes, and the beam before it. RaidBoardDark has the clock. Numbers: content/config/raid_shots/voice.tres. View only.

## How far a beam is spread at its end, and how wide it is where it begins (shares of its length).
const SPREAD := 0.2
const THROAT := 0.012
## The lamp as we see it: a round white core and a wide soft glare round it, as rings: how far out (shares of the glare), how strong.
const GLARE: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.075, 1.0), Vector2(0.11, 0.42), Vector2(0.24, 0.16), Vector2(0.5, 0.045), Vector2(1.0, 0.0)]
const ROUND := 32
## The beam, across (-1 to 1) and along (0 to 1): how strong it is there.
const ACROSS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-0.55, 0.45), Vector2(-0.18, 1.0), Vector2(0.18, 1.0), Vector2(0.55, 0.45), Vector2(1.0, 0.0)]
const LONG: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.2, 0.62), Vector2(0.55, 0.24), Vector2(1.0, 0.0)]
## It dazzles only as it swings right past us.
const SHARP := 40.0

var _look: RaidBoardLookData
var _core: ArrayMesh
var _wedge: ArrayMesh
var _hot: StandardMaterial3D
var _pale: StandardMaterial3D
var _lit: Array[MeshInstance3D] = []
var _beams: Array[MeshInstance3D] = []


func _init(look: RaidBoardLookData) -> void:
	_look = look
	name = "Torches"
	_core = glare()
	_wedge = beam()
	_hot = RaidBoardGlare.light(2)
	_hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hot.billboard_keep_scale = true
	var tone := _look.trap_color("DARK").lerp(Palette.NO_TINT, _look.number(&"TORCH_PALE"))
	_hot.albedo_color = tone * _look.number(&"TORCH_HOT")
	_pale = RaidBoardGlare.light(1)
	_pale.albedo_color = Color(tone, _look.number(&"TORCH_BEAM"))


## `lamps`: [where it is held (world), the way it shines (city, 1 long), how strongly (0 to 1)], each; `to_us` points to the camera.
func shine(lamps: Array[Array], to_us: Vector3) -> void:
	while _lit.size() < lamps.size():
		_lit.append(_add(_core, _hot))
		_beams.append(_add(_wedge, _pale))
	for i in _lit.size():
		var on := i < lamps.size() and float(lamps[i][2]) > 0.01
		_lit[i].visible = on
		_beams[i].visible = on
		if not on:
			continue
		var way := Vector3((lamps[i][1] as Vector2).x, 0.0, (lamps[i][1] as Vector2).y).normalized()
		var flat := Vector3(to_us.x, 0.0, to_us.z).normalized()
		var at_us := smoothstep(_look.number(&"TORCH_MISSES"), 1.0, way.dot(flat))
		var strong: float = lamps[i][2]
		_lit[i].position = (lamps[i][0] as Vector3) + to_us * 0.3
		_lit[i].scale = Vector3.ONE * lerpf(_look.number(&"TORCH_SMALL"), _look.number(&"TORCH_FLARE"), pow(at_us, SHARP)) * strong * _look.metre
		var long := _look.number(&"TORCH_LONG") * _look.metre * strong
		var falls := (way + Vector3.DOWN * _look.number(&"TORCH_FALLS")).normalized()
		_beams[i].transform = Transform3D(Basis(falls.cross(to_us).normalized() * long, to_us * long, falls * long), (lamps[i][0] as Vector3) + to_us * 0.2)


func _add(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	add_child(node)
	return node


## A flat wedge from the lamp along +z, 1 long, that thins out to its end and to both sides, as light does in rain.
static func beam() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in LONG.size() - 1:
		for i in ACROSS.size() - 1:
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var side: Vector2 = ACROSS[q[0]]
				var along: Vector2 = LONG[q[1]]
				st.set_color(Color(Palette.NO_TINT, side.y * along.y))
				st.add_vertex(Vector3(side.x * lerpf(THROAT, SPREAD, along.x), 0.0, along.x))
	return st.commit()


## The core and the glare, 1 from the middle to the rim.
static func glare() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in GLARE.size() - 1:
		for i in ROUND:
			var a := Vector2.RIGHT.rotated(TAU * i / ROUND)
			var b := Vector2.RIGHT.rotated(TAU * (i + 1) / ROUND)
			for q: Array in [[a, k], [a, k + 1], [b, k + 1], [a, k], [b, k + 1], [b, k]]:
				var ring: Vector2 = GLARE[q[1]]
				st.set_color(Color(Palette.NO_TINT, ring.y))
				st.add_vertex(Vector3(q[0].x, q[0].y, 0.0) * ring.x)
	return st.commit()
