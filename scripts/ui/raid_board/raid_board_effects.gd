class_name RaidBoardEffects
extends Node3D
## What a sprung trap does to the city, as things in it: foam that floods the streets it covers, flames that run along
## them. View only: it shows the frame it is given; a frame's new effect runs out from its corner, a gone one dies down.

const FOAM := preload("res://shaders/raid_board/raid_foam.gdshader")
const FLAME := preload("res://shaders/raid_board/raid_flame.gdshader")
## Seconds an effect takes to go once its frame has it no longer.
const GONE := 0.5
## How far (metres) an effect may still have to run when it is shown at once.
const ALL := 100000.0
## Bubbles stand on the street; how deep one sits in it, in shares of its radius.
const SINK := 0.35
const CORNER_REACH := 26.0
## Draw order: over the blueprint (1).
const OVER := 2

var look: RaidBoardLookData
var model: RaidBoardModel
var _foams: Dictionary = {}  # corner -> {node, mat, front, burnt, melt, dying}
var _fires: Dictionary = {}  # corner -> {node, mat, front, dying}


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
static func luck(n: int) -> float:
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
	return {"node": node, "mm": mm, "mat": mat, "front": -look.hit_hold * look.spread_speed, "dying": false, "left": GONE}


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
		var side := Vector2(luck(i) - 0.5, luck(i + 991) - 0.5) * 2.0 * look.foam_wide
		var p := pts[i / rows] + side
		var r := lerpf(look.foam_bubble.x, look.foam_bubble.y, pow(luck(i + 37), 2.0)) * lerpf(1.0, 0.6, side.length() / (look.foam_wide * 1.5))
		spots.append(p)
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * r * look.metre), Vector3(p.x, r * (1.0 - SINK), p.y) * look.metre))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(p.distance_to(from), luck(i + 5), 0.0))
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
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(spots[i].distance_to(q["from"]), luck(i + 5), spots[i].distance_to(from)))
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
		var p := pts[i / rows] + Vector2(luck(i + 11) - 0.5, luck(i + 311) - 0.5) * 1.7 * look.foam_wide
		var h := lerpf(look.flame_high.x, look.flame_high.y, pow(luck(i + 71), 1.6)) * look.metre
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * 0.75, h, 1.0)), Vector3(p.x * look.metre, 0.3, p.y * look.metre)))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(p.distance_to(from), luck(i + 5), 0.0))
	if jump:
		q["front"] = ALL
	return q


## How bright (0 to 1) the fire that began at corner `n` burns `far` metres from there.
func lit(n: int, far: float) -> float:
	return clampf((float(_fires[n]["front"]) - far) / 60.0, 0.0, 1.0) if _fires.has(n) else 1.0


func _process(delta: float) -> void:
	if model == null:
		return
	_sweep(delta)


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
