class_name WorldHarbour
extends RefCounted
## What stands on the open ground between the last houses and the water, and in wide yards: sheds, stacked containers, cranes at the quay. The places come
## with the city's layer (`WorldCityLayerData.harbour`); here each becomes a few boxes of one MultiMesh. Pure: the same places give the same boxes.

## The last three only in yards (CityYards): a house that is being built, a pit and a mast's light, both flat on the ground.
enum Kind { SHED, STACK, CRANE, FRAME, PIT, POOL }
const SHADER := preload("res://shaders/world/world_harbour.gdshader")
## Metres from one place to the next: what stands there is smaller, so that lanes stay between.
const CELL := 36.0
## A container (metres).
const BOX := Vector3(13.0, 5.6, 5.0)


## The boxes of `places` (x, y in metres, kind + luck): [middle of the foot (x, up, y), size, kind, luck], in metres.
static func boxes(places: PackedVector3Array) -> Array[Array]:
	var out: Array[Array] = []
	for p in places:
		var kind := int(p.z)
		var luck := fposmod(p.z, 1.0)
		var at := Vector3(p.x, 0, p.y)
		match kind:
			Kind.SHED:
				var long := lerpf(21.0, 28.0, luck)
				var size := Vector3(long, lerpf(8.0, 13.0, fposmod(luck * 7.0, 1.0)), 17.0)
				var turned := fposmod(luck * 13.0, 1.0) > 0.5
				out.append([at, Vector3(size.z, size.y, size.x) if turned else size, kind, luck])
				out.append([at + Vector3(0, size.y, 0), (Vector3(5.0, 2.6, long * 0.8) if turned else Vector3(long * 0.8, 2.6, 5.0)), kind, luck])
			Kind.STACK:
				for row in 4:
					for k in 2:
						var one := fposmod(luck * 91.0 + row * 0.618 + k * 0.37, 1.0)
						for up in int(one * 3.6):
							out.append([at + Vector3((k - 0.5) * (BOX.x + 1.0), up * BOX.y, (row - 1.5) * (BOX.z + 1.2)), BOX, kind, fposmod(one * 17.0 + up * 0.43, 1.0)])
			Kind.CRANE:
				for x: float in [-7.0, 7.0]:
					for y: float in [-9.0, 9.0]:
						out.append([at + Vector3(x, 0, y), Vector3(1.8, 34.0, 1.8), kind, luck])
				for x: float in [-7.0, 7.0]:
					out.append([at + Vector3(x, 33.0, 0), Vector3(2.0, 2.6, 21.0), kind, luck])
				var sea := Vector3(1, 0, 0) if luck < 0.25 else (Vector3(-1, 0, 0) if luck < 0.5 else (Vector3(0, 0, 1) if luck < 0.75 else Vector3(0, 0, -1)))
				out.append([at + sea * 14.0 + Vector3(0, 36.0, 0), Vector3.ONE * 2.6 + sea.abs() * 62.0, kind, luck])
				out.append([at - sea * 8.0 + Vector3(0, 38.0, 0), Vector3(7.0, 6.0, 7.0), kind, luck])
				out.append([at + Vector3(0, 38.0, 0), Vector3(1.6, 15.0, 1.6), kind, luck])
	return out


## The harbour and `more` boxes (`CityYards`: they may be turned) as one node; `metre`: world units of a metre.
static func build(places: PackedVector3Array, metre: float, mat: ShaderMaterial, more: Array[Array] = []) -> MultiMeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = cube
	var list := boxes(places) + more
	GlLight.fill(many, list.size())
	for i in list.size():
		var size: Vector3 = list[i][1]
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -float(list[i][4]) if list[i].size() > 4 else 0.0) * Basis.from_scale(size * metre), (list[i][0] as Vector3 + Vector3(0, size.y * 0.5, 0)) * metre))
		many.set_instance_custom_data(i, Color(float(list[i][2]), float(list[i][3]), 1.0 if list[i].size() > 4 else 0.0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = "Harbour"
	node.multimesh = many
	node.material_override = mat
	return node
