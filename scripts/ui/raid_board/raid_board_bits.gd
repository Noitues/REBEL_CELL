class_name RaidBoardBits
extends Node3D
## Units that are out break into 0s and 1s (ART_BIBLE 1.2, "Binary bits": something digital ends). Each burst is one swarm
## of digits that starts where the unit stood, in its own colours. View only; the same unit always breaks the same way.

const SHADER := preload("res://shaders/raid_board/raid_bits.gdshader")
const ATLAS := preload("res://shaders/kit/bits_atlas.png")
const ORDER := 9
## Paint darker than this makes no digits: they would not show on the streets.
const DARKEST := 0.22

var look: RaidBoardLookData
var _bursts: Array[Dictionary] = []  # {node, mat, age, ends}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Bits"


func clear() -> void:
	for b in _bursts:
		(b["node"] as Node).queue_free()
	_bursts.clear()


## Bursts that still fly.
func flying() -> int:
	return _bursts.size()


## Throws one digit from each of `spots` ({at: world place, color, after: seconds until it breaks off, way: where it is
## thrown, 1 long}), `high` world units tall, `far` world units wide; each is there for `lasts` seconds and drifts up in the end, `rises` of the usual.
func burst(spots: Array[Dictionary], high: float, far: float, lasts: float = look.bit_seconds, rises: float = 1.0) -> void:
	if spots.is_empty():
		return
	var card := QuadMesh.new()
	card.size = Vector2(ATLAS.get_width() / float(BinaryBits.FRAMES) / ATLAS.get_height(), 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = spots.size()
	var last := 0.0
	for i in spots.size():
		var q := spots[i]
		var way: Vector2 = q["way"]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * high * lerpf(0.5, 1.55, pow(RaidBoardEffects.luck(i + 3), 1.5))), q["at"]))
		mm.set_instance_color(i, q["color"])
		mm.set_instance_custom_data(i, Color(q["after"], RaidBoardEffects.luck(i + 17), way.x * 0.5 + 0.5, way.y * 0.5 + 0.5))
		last = maxf(last, q["after"])
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"atlas", ATLAS)
	mat.set_shader_parameter(&"frames", float(BinaryBits.FRAMES))
	mat.set_shader_parameter(&"life", lasts)
	mat.set_shader_parameter(&"rises", rises)
	mat.set_shader_parameter(&"far", far)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	_bursts.append({"node": node, "mat": mat, "age": 0.0, "ends": last + lasts})


func _process(delta: float) -> void:
	for b in _bursts:
		b["age"] += delta
		(b["mat"] as ShaderMaterial).set_shader_parameter(&"age", b["age"])
		if b["age"] >= b["ends"]:
			(b["node"] as Node).queue_free()
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b["age"] < b["ends"])


## Digits for the symbol of a unit of `kind` on the map: `r` world units in radius round world place `at`, seen by `facing`; `seed` tells
## apart units that stood on one spot.
func of_symbol(kind: String, at: Vector3, r: float, facing: Basis, tint: Color, seed: int) -> Array[Dictionary]:
	return of_shape(RaidBoardGlyphs.unit_shape(kind, Vector2.ZERO, 1.0), at, r, facing, tint, seed)


## The same for any `shape` (1 in radius, y down).
func of_shape(shape: PackedVector2Array, at: Vector3, r: float, facing: Basis, tint: Color, seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tries := look.symbol_bits * 3
	for n in tries:
		var i := n + seed * 131
		if out.size() >= look.symbol_bits:
			break
		var p := (Vector2(RaidBoardEffects.luck(i + 101), RaidBoardEffects.luck(i + 577)) - Vector2.ONE * 0.5) * 3.2
		if Geometry2D.is_point_in_polygon(p, shape):
			out.append({"at": at + (facing.x * p.x - facing.y * p.y) * r, "color": tint if n % 3 else Palette.STICKER_DIE_CUT,
				"after": RaidBoardEffects.luck(i + 9) * look.break_seconds * 0.4, "way": thrown(Vector2(p.x, -p.y), i)})
	return out


## `count` spots spread evenly over the surfaces of `parts` (MeshInstance3D): {part, at: its own place, color}. The
## symbol's spots have an alpha below 1: they take the unit's tint.
static func surface_of(parts: Array, count: int) -> Array[Dictionary]:
	var tris: Array = []
	var sum := 0.0
	for part: MeshInstance3D in parts:
		var a := part.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for i in range(0, ix.size(), 3):
			var paint := c[ix[i]]
			if paint.a > 0.9 and paint.get_luminance() < DARKEST:
				continue
			sum += (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).length()
			tris.append([sum, String(part.name), (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0, paint])
	var out: Array[Dictionary] = []
	var k := 0
	for i in count:
		var goal := sum * (i + 0.5) / count
		while k < tris.size() - 1 and float(tris[k][0]) < goal:
			k += 1
		out.append({"part": tris[k][1], "at": tris[k][2], "color": tris[k][3]})
	return out


## Where digit `i` is thrown from a spot `from` the middle.
static func thrown(from: Vector2, i: int) -> Vector2:
	var out := from.normalized() * 0.55 + Vector2(RaidBoardEffects.luck(i + 31) - 0.5, RaidBoardEffects.luck(i + 61) - 0.3) * 0.9
	return out.limit_length(1.0)
