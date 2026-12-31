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
## Seconds an effect may still have to run when it is shown at once.
const ALL := 1000.0
## An effect comes to a city point when its street is this near (metres): those who stand abreast at its end are in it too.
const THERE := 80.0
## The light that runs with the fire: how long (seconds) a place shines more as it comes, how far ahead of it, and how much.
const RUNNING := 0.55
const RUNNING_EARLY := 0.12
const RUNNING_LIGHT := 1.0
## What a fire that burns low gives of its light at its height.
const REST_LIGHT := 0.6
const CORNER_REACH := 26.0
## Draw order: over the blueprint (1).
const OVER := 3
const SMOKE_OVER := 11
## The burning car shows its side to the camera, turned this much from it.
const CAR_TURN := 0.35
## How high the fire on it is (times that of a hearth), and how much of its height a flame of it has at least.
const CAR_FIRE := 1.15
const CAR_LEAST := 0.5
const BURNING := 2.1
## A flame is this wide (shares of its height), and stands this high on a burning car (shares of its length).
const WIDE := 0.85
const CAR_HIGH := 0.2
## So near to the car (shares of its length) the street before it burns low: it is the car that is seen to burn.
const CAR_SEEN := 0.85
## So far are the flames on a car drawn before it (world units).
const BEFORE_CAR := 8.0
## The smoke up close: so many clouds, that rise so high (shares of `smoke_high`).
const PLUME := preload("res://shaders/raid_board/raid_plume.gdshader")
const PLUME_HIGH := 1.25
const PUFFS := 26
## The smoke of the burning car rises so many of its lengths behind it.
const BEHIND := 0.35
const PYRE_BEHIND := 1.3
const SCORCH := preload("res://shaders/raid_board/raid_scorch.gdshader")
const UNDER := 2
const FOAM_ROWS := 21
const FLAT_ROWS := 2
const HEAD_ROWS := 7
## So many of the small ones sit in threes on the heads: each of a three so big (shares of the head), so far out from its middle; the rest lies at the edges.
const CLUSTER := 9
const CLUSTER_BIG: Array[float] = [0.36, 0.25, 0.17]
const CLUSTER_OUT := 1.14
## They sit so close to one another (1: they only touch).
const TOUCH := 0.8
## Of those that many lie at its foot, the others in the fold where it meets the next head; its open top stays bare.
const AT_FOOT := 0.4
const SMALL_ROWS := 19
## Single bubbles lie out so far beyond its edge (shares of its width).
const STRAYS := Vector2(0.95, 1.6)
## One head in so many is a great one; how big those are and the others (shares of the greatest bubble).
const GREAT_HEADS := 0.42
const GREAT := Vector2(1.0, 1.25)
const LESSER := Vector2(0.42, 0.68)
## A lobe at the edge, round and flat: its shape (long, high, wide) and size, how many of the places for one have one, and how much it goes with the burst.
const SPLASH := Vector3(1.3, 0.2, 1.15)
const SPLASH_BIG := Vector2(0.55, 0.85)
const SPLASHES := 0.8
const SPLASH_ALONG := 0.9
## Fire along a street stands in masses: one hearth in so many is one, a few of them great; how high the others and those are, and how far they stand out
## of line (shares of a hearth's step). So many of its flames are its middle, this near to it, and between them it is low.
const MASSES := 4
## Up close they are so high, one after the other along a street (0: the lowest, below 1: the highest), and between them it is low: the street is seen.
const MASS_STEPS: Array[float] = [0.95, 0.1, 0.55]
const GREAT_MASSES := 0.3
const MASS_SIZES := Vector2(0.6, 0.85)
const MASS_GREAT := 1.35
const MASS_ASIDE := 0.35
## Low flames join them along the middle of the street: how far aside (shares of the foam's width), how high (shares of the least flame).
const BED_ASIDE := 0.75
const BED_HIGH := Vector2(0.55, 1.35)
## The street is burnt, and glows, every so many metres along it.
const CHAR_STEP := 13.0
const MASS_FLAMES := 5
## A flame that is not there up close; between the masses one lick in so many is.
const MAP_ONLY := -1.0
const LICKS := 8
const MASS_NEAR := 0.42
const MASS_HIGH := Vector2(1.2, 0.55)
const LOW_HIGH := Vector2(0.6, 1.1)
## The low flames of a mass stand before its foot: so near, and so far to its sides (shares of a hearth).
const FOOT := Vector2(0.45, 1.5)
## The light of a flashover comes from its middle and so many places along its street, so far apart (metres).
const BOOM_LAMPS := 4
## The last flashover runs from its middle to its edge in so many seconds (raid_flame.gdshader too).
const LAST_RUNS := 0.55
const BOOM_APART := 75.0
## The street's columns rise behind its flames; so many of them are left out; seconds until they are gone when the look at it is over.
const COLUMN_OVER := OVER + 1
const COLUMNS_LESS := 0.1
## They are so thin at the foot and so wide at the top (shares of their height), so far (world units) behind the flames, and so late (seconds).
const COLUMN_WIDE := Vector2(0.09, 0.27)
const COLUMN_BACK := 2.2
const COLUMN_LATE := 0.1
const BLOWS_AWAY := 0.3
const CLEARS := 24
const ROUTE_STEP := 34.0
const ROUTE_NEAR := 260.0
## The flat ones come so much later than the heads that hide them (seconds).
const UNDER_LATER := 0.12
## A flame behind the car (its order before what stands there, world units).
const BEHIND_CAR := 0.01
## The foam on the car itself has burnt so many seconds as that goes up: the car is seen.
const CAR_CLEAR := 0.45
## A column of smoke keeps so many metres from the car's own.
const SMOKE_APART := 40.0
## How much of the skin of molten foam is seen.
const SKIN_DENSE := 0.35
const FOAM_LESS := 0.85
## The flames of the car, in shares of its length: along it, towards the camera, and more than 0 = on top of it, so big; first the bonnet's.
const CAR_SPOTS: Array[Vector3] = [Vector3(-0.32, 0.04, 1.05), Vector3(-0.08, 0.12, 0.42), Vector3(0.1, 0.12, 0.38), Vector3(0.36, 0.02, 0.6), Vector3(-0.2, 0.0, 0.7), Vector3(0.06, -0.06, 0.62), Vector3(-0.36, 0.2, 0.0), Vector3(0.34, 0.22, 0.0)]
## How a wreck wears its paint: burnt, its lamps dead.
const WRECK := {"hot": 1.0, "wear": 1.2, "dim": 0.75, "blink": 1.0}

var look: RaidBoardLookData
var model: RaidBoardModel
## The key of the fire that is no trap's.
const PYRE := -1
## Smaller than this (share of their size on the map) things are seen from the street.
const ON_STREET := 0.65
## Foam leaves a car so much room (shares of its length).
const CAR_ROOM := 0.5
const PYRE_BIG := 1.25
## What stands before it darkens it so much (1 = as a street fire).
const PYRE_DUSK := 0.3
## Our hideout in it: how high its shed and its mast are (metres on the map), and how it is turned to the camera.
const SHED_HIGH := 36.0
const MAST_HIGH := 95.0
## So high on it (shares of the shed) its roof burns.
const ON_ROOF := 0.7
const SHED_TURN := 0.5

var _foams: Dictionary = {}  # corner -> {node, mat, from, road, age: seconds since it burst, burnt: the same of the fire in it, -1 = none, dying}
var _fires: Dictionary = {}  # corner -> {node, mat, from, road, age, dying}
var _stains: Array[Dictionary] = []  # what stays on the street: {node, mat, age, key: corner, of: the kind, when: of its frame}
var _when := 0  # of the frame shown
var _looked := false  # units are looked at from the street
var _smokes := 1.0  # how much of the columns is there
var _parked: Dictionary = {}  # corner -> the car that waits there
var _tug := INF  # seconds since a unit pulled at the foam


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
	_stains.clear()
	_parked.clear()


## Flames, smoke and the burning car are `share` of their size on the map; foam fills its street, so it shrinks less.
func shadow(boxes: PackedVector4Array, ways: PackedVector4Array) -> void:
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"drop_box", boxes)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"drop_way", ways)


func set_bulk(share: float) -> void:
	_bulk = share
	for q: Dictionary in _fires.values():
		for m: ShaderMaterial in [q["mat"], q["smoke"], q["scorch"], q["plumes"], q["columns"], (q["band"] as RaidBoardFireBand).material_override]:
			m.set_shader_parameter(&"bulk", share)
		if q.has("car"):
			(q["car"] as Node3D).scale = Vector3.ONE * look.car_long * look.metre * BURNING * share
		if q.has("hideout"):
			(q["hideout"] as Node3D).scale = Vector3.ONE * share
	for car: Node3D in _parked.values():
		car.visible = share < ON_STREET
		car.scale = Vector3.ONE * look.car_long * look.metre * BURNING * share
	for q in _stains:
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", share)
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", lerpf(1.0, share, FOAM_LESS))


## Shows frame `f`; `jump` with every effect as it is, not as it comes.
func show_frame(f: Dictionary, jump: bool) -> void:
	jump = jump or Settings.reduce_motion
	_when = int(f["round"]) * 1000 + int(f["step"])
	_wipe(f)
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
					if not jump and not Settings.reduce_effects:
						_goes_up(_fires[q], _foams[n])
			_skin(n)
	for n: int in _fires:
		if not fires.has(n) and n != PYRE and not _fires[n]["dying"]:
			_fires[n]["dying"] = true
			(_fires[n]["burnt_street"] as Node).reparent(self, false)  # the street stays black
			_stain(_fires[n]["burnt_street"], _fires[n]["scorch"], n, "fires", ALL)
	_park(f["traps"])
	_keep_clear(f)
	set_bulk(_bulk)
	if jump:
		_sweep(ALL)


## Fire `q` comes to foam `foam`: when it is where that burst, all of it round there goes up at once.
func _goes_up(q: Dictionary, foam: Dictionary) -> void:
	var at: Vector2 = foam["from"]
	q["boom"] = Vector3(at.x, at.y, takes("FIRE", at.distance_to(q["from"])))
	var boom := Vector4(at.x * look.metre, at.y * look.metre, look.boom_wide * look.metre, q["boom"].z)
	for m: ShaderMaterial in [q["mat"], foam["mat"], q["columns"], q["plumes"], (q["band"] as RaidBoardFireBand).material_override]:
		m.set_shader_parameter(&"boom", boom)
	for m: ShaderMaterial in [q["mat"], foam["mat"]]:
		m.set_shader_parameter(&"peak", _peak())
	(q["mat"] as ShaderMaterial).set_shader_parameter(&"blast", look.boom_high)
	q["foam"] = foam["mat"]


## A flashover stands so long at its height, and is so long until it has fallen from it (seconds).
func _peak() -> Vector2:
	return Vector2(look.number(&"PEAK_STANDS"), look.number(&"PEAK_GONE"))


## The flashover that goes up now ends at city point `at` in `wait` seconds: all round there at once, and higher than where it began.
func ends_at(at: Vector2, wait: float) -> void:
	for q: Dictionary in _fires.values():
		if not q.has("boom") or q["dying"]:
			continue
		q["last"] = Vector3(at.x, at.y, float(q["age"]) + wait)
		var last := Vector4(at.x * look.metre, at.y * look.metre, look.number(&"LAST_WIDE") * look.metre, q["last"].z)
		for m: Variant in [q["mat"], q["foam"], (q["band"] as RaidBoardFireBand).material_override]:
			if is_instance_valid(m):
				(m as ShaderMaterial).set_shader_parameter(&"last", last)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"last_blast", look.number(&"LAST_HIGH"))
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"last_holds", look.number(&"LAST_HOLDS"))


## Whether a flashover goes up now, less than `near` metres from city point `p`.
func booms(p: Vector2, near: float) -> bool:
	return _fires.values().any(func(q: Dictionary) -> bool:
		return _bursts(q).any(func(b: Vector3) -> bool: return Vector2(b.x, b.y).distance_to(p) < near and absf(float(q["age"]) - b.z) < _peak().y))


## Where fire `q` goes up at once: city point (x, y), and when (seconds since it began).
func _bursts(q: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for key: String in ["boom", "last"]:
		if q.has(key):
			out.append(q[key])
	return out


## On the map smoke keeps off the units of frame `f` and what is left of the routes near a fire.
func _keep_clear(f: Dictionary) -> void:
	var out := PackedVector3Array()
	for u: Dictionary in f["units"]:
		if not u["out"] and int(u["corner"]) >= 0 and out.size() < CLEARS:
			var at := model.corners[int(u["corner"])]
			out.append(Vector3(at.x, at.y, look.smoke_clear.x) * look.metre)
	for way: Array in f["routes"]:
		var line := model.path(way)
		var left := 0.0
		for k in range(1, line.size()):
			var d := line[k - 1].distance_to(line[k])
			while left <= d:
				var p := line[k - 1].lerp(line[k], left / maxf(d, 0.001))
				if out.size() < CLEARS and _fires.values().any(func(q: Dictionary) -> bool: return Vector2(q["from"]).distance_to(p) < ROUTE_NEAR):
					out.append(Vector3(p.x, p.y, look.smoke_clear.y) * look.metre)
				left += ROUTE_STEP
			left -= d
	out.resize(CLEARS)
	for q: Dictionary in _fires.values():
		(q["smoke"] as ShaderMaterial).set_shader_parameter(&"clear_of", out)


## What stays on the street goes when the raid is shown at an earlier frame, or when it lies under the same again.
func _wipe(f: Dictionary) -> void:
	for q in _stains:
		var again := (f[q["of"]] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == int(q["key"]))
		if again or int(q["when"]) > _when:
			(q["node"] as Node).queue_free()
			q["gone"] = true
	_stains = _stains.filter(func(q: Dictionary) -> bool: return not q.has("gone"))


func _stain(node: Node, mat: ShaderMaterial, key: int, of: String, age: float) -> void:
	mat.set_shader_parameter(&"out_share", 0.0)
	mat.set_shader_parameter(&"front", age)
	_stains.append({"node": node, "mat": mat, "age": age, "key": key, "of": of, "when": _when})


## Foam `n` goes, and leaves its skin on the street: where fire eats it, as that comes by.
func _skin(n: int) -> void:
	var q := _foams[n] as Dictionary
	var road: PackedVector2Array = q["road"]
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	var s := _swarm(flat, SCORCH, road.size(), UNDER)
	for i in road.size():
		var wide := look.foam_wide * lerpf(0.5, 1.05, luck(i * 5 + 1)) * look.metre
		var p := road[i] + Vector2(luck(i + 19) - 0.5, luck(i + 29) - 0.5) * look.foam_wide * 1.5
		var when := takes("FIRE", p.distance_to(q["eater"])) + GONE if q.has("eater") else 0.0
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck(i) * TAU).scaled(Vector3(wide * 1.3, 1.0, wide)), Vector3(p.x * look.metre, 0.22, p.y * look.metre)))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(when, luck(i + 5), 0.0))
	if not q.has("eater"):  # what burnt leaves black
		(s["mat"] as ShaderMaterial).set_shader_parameter(&"tone", look.foam_skin)
	(s["mat"] as ShaderMaterial).set_shader_parameter(&"dense", SKIN_DENSE)
	_stain(s["node"], s["mat"], n, "foams", 0.0)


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
	for i in (model.data["streets"] as Array).size():  # it does not end at a corner: who stands there has it all round
		var s: Dictionary = model.data["streets"][i]
		if area.has(float(s["a"])) == area.has(float(s["b"])):
			continue
		var line := model.course(i).duplicate()  # the course belongs to the city
		if area.has(float(s["b"])):
			line.reverse()
		var gone := 0.0
		for k in range(1, line.size()):
			var d := line[k - 1].distance_to(line[k])
			for n in range(ceili(maxf(gone, 0.01) / step), floori(minf(gone + d, look.number(&"PAST_CORNER")) / step) + 1):
				out.append(line[k - 1].lerp(line[k], (n * step - gone) / maxf(d, 0.001)))
			gone += d
	for n: float in area:
		if not joined.has(n):
			for i in 9:
				out.append(model.corners[int(n)] + Vector2.RIGHT.rotated(i * 2.4) * CORNER_REACH * sqrt(i / 9.0))
	return out


## Seconds after the start until a front that keeps to `course` ((seconds, metres), rising) is `far` metres out; it starts at `speed` metres a
## second and quickens evenly over its first leg, 0 = every leg is even.
static func arrival(course: PackedVector2Array, far: float, speed: float = 0.0) -> float:
	for k in range(1, course.size()):
		var a := course[k - 1]
		var b := course[k]
		if far > b.y and k < course.size() - 1:
			continue
		if k > 1 or speed <= 0.0 or far > b.y:
			return a.x + (far - a.y) * (b.x - a.x) / (b.y - a.y)
		var gain := ((b.y - a.y) - speed * (b.x - a.x)) / pow(b.x - a.x, 2.0)
		return a.x + ((sqrt(maxf(0.0, speed * speed + 4.0 * gain * maxf(0.0, far - a.y))) - speed) / (2.0 * gain) if absf(gain) > 0.01 else (far - a.y) / speed)
	return 0.0


## Seconds a trap of `kind` ("FIRE" or "FOAM") takes from its corner to a place `far` metres off.
func takes(kind: String, far: float) -> float:
	if kind == "FOAM":
		return look.hit_hold + arrival(look.foam_front, far)
	return 0.0 if far <= look.fire_ball else arrival(look.fire_front, far, look.fire_start_speed)


## Seconds since fire reached city point `p` (metres); less than 0: so many still to go; -INF when none comes there.
func fire_at(p: Vector2) -> float:
	return _since(_fires, "FIRE", p)


## The same for foam.
func foam_at(p: Vector2) -> float:
	return _since(_foams, "FOAM", p)


func _since(all: Dictionary, kind: String, p: Vector2) -> float:
	var best := -INF
	for q: Dictionary in all.values():
		if Array(q["road"]).any(func(on: Vector2) -> bool: return on.distance_to(p) <= THERE):
			var when := takes(kind, p.distance_to(q["from"]))
			if q.has("last"):
				var off := p.distance_to(Vector2(q["last"].x, q["last"].y)) / look.number(&"LAST_WIDE")
				if off < 1.0:
					when = minf(when, float(q["last"].z) + LAST_RUNS * off)
			best = maxf(best, float(q["age"]) - when)
	return best


## What has just begun at corner `n` begins in `seconds` only: somebody has to step on it first.
func wait_for(n: int, seconds: float) -> void:
	for all: Dictionary in [_foams, _fires]:
		if all.has(n) and float(all[n]["age"]) < seconds:
			all[n]["age"] = -seconds


## A unit held at city point `p` pulls: the foam round it stretches towards it once and falls back.
func tug(p: Vector2) -> void:
	if Settings.reduce_motion:
		return
	_tug = 0.0
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"pulled", Vector3(p.x, p.y, look.foam_tug.y) * look.metre)


## A number from 0 to 1 that is always the same for `n`.
static func luck(n: int) -> float:
	var v := sin(n * 12.9898) * 43758.5453
	return v - floorf(v)


func _swarm(mesh: Mesh, shader: Shader, count: int, over: int = OVER) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	GlLight.fill(mm, count)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = over
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "mm": mm, "mat": mat, "age": 0.0, "dying": false, "left": GONE}


## Where a small bubble sits on head `on` (aside x and y, up, size): at its `foot`, or in the fold between it and head `next`; `turn` and `along` 0 to 1.
func _froth(on: Vector4, next: Vector4, turn: float, along: float, foot: bool) -> Vector3:
	var middle := Vector3(on.x, on.y, on.z)
	var size := on.w * CLUSTER_OUT
	var way := Vector3(next.x, next.y, next.z) - middle
	var far := way.length()
	if foot or far < 0.01 or far > (on.w + next.w) * CLUSTER_OUT:  # they do not meet
		var out := Vector2.RIGHT.rotated(TAU * turn) * cos(0.2 + along * 0.5)
		return middle + Vector3(out.x, out.y, sin(0.2 + along * 0.5)) * size
	way /= far
	var in_there := clampf((far * far + size * size - pow(next.w * CLUSTER_OUT, 2.0)) / (2.0 * far), -size * 0.95, size * 0.95)
	var over := (Vector3.BACK - way * way.z).normalized() if absf(way.z) < 0.99 else Vector3.RIGHT
	var round_it := over.rotated(way, lerpf(-1.2, 1.2, turn))
	return middle + way * in_there + round_it * sqrt(size * size - in_there * in_there)


func _spill(z: Dictionary, jump: bool) -> Dictionary:
	var ball := RaidBoardDebris.mesh_of(RaidBoardDebris.LUMPS[int(z["at"]) % 3])
	var pts := _points(z["area"], look.foam_step)
	var rows := FOAM_ROWS
	var q := _swarm(ball, FOAM, pts.size() * rows)
	var from := model.corners[int(z["at"])]
	var mat: ShaderMaterial = q["mat"]
	var spots := PackedVector2Array()
	var drawn := sqrt(look.low_bulk) * look.foam_lump  # so large is a head up close, where froth is seen (raid_foam.gdshader)
	var heads: Array[Vector4] = []  # of this point: aside (x, y), up, size
	for i in pts.size() * rows:
		var kind := i % rows
		var side := Vector2(luck(i) - 0.5, luck(i + 991) - 0.5) * 2.0 * look.foam_wide
		var turned := Basis.from_euler(Vector3(luck(i + 7), luck(i + 17), luck(i + 27)) * TAU)
		var most := look.foam_bubble.y
		var r := 0.0
		var up := 0.0
		if kind < FLAT_ROWS:  # a sheet of it that closes the street
			side *= 0.8
			r = most * lerpf(0.55, 0.9, luck(i + 37))
			turned = Basis(Vector3.UP, luck(i + 7) * TAU).scaled(Vector3(1.0, 0.42, 1.0))
		else:  # and heads on heads of it, high in the middle of the street
			side *= 0.85
			var high := 1.0 - pow(side.length() / (look.foam_wide * 1.4), 2.0)
			if kind >= SMALL_ROWS:  # lobes that thin out
				var next := pts[mini(i / rows + 1, pts.size() - 1)] - pts[maxi(i / rows - 1, 0)]
				var out_way := next.normalized().orthogonal() * (1.0 if luck(i + 83) < 0.5 else -1.0)
				out_way = out_way if out_way != Vector2.ZERO else Vector2.RIGHT
				side = out_way * look.foam_wide * lerpf(0.8, 1.05, luck(i + 53))
				out_way = (out_way + (pts[i / rows] - from).normalized() * SPLASH_ALONG).normalized()
				r = most * lerpf(SPLASH_BIG.x, SPLASH_BIG.y, luck(i + 37)) if luck(i + 61) < SPLASHES else 0.01
				turned = Basis(Vector3.UP, atan2(-out_way.y, out_way.x)).scaled_local(SPLASH)
			elif kind < HEAD_ROWS + CLUSTER and kind >= HEAD_ROWS:  # bubbles on bubbles
				var one := (kind - HEAD_ROWS) % CLUSTER_BIG.size()  # a bubble with two smaller ones against it
				var g := i - one
				var on := heads[g % rows % heads.size()]
				var next := heads[(g % rows + 1 + int(luck(g + 91) * (heads.size() - 1))) % heads.size()]
				r = on.w * CLUSTER_BIG[one] * lerpf(0.8, 1.2, luck(i + 37))
				var place := _froth(Vector4(on.x, on.y, on.z, on.w * drawn), Vector4(next.x, next.y, next.z, next.w * drawn), luck(g + 83), luck(g + 53), luck(g + 59) < AT_FOOT)
				if one > 0:
					place += Vector3.RIGHT.rotated(Vector3.BACK, TAU * luck(i + 97)).rotated(Vector3.UP, luck(i + 101) - 0.5) * on.w * drawn * (CLUSTER_BIG[0] + CLUSTER_BIG[one]) * TOUCH
				side = Vector2(place.x, place.y)
				up = place.z
			elif kind >= HEAD_ROWS:  # small ones out at its edges
				r = lerpf(look.foam_bubble.x, most * 0.4, pow(luck(i + 37), 1.7))
				side = Vector2.RIGHT.rotated(TAU * luck(i + 83)) * look.foam_wide * lerpf(STRAYS.x, STRAYS.y, luck(i + 53))
			else:
				var size := GREAT if luck(i + 47) < GREAT_HEADS else LESSER
				r = most * lerpf(size.x, size.y, luck(i + 37))
				up = most * high * 0.24
				if kind == FLAT_ROWS:
					heads.clear()
				heads.append(Vector4(side.x, side.y, up, r))
		var p := pts[i / rows] + side
		spots.append(p)
		(q["mm"] as MultiMesh).set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * r * look.metre), Vector3(p.x, up, p.y) * look.metre))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(takes("FOAM", p.distance_to(from)) + (UNDER_LATER if kind < FLAT_ROWS else 0.0), luck(i + 5), 0.0, -1.0 if kind < FLAT_ROWS else 1.0))
	q["spots"] = spots
	q["from"] = from
	q["road"] = pts
	q["burnt"] = -1.0
	mat.set_shader_parameter(&"tone", look.foam_body)
	mat.set_shader_parameter(&"fire_color", look.fire)
	mat.set_shader_parameter(&"burst", Vector3(from.x, from.y, look.foam_crown_wide) * look.metre)
	mat.set_shader_parameter(&"metre", look.metre)
	mat.set_shader_parameter(&"crown", look.foam_crown * look.metre)
	mat.set_shader_parameter(&"shut", look.foam_shut + Vector2.ONE * look.hit_hold)
	mat.set_shader_parameter(&"hollow", look.foam_hollow)
	mat.set_shader_parameter(&"knee", look.foam_knee)
	mat.set_shader_parameter(&"lump", look.foam_lump)
	mat.set_shader_parameter(&"glow_far", look.fire_glow)
	if jump:
		q["age"] = ALL
	return q


## The fire that began at `from` runs through foam `q`.
func _burn(q: Dictionary, from: Vector2) -> void:
	var spots: PackedVector2Array = q["spots"]
	var last := 0.0
	for i in spots.size():
		var far := spots[i].distance_to(from)
		last = maxf(last, takes("FIRE", far))
		(q["mm"] as MultiMesh).set_instance_custom_data(i, Color(takes("FOAM", spots[i].distance_to(q["from"])), luck(i + 5), takes("FIRE", far) - (CAR_CLEAR if far < look.car_long * 0.5 else 0.0), (1.0 + far) * (-1.0 if i % FOAM_ROWS < FLAT_ROWS else 1.0)))
	q["burnt"] = 0.0
	q["eater"] = from
	q["left"] = last + GONE * 4.0


func _light_up(z: Dictionary, jump: bool) -> Dictionary:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var from: Vector2 = z["spot"] if z.has("spot") else model.corners[int(z["at"])]
	var hearths := PackedVector2Array([from])
	hearths.append_array(z["spots"] if z.has("spots") else _points(z["area"], look.hearth_step))
	if not z.has("spot"):
		for n in range(1, hearths.size()):
			var on := hearths[mini(n + 1, hearths.size() - 1)] - hearths[n - 1 if n > 1 else 1]
			hearths[n] += (on.normalized() if on.length() < look.hearth_step * 2.5 else Vector2.ZERO) * (luck(n + 41) - 0.5) * 2.0 * MASS_ASIDE * look.hearth_step
	var each := look.hearth_flames
	var small := _points(z["area"], look.flame_step)
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var toward := Vector2(-cos(yaw), sin(yaw))  # the camera
	var long := look.car_long * BURNING
	var list: Array[Array] = []  # [how near the camera, where it stands on the street, height above it, size, custom data]
	for i in hearths.size() * each:
		var n := i / each
		var big := (1.9 if z.has("spot") else CAR_FIRE) if n == 0 else lerpf(0.6, 1.3, luck(n * 7 + 3))
		var out := sqrt(luck(i + 11))
		var p := hearths[n] + (Vector2.ZERO if n == 0 else Vector2(luck(n + 41) - 0.5, luck(n + 97) - 0.5) * look.foam_wide * 1.6)
		p += Vector2.RIGHT.rotated(TAU * i / each + luck(i)) * out * look.hearth_wide * big * (0.7 if n == 0 else 1.0)
		var h := lerpf(look.flame_high.x, look.flame_high.y, 1.0 - out) * big * look.metre * (PYRE_BIG if z.has("spot") else 1.0)
		if n > 0 and not z.has("spot"):
			var k := i % each
			var mass := _massive(n) and k < MASS_FLAMES
			p = hearths[n] + Vector2.RIGHT.rotated(TAU * k / each + luck(i)) * out * look.hearth_wide * (MASS_NEAR * (0.4 + 0.3 * k) if mass else 1.5)
			if _massive(n) and not mass:
				p = hearths[n] + (toward * FOOT.x + toward.orthogonal() * ((k - MASS_FLAMES + luck(i)) / (each - MASS_FLAMES) - 0.5) * FOOT.y) * look.hearth_wide
			h = look.metre * (look.flame_high.y * lerpf(MASS_HIGH.x, MASS_HIGH.y, float(k) / MASS_FLAMES) * (MASS_GREAT if luck(n * 5 + 2) < GREAT_MASSES else lerpf(MASS_SIZES.x, MASS_SIZES.y, luck(n * 7 + 3))) if mass else look.flame_high.x * lerpf(LOW_HIGH.x, LOW_HIGH.y, luck(i + 13)))
		var foot := 0.3
		if n == 0 and not z.has("spot"):  # out of the car itself, and before it
			p = from + _on_car(i, toward) * long
			h = maxf(h, look.flame_high.y * CAR_LEAST * look.metre)
			foot = 0.3 if CAR_SPOTS[i % CAR_SPOTS.size()].z <= 0.0 else long * CAR_HIGH * look.metre
			h *= CAR_SPOTS[i % CAR_SPOTS.size()].z if CAR_SPOTS[i % CAR_SPOTS.size()].z > 0.0 else 0.4
		elif n == 0 and i % 3 > 0:  # out of the roof of what burns
			foot = SHED_HIGH * ON_ROOF * _bulk * look.metre
		var far := p.distance_to(from)
		var when := maxf(takes("FIRE", far), 0.0 if z.has("spot") else look.car_catch)  # the bonnet burns first
		var order := 0.0
		if n == 0:
			when = 0.0 if i == 0 or z.has("spot") else look.car_catch
			order = BEHIND_CAR if not z.has("spot") and CAR_SPOTS[i % CAR_SPOTS.size()].y < 0.0 else BEFORE_CAR
		list.append([p.dot(toward), p, foot, h, Color(when, luck(i + 5) * 0.5, order, 2.0 if n == 0 or z.has("spot") else (_kind(n, i % each) if far > long * CAR_SEEN or (p - from).dot(toward) < 0.0 else (1.0 if i % 5 == 0 else MAP_ONLY)))])
	for i in small.size():  # and licks of it between them
		var p := small[i] + Vector2(luck(i + 611) - 0.5, luck(i + 311) - 0.5) * 2.2 * look.foam_wide
		var h := look.flame_high.x * lerpf(0.5, 1.15, pow(luck(i + 71), 2.0)) * look.metre
		if i % 3 > 0:
			p = small[i] + Vector2(luck(i + 611) - 0.5, luck(i + 311) - 0.5) * BED_ASIDE * look.foam_wide
			h = look.flame_high.x * lerpf(BED_HIGH.x, BED_HIGH.y, luck(i / 7 + 71) * 0.7 + luck(i + 71) * 0.3) * look.metre
		list.append([p.dot(toward), p, 0.3, h, Color(maxf(takes("FIRE", p.distance_to(from)), look.car_catch), luck(i + 5) * 0.34, 0.0, 1.0 if i % LICKS == 0 and (z.has("spot") or p.distance_to(from) > long * CAR_SEEN) else MAP_ONLY)])
	list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))  # the nearer over the farther: one bed
	var q := _swarm(card, FLAME, list.size(), OVER + 2)
	var mm: MultiMesh = q["mm"]
	for i in list.size():
		var p: Vector2 = list[i][1]
		var h: float = list[i][3]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * WIDE, h, 1.0)), Vector3(p.x * look.metre, list[i][2], p.y * look.metre)))
		mm.set_instance_custom_data(i, list[i][4])
	var mat: ShaderMaterial = q["mat"]
	mat.set_shader_parameter(&"near_size", look.flame_close)
	if not z.has("spot"):
		mat.set_shader_parameter(&"near_high", Vector3(look.number(&"FLAME_SMALL"), look.number(&"FLAME_MIDDLE"), look.number(&"FLAME_GREAT")) * look.metre)
	mat.set_shader_parameter(&"flare", look.flare_seconds)
	mat.set_shader_parameter(&"flare_low", look.flare_low)
	mat.set_shader_parameter(&"flare_rest", look.flare_rest)
	if z.has("spot"):
		mat.set_shader_parameter(&"car_flare", Vector2(1.0, look.car_flare.y))
		mat.set_shader_parameter(&"dusks", PYRE_DUSK)
	else:
		mat.set_shader_parameter(&"car_flare", look.car_flare)
		mat.set_shader_parameter(&"car", Vector3(from.x * look.metre, from.y * look.metre, 1.0))
	q["from"] = from
	q["road"] = hearths
	_scorch(q, hearths if z.has("spot") else _points(z["area"], CHAR_STEP), from)
	_smoke(q, z, from)
	q["band"] = RaidBoardFireBand.new(look, [] as Array[PackedVector2Array] if z.has("spot") else RaidBoardFireBand.lines_of(model, z["area"], look.number(&"PAST_CORNER")), from, func(far: float) -> float: return takes("FIRE", far))
	(q["node"] as Node).add_child(q["band"])
	if jump:
		q["age"] = ALL
	return q


## Whether fire stands high at hearth `n` of a street.
func _massive(n: int) -> bool:
	return n % MASSES == 1


## What flame `k` of hearth `n` is up close (raid_flame.gdshader): one great body of fire to a mass and two beside it, small ones before their feet; the
## others are there on the map only.
func _kind(n: int, k: int) -> float:
	if _massive(n):
		return 3.0 + MASS_STEPS[n / MASSES % MASS_STEPS.size()] if k == 0 else (2.0 if k < 3 else (1.0 if k >= MASS_FLAMES else MAP_ONLY))
	return 1.0 if k < 3 else MAP_ONLY


## Where on or by the car its flame `i` stands, in shares of its length; `toward` = to the camera.
func _on_car(i: int, toward: Vector2) -> Vector2:
	var at := CAR_SPOTS[i % CAR_SPOTS.size()]
	return toward.rotated(-CAR_TURN) * at.y + toward.orthogonal().rotated(-CAR_TURN) * at.x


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
		_fires[PYRE]["age"] = -look.pyre_wait  # it flares up when the camera is there
		set_bulk(_bulk)


## The street is burnt black under every one of `hearths`.
func _scorch(q: Dictionary, hearths: PackedVector2Array, from: Vector2) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	var s := _swarm(flat, SCORCH, hearths.size(), UNDER)
	for i in hearths.size():
		var wide := look.hearth_wide * lerpf(1.5, 2.4, luck(i * 7 + 3)) * look.metre
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck(i) * TAU).scaled(Vector3(wide * 1.3, 1.0, wide)), Vector3(hearths[i].x * look.metre, 0.25, hearths[i].y * look.metre)))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(takes("FIRE", hearths[i].distance_to(from)), luck(i + 5), 0.0))
	(s["mat"] as ShaderMaterial).set_shader_parameter(&"embers", 1.0)
	(s["node"] as Node).reparent(q["node"], false)
	q["scorch"] = s["mat"]
	q["burnt_street"] = s["node"]
	var under := _swarm(flat, SCORCH, RaidBoardStage.SPOTS, UNDER)
	(under["mm"] as MultiMesh).visible_instance_count = 0
	(under["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", 0.0)  # they come as big as they are
	(under["node"] as Node).reparent(q["node"], false)
	q["under"] = under


## What burns at the corner, and the smoke over all of fire `q`: over all of it on the map, one column over what burns there up close.
func _smoke(q: Dictionary, z: Dictionary, from: Vector2) -> void:
	var pts := _points(z["area"], look.smoke_step)
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var foot := from + Vector2(cos(yaw), -sin(yaw)) * look.car_long * (PYRE_BEHIND if z.has("spot") else BEHIND)  # behind the car: it burns before its smoke
	var s := _swarm(RaidBoardDebris.mesh_of(RaidBoardDebris.LUMPS[1]), SMOKE, pts.size(), SMOKE_OVER)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var plumes := _swarm(card, PLUME, PUFFS, SMOKE_OVER)
	var at_once := 0.0 if z.has("spot") else look.car_catch  # the fire first, then its smoke
	for n in PUFFS:
		(plumes["mm"] as MultiMesh).set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(foot.x, 5.0, foot.y) * look.metre))
		(plumes["mm"] as MultiMesh).set_instance_custom_data(n, Color(at_once, luck(n + 17), float(n) / PUFFS, look.smoke_high * look.metre * PLUME_HIGH))
	(plumes["mat"] as ShaderMaterial).set_shader_parameter(&"tone", look.smoke_color)
	(plumes["node"] as Node).reparent(q["node"], false)
	q["plumes"] = plumes["mat"]
	q["columns"] = _columns(q, from)
	for i in pts.size():
		var far := pts[i].distance_to(from)
		var share := lerpf(1.0, 0.55, clampf(far / look.jam_queue, 0.0, 1.0))
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(pts[i].x + (luck(i + 3) - 0.5) * look.foam_wide, 4.0, pts[i].y) * look.metre))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(takes("FIRE", far), luck(i + 5), look.smoke_high * look.metre * share, look.smoke_big * look.metre * share))
	var mat: ShaderMaterial = s["mat"]
	mat.set_shader_parameter(&"tone", look.smoke_color)
	mat.set_shader_parameter(&"fire_color", look.fire)
	(s["node"] as Node).reparent(q["node"], false)
	q["smoke"] = mat
	if z.has("spot"):
		return  # no car burns there
	var car := _car(from, true)
	(q["node"] as Node).add_child(car)
	q["car"] = car


## The car of a CAR FIRE, at city point `from`: it stands there before it burns, too.
func _car(from: Vector2, burns: bool) -> MeshInstance3D:
	var car := MeshInstance3D.new()
	car.mesh = RaidBoardDebris.mesh_of(CAR)
	var long := look.car_long * look.metre * BURNING
	var skin := RaidBoardParts.skin(long, OVER - 1, true)
	if burns:
		for key: String in WRECK:
			skin.set_shader_parameter(key, WRECK[key])
		skin.set_shader_parameter(&"fire_color", look.fire)
		skin.set_shader_parameter(&"paint_all", look.burnt)
	car.material_override = skin
	car.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(look.yaw_deg + look.low_turn) + CAR_TURN).scaled(Vector3.ONE * long), Vector3(from.x, 0, from.y) * look.metre)
	return car


## Up close the car of every CAR FIRE that lies in wait stands on its corner: what will burn is seen before it does.
func _park(traps: Array) -> void:
	var there := {}
	for t: Dictionary in traps:
		if t["kind"] == "FIRE":
			there[int(t["corner"])] = true
	for n: int in _parked.keys():
		if not there.has(n):
			(_parked[n] as Node).queue_free()
			_parked.erase(n)
	for n: int in there:
		if not _parked.has(n):
			_parked[n] = _car(model.corners[n], false)
			add_child(_parked[n])


## Columns of smoke over the street that fire `q` runs along, behind its flames.
func _columns(q: Dictionary, from: Vector2) -> ShaderMaterial:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var behind := Vector2(cos(yaw), -sin(yaw)) * look.foam_wide * 0.15
	var feet := PackedVector2Array()
	var road: PackedVector2Array = q["road"]
	for i in range(1, road.size()):
		if road[i].distance_to(from) > SMOKE_APART and _massive(i) and luck(i + 67) > COLUMNS_LESS and (feet.is_empty() or feet[-1].distance_to(road[i]) > look.hearth_step * look.street_smoke.x * 0.75):
			feet.append(road[i] + behind)
	var each := int(look.street_smoke.z)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var s := _swarm(card, PLUME, feet.size() * each, COLUMN_OVER)
	for i in feet.size() * each:
		var foot := feet[i / each]
		var high := look.smoke_high * look.metre * PLUME_HIGH * look.street_smoke.y * lerpf(0.7, 1.2, luck(i / each + 3))
		(s["mm"] as MultiMesh).set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(foot.x, 5.0, foot.y) * look.metre))
		(s["mm"] as MultiMesh).set_instance_custom_data(i, Color(takes("FIRE", foot.distance_to(from)) + COLUMN_LATE, luck(i + 17), (float(i % each) + luck(i / each)) / each, high))
	var mat: ShaderMaterial = s["mat"]
	mat.set_shader_parameter(&"tone", look.smoke_color)
	mat.set_shader_parameter(&"thins", Vector2(look.flare_seconds.x, look.flare_seconds.z))
	mat.set_shader_parameter(&"wide", COLUMN_WIDE.y)
	mat.set_shader_parameter(&"thin", COLUMN_WIDE.x)
	mat.set_shader_parameter(&"back", COLUMN_BACK)
	mat.set_shader_parameter(&"lean", 0.8)
	mat.set_shader_parameter(&"tip", look.smoke_tip * look.metre)
	(s["node"] as Node).reparent(q["node"], false)
	return mat


## How bright (0 to 1) the fire that began at corner `n` burns `far` metres from there.
func lit(n: int, far: float) -> float:
	return _shines(float(_fires[n]["age"]) - takes("FIRE", far)) if _fires.has(n) else 1.0


## How bright a fire is `since` seconds after it came.
func _shines(since: float) -> float:
	return smoothstep(0.0, 0.14, since) * lerpf(1.0, REST_LIGHT, smoothstep(look.flare_seconds.x, look.flare_seconds.z, since))


## Where the running front of any fire is now, as a light: city point (x, y) and strength (0 to 1), `most` of them, the brightest first.
func running(most: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for q: Dictionary in _fires.values():
		var from: Vector2 = q["from"]
		for b in _bursts(q):  # its whole street at once
			var gone := float(q["age"]) - b.z
			var mid := Vector2(b.x, b.y)
			var left := look.boom_light * (1.0 - smoothstep(_peak().x, _peak().y, gone)) if gone >= 0.0 else 0.0
			if left > 0.0:
				out.append(Vector3(mid.x, mid.y, left))
				for i in BOOM_LAMPS:
					var there := mid + Vector2.RIGHT.rotated(TAU * i / BOOM_LAMPS) * BOOM_APART
					out.append(Vector3(there.x, there.y, left * 0.9))
		for p: Vector2 in q["road"]:
			var since := float(q["age"]) - takes("FIRE", p.distance_to(from))
			if since > -RUNNING_EARLY and since < RUNNING:
				out.append(Vector3(p.x, p.y, RUNNING_LIGHT * (smoothstep(-RUNNING_EARLY, 0.0, since) if since < 0.0 else 1.0 - smoothstep(0.0, RUNNING, since))))
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	return out.slice(0, most)


func _process(delta: float) -> void:
	if model == null:
		return
	_sweep(delta)


## The units stand at `out` (world x, z, reach): what lies round them is trodden down, and flames before them are low. `low`: seen from the street.
func stand_in(out: PackedVector4Array, low: bool) -> void:
	if low and not _looked:
		_smokes = 1.0
	_looked = low
	for q: Dictionary in _fires.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"stands", out)
		(q["smoke"] as ShaderMaterial).set_shader_parameter(&"stands", out)
		for m: ShaderMaterial in ([q["columns"]] + ([q["plumes"]] if q.has("car") else [])) if low else []:  # what blows away keeps its place
			m.set_shader_parameter(&"stands", out)
		var mm: MultiMesh = q["under"]["mm"]
		var here := 0
		for s in out:  # and the street under them is black
			var p := Vector2(s.x, s.y) / look.metre
			if s.z > 0.0 and fire_at(p) != -INF:
				var wide := s.z * look.char_wide
				mm.set_instance_transform(here, Transform3D(Basis.from_scale(Vector3(wide * 1.2, 1.0, wide)), Vector3(s.x, 0.27, s.y)))
				mm.set_instance_custom_data(here, Color(takes("FIRE", p.distance_to(q["from"])), luck(here + 5), 0.0))
				here += 1
		mm.visible_instance_count = here
	var with_cars := _with_cars(out) if low else out
	for q: Dictionary in _foams.values():
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"stands", with_cars)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"over", 1.0 if low else 8.0)


## `out` and the cars of CAR FIREs, waiting or burning, as far as there is room: foam does not bury them either.
func _with_cars(out: PackedVector4Array) -> PackedVector4Array:
	var all := out.duplicate()
	var cars: Array = _parked.values()
	for q: Dictionary in _fires.values():
		if q.has("car"):
			cars.append(q["car"])
	var free := 0
	for car: Node3D in cars:
		while free < all.size() and all[free].z > 0.0:
			free += 1
		if free < all.size():
			all[free] = Vector4(car.position.x, car.position.z, look.car_long * look.metre * BURNING * _bulk * CAR_ROOM, 0.0)
	return all


## Moves every effect on by `delta` seconds and frees what is gone.
func _sweep(delta: float) -> void:
	for q in _stains:
		q["age"] = float(q["age"]) + delta
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"front", q["age"])
	_smokes = 1.0 if _looked else move_toward(_smokes, 0.0, delta / BLOWS_AWAY)
	for q: Dictionary in _fires.values():
		for m: ShaderMaterial in [q["plumes"], q["columns"]]:
			m.set_shader_parameter(&"stays", _smokes)
	_tug += delta
	var pull := look.foam_tug.x * sin(clampf(_tug / look.foam_tug.z, 0.0, 1.0) * PI)
	for all: Dictionary in [_foams, _fires]:
		for n: int in all.keys():
			var q: Dictionary = all[n]
			var mat: ShaderMaterial = q["mat"]
			q["age"] = float(q["age"]) + delta
			mat.set_shader_parameter(&"front", q["age"])
			if all == _foams:
				mat.set_shader_parameter(&"pull", pull)
			if q.has("smoke"):
				for m: ShaderMaterial in [q["smoke"], q["plumes"], q["columns"], q["under"]["mat"], (q["band"] as RaidBoardFireBand).material_override] + ([] if q["dying"] else [q["scorch"]]):
					m.set_shader_parameter(&"front", q["age"])
					m.set_shader_parameter(&"out_share", 1.0 - clampf(float(q["left"]) / GONE, 0.0, 1.0))
			if q.get("burnt", -1.0) >= 0.0:
				q["burnt"] = float(q["burnt"]) + delta
				mat.set_shader_parameter(&"burnt", q["burnt"])
			if q["dying"]:
				q["left"] = float(q["left"]) - delta
				if q.get("burnt", -1.0) < 0.0:
					mat.set_shader_parameter(&"melt" if all == _foams else &"out_share", 1.0 - clampf(float(q["left"]) / GONE, 0.0, 1.0))
				if float(q["left"]) <= 0.0:
					(q["node"] as Node).queue_free()
					all.erase(n)
