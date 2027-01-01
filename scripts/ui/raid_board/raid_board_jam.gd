class_name RaidBoardJam
extends Node3D
## Traffic: what a JAM piles up on its corners and down the streets that meet there, and the cars parked at the kerbs, which make room for
## whoever walks by. View only.

const CAR := preload("res://shaders/raid_board/raid_car.gdshader")
const SEDAN := preload("res://assets/raid/props/traffic.glb")
## Parked cars: how far from a corner they begin (metres), and the share of places that are taken.
const PARK_FROM := 52.0
const PARKED := 0.45
## They stand this far out from the middle of the street, in shares of road_lane: a TRUCK gets by.
const KERBSIDE := 0.98
## How far cars are drawn before the low roofs beside their street, seen from the map (world units).
const OVER := 6.0
const LANE := 7.0
## Of the cars in a JAM this many have their headlights on, which shine this far (1 = a unit's torch; squared).
const HEADLIGHTS := 8
const CAR_LIGHT := 0.72
## From close a jam's lanes are full this far (shares of jam_queue).
const QUEUE := 0.7
## How many places parked cars keep clear of (as in raid_car.gdshader).
const KEPT := 12
## Headlights reach so far (share) when the first cars stand, and their full way after the jam has run this much further (metres).
const LAMP_LEAST := 0.55
const LAMPS_COME := 160.0
## Which way a car of the street goes, as raid_car.gdshader has it: up to the crossing, or out of it.
const UP := 2.0
const OUT := 3.0

var look: RaidBoardLookData
## Corner -> {node, mat, spots: its cars as in pile(), front: metres it has run, age: seconds since the trap went off, contact: when its first cars touch, dying, left}.
var piles: Dictionary = {}
## Headlights that a part has flare up (as headlights()).
var glare := PackedVector4Array()
var _props: RaidBoardProps
var _model: RaidBoardModel
## The parked cars, in tiles: what is out of the picture is not drawn. They share one material.
var _parked: Node3D
var _paint: ShaderMaterial
var _car: Mesh


func _init(p_look: RaidBoardLookData, p_props: RaidBoardProps) -> void:
	look = p_look
	_props = p_props
	name = "Traffic"


func open(p_model: RaidBoardModel, yard_cars: Array[Array]) -> void:
	_model = p_model
	for c in get_children():
		c.queue_free()
	piles.clear()
	_park(yard_cars)


## The jams of frame `f`; `jump` with all their cars there.
func show_frame(f: Dictionary, jump: bool) -> void:
	var jams := {}
	for z: Dictionary in f["jams"]:
		jams[int(z["at"])] = true
		if not piles.has(int(z["at"])):
			piles[int(z["at"])] = pile(z, jump)
	for n: int in piles:
		piles[n]["dying"] = not jams.has(n)


## Things are `share` of their size on the map now: only down there parked cars are seen.
func set_bulk(share: float) -> void:
	if _parked != null:
		_parked.visible = share < 0.99
		_paint.set_shader_parameter(&"bulk", share)


## Parked cars are not where a jam stands, nor where a unit does (`units`: world x, z, reach; at most KEPT of both).
func keep_off(units: PackedVector4Array) -> void:
	if _parked == null:
		return
	var out := PackedVector4Array()
	for n: int in piles:
		var at := _model.corners[n] * look.metre
		out.append(Vector4(at.x, at.y, look.jam_queue * QUEUE * look.metre, 0.0))
	for e: int in _props.boxes.down:
		var at := _props.boxes.at(e)
		out.append(Vector4(at.x, at.z, look.box_size.x * 0.75 * _props.bulk * look.metre, 0.0))
	for u in units:
		if u.z > 0.0:
			out.append(u)
	out.resize(KEPT)
	_paint.set_shader_parameter(&"kept_off", out)


## No car is parked where a machine comes along one of `ways` (city metres), nearer to it than `reach`. `anew` = those that were cleared before are back.
func clear_ways(ways: Array[PackedVector2Array], reach: float, anew: bool) -> void:
	if _parked == null:
		return
	for lot: MultiMeshInstance3D in _parked.get_children():
		_clear(lot.multimesh, ways, reach, anew)


func _clear(mm: MultiMesh, ways: Array[PackedVector2Array], reach: float, anew: bool) -> void:
	for i in mm.instance_count:
		var was := mm.get_instance_custom_data(i)
		var gone := was.a > 0.5 and not anew
		var there := mm.get_instance_transform(i).origin / look.metre
		var p := Vector2(there.x, there.z)
		for way in ways:
			for k in way.size() - 1:
				if not gone and Geometry2D.get_closest_point_to_segment(p, way[k], way[k + 1]).distance_to(p) < reach:
					gone = true
		was.a = 1.0 if gone else 0.0
		mm.set_instance_custom_data(i, was)


## Seconds from the trap to the first bumpers that touch: in the street the light turns green first.
func contact() -> float:
	return look.number(&"JAM_CONTACT") if _props.low > 0.5 else look.number(&"JAM_CONTACT_MAP")


## What the traffic light at corner `n` shows: nothing before the trap, green for all until they touch, red while it is jammed, green as it clears.
func lamp(n: int) -> Color:
	if not piles.has(n):
		return look.asphalt
	return look.enemy if float(piles[n]["age"]) >= float(piles[n]["contact"]) and not piles[n]["dying"] else look.border


## The headlights of the cars that stand in a JAM: world x, z and the way they shine, each.
func headlights() -> PackedVector4Array:
	var out := glare.duplicate()  # they come first: only so many light the street
	for q: Dictionary in piles.values():
		if not q["dying"] and float(q["front"]) > look.car_step * 3.0:
			var on := lerpf(LAMP_LEAST, 1.0, smoothstep(0.0, LAMPS_COME, float(q["front"]) - look.car_step * 3.0))  # they do not all light at once
			for l: Vector4 in q["shine"]:
				out.append(Vector4(l.x, l.y, l.z * on, l.w * on))
	return out


## The cars a JAM piles up: a knot on its corners and queues down every street that meets there.
func pile(z: Dictionary, jump: bool) -> Dictionary:
	var spots: Array[Array] = []  # place, way it came, metres it came
	for n: float in z["area"]:
		var at := _model.corners[int(n)]
		for i in 5:
			var turn := i * 2.4 + 0.5
			spots.append([at + Vector2.RIGHT.rotated(turn) * (0.0 if i == 0 else look.car_step * 0.85), Vector2.RIGHT.rotated(turn * 1.7), 20.0])
		for s in (_model.data["streets"] as Array).size():
			var q: Dictionary = _model.data["streets"][s]
			if int(q["a"]) != int(n) and int(q["b"]) != int(n):
				continue
			var line := _model.course(s).duplicate()
			if int(q["b"]) == int(n):
				line.reverse()
			var most := minf(look.jam_queue, PencilShapes.length_of(line) * 0.8)
			var gone := look.car_step * 1.5
			while gone < most:
				var part := PencilShapes.trim(line, gone, gone + 1.0)
				if part.size() > 1:
					var d := (part[part.size() - 1] - part[0]).normalized()
					var side := LANE if spots.size() % 2 == 0 else -LANE
					spots.append([part[0] + d.orthogonal() * side, -d.rotated((RaidBoardEffects.luck(spots.size()) - 0.5) * 0.5), gone])
				gone += look.car_step * (0.8 + 0.4 * RaidBoardEffects.luck(spots.size() + 60))
	if _car == null:
		_car = RaidBoardDebris.mesh_of(SEDAN)
	for q in spots:
		q.append(1.0)
	var afar := spots.size()  # those show on the map; from close they are small, so others stand bumper to bumper
	for n: float in z["area"]:
		_gridlock(int(n), spots)
	var shine := PackedVector4Array()
	for i in range(afar, mini(afar + HEADLIGHTS, spots.size())):
		var d: Vector2 = spots[i][1] * CAR_LIGHT
		var nose: Vector2 = spots[i][0] + spots[i][1] * look.car_long * 0.2
		shine.append(Vector4(nose.x * look.metre, nose.y * look.metre, d.x, d.y))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _car
	GlLight.fill(mm, spots.size())
	for i in spots.size():
		mm.set_instance_transform(i, stands(spots[i]))
		mm.set_instance_custom_data(i, told(spots[i], i))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = RaidBoardProps.ORDER
	mat.set_shader_parameter(&"hazard", look.jam)
	mat.set_shader_parameter(&"contact", contact())
	mat.set_shader_parameter(&"age", RaidBoardProps.ALL if jump else 0.0)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "spots": spots, "mat": mat, "shine": shine, "front": RaidBoardProps.ALL if jump else -look.hit_hold * look.spread_speed, "age": RaidBoardProps.ALL if jump else 0.0, "contact": contact(), "dying": false, "left": RaidBoardProps.POP}


## Cars at `spots` (as in pile()) that stand already, for a part that has some of its own.
func stand_still(spots: Array[Array]) -> MultiMeshInstance3D:
	if _car == null:
		_car = RaidBoardDebris.mesh_of(SEDAN)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _car
	GlLight.fill(mm, spots.size())
	for i in spots.size():
		mm.set_instance_transform(i, stands(spots[i]))
		mm.set_instance_custom_data(i, told(spots[i], i))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = RaidBoardProps.ORDER
	mat.set_shader_parameter(&"hazard", look.jam)
	mat.set_shader_parameter(&"age", RaidBoardProps.ALL)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	return node


## How the car at `spot` (as in pile()) stands in the world.
func stands(spot: Array) -> Transform3D:
	var d: Vector2 = spot[1]
	return Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _props.world(spot[0], 1.4))


## What the shader is told of car `i` at `spot`; `away`: it is not drawn.
static func told(spot: Array, i: int, away: bool = false) -> Color:
	return Color(spot[2], RaidBoardEffects.luck(i + 7), spot[3], 1.0 if away else 0.0)


## The jam at corner `n` as it is from close, added to `spots` as pile() has them: four that met in the middle, and full lanes behind them.
func _gridlock(n: int, spots: Array[Array]) -> void:
	var at := _model.corners[n]
	var long := look.car_long * look.low_bulk
	var from := spots.size()
	for i in 4:
		var turn := i * TAU / 4.0 + 0.35 + 0.5 * RaidBoardEffects.luck(i + n)
		spots.append([at + Vector2.RIGHT.rotated(turn) * long * 1.0, -Vector2.RIGHT.rotated(turn + 0.45), 20.0, UP])
	for s in (_model.data["streets"] as Array).size():
		var q: Dictionary = _model.data["streets"][s]
		if (int(q["a"]) != n and int(q["b"]) != n) or q["kind"] == "tunnel":
			continue
		var line := _model.course(s).duplicate()
		if int(q["b"]) == n:
			line.reverse()
		for side: float in [-1.0, 1.0]:
			var gone := look.road_lane + long * lerpf(0.8, 1.2, RaidBoardEffects.luck(spots.size() + 11))
			while gone < minf(look.jam_queue * QUEUE, PencilShapes.length_of(line) * 0.8):
				var part := PencilShapes.trim(line, gone, gone + 1.0)
				var d := (part[part.size() - 1] - part[0]).normalized() if part.size() > 1 else Vector2.ZERO
				var there := part[0] + d.orthogonal() * side * look.road_lane * 0.45 if part.size() > 1 else Vector2.INF
				if d != Vector2.ZERO and spots.slice(from).all(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(there) > long):  # none in another
					spots.append([there, -d.rotated((RaidBoardEffects.luck(spots.size()) - 0.5) * 0.4) * (1.0 if side < 0.0 else -1.0), gone if side < 0.0 else look.jam_queue - gone, UP if side < 0.0 else OUT])  # who leaves stopped first at the far end
				gone += long * lerpf(1.12, 1.5, RaidBoardEffects.luck(spots.size() + 60))


## Cars that stand at the kerbs of the raid's streets and at `yards` ([city point, the way it faces] each), seen in the close look only.
func _park(yards: Array[Array]) -> void:
	var spots: Array[Transform3D] = []
	for q in yards:
		var d: Vector2 = q[1]
		spots.append(Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _props.world(q[0], 1.4)))
	for s in (_model.data["streets"] as Array).size():
		if _model.data["streets"][s]["kind"] == "tunnel":
			continue
		var line := _model.course(s)
		var long := PencilShapes.length_of(line)
		var at := PARK_FROM
		while at < long - PARK_FROM:
			var n := spots.size() * 3 + s * 7
			var part := PencilShapes.trim(line, at, at + 1.0)
			if part.size() > 1 and RaidBoardEffects.luck(n) < PARKED:
				var d := (part[part.size() - 1] - part[0]).normalized() * (1.0 if RaidBoardEffects.luck(n + 1) < 0.5 else -1.0)
				spots.append(Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _props.world(part[0] - d.orthogonal() * look.road_lane * KERBSIDE, 1.4)))
				at += look.car_step * 0.3
			at += look.car_step * (0.4 + RaidBoardEffects.luck(n + 2))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = RaidBoardProps.ORDER - 2
	mat.set_shader_parameter(&"hazard", look.asphalt)
	mat.set_shader_parameter(&"age", RaidBoardProps.ALL)
	mat.set_shader_parameter(&"lit", 0.0)
	mat.set_shader_parameter(&"over", 0.0)
	_paint = mat
	_parked = Node3D.new()
	_parked.name = "Parked"
	_parked.visible = false
	var lots: Dictionary[Vector2i, PackedInt32Array] = {}
	for i in spots.size():
		var tile := (spots[i].origin / (CityNear.TILE * look.metre)).floor()
		var lot := Vector2i(int(tile.x), int(tile.z))
		if not lots.has(lot):
			lots[lot] = PackedInt32Array()
		lots[lot].append(i)
	var car := RaidBoardDebris.mesh_of(SEDAN)
	for lot in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = car
		GlLight.fill(mm, lots[lot].size())
		for k in lots[lot].size():
			var i := lots[lot][k]
			mm.set_instance_transform(k, spots[i])
			var there := 0.0  # no way to come
			mm.set_instance_custom_data(k, Color(there, RaidBoardEffects.luck(i + 7), 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		_parked.add_child(node)
	add_child(_parked)


func advance(delta: float) -> void:
	for n: int in piles.keys():
		var q: Dictionary = piles[n]
		q["front"] = float(q["front"]) + delta * look.spread_speed
		q["age"] = float(q["age"]) + delta
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"age", q["age"])
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", _props.bulk)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"over", lerpf(OVER, 0.4, _props.low))  # down there roofs do hide it
		if q["dying"]:
			q["left"] = float(q["left"]) - delta
			(q["mat"] as ShaderMaterial).set_shader_parameter(&"gone", 1.0 - clampf(float(q["left"]) / RaidBoardProps.POP, 0.0, 1.0))
			if float(q["left"]) <= 0.0:
				(q["node"] as Node).queue_free()
				piles.erase(n)
