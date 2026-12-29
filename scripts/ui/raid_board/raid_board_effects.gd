class_name RaidBoardEffects
extends Node3D
## What a sprung trap does to the city, as things in it: foam that floods the streets it covers, flames that run along
## them, and the units caught in either as small cel figures. View only: it shows the frame it is given; a frame's new
## effect runs out from its corner, a gone one dies down.

const FOAM := preload("res://shaders/raid_board/raid_foam.gdshader")
const FLAME := preload("res://shaders/raid_board/raid_flame.gdshader")
const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const BODY_INK := preload("res://shaders/raid_board/raid_body_ink.gdshader")
## Seconds an effect takes to go once its frame has it no longer.
const GONE := 0.5
## How far (metres) an effect may still have to run when it is shown at once.
const ALL := 100000.0
## Bubbles stand on the street; how deep one sits in it, in shares of its radius.
const SINK := 0.35
const CORNER_REACH := 26.0
## A figure is drawn this far (world units) towards the camera: the roofs before it do not hide it.
const IN_FRONT := 60.0
## How much of a figure the foam hides (share of its height).
const SUNK := 0.2
## Draw order: over the blueprint (1).
const OVER := 2

var look: RaidBoardLookData
var model: RaidBoardModel
var _foams: Dictionary = {}  # corner -> {node, mat, front, burnt, melt, dying}
var _fires: Dictionary = {}  # corner -> {node, mat, front, dying}
var _bodies: Dictionary = {}  # unit id -> Node3D
var _hot := {}  # unit ids in a fire
var _t := 0.0
var _figure: ArrayMesh
var _scout: ArrayMesh


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Effects"


## A new raid: nothing has happened yet.
func open(p_model: RaidBoardModel) -> void:
	model = p_model
	for c in get_children():
		c.queue_free()
	_foams.clear()
	_fires.clear()
	_bodies.clear()


## Shows frame `f`; `jump` with every effect as it is, not as it comes.
func show_frame(f: Dictionary, jump: bool) -> void:
	jump = jump or Settings.reduce_motion
	var fires := {}
	for z: Dictionary in f["fires"]:
		fires[int(z["at"])] = z
		if not _fires.has(int(z["at"])):
			_fires[int(z["at"])] = _light_up(z, jump)
	var foams := {}
	for z: Dictionary in f["foams"]:
		foams[int(z["at"])] = z
		if not _foams.has(int(z["at"])):
			_foams[int(z["at"])] = _spill(z, jump)
	for n: int in _foams:
		if not foams.has(n) and not _foams[n]["dying"]:
			_foams[n]["dying"] = true
			for q: int in fires:
				if (fires[q]["area"] as Array).has(float(n)):
					_burn(_foams[n], model.corners[q])
	for n: int in _fires:
		if not fires.has(n):
			_fires[n]["dying"] = true
	if jump:
		_sweep(ALL)
	_stand(f)


## Every point an effect over corners `area` stands on: along the raid's streets between them, and round lone corners.
func _points(area: Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var joined := {}
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if not area.has(float(s["a"])) or not area.has(float(s["b"])):
			continue
		joined[float(s["a"])] = true
		joined[float(s["b"])] = true
		var line := model.course(i)
		var left := 0.0
		for k in range(1, line.size()):
			var d := line[k - 1].distance_to(line[k])
			while left <= d:
				out.append(line[k - 1].lerp(line[k], left / maxf(d, 0.001)))
				left += step
			left -= d
	for n: float in area:
		if not joined.has(n):
			for i in 9:
				out.append(model.corners[int(n)] + Vector2.RIGHT.rotated(i * 2.4) * CORNER_REACH * sqrt(i / 9.0))
	return out


## A number from 0 to 1 that is always the same for `n`.
static func _luck(n: int) -> float:
	var v := sin(n * 12.9898) * 43758.5453
	return v - floorf(v)


func _swarm(mesh: Mesh, shader: Shader, count: int) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = OVER
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "mm": mm, "mat": mat, "front": 0.0, "dying": false, "left": GONE}


func _spill(z: Dictionary, jump: bool) -> Dictionary:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 20
	ball.rings = 10
	var pts := _points(z["area"], look.foam_step)
	var rows := 3
	var q := _swarm(ball, FOAM, pts.size() * rows)
	var from := model.corners[int(z["at"])]
	var spots := PackedVector2Array()
	for i in pts.size() * rows:
		var side := Vector2(_luck(i) - 0.5, _luck(i + 991) - 0.5) * 2.0 * look.foam_wide
		var p := pts[i / rows] + side
		var r := lerpf(look.foam_bubble.x, look.foam_bubble.y, pow(_luck(i + 37), 2.0)) * lerpf(1.0, 0.6, side.length() / (look.foam_wide * 1.5))
		spots.append(p)
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * r * look.metre), Vector3(p.x, r * (1.0 - SINK), p.y) * look.metre))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(p.distance_to(from), _luck(i + 5), 0.0))
	q["spots"] = spots
	q["from"] = from
	q["burnt"] = -1.0
	(q["mat"] as ShaderMaterial).set_shader_parameter(&"tone", look.foam)
	if jump:
		q["front"] = ALL
	return q


## The fire that began at `from` runs through foam `q`.
func _burn(q: Dictionary, from: Vector2) -> void:
	var spots: PackedVector2Array = q["spots"]
	for i in spots.size():
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(spots[i].distance_to(q["from"]), _luck(i + 5), spots[i].distance_to(from)))
	q["burnt"] = 0.0
	q["left"] = GONE * 4.0


func _light_up(z: Dictionary, jump: bool) -> Dictionary:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var pts := _points(z["area"], look.flame_step)
	var rows := 2
	var q := _swarm(card, FLAME, pts.size() * rows)
	var from := model.corners[int(z["at"])]
	for i in pts.size() * rows:
		var p := pts[i / rows] + Vector2(_luck(i + 11) - 0.5, _luck(i + 311) - 0.5) * 1.7 * look.foam_wide
		var h := lerpf(look.flame_high.x, look.flame_high.y, pow(_luck(i + 71), 1.6)) * look.metre
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * 0.75, h, 1.0)), Vector3(p.x * look.metre, 0.3, p.y * look.metre)))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(p.distance_to(from), _luck(i + 5), 0.0))
	if jump:
		q["front"] = ALL
	return q


## How bright (0 to 1) the fire that began at corner `n` burns `far` metres from there.
func lit(n: int, far: float) -> float:
	return clampf((float(_fires[n]["front"]) - far) / 60.0, 0.0, 1.0) if _fires.has(n) else 1.0


func _process(delta: float) -> void:
	if model == null:
		return
	if not Settings.reduce_effects:
		_t += delta
	_sweep(delta)
	for id: int in _bodies:
		var b: Node3D = _bodies[id]
		b.scale = b.scale.move_toward(Vector3.ONE, delta * 5.0)
		# stuck: it rocks where it stands
		b.rotation.z = sin(_t * 6.0 + id * 1.9) * 0.13


## Moves every effect on by `delta` seconds and frees what is gone.
func _sweep(delta: float) -> void:
	for all: Dictionary in [_foams, _fires]:
		for n: int in all.keys():
			var q: Dictionary = all[n]
			var mat: ShaderMaterial = q["mat"]
			q["front"] = float(q["front"]) + delta * look.spread_speed
			mat.set_shader_parameter(&"front", q["front"])
			if q.get("burnt", -1.0) >= 0.0:
				q["burnt"] = float(q["burnt"]) + delta * look.spread_speed
				mat.set_shader_parameter(&"burnt", q["burnt"])
			if q["dying"]:
				q["left"] = float(q["left"]) - delta
				if q.get("burnt", -1.0) < 0.0:
					mat.set_shader_parameter(&"melt" if all == _foams else &"out_share", 1.0 - clampf(float(q["left"]) / GONE, 0.0, 1.0))
				if float(q["left"]) <= 0.0:
					(q["node"] as Node).queue_free()
					all.erase(n)


# --- the units it caught -------------------------------------------------------------------

## True while unit `u` stands in the city as a figure: held by a trap that covers the ground.
static func stands(u: Dictionary) -> bool:
	return int(u["hold"]) > 0 and not u["out"] and int(u["corner"]) >= 0 and (u["by"] == "FOAM" or u["by"] == "FIRE")


func _stand(f: Dictionary) -> void:
	var toward := get_viewport().get_camera_3d().global_basis.z if is_inside_tree() and get_viewport().get_camera_3d() != null else Vector3.UP
	var here := {}  # corner -> units
	var ids := {}
	for u: Dictionary in f["units"]:
		if stands(u):
			ids[int(u["id"])] = true
			if not here.has(int(u["corner"])):
				here[int(u["corner"])] = []
			(here[int(u["corner"])] as Array).append(u)
	for id: int in _bodies.keys():
		if not ids.has(id):
			(_bodies[id] as Node).queue_free()
			_bodies.erase(id)
	for n: int in here:
		var l: Array = here[n]
		for i in l.size():
			var u: Dictionary = l[i]
			var id := int(u["id"])
			if not _bodies.has(id):
				_bodies[id] = _figure_of(u["kind"])
				add_child(_bodies[id])
				(_bodies[id] as Node3D).scale = Vector3.ONE * 0.01
			var p := model.corners[n] + Vector2((i - (l.size() - 1) * 0.5) * look.body_gap, (i % 2) * look.body_gap * 0.35)
			(_bodies[id] as Node3D).position = Vector3(p.x, 0, p.y) * look.metre + toward * IN_FRONT
			var mat: ShaderMaterial = (_bodies[id] as MeshInstance3D).material_override
			mat.set_shader_parameter(&"hot", 1.0 if u["by"] == "FIRE" else 0.0)
			mat.set_shader_parameter(&"fire_color", look.fire)
			for m: ShaderMaterial in [mat, mat.next_pass]:
				m.set_shader_parameter(&"sunk", look.body_high * look.metre * SUNK if u["by"] == "FOAM" else 0.0)


func _figure_of(kind: String) -> MeshInstance3D:
	if _figure == null:
		_figure = _build(false)
		_scout = _build(true)
	var node := MeshInstance3D.new()
	node.mesh = _scout if kind == "SCOUT" else _figure
	var mat := ShaderMaterial.new()
	mat.shader = BODY
	var edge := ShaderMaterial.new()
	edge.shader = BODY_INK
	edge.set_shader_parameter(&"width", look.body_high * look.metre * 0.03)
	mat.render_priority = OVER + 2
	edge.render_priority = OVER + 1
	mat.next_pass = edge
	node.material_override = mat
	return node


## A chunky corp trooper with a riot shield, or a scout with a pack and an aerial, from boxes; its feet at 0.
func _build(scout: bool) -> ArrayMesh:
	var h := look.body_high * look.metre
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var suit := look.body_color
	var parts: Array[Array] = [  # centre, size (shares of the height), colour
		[Vector3(-0.12, 0.17, 0), Vector3(0.17, 0.34, 0.2), suit.darkened(0.25)], [Vector3(0.12, 0.17, 0), Vector3(0.17, 0.34, 0.2), suit.darkened(0.25)],
		[Vector3(0, 0.52, 0), Vector3(0.46, 0.38, 0.28), suit], [Vector3(0, 0.84, 0), Vector3(0.34, 0.3, 0.34), suit.lightened(0.25)],
		[Vector3(0, 0.86, 0.18), Vector3(0.3, 0.1, 0.05), Color(look.body_lamp, 0.0)],
	]
	if scout:
		parts.append_array([[Vector3(0, 0.55, -0.24), Vector3(0.34, 0.4, 0.2), look.body_rim.darkened(0.3)], [Vector3(0.12, 1.02, -0.26), Vector3(0.05, 0.6, 0.05), suit.lightened(0.4)],
			[Vector3(0.12, 1.34, -0.26), Vector3(0.1, 0.1, 0.1), Color(look.enemy, 0.0)]])
	else:
		parts.append_array([[Vector3(-0.29, 0.64, 0), Vector3(0.14, 0.16, 0.26), look.body_rim], [Vector3(0.29, 0.64, 0), Vector3(0.14, 0.16, 0.26), look.body_rim],
			[Vector3(0.12, 0.36, 0.26), Vector3(0.42, 0.5, 0.07), look.body_rim.darkened(0.35)], [Vector3(0.12, 0.46, 0.305), Vector3(0.3, 0.09, 0.03), Color(look.body_lamp, 0.0)]])
	for q: Array in parts:
		var box := BoxMesh.new()
		box.size = (q[1] as Vector3) * h
		var a := box.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(q[2])
			st.set_normal(n[i])
			st.set_uv(Vector2(signf(v[i].x), signf(v[i].y)))
			st.set_uv2(Vector2(signf(v[i].z), 0))
			st.add_vertex(v[i] + (q[0] as Vector3) * h)
	return st.commit()
