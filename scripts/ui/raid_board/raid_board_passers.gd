class_name RaidBoardPassers
extends MultiMeshInstance3D
## The crowd of a MARKET DAY: bodies of light that fill the road round who is stuck in it. They stand up as the lights of the market come by. View only.

const BODY := preload("res://shaders/raid_board/raid_passers.gdshader")

var spots: Array[Vector3] = []  # city x and y of each, and how far the lights run until they are there (metres)
var _mat := ShaderMaterial.new()
var _high := 1.0


## They stand on `p_spots`, `high` metres tall.
func _init(look: RaidBoardLookData, p_spots: Array[Vector3], high: float) -> void:
	name = "Passers"
	spots = p_spots
	_high = high * look.metre
	var square := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	square.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = square
	mm.instance_count = spots.size()
	var tones: Array[Color] = [look.lamp, look.trap_color("FOAM"), Palette.NEON_TUBE, look.lamp]
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(spots[i].x, RaidBoardFigures.ROAD, spots[i].y) * look.metre))
		mm.set_instance_color(i, tones[i % tones.size()].srgb_to_linear())
		var told := Palette.CLEAR
		told.r = RaidBoardEffects.luck(i * 3 + 1)
		told.g = spots[i].z
		mm.set_instance_custom_data(i, told)
	multimesh = mm
	_mat.shader = BODY
	_mat.render_priority = RaidBoardProps.ORDER + 1
	_mat.set_shader_parameter(&"high", _high)
	material_override = _mat
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


## The lights have run `front` metres; `gone` 1 = they are out; `near` = how far the camera is down in the street.
func show_at(front: float, seconds: float, gone: float, near: float) -> void:
	visible = near > 0.5
	_mat.set_shader_parameter(&"front", front)
	_mat.set_shader_parameter(&"seconds", seconds)
	_mat.set_shader_parameter(&"gone", gone)
	_mat.set_shader_parameter(&"near", smoothstep(0.5, 1.0, near))


## Where a crowd stands on the streets `lines` (city, each from the middle of the crossing outward), so that it leaves `room` metres round every point
## of `keeps` (city x, y, z = metres). `half` = how far to the sides it stands, `far` = how far down each street, `apart` = metres from one to the next.
static func places(lines: Array[PackedVector2Array], from: Vector2, half: float, far: float, apart: float, keeps: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for l in lines.size():
		var long := minf(far, PencilShapes.length_of(lines[l]))
		var s := 0.0
		var row := 0
		while s < long:
			var at := RaidBoardMarks.along(lines[l], s)
			var side := (RaidBoardMarks.along(lines[l], s + 2.0) - RaidBoardMarks.along(lines[l], maxf(0.0, s - 2.0))).normalized().orthogonal()
			var many := maxi(1, int(half * 2.0 / apart))
			for k in many:
				var seed := l * 1009 + row * 31 + k * 7
				var p := at + side * (lerpf(-half, half, (k + 0.5) / many) + (RaidBoardEffects.luck(seed) - 0.5) * apart * 0.7) + side.orthogonal() * (RaidBoardEffects.luck(seed + 3) - 0.5) * apart * 0.7
				var free := not keeps.any(func(q: Vector3) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.z)
				if free and not out.any(func(q: Vector3) -> bool: return p.distance_to(Vector2(q.x, q.y)) < apart * 0.6):
					out.append(Vector3(p.x, p.y, p.distance_to(from)))
			s += apart
			row += 1
	return out
