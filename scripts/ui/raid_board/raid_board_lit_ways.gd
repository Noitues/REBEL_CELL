class_name RaidBoardLitWays
extends MeshInstance3D
## The streets of the blueprint that may take what is in hand, lit: the same ribbons once more over the plan, all of a street or only its end at a
## corner. They are the plan's own colour until they shine, so they rise out of it without an edge.

var material: ShaderMaterial
var _of: Array = []  # what is lit now: corners, streets, reach


## `plan`: the blueprint's material, with all the light there is on it now.
func _init(plan: ShaderMaterial) -> void:
	name = "LitWays"
	material = plan.duplicate()
	material.render_priority = 2  # over the plan
	material_override = material
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	visible = false


## Lights `streets` of `model` whole, and every street that meets one of `corners` for `reach` metres from it. Lays nothing anew if they are lit already.
func lay(model: RaidBoardModel, look: RaidBoardLookData, corners: Array[int], streets: Array[int], reach: float) -> void:
	var of := [corners.duplicate(), streets.duplicate(), reach]
	if of == _of:
		return
	_of = of
	var lines: Array[PackedVector2Array] = []
	var at := {}
	for n in corners:
		at[n] = true
	for i in (model.data["streets"] as Array).size():
		var way := model.course(i)
		if streets.has(i):
			lines.append(way)
			continue
		var s: Dictionary = model.data["streets"][i]
		var ends := [at.has(int(s["a"])), at.has(int(s["b"]))]
		if ends[0] and ends[1] and PencilShapes.length_of(way) <= reach * 2.0:
			lines.append(way)
			continue
		if ends[0]:
			lines.append(start_of(way, reach))
		if ends[1]:
			var back := way.duplicate()
			back.reverse()
			lines.append(start_of(back, reach))
	mesh = RaidBoardMesher.new(look).lit(lines) if not lines.is_empty() else null


## Nothing is lit.
func clear() -> void:
	_of = []
	mesh = null
	visible = false


## The first `length` metres of `way`.
static func start_of(way: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array([way[0]])
	for k in range(1, way.size()):
		var d := way[k - 1].distance_to(way[k])
		if d >= length:
			out.append(way[k - 1].lerp(way[k], length / d))
			return out
		out.append(way[k])
		length -= d
	return out
