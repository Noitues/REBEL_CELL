class_name HqLastRoom
extends Node3D
## The room of the last fight, at the head of THE GENOME CORE (storyboard H3): four walls and a door with the fight's ring on it. The door parts along its
## middle and behind it is the night, not a store. A stand-in for a hall of `WorldRoom` with the fight's own lock in it: it gives the same three things,
## a stand (`HqPose.last`), where the ring is, and a door that opens. View only. Local axes: metres, x right, y up, z towards who looks; 0 = the door's middle.

const LOOK: HqEdgeLookData = preload("res://content/config/hq_edge_look.tres")
## How dark the walls are at the far end from the lamp, against beside it, and floor and ceiling against the walls.
const REST := 0.3
const FLOOR := 0.6
## The room's light in the fight, and once it is ours.
const THEIRS := 0.5
const OURS := 0.95
const LEAF_OFF := 0.12
const FACE_OFF := 0.2

var _leaves: Array[Node3D] = []
var _walls := _plain()


## The room before `stand`, whose picture's middle is `HqEdgeLookData.ring_up` px under the ring's; `ring`: the ring's square picture, or null.
func _init(stand: HqPose, ring: Texture2D, metre: float) -> void:
	name = "LastRoom"
	var px := pixel(stand.lens)
	var at := stand.eye + stand.way * LOOK.room_before + Vector3.UP * LOOK.ring_up * px
	transform = Transform3D(Basis.looking_at(stand.way, Vector3.UP).scaled(Vector3.ONE * metre), at * metre)
	var half := LOOK.room_wall * px * 0.5
	var door := LOOK.room_door * 0.5
	var wall := Palette.DESK_METAL
	_boxed(half, door, wall)
	for i in 2:
		var side := i * 2.0 - 1.0
		var leaf := Node3D.new()
		leaf.add_child(_mesh([_quad(Rect2(minf(0.0, side * door.x), -half.y, door.x, half.y + door.y), LEAF_OFF, wall)], _walls))
		leaf.add_child(_mesh([_quad(Rect2(-0.03 if i else 0.0, -half.y, 0.03, half.y + door.y), LEAF_OFF + 0.02, wall * 0.3)], _walls))
		if ring != null:
			var r := LOOK.ring_px * px * 0.5
			var mat := _plain()
			mat.albedo_texture = ring
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.vertex_color_use_as_albedo = false
			leaf.add_child(_mesh([_quad(Rect2(minf(0.0, side * r), -r, r, r * 2.0), FACE_OFF, Palette.NO_TINT, Rect2(0.5 * i, 0, 0.5, 1))], mat))
		add_child(leaf)
		_leaves.append(leaf)
	put(0.0, 0.0)


## Metres of one pixel on the door, seen through a lens of `lens` degrees from where the fight is fought.
static func pixel(lens: float) -> float:
	return 2.0 * LOOK.room_before * tan(deg_to_rad(lens) * 0.5) / 1280.0


## The door stands open by `open` (0 to 1); its light is ours by `ours`.
func put(open: float, ours: float) -> void:
	for i in 2:
		_leaves[i].position.x = (i * 2.0 - 1.0) * open * LOOK.room_door.x * 0.5
	_walls.albedo_color = (Palette.NO_TINT.lerp(Palette.HARM, 0.25) * THEIRS).lerp(Palette.NO_TINT.lerp(Palette.CELL_ACID, 0.45) * OURS, ours)
	_walls.albedo_color.a = 1.0


## Back wall round the door, side walls, floor and ceiling; light falls from the lamp over the door.
func _boxed(half: Vector2, door: Vector2, wall: Color) -> void:
	var deep := LOOK.room_before * 1.4
	var dim := wall * REST
	var quads: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		quads.append(_quad(Rect2(minf(side * door.x, side * half.x), -half.y, half.x - door.x, half.y * 2.0), 0.0, wall))
		quads.append([[Vector3(side * half.x, -half.y, 0), Vector3(side * half.x, half.y, 0), Vector3(side * half.x, half.y, deep), Vector3(side * half.x, -half.y, deep)], [wall * FLOOR, wall, dim, dim * FLOOR], []])
		quads.append([[Vector3(-half.x, side * half.y, 0), Vector3(half.x, side * half.y, 0), Vector3(half.x, side * half.y, deep), Vector3(-half.x, side * half.y, deep)], [wall * FLOOR, wall * FLOOR, dim * FLOOR, dim * FLOOR], []])
		for k in 3:  # ribs down the side walls, so that one sees how deep it is
			var z := deep * (0.12 + 0.2 * k)
			quads.append([[Vector3(side * half.x * 0.985, -half.y, z), Vector3(side * half.x * 0.985, half.y, z), Vector3(side * half.x * 0.985, half.y, z + 0.3), Vector3(side * half.x * 0.985, -half.y, z + 0.3)],
				[dim, dim, dim * 0.6, dim * 0.6], []])
	quads.append(_quad(Rect2(-door.x, door.y, door.x * 2.0, half.y - door.y), 0.0, wall))
	add_child(_mesh(quads, _walls))


## A quad that looks at us: its corners, their colours, its part of a picture.
static func _quad(r: Rect2, z: float, c: Color, uv := Rect2(0, 0, 1, 1)) -> Array:
	return [[Vector3(r.position.x, r.position.y, z), Vector3(r.end.x, r.position.y, z), Vector3(r.end.x, r.end.y, z), Vector3(r.position.x, r.end.y, z)], [c * FLOOR if c != Palette.NO_TINT else c, c * FLOOR if c != Palette.NO_TINT else c, c, c],
		[Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]]


static func _mesh(quads: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in quads:
		for k: int in [0, 1, 2, 0, 2, 3]:
			var c: Color = q[1][k]
			c.a = 1.0
			st.set_color(c)
			if not (q[2] as Array).is_empty():
				st.set_uv(q[2][k])
			st.add_vertex(q[0][k])
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _plain() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
