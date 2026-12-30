class_name RaidBoardEffects
extends Node3D
## What a sprung trap does to the city, as things in it: riot foam that floods the streets it covers and sets there, a burning car whose
## fire runs along them under its smoke. View only: it shows the frame it is given; a frame's new effect runs out from its corner, a gone one dies down.

const FOAM := preload("res://shaders/raid_board/raid_foam.gdshader")
const FLAME := preload("res://shaders/raid_board/raid_flame.gdshader")
const SMOKE := preload("res://shaders/raid_board/raid_smoke.gdshader")
const CAR := preload("res://assets/raid/props/car.glb")
## Seconds an effect takes to go once its frame has it no longer.
const GONE := 0.5
## How far (metres) an effect may still have to run when it is shown at once.
const ALL := 100000.0
const CORNER_REACH := 26.0
## Draw order: over the blueprint (1).
const OVER := 3
const SMOKE_OVER := 11
## The burning car shows its side to the camera, turned this much from it.
const CAR_TURN := 0.35
const BURNING := 2.1
## Smoke up close: puffs in a column, and every which hearth has one.
## A flame is this wide (shares of its height), and stands this high on a burning car (shares of its length).
const WIDE := 0.85
const CAR_HIGH := 0.12
## So far are the flames on a car drawn before it (world units).
const BEFORE_CAR := 8.0
## A plume up close: how high its card is (shares of `smoke_high`), how wide of that, and how far to the lee of its foot.
const PLUME := preload("res://shaders/raid_board/raid_plume.gdshader")
const PLUME_HIGH := 1.25
const PLUME_WIDE := 0.9
const PLUME_LEAN := 0.14
const STACK_EACH := 13
## The smoke of the burning car rises so many of its lengths behind it.
const BEHIND := 0.9
const SCORCH := preload("res://shaders/raid_board/raid_scorch.gdshader")
const UNDER := 2
const FOAM_ROWS := 11
const FOAM_LESS := 0.85
## No column of smoke rises this near a unit (metres).
const UNSMOKED := 45.0
## How a wreck wears its paint: burnt, its lamps dead.
const WRECK := {"hot": 1.0, "wear": 1.2, "dim": 0.75, "blink": 1.0}

var look: RaidBoardLookData
var model: RaidBoardModel
## The key of the fire that is no trap's.
const PYRE := -1
const PYRE_BIG := 1.25
## Our hideout in it: how high its shed and its mast are (metres on the map), and how it is turned to the camera.
const SHED_HIGH := 36.0
const MAST_HIGH := 95.0
## So high on it (shares of the shed) its roof burns.
const ON_ROOF := 0.7
const SHED_TURN := 0.5

var _standing: PackedVector2Array = []  # where the units stand (city metres)
var _foams: Dictionary = {}  # corner -> {node, mat, front, burnt, melt, dying}
var _fires: Dictionary = {}  # corner -> {node, mat, front, dying}


## Where a raid's end burns, INF = nowhere.
var pyre := Vector2.INF
var _bulk := 1.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Effects"


## A new raid: nothing has happened yet.
func open(p_model: RaidBoardModel) -> void:
	pyre = Vector2.INF
	model = p_model
	for c in get_children():
		c.queue_free()
	_foams.clear()
	_fires.clear()


## Flames, smoke and the burning car are `share` of their size on the map; foam fills its street, so it shrinks less.
func set_bulk(share: float) -> void:
	_bulk = share
	for q: Dictionary in _fires.values():
		for m: ShaderMaterial in [q["mat"], q["smoke"], q["scorch"], q["plumes"]]:
			m.set_shader_parameter(&"bulk", share)
		if q.has("car"):
			(q["car"] as Node3D).scale = Vector3.ONE * look.car_long * look.metre * BURNING * share
		if q.has("hideout"):
			(q["hideout"] as Node3D).scale = Vector3.ONE * share
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", lerpf(1.0, share, FOAM_LESS))


## Shows frame `f`; `jump` with every effect as it is, not as it comes.
func show_frame(f: Dictionary, jump: bool) -> void:
	jump = jump or Settings.reduce_motion
	_standing.clear()
	for u: Dictionary in f["units"]:
		if not u["out"] and int(u["corner"]) >= 0:
			_standing.append(model.corners[int(u["corner"])])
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
		if not fires.has(n) and n != PYRE:
			_fires[n]["dying"] = true
	set_bulk(_bulk)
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


func _swarm(mesh: Mesh, shader: Shader, count: int, over: int = OVER) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = over
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "mm": mm, "mat": mat, "front": -look.hit_hold * look.spread_speed, "dying": false, "left": GONE}


func _spill(z: Dictionary, jump: bool) -> Dictionary:
	var ball := RaidBoardDebris.mesh_of(RaidBoardDebris.LUMPS[int(z["at"]) % 3])
	var pts := _points(z["area"], look.foam_step)
	var rows := FOAM_ROWS
	var q := _swarm(ball, FOAM, pts.size() * rows)
	var from := model.corners[int(z["at"])]
	var spots := PackedVector2Array()
	for i in pts.size() * rows:
		var kind := i % rows
		var side := Vector2(luck(i) - 0.5, luck(i + 991) - 0.5) * 2.0 * look.foam_wide
		var turned := Basis.from_euler(Vector3(luck(i + 7), luck(i + 17), luck(i + 27)) * TAU)
		var most := look.foam_bubble.y
		var r := 0.0
		var up := 0.0
		if kind < 3:  # a sheet of it that closes the street
			side *= 1.15
			r = most * lerpf(0.7, 1.0, luck(i + 37))
			turned = Basis(Vector3.UP, luck(i + 7) * TAU).scaled(Vector3(1.0, 0.45, 1.0))
		elif kind < 4:  # flat tongues of it that run out over the kerb
			side *= 1.35
			r = most * lerpf(0.3, 0.55, luck(i + 37))
			turned = Basis(Vector3.UP, atan2(-side.y, side.x) + (luck(i + 61) - 0.5) * 0.9).scaled_local(Vector3(3.2, 0.5, 0.7))
		else:  # and heads on heads of it, high in the middle of the street
			side *= 0.8
			var high := 1.0 - pow(side.length() / (look.foam_wide * 1.4), 2.0)
			if kind >= 7:  # small ones that sit on the big one before them
				r = lerpf(look.foam_bubble.x, most * 0.5, pow(luck(i + 37), 1.5))
				var on := i - kind + 4 + kind % 3
				side = Vector2(luck(on) - 0.5, luck(on + 991) - 0.5) * 1.6 * look.foam_wide + Vector2.RIGHT.rotated(TAU * luck(i + 83)) * most * 0.7
				up = most * (0.2 + 0.4 * luck(i + 53)) * maxf(0.0, high)
			else:
				r = most * lerpf(0.7, 1.15, luck(i + 37))
				up = most * high * 0.24
		var p := pts[i / rows] + side
		spots.append(p)
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * r * look.metre), Vector3(p.x, up, p.y) * look.metre))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(p.distance_to(from), luck(i + 5), 0.0, 0.0 if kind < 4 else 1.0))
	q["spots"] = spots
	q["from"] = from
	q["burnt"] = -1.0
	(q["mat"] as ShaderMaterial).set_shader_parameter(&"tone", look.foam_body)
	(q["mat"] as ShaderMaterial).set_shader_parameter(&"fire_color", look.fire)
	if jump:
		q["front"] = ALL
	return q


## The fire that began at `from` runs through foam `q`.
func _burn(q: Dictionary, from: Vector2) -> void:
	var spots: PackedVector2Array = q["spots"]
	for i in spots.size():
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(spots[i].distance_to(q["from"]), luck(i + 5), spots[i].distance_to(from), 0.0 if i % FOAM_ROWS < 4 else 1.0))
	q["burnt"] = 0.0
	q["left"] = GONE * 4.0


func _light_up(z: Dictionary, jump: bool) -> Dictionary:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var from: Vector2 = z["spot"] if z.has("spot") else model.corners[int(z["at"])]
	var hearths := PackedVector2Array([from])
	hearths.append_array(z["spots"] if z.has("spots") else _points(z["area"], look.hearth_step))
	var each := look.hearth_flames
	var small := _points(z["area"], look.flame_step)
	var q := _swarm(card, FLAME, hearths.size() * each + small.size())
	var mm: MultiMesh = q["mm"]
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var toward := Vector2(-cos(yaw), sin(yaw))  # the camera
	for i in hearths.size() * each:
		var n := i / each
		var big := (1.9 if z.has("spot") else 0.8) if n == 0 else lerpf(0.6, 1.3, luck(n * 7 + 3))
		var out := sqrt(luck(i + 11))
		var p := hearths[n] + (Vector2.ZERO if n == 0 else Vector2(luck(n + 41) - 0.5, luck(n + 97) - 0.5) * look.foam_wide * 1.3)
		p += Vector2.RIGHT.rotated(TAU * i / each + luck(i)) * out * look.hearth_wide * big * (0.7 if n == 0 else 1.0)
		var h := lerpf(look.flame_high.x, look.flame_high.y, 1.0 - out) * big * look.metre * (PYRE_BIG if z.has("spot") else 1.0)
		var foot := 0.3
		if n == 0 and not z.has("spot"):  # out of the car itself, and before it
			p = from + toward * look.car_long * (0.35 if i % 2 == 0 else 0.1) + toward.orthogonal() * (luck(i + 23) - 0.5) * look.car_long * 1.2
			foot = 0.3 if i % 2 == 0 else look.car_long * BURNING * CAR_HIGH * look.metre
		elif n == 0 and i % 3 > 0:  # out of the roof of what burns
			foot = SHED_HIGH * ON_ROOF * _bulk * look.metre
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * WIDE, h, 1.0)), Vector3(p.x * look.metre, foot, p.y * look.metre)))
		mm.set_instance_custom_data(i, Color(p.distance_to(from), luck(i + 5) * 0.5, BEFORE_CAR if n == 0 else 0.0))
	for i in small.size():  # and licks of it between them
		var p := small[i] + Vector2(luck(i + 611) - 0.5, luck(i + 311) - 0.5) * 1.7 * look.foam_wide
		var h := look.flame_high.x * lerpf(0.55, 1.5, pow(luck(i + 71), 2.0)) * look.metre
		mm.set_instance_transform(hearths.size() * each + i, Transform3D(Basis.from_scale(Vector3(h * WIDE, h, 1.0)), Vector3(p.x * look.metre, 0.3, p.y * look.metre)))
		mm.set_instance_custom_data(hearths.size() * each + i, Color(p.distance_to(from), luck(i + 5) * 0.34, 0.0))
	_scorch(q, hearths, from)
	_smoke(q, z, from, hearths)
	if jump:
		q["front"] = ALL
	return q


## A fire of our own at city point `at`, where a raid ends: no rule knows of it.
func bonfire(at: Vector2) -> void:
	if not _fires.has(PYRE):  # it burns where the site is
		pyre = at
		var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
		var away := Vector2(cos(yaw), -sin(yaw))  # behind whoever comes for them
		var spots := PackedVector2Array()
		for side: float in [-1.0, -0.5, 0.5, 1.0]:
			spots.append(at + away * look.road_half * 0.35 + away.orthogonal() * side * look.road_half * 0.75)
		for side: float in [-0.7, 0.1, 0.8]:  # and out of its door
			spots.append(at - away * look.road_half * 0.42 + away.orthogonal() * side * look.road_half * 0.6)
		_fires[PYRE] = _light_up({"at": PYRE, "area": [], "spot": at, "spots": spots}, false)
		var hideout := RaidBoardHideout.new()
		hideout.build(look, SHED_HIGH * look.metre, MAST_HIGH * look.metre, OVER - 3, SMOKE_OVER + 1)
		hideout.position = Vector3(at.x, 0, at.y) * look.metre
		hideout.rotation.y = yaw + SHED_TURN
		(_fires[PYRE]["node"] as Node).add_child(hideout)
		_fires[PYRE]["hideout"] = hideout
		_fires[PYRE]["front"] = -look.pyre_wait * look.spread_speed  # it flares up when the camera is there
		set_bulk(_bulk)


## The street is burnt black under every one of `hearths`.
func _scorch(q: Dictionary, hearths: PackedVector2Array, from: Vector2) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	var s := _swarm(flat, SCORCH, hearths.size(), UNDER)
	for i in hearths.size():
		var wide := look.hearth_wide * lerpf(1.5, 2.4, luck(i * 7 + 3)) * look.metre
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck(i) * TAU).scaled(Vector3(wide * 1.3, 1.0, wide)), Vector3(hearths[i].x * look.metre, 0.25, hearths[i].y * look.metre)))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(hearths[i].distance_to(from), luck(i + 5), 0.0))
	(s["node"] as Node).reparent(q["node"], false)
	q["scorch"] = s["mat"]


## What burns at the corner, and the smoke over all of fire `q`: over all of it on the map, in columns over the car and a few hearths up close.
## Whether a unit at `p` is seen beside the plume that stands at `foot` and leans to the right.
func _clear_of_smoke(p: Vector2, foot: Vector2) -> bool:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var up := Vector2(cos(yaw), -sin(yaw))
	var d := p - foot
	var above := d.dot(up)
	var beside := d.dot(-up.orthogonal())
	return above < -UNSMOKED * 0.3 or absf(beside) > UNSMOKED * (1.0 + maxf(0.0, above) / 120.0)


func _smoke(q: Dictionary, z: Dictionary, from: Vector2, hearths: PackedVector2Array) -> void:
	var pts := _points(z["area"], look.smoke_step)
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var stacks := PackedVector2Array([from + Vector2(cos(yaw), -sin(yaw)) * look.car_long * BEHIND])  # behind the car: it burns before its smoke
	for n in range(3, hearths.size(), STACK_EACH):
		if Array(_standing).all(_clear_of_smoke.bind(hearths[n])):  # none before a unit
			stacks.append(hearths[n])
	var s := _swarm(RaidBoardDebris.mesh_of(RaidBoardDebris.LUMPS[1]), SMOKE, pts.size(), SMOKE_OVER)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(PLUME_LEAN, 0.5, 0)
	var plumes := _swarm(card, PLUME, stacks.size(), SMOKE_OVER)
	for n in stacks.size():
		var high := look.smoke_high * look.metre * (PLUME_HIGH if n == 0 else PLUME_HIGH * lerpf(0.5, 1.0, luck(n + 3)))
		(plumes["mm"] as MultiMesh).set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(high * PLUME_WIDE, high, 1.0)), Vector3(stacks[n].x, 5.0, stacks[n].y) * look.metre))
		(plumes["mm"] as MultiMesh).set_instance_custom_data(n, Color(stacks[n].distance_to(from), luck(n + 17), 0.0))
	(plumes["mat"] as ShaderMaterial).set_shader_parameter(&"tone", look.smoke_color)
	(plumes["node"] as Node).reparent(q["node"], false)
	q["plumes"] = plumes["mat"]
	for i in pts.size():
		var far := pts[i].distance_to(from)
		var share := lerpf(1.0, 0.55, clampf(far / look.jam_queue, 0.0, 1.0))
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(pts[i].x + (luck(i + 3) - 0.5) * look.foam_wide, 4.0, pts[i].y) * look.metre))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(far, luck(i + 5), look.smoke_high * look.metre * share, look.smoke_big * look.metre * share))
	var mat: ShaderMaterial = s["mat"]
	mat.set_shader_parameter(&"tone", look.smoke_color)
	mat.set_shader_parameter(&"fire_color", look.fire)
	(s["node"] as Node).reparent(q["node"], false)
	q["smoke"] = mat
	if z.has("spot"):
		return  # no car burns there
	var car := MeshInstance3D.new()
	car.mesh = RaidBoardDebris.mesh_of(CAR)
	var long := look.car_long * look.metre * BURNING
	var skin := RaidBoardParts.skin(long, OVER - 1, true)
	for key: String in WRECK:
		skin.set_shader_parameter(key, WRECK[key])
	skin.set_shader_parameter(&"fire_color", look.fire)
	skin.set_shader_parameter(&"paint_all", look.burnt)
	car.material_override = skin
	car.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(look.yaw_deg + look.low_turn) + CAR_TURN).scaled(Vector3.ONE * long), Vector3(from.x, 0, from.y) * look.metre)
	(q["node"] as Node).add_child(car)
	q["car"] = car


## How bright (0 to 1) the fire that began at corner `n` burns `far` metres from there.
func lit(n: int, far: float) -> float:
	return clampf((float(_fires[n]["front"]) - far) / 60.0, 0.0, 1.0) if _fires.has(n) else 1.0


func _process(delta: float) -> void:
	if model == null:
		return
	_sweep(delta)


## The units stand at `out` (world x, z, reach): what lies round them is trodden down, and flames before them are low. `low`: seen from the street.
func stand_in(out: PackedVector4Array, low: bool) -> void:
	for q: Dictionary in _fires.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"stands", out)
		(q["smoke"] as ShaderMaterial).set_shader_parameter(&"stands", out)
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"stands", out)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"over", 1.0 if low else 8.0)


## Moves every effect on by `delta` seconds and frees what is gone.
func _sweep(delta: float) -> void:
	for all: Dictionary in [_foams, _fires]:
		for n: int in all.keys():
			var q: Dictionary = all[n]
			var mat: ShaderMaterial = q["mat"]
			q["front"] = float(q["front"]) + delta * look.spread_speed
			mat.set_shader_parameter(&"front", q["front"])
			if q.has("smoke"):
				for m: ShaderMaterial in [q["smoke"], q["scorch"], q["plumes"]]:
					m.set_shader_parameter(&"front", q["front"])
					m.set_shader_parameter(&"out_share", 1.0 - clampf(float(q["left"]) / GONE, 0.0, 1.0))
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
