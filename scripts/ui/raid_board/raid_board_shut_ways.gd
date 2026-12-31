class_name RaidBoardShutWays
extends MeshInstance3D
## The streets of the blueprint that are closed in this raid: they lose their light, only a broken line is left between two crossings.

var _of: Array[int] = []


## `plan`: the blueprint's material; it is drawn over that.
func _init(plan: ShaderMaterial) -> void:
	name = "ShutWays"
	var material: ShaderMaterial = plan.duplicate()
	material.render_priority = plan.render_priority + 1
	material_override = material
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


## Whom frame `f` of `model` shuts out: streets under a container and bridges that stand open, lowest first.
static func of(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for e: float in f.get("containers", []):
		out.append(int(e))
	for q: Array in f.get("closed_streets", []):
		if not out.has(int(q[0])):
			out.append(int(q[0]))
	IdSort.sort_ids(out)
	return out


## The streets of frame `f` that are drawn dark: those nobody gets through, and those with a roadblock in them that stands. A truck may still ram
## that one; the line tells where the way is not free.
static func dark(f: Dictionary) -> Array[int]:
	var out := of(f)
	for e: float in f.get("roadblocks", []):
		if not out.has(int(e)):
			out.append(int(e))
	IdSort.sort_ids(out)
	return out


## Shuts `streets` of `model` and opens all others.
func lay(model: RaidBoardModel, look: RaidBoardLookData, streets: Array[int]) -> void:
	if streets == _of:
		return
	_of = streets.duplicate()
	var lines: Array[PackedVector2Array] = []
	for e in streets:
		var way := model.course(e)
		var long := PencilShapes.length_of(way)
		var off := minf(look.plan_half, long * 0.25)  # the crossings stay lit
		lines.append(PencilShapes.trim(way, off, long - off))
	mesh = RaidBoardMesher.new(look).shut(lines) if not lines.is_empty() else null
