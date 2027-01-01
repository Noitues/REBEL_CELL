class_name RaidBoardArrows
extends Node3D
## Lit arrows on the road: the way back of those that FALSE ORDERS have turned round, thrown by our sign and in its colour. View only.

const ARROW := preload("res://shaders/raid_board/raid_arrow.gdshader")
const ARROWS_OVER := 60.0
## No more than so many on a way: they say where to, the hollow symbols say who.
const MOST := 13
const ALL := 1.0e6
## The bent one lies on the foam, which itself is drawn before what stands at its edge (world units towards the camera).
const OVER_FOAM := 12.0
## Pieces of a half turn.
const BENDS := 12

var look: RaidBoardLookData
## Where the units that were sent back stand (id -> city metres): their arrows start under them.
var stands: Dictionary = {}
## So many metres of every way have been written so far.
var written := INF:
	set(v):
		written = v
		if _arrows != null:
			(_arrows.material_override as ShaderMaterial).set_shader_parameter(&"written", minf(v, ALL))
## Our POWER sends them a step further: every way has one more arrow, which comes last.
var more := false
## It has come in this frame: each symbol that was turned round has a second arrow, too.
var added := false
## How bright the light is with which that one comes (0 to 1).
var flick := 0.0:
	set(v):
		flick = v
		if _arrows != null:
			(_arrows.material_override as ShaderMaterial).set_shader_parameter(&"flick", v)
var _props: RaidBoardProps
var _model: RaidBoardModel
var _arrows: MeshInstance3D
var _bent: MeshInstance3D


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Arrows"


func open(p_model: RaidBoardModel) -> void:
	_model = p_model
	if _arrows != null:
		_arrows.queue_free()
		_arrows = null
	unbend()


## So many metres of a way have the arrows that are there without POWER.
func without_power() -> float:
	return look.arrow_step * MOST


## Lit arrows down the streets the `turned` units go back by.
func lay(turned: Array) -> void:
	if _arrows != null:
		_arrows.queue_free()
		_arrows = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var done := {}
	for u: Dictionary in turned:
		if u["dark"]:  # nothing on the road shines there but their torches
			continue
		var way: Array = [u["corner"]] + (u.get("way_back", []) as Array)
		var gone := 0.0
		for k in range(1, way.size()):
			var line := _model.path([way[k - 1], way[k]])
			var from: Vector2 = stands.get(int(u["id"]), line[0]) if k == 1 else line[0]
			if from.distance_to(line[0]) > 1.0 and Geometry2D.get_closest_point_to_segment(from, line[0], line[1]).distance_to(from) > look.road_half:
				line.insert(0, from)  # beside its corner: by the corner, then on
			var long := PencilShapes.length_of(line)
			var key := "%d %d" % [int(way[k - 1]), int(way[k])]
			if not done.has(key):
				done[key] = true
				var s := look.arrow_step * 0.25
				while s < long - 2.0 and gone + s < without_power() + (look.arrow_step if more else 0.0):
					var part := PencilShapes.trim(line, s, s + 2.0)
					if part.size() > 1:
						arrow(st, part[0], (part[part.size() - 1] - part[0]).normalized(), gone + s)
					s += look.arrow_step
			gone += long
	if done.is_empty():
		return
	_arrows = _lit(st)
	var mat := _arrows.material_override as ShaderMaterial
	mat.set_shader_parameter(&"written", minf(written, ALL))
	mat.set_shader_parameter(&"last", without_power())
	mat.set_shader_parameter(&"flick", flick)


## What `st` holds, on the road in our light.
func _lit(st: SurfaceTool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ARROW
	mat.render_priority = RaidBoardProps.ORDER - 1
	mat.set_shader_parameter(&"tone", look.orders)
	mat.set_shader_parameter(&"over", _arrow_over())
	mat.set_shader_parameter(&"spark", Palette.STICKER_DIE_CUT.lerp(look.trap_color("FOAM"), 0.5))
	node.material_override = mat
	add_child(node)
	return node


## One arrow round city point `at` that turns about and goes on along `to`, `round` metres its bend, `wide` its line, `high` over the street: whoever stands there was sent back.
func bend(at: Vector2, to: Vector2, round: float, wide: float, high: float) -> void:
	unbend()
	var n := to.orthogonal()
	var line := PackedVector2Array([at + n * round + to * round, at + n * round])
	for i in range(1, BENDS):
		line.append(at + (n * cos(PI * i / BENDS) - to * sin(PI * i / BENDS)) * round)
	line.append_array(PackedVector2Array([at - n * round, at - n * round + to * round]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone := 0.0
	for i in line.size() - 1:
		var a := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * wide * 0.5
		var b := (line[mini(i + 2, line.size() - 1)] - line[i]).normalized().orthogonal() * wide * 0.5
		var q: Array[Vector2] = [line[i] - a, line[i] + a, line[i + 1] + b, line[i + 1] - b]
		for k: int in [0, 1, 2, 0, 2, 3]:
			_corner(st, q[k], gone, high)
		gone += line[i].distance_to(line[i + 1])
	var tip := line[line.size() - 1]
	for q: Vector2 in [tip - n * wide * 1.5, tip + n * wide * 1.5, tip + to * wide * 2.2]:
		_corner(st, q, gone, high)
	_bent = _lit(st)
	(_bent.material_override as ShaderMaterial).set_shader_parameter(&"solid", 1.0)
	_bent.material_override.render_priority = RaidBoardEffects.OVER + 1
	(_bent.material_override as ShaderMaterial).set_shader_parameter(&"over", OVER_FOAM)


func unbend() -> void:
	if _bent != null:
		_bent.queue_free()
		_bent = null


func _corner(st: SurfaceTool, at: Vector2, gone: float, high: float = 1.7) -> void:
	st.set_uv(Vector2(gone, 0))
	st.add_vertex(_props.world(at, high))


## How far before the city the arrows are drawn: on the map nothing hides them, down there the highway above them does.
func _arrow_over() -> float:
	return ARROWS_OVER * smoothstep(0.75, 1.0, 1.0 - _props.low)


func arrow(st: SurfaceTool, at: Vector2, d: Vector2, gone: float) -> void:
	var n := d.orthogonal()
	var a := look.arrow_big
	for side: float in [-1.0, 1.0]:
		var q := [at + d * a * 0.5, at + d * a * 0.1, at - d * a * 0.4 + n * side * a * 0.6, at + n * side * a * 0.6]
		for i: int in [0, 1, 2, 0, 2, 3]:
			_corner(st, q[i], gone)


func advance() -> void:
	if _arrows != null:
		(_arrows.material_override as ShaderMaterial).set_shader_parameter(&"over", _arrow_over())
