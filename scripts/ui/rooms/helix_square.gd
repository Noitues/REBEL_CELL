class_name HelixSquare
extends MeshInstance3D
## What makes the plinth of THE GENOME CORE a square while a run climbs over it: planters round its stepped middle, low lights along the ways in from its gates.
## It wears the plinth's own material, so it burns with it. `HelixRouteRig` puts it into the World and takes it away again. Numbers: `helix.square`.

## Leaves of a planter: [along it in shares of its length, how high, how broad] in shares of its bush.
const LEAVES: Array = [[-0.40, 0.70, 0.9], [-0.22, 1.0, 1.0], [-0.03, 0.62, 0.8], [0.15, 0.92, 1.1], [0.36, 0.74, 0.9]]

var _out := SurfaceTool.new()


func _init(core: GenomeCore, metre: float) -> void:
	name = "HelixSquare"
	var look: Dictionary = HelixRouteData.helix()["square"]
	_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 4:
		var b := Basis(Vector3.UP, turn * PI * 0.5)
		for x: float in look["planters"]:
			_planter(b, Vector3(x, 0.0, float(look["out"])) * GenomeCore.grown(), look)
		for z: float in look["lights"]:
			for side: float in [-1.0, 1.0]:
				_light(b, Vector3(side * float(look["way"]), 0.0, z * GenomeCore.grown()), look)
	mesh = _out.commit()
	material_override = (core.get_node("Deck") as MeshInstance3D).material_override
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * metre
	position = core.position + Vector3.UP * core.look.plinth.y * metre


## A stone trough with a line of light at its foot and dark leaves in it.
func _planter(b: Basis, at: Vector3, look: Dictionary) -> void:
	var s := Vector3(look["trough"][0], look["trough"][1], look["trough"][2])
	var stone := RoomMaterial.rgb(look["stone"])
	_box(b, at + Vector3.UP * s.y * 0.5, s, stone)
	_box(b, at + Vector3.UP * 0.2, Vector3(s.x + 0.5, 0.4, s.z + 0.5), Color(Palette.NO_TINT, 0.0))
	var bush := float(look["bush"])
	for i in LEAVES.size():
		var l: Array = LEAVES[i]
		var foot := at + Vector3(float(l[0]) * s.x, s.y, 0.0)
		var wide := bush * 0.42 * float(l[2])
		var tip := foot + Vector3((i % 3 - 1) * 0.5, bush * float(l[1]), (i % 2) * 0.5)
		var leaf := RoomMaterial.rgb(look["leaf"][i % 2])
		for k in 4:
			var p := foot + Vector3(1.0 if k in [0, 3] else -1.0, 0.35, 1.0 if k < 2 else -1.0) * wide
			var q := foot + Vector3(1.0 if (k + 1) % 4 in [0, 3] else -1.0, 0.35, 1.0 if (k + 1) % 4 < 2 else -1.0) * wide
			_face(b, [p, tip, q], leaf)


## A post with its light on top.
func _light(b: Basis, at: Vector3, look: Dictionary) -> void:
	var high := float(look["post"])
	_box(b, at + Vector3.UP * high * 0.5, Vector3(0.5, high, 0.5), RoomMaterial.rgb(look["stone"]))
	_box(b, at + Vector3.UP * (high + 0.35), Vector3(0.8, 0.7, 0.8), Color(Palette.NO_TINT, 0.0))


func _box(b: Basis, at: Vector3, size: Vector3, tone: Color) -> void:
	for n: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		var c: Array[Vector3] = []
		for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			c.append(at + (n + u * k.x + v * k.y) * size * 0.5)
		_face(b, [c[0], c[1], c[2]], tone)
		_face(b, [c[0], c[2], c[3]], tone)


func _face(b: Basis, c: Array, tone: Color) -> void:
	var n := ((c[2] as Vector3) - (c[0] as Vector3)).cross((c[1] as Vector3) - (c[0] as Vector3)).normalized()
	_out.set_normal(b * n)
	_out.set_color(tone)
	for p: Vector3 in c:
		_out.add_vertex(b * p)
