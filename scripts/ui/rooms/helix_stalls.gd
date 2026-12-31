class_name HelixStalls
extends Node3D
## The stalls on the square of THE GENOME CORE while a run climbs over it: lit counters open to both sides, each with its neon board on a mast, as the streets
## have them. Their light lies on the wet ground (`GenomeCore.set_stalls`). Nobody stands at them. Numbers: `helix.stalls`. View only.

## Goods on a counter: how many side by side.
const GOODS := 9

var _out := SurfaceTool.new()


func _init(core: GenomeCore, metre: float) -> void:
	name = "HelixStalls"
	scale = Vector3.ONE * metre
	position = core.position + Vector3.UP * core.look.plinth.y * metre
	var look: Dictionary = HelixRouteData.helix()["stalls"]
	var at := PackedVector2Array()
	var lights := PackedColorArray()
	_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in look["at"]:
		var light := RoomMaterial.rgb(look["lights"][int(one[4])])
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(float(one[2]))), Vector3(one[0], 0.0, one[1]) * GenomeCore.grown())
		_stall(place, light, look, at.size())
		var board := HelixSign.on_mast(String(one[3]), light, look)
		board.position = place * board.position
		board.rotation.y = deg_to_rad(float(look["board_turn"]))
		add_child(board)
		at.append(Vector2(one[0], one[1]) * GenomeCore.grown())
		lights.append(light)
	var body := MeshInstance3D.new()
	body.mesh = _out.commit()
	body.material_override = _paint()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	core.set_stalls(at, lights, Vector2(look["pool"], look["long"]))


func _paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	return mat


## Counter, lit inside with goods, roof with its tube, mast.
func _stall(t: Transform3D, light: Color, look: Dictionary, seed_of: int) -> void:
	var s := Vector3(look["size"][0], look["size"][1], look["size"][2])
	var wood := RoomMaterial.rgb(look["wood"])
	var room := RoomMaterial.rgb(look["room"])
	var bar := s.y * 0.34
	_box(t, Vector3(0.0, bar * 0.5, 0.0), Vector3(s.x, bar, s.z), wood)
	_box(t, Vector3(0.0, bar + 0.1, 0.0), Vector3(s.x + 0.5, 0.2, s.z + 0.8), wood * 2.2)
	_box(t, Vector3(0.0, (bar + s.y) * 0.5, 0.0), Vector3(s.x - 0.5, s.y - bar, s.z - 1.6), room)
	for i in GOODS:
		var high := (s.y - bar) * (0.25 + 0.13 * float((i * 5 + seed_of * 3) % 5))
		var tone := RoomMaterial.rgb(look["goods"][(i * 2 + seed_of) % (look["goods"] as Array).size()])
		_box(t, Vector3((float(i) + 0.5) / GOODS * (s.x - 1.2) - (s.x - 1.2) * 0.5, bar + high * 0.5, 0.0), Vector3(s.x / GOODS * 0.62, high, s.z - 1.1), tone)
	for x: float in [-0.5, 0.5]:
		_box(t, Vector3(x * (s.x - 0.3), s.y * 0.5, 0.0), Vector3(0.4, s.y, s.z), wood)
	_box(t, Vector3(0.0, s.y + 0.4, 0.0), Vector3(s.x + 1.6, 0.8, s.z + 2.6), wood)
	_box(t, Vector3(0.0, s.y + 0.32, 0.0), Vector3(s.x + 2.2, 0.36, s.z + 3.2), light * float(look["tube"]))
	_box(t, Vector3(float(look["mast"][0]), float(look["mast"][1]) * 0.5, 0.0), Vector3(0.5, float(look["mast"][1]), 0.5), wood)


func _box(t: Transform3D, at: Vector3, size: Vector3, tone: Color) -> void:
	for n: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		var side := 1.0 if n.y > 0.0 or n.z != 0.0 else 0.62  # hard tones, as everywhere
		_out.set_color(Color(tone.r * side, tone.g * side, tone.b * side))
		for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			_out.add_vertex(t * (at + (n + u * k.x + v * k.y) * size * 0.5))
