class_name RaidBoardFireBand
extends MeshInstance3D
## A fire as the map shows it: one burning band along its streets, with its light on the houses beside. It is gone as the camera comes down, where
## the flames themselves are seen.

const BAND := preload("res://shaders/raid_board/raid_band.gdshader")
## It is cut into pieces so long (metres), each with the second the fire comes to it.
const PIECE := 8.0
## Its light reaches so many times as far as the street is wide; over the ground (metres).
const REACH := 3.4
const UP := 0.6
const ORDER := 4

var _verts := PackedVector3Array()
var _uv := PackedVector2Array()
var _when := PackedVector2Array()
var _index := PackedInt32Array()


## Along `lines` (city metres), burning from city point `from`; `takes` (metres) -> seconds says when the fire is where.
func _init(look: RaidBoardLookData, lines: Array[PackedVector2Array], from: Vector2, takes: Callable) -> void:
	name = "Band"
	for line in lines:
		_strip(look, line, from, takes)
	if not _index.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _verts
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_TEX_UV2] = _when
		a[Mesh.ARRAY_INDEX] = _index
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh = made
	var mat := ShaderMaterial.new()
	mat.shader = BAND
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"reach", REACH)
	material_override = mat
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


## The streets of `model` that burn over corners `area`: whole between two of them, and `past` metres of every other that meets one.
static func lines_of(model: RaidBoardModel, area: Array, past: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		var ends := [area.has(float(s["a"])), area.has(float(s["b"]))]
		if ends[0] and ends[1]:
			out.append(model.course(i))
		elif ends[0] or ends[1]:
			var line := model.course(i).duplicate()  # the course belongs to the city
			if ends[1]:
				line.reverse()
			out.append(RaidBoardLitWays.start_of(line, past))
	return out


func _strip(look: RaidBoardLookData, line: PackedVector2Array, from: Vector2, takes: Callable) -> void:
	var fine := PackedVector2Array()
	for k in range(1, line.size()):
		var n := maxi(1, ceili(line[k - 1].distance_to(line[k]) / PIECE))
		for i in n:
			fine.append(line[k - 1].lerp(line[k], float(i) / n))
	fine.append(line[line.size() - 1])
	if fine.size() < 2:
		return
	var along := 0.0
	for k in fine.size():
		var way := (fine[mini(k + 1, fine.size() - 1)] - fine[maxi(k - 1, 0)]).normalized()
		var side := way.orthogonal() * look.plan_half * REACH
		if k > 0:
			along += fine[k].distance_to(fine[k - 1])
		var when: float = takes.call(fine[k].distance_to(from))
		for s: float in [-1.0, 1.0]:
			var p := fine[k] + side * s
			_verts.append(Vector3(p.x, UP, p.y) * look.metre)
			_uv.append(Vector2(along, s))
			_when.append(Vector2(when, minf(k, fine.size() - 1 - k) * PIECE))
		if k > 0:
			var b := _verts.size() - 4
			_index.append_array(PackedInt32Array([b, b + 1, b + 2, b + 2, b + 1, b + 3]))
