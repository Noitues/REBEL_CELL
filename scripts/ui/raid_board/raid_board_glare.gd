class_name RaidBoardGlare
extends Node3D
## What a crowd runs from in a STAMPEDE: the last cars of the jam it stands packed against have turned their noses to it, and on the order all their
## headlights flare up in its face. A fire or a raised bridge has no cars, only its light. RaidBoardVoice has the clock. Numbers:
## content/config/raid_shots/voice.tres. View only.

## A lamp and its beam, in lengths of a car: how high and how far from the middle the lamps are, how far before the middle of the car.
const LAMP := Vector3(0.14, 0.17, 0.46)
const DISC := 0.075
## A lamp that flares, as we see it: a star with so many points, this deep between them.
const POINTS := 8
const NOTCH := 0.45
## A beam at its far end is so many times as wide as a lamp is far from its neighbour.
const SPREAD := 5.5

## The headlights as RaidBoardJam has them: world x, z and the way they shine, each.
var shine := PackedVector4Array()
## How much they flare (0: as they always shine, 1: full in the face).
var flares := 0.0
var _look: RaidBoardLookData
var _cars: ShaderMaterial
var _beams: StandardMaterial3D
var _stars: Array[MeshInstance3D] = []
var _to := Vector2.ZERO  # the way from the crowd to them
var _hot: StandardMaterial3D
var _wedges: MeshInstance3D
var _rays: Array[Vector4] = []
var _hidden: Array[Array] = []  # [multimesh, car, what its shader was told]: cars of the jam in whose place these stand


func _n(key: StringName) -> float:
	return _look.number(key)


## Builds the last cars of `jam` before city point `at`, `way` = from the crowd to them; without `cars` there is nothing to see but the light.
func raise(look: RaidBoardLookData, jam: RaidBoardJam, at: Vector2, way: Vector2, cars: bool) -> void:
	_look = look
	_to = way
	name = "Glare"
	if not cars:
		return
	var aside := way.orthogonal()
	var spots: Array[Array] = []
	for row in int(_n(&"GLARE_ROWS")):
		for k in int(_n(&"GLARE_ACROSS")):
			var luck := RaidBoardEffects.luck(row * 7 + k + 3)
			var side := (k - (_n(&"GLARE_ACROSS") - 1.0) * 0.5) * _n(&"GLARE_APART")
			var there := at + way * (_n(&"GLARE_FIRST") + row * _n(&"GLARE_BEHIND") + (luck - 0.5) * 5.0) + aside * side
			spots.append([there, (-way).rotated((luck - 0.5) * 0.36), 20.0, RaidBoardJam.UP])
	_clear(jam, at, way)
	var node := jam.stand_still(spots)
	_cars = node.material_override
	add_child(node)
	var long := look.car_long * look.low_bulk
	var beams := SurfaceTool.new()
	beams.begin(Mesh.PRIMITIVE_TRIANGLES)
	_beams = light(1)
	_hot = light(2)
	_hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hot.billboard_keep_scale = true
	var star := star()
	for i in spots.size():
		var d: Vector2 = spots[i][1]
		var nose: Vector2 = (spots[i][0] as Vector2) + d * long * LAMP.z
		if i < int(_n(&"GLARE_ACROSS")):
			_rays.append(Vector4(nose.x * look.metre, nose.y * look.metre, d.x, d.y))
		for side: float in [-1.0, 1.0]:
			var lamp := nose + d.orthogonal() * side * long * LAMP.x
			if i >= int(_n(&"GLARE_ACROSS")):  # those behind shine into the cars before them
				continue
			_beam(beams, lamp, d.rotated(side * 0.05), long)
			var lit := MeshInstance3D.new()
			lit.mesh = star
			lit.material_override = _hot
			lit.set_meta(&"at", _at(lamp + d * long * 0.06, long * LAMP.y))
			add_child(lit)
			_stars.append(lit)
	_wedges = MeshInstance3D.new()
	_wedges.mesh = beams.commit()
	_wedges.material_override = _beams
	_wedges.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(_wedges)
	flare(0.0)


## The lamps shine by `share` (0 to 1).
func flare(share: float) -> void:
	flares = share
	shine.clear()
	if _beams == null:
		return
	for q in _rays:
		var far := lerpf(_n(&"GLARE_DIM"), _n(&"GLARE_FULL"), share)
		shine.append(Vector4(q.x, q.y, q.z * far, q.w * far))
	_beams.albedo_color = Color(_look.lamp.lerp(Palette.NO_TINT, 0.5), lerpf(_n(&"BEAM_DIM"), _n(&"BEAM_FULL"), share))
	_hot.albedo_color = Color(_look.lamp.lerp(Palette.NO_TINT, share) * lerpf(0.7, _n(&"LAMP_FULL"), share), 1.0)
	for node in _stars:
		node.scale = Vector3.ONE * lerpf(_n(&"STAR_DIM"), _n(&"STAR_FULL"), share) * _look.metre


## The cars as large as all that stands in the street, seen by a camera at `low` (1: down there) that `to_us` points to; cars are drawn a little nearer
## to it than they stand (raid_car.gdshader, over), and so is their light.
func bulk(share: float, low: float, to_us: Vector3) -> void:
	if _cars == null:
		return
	var over := lerpf(RaidBoardJam.OVER, 0.4, low)
	_cars.set_shader_parameter(&"bulk", share)
	_cars.set_shader_parameter(&"over", over)
	_wedges.position = to_us * (over + 0.02)
	_wedges.visible = low > 0.5
	for node in _stars:
		node.position = (node.get_meta(&"at") as Vector3) + to_us * (over + 0.3)
		node.visible = low > 0.5


## All of them have jumped so many metres at the crowd.
func lurch(far: float) -> void:
	var on := -_to * far
	position = Vector3(on.x, 0.0, on.y) * _look.metre
	for i in shine.size():
		shine[i] += Vector4(position.x, position.z, 0.0, 0.0)


## The jam has its own cars back.
func give_back() -> void:
	for q in _hidden:
		if is_instance_valid(q[0]):
			(q[0] as MultiMesh).set_instance_custom_data(q[1], q[2])
	_hidden.clear()


## No other car of `jam` stands where these do, or where the crowd is.
func _clear(jam: RaidBoardJam, at: Vector2, way: Vector2) -> void:
	var to := at + way * (_n(&"GLARE_FIRST") + _n(&"GLARE_ROWS") * _n(&"GLARE_BEHIND"))
	for q: Dictionary in jam.piles.values():
		var mm := (q["node"] as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var place: Vector2 = q["spots"][i][0]
			if float(q["spots"][i][3]) > 1.5 and place.distance_to(Geometry2D.get_closest_point_to_segment(place, at, to)) < _n(&"GLARE_ROOM"):
				var was := mm.get_instance_custom_data(i)
				_hidden.append([mm, i, was])
				mm.set_instance_custom_data(i, Color(was.r, was.g, was.b, 1.0))


func _at(p: Vector2, high: float) -> Vector3:
	return Vector3(p.x, high, p.y) * _look.metre


## A star, 1 from its middle to its points; every other one is shorter.
static func star() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := PackedVector3Array()
	for i in POINTS * 2:
		var far := NOTCH if i % 2 == 1 else (1.0 if i % 4 == 0 else 0.72)
		var way := Vector2.RIGHT.rotated(TAU * i / (POINTS * 2)) * far
		rim.append(Vector3(way.x, way.y, 0.0))
	for i in rim.size():
		for p: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % rim.size()]]:
			st.set_color(Palette.NO_TINT)
			st.add_vertex(p)
	return st.commit()


## Its beam: a flat wedge of light with a hard edge, that thins out.
func _beam(st: SurfaceTool, lamp: Vector2, d: Vector2, long: float) -> void:
	var far := _n(&"BEAM_LONG")
	var thin := long * DISC
	var high := long * LAMP.y
	var side := d.orthogonal()
	var a := _at(lamp - side * thin, high)
	var b := _at(lamp + side * thin, high)
	var c := _at(lamp + d * far + side * thin * SPREAD, high * 1.6)
	var e := _at(lamp + d * far - side * thin * SPREAD, high * 1.6)
	for q: Array in [[a, 1.0], [b, 1.0], [c, 0.0], [a, 1.0], [c, 0.0], [e, 0.0]]:
		st.set_color(Color(Palette.NO_TINT, q[1]))
		st.add_vertex(q[0])


## A light that hides nothing, `over` those that stand in the street.
static func light(over: int) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.render_priority = RaidBoardFigures.ORDER + over
	return mat
