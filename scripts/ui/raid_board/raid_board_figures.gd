class_name RaidBoardFigures
extends Node3D
## The units as models, for when the camera is close: Solace's machines in worn ivory plate, after
## docs/art_reference/raid/gemini_target/units.jpg. Each wears its map symbol as a red light built into its armour, and goes the way it
## faces. Built by tools/art_pipeline/raid/build_raid_units.py, a trooper 1 high, in parts that RaidBoardRig hangs on each other: they walk by
## RaidBoardPoses and act by RaidBoardActs. View only: the marks say who stands where.

## Who stands at city point `at` heaves at what holds it.
signal pulled(at: Vector2)

const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const INK := preload("res://shaders/raid_board/raid_body_ink.gdshader")
const POOL := preload("res://shaders/raid_board/raid_pool.gdshader")
## A model is drawn this far (world units) towards the camera: the roofs before it do not hide it.
const IN_FRONT := 60.0
## How high the roadway lies (metres), and what of it each kind stands on (half its width and length, in heights).
const ROAD := 1.4
const FEET := {"TROOPER": Vector2(0.34, 0.26), "SCOUT": Vector2(0.6, 0.52), "BIKE": Vector2(0.2, 0.66), "TRUCK": Vector2(0.48, 0.94), "COMMANDER": Vector2(0.72, 0.66)}
## The middle of a unit that is in the air; how far digits fly from one that slides (of the usual).
const MIDDLE := Vector3(0.0, 0.4, 0.0)
const FALLS_FAR := 0.6
## Digits that fall in a ring fly at most so far (own heights of the unit).
const RING_FAR := 2.0
const MODELS := {
	"SCOUT": preload("res://assets/raid/units/scout.glb"),
	"TROOPER": preload("res://assets/raid/units/trooper.glb"),
	"BIKE": preload("res://assets/raid/units/bike.glb"),
	"TRUCK": preload("res://assets/raid/units/truck.glb"),
	"COMMANDER": preload("res://assets/raid/units/commander.glb"),
}
## How much of a model the foam hides (share of its height).
## No two of them walk in step (radians of the gait).
## Who stands keeps so much of the way it looked: from so high up a leg that is further off goes behind the body.
## A scout that stands is square to us but for this share of what it was off: on the slant one leg points straight away from us, up into the air.
const SQUARE := 0.3
## Under a container a unit is pressed so much wider, and is seen for so many seconds as it lands.
const SPREAD := 1.25
const UNDER_FOR := 0.36
const STAND_TURN := 0.12
## And stands half turned, one this way, one that.
const STAND_ASIDE := 0.42
const WALK_TURN := 0.5
const LOOK_APART := 0.8
const OUT_OF_STEP := 2.09
const SUNK := 0.16
## How far before the middle of a unit (its heights) what is told under it is clear of its feet.
const CLEAR := {"SCOUT": 0.82, "TROOPER": 0.3, "BIKE": 0.6, "TRUCK": 0.9, "COMMANDER": 0.85}
const SUNK_LOW := 0.21
## The foam climbs its legs in so many seconds from when it is caught.
const SINKS := Vector2(0.05, 0.7)
const ORDER := 6
## Where flames cling to a unit (shares of its height).
const BURNS: Array[Vector3] = [Vector3(0.2, 0.04, 0.2), Vector3(-0.22, 0.02, 0.2), Vector3(-0.2, 0.3, 0.2), Vector3(-0.26, 0.56, 0.15), Vector3(-0.29, 0.88, 0.0), Vector3(-0.02, 0.5, -0.1)]
## So much larger than `BURN_SIZE` is each: it climbs one leg to one shoulder, and one stands behind its back. Every other unit burns on its other side.
const BURNS_BIG: Array[float] = [0.7, 0.95, 1.0, 1.15, 1.5, 2.3]
const BEHIND_IT := 0.01
## They are drawn so far before it (world units), and are so wide and high (its heights).
const BURNS_BEFORE := 1.2
const BURN_SIZE := Vector2(0.24, 0.36)
## A low machine has them lower.
## Foam comes up to the hips of these; round the others it stays low, or it would bury them.
## How high the foam clings to each (numbers in raid_shots/hold.tres).
const CLINGS := {"SCOUT": &"CLINGS_SCOUT", "TRUCK": &"CLINGS_TRUCK", "BIKE": &"CLINGS_BIKE"}
const TALL: Array[String] = ["TROOPER", "COMMANDER"]
const BURNS_AT := {"SCOUT": 0.3, "BIKE": 0.6, "TROOPER": 0.7}
## How far a model leans back to the camera (0 upright, 1 flat to it); its light leans the rest.
const LEAN := 0.5
## Seconds a trap's hit takes to pass, and to get going or stop.
const HIT := 0.45
const START := 0.12
## Radians a second it turns; which way (from straight at the camera) one faces that has not gone anywhere yet.
const TURN := 9.0
## Those of a kind this near to each other (metres) stand together.
const TOGETHER := 150.0
const UNDER_BOX := 4
## Who lies there pressed flat is seen so long before the digits fly (seconds).
const SEEN_FOR := 0.2
const AT_REST := 0.6
## Seconds an act takes to have a unit, or to leave it to itself.
const ACT_TAKES := 0.12
## So fast it comes into what a part asks of it, and out again (a second); what a trooper does that nobody asks anything of.
const PLAYS_FAST := 20.0
const SHOP_FAST := 3.0
## So much of the light of a shop is the night's own on a machine in a BLACKOUT.
const CARRIES := "CARRIES"
const WATCHES := "WATCHES"
## How far (radians) a unit turns to a danger at most, and how near (its own heights) one is that is under its own foot.
const FACE_MOST := 1.2
const UNDERFOOT := 1.2
## The soot on a unit that has burnt (its colours: look.soot, look.soot_stain): how much of it, and seconds until it is all there; how high its smoke is (heights).
const SOOT_WEAR := 0.85
const WEAR := 0.5
const SOOT_SECONDS := 0.7
## How hard (0 to 1) a container strikes who is beside it.
const PRESSED := 0.6
const FUMES := 11
## Not before the fire round it has fallen (seconds): against high flames it is only dark spots.
const FUMES_AFTER := 2.4
const FUME_HIGH := 1.7
const FUME_WIDE := 0.17
const FUME_BULK := 0.7
## It rises behind what burns: its symbol stays in sight.
const FUME_FROM := Vector2(0.75, -0.6)

## Units whose wreck stands there once a container is on them: nothing of the figure is seen under it.
var blows: RaidBoardBlows  # what blows leave on them
var wrecks: Array[int] = []
## Who is caught half under a container that comes down and is seen there until it goes to pieces: id -> {at: where its feet are (city metres), high: over the
## road (own heights), basis: how it lies, flat: what is left of its height; first: the same as it is when it is struck, falls: from when to when (seconds
## after that) it comes from the one to the other, hit: the way (world) of the blow then, struck: where, from its feet (own heights)}. Its lamps blink.
var pins: Dictionary = {}
## The digits of those under a container fly so many seconds after it is down.
var pressed_for := 0.0
var look: RaidBoardLookData
## The highways over the streets (city metres).
var decks: Array[PackedVector2Array] = []
## The camera's basis: models face it.
var facing := Basis.IDENTITY
## 0 on the map, 1 down in the street: there they stand upright on the road.
var low := 0.0
## The street lamps (city metres): the nearest one lights a unit.
var lamps: PackedVector2Array = []
var _bodies: Dictionary = {}  # unit id -> Node3D: its parts under "Model", its beam and its pool of light
var _states: Dictionary = {}  # unit id -> RaidBoardPoses state, plus at (metres), yaw (0 = at the camera), mat, rest; its act: name, since (seconds from the blow), from (the pose it began in), pose (now), to (the danger), lead, held, soot (0 to 1), new
## Where the digits of a unit that breaks up go.
var bits: RaidBoardBits
## Units a hit is about to reach, or has: id -> {after: seconds until then, by: the piece, white: seconds it stays white}.
## A torch lights up whom it falls on so far from it (share of its reach) and so far aside (radians).
const SHONE_FAR := 0.7
const SHONE_WIDE := 0.3
## Where torches shine now: world x, z and the way, each.
var strike := Vector4.ZERO  # the light of a hit (RaidBoardStage.strike)
var strike_color := Palette.NO_TINT
## Tells for a city point how much (0 to 1) the foam and the soot of a fire are on who stands there (RaidBoardEffects.touch).
var touched: Callable
var fires := PackedVector4Array()  # what burns near them, as the street has it (RaidBoardStage.set_light)
var torches: PackedVector4Array = []
var knocks: Dictionary = {}
## A light in the street that falls on all of them: world x, y, z, how far it reaches (0: none), and its colour. Whoever sets it takes it away.
var glow_at := Vector4.ZERO
var glow_color := Palette.CLEAR
var _glowed := false
var _pinned: Array[Dictionary] = []  # {body, id, kind, tint, mat, t: seconds until it goes to pieces}
var _breaking: Array[Dictionary] = []  # {body, mat, rest, age}
var _surfaces: Dictionary = {}  # [kind, how many] -> the spots its digits come from
var _pool: ArrayMesh
var _t := 0.0
## What a model is of its size on the map: smaller down in the street.
var bulk := 1.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	blows = RaidBoardBlows.new(p_look)
	name = "Figures"


func clear() -> void:
	for b: Node in _bodies.values():
		b.queue_free()
	for q in _breaking:
		(q["body"] as Node).queue_free()
	_breaking.clear()
	_unpin()
	_bodies.clear()
	_states.clear()
	knocks.clear()


## What `of` says of city point `at`, asked again only when unit `st` stands elsewhere.
func _where(st: Dictionary, key: String, at: Vector2, of: Callable) -> Vector4:
	var last: Array = st.get(key, [])
	if last.is_empty() or last[0] != at:
		last = [at, of.call(at)]
		st[key] = last
	return last[1]


## The stretch of highway nearest to city point `p` (world x, z of its two ends), all 0 when none is near.
func _deck_by(p: Vector2) -> Vector4:
	var most := look.deck_half + look.body_high
	var out := Vector4.ZERO
	for line in decks:
		for k in line.size() - 1:
			var far := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p)
			if far < most:
				most = far
				out = Vector4(line[k].x, line[k].y, line[k + 1].x, line[k + 1].y) * look.metre
	return out


## A hit by piece `by` that comes from city point `from` reaches unit `id` in `after` seconds: until then it stands as it did, or sees it come.
func knock(id: int, after: float, by: String, from: Vector2 = Vector2.INF) -> void:
	knocks[id] = {"after": after, "by": by, "white": look.hit_hold, "from": from}


## How long after its blow the first unit that is struck comes to rest (seconds); `otherwise` when no act of its own says so.
func settles(otherwise: float) -> float:
	var first := -1
	for id: int in knocks:
		var sooner := first < 0 or float(knocks[id]["after"]) < float(knocks[first]["after"])
		if sooner or float(knocks[id]["after"]) == float(knocks[first]["after"]) and id < first:
			first = id
	if first < 0 or Settings.reduce_motion or not _states.has(first):
		return otherwise
	return RaidBoardActs.settles(RaidBoardActs.named(_states[first]["kind"], knocks[first]["by"], _rank(first)), first, otherwise)


## How far down the picture (city metres) from where unit `id` stands its feet end: what is told under it goes there.
func below(id: int) -> float:
	return float(CLEAR.get(_states[id]["kind"], 0.4)) * look.body_high * bulk * facing.z.y if _states.has(id) else 0.0


## The muzzle of a trooper's rifle, in heights from its shoulder joint (tools/art_pipeline/raid/build_raid_units.py, `gun`).
const MUZZLE := Vector3(0.45, -0.17, 0.52)


## Where (world) the muzzle of trooper `id` is as it stands now; Vector3.INF when it has none.
func muzzle(id: int) -> Vector3:
	if not _bodies.has(id) or _states[id]["kind"] != "TROOPER":
		return Vector3.INF
	return (_bodies[id].get_node("Model/arm") as Node3D).global_transform * MUZZLE


## The ankle (world) of foot `i` of unit `id` as it stands now (as in RaidBoardRig.FEET); Vector3.INF when it has none.
func ankle(id: int, i: int) -> Vector3:
	if not _bodies.has(id):
		return Vector3.INF
	var feet: Array = RaidBoardRig.FEET.get(_states[id]["kind"], [])
	var shin := "shin%d" % i
	var rest: Dictionary = _states[id]["rest"]
	if i >= feet.size() or not rest.has(shin):
		return chest(id) * Vector3(1.0, 0.3, 1.0)
	return (_bodies[id].get_node("Model/" + shin) as Node3D).global_transform * ((feet[i] as Vector3) - (rest[shin] as Vector3)).lerp(Vector3.ZERO, 0.45)


## The joint (world) that limb `limb` of unit `id` hangs on, as it stands now ("thigh0": a hip, "shin0": a knee); Vector3.INF when it has none.
func joint(id: int, limb: String) -> Vector3:
	var node := _bodies[id].get_node_or_null("Model/" + limb) as Node3D if _bodies.has(id) else null
	return node.global_position if node != null else Vector3.INF


## The middle (world) of unit `id` as it stands now; Vector3.INF when it has no model.
func chest(id: int) -> Vector3:
	return (_bodies[id].get_node("Model/body") as Node3D).global_position if _bodies.has(id) else Vector3.INF


## Whether a model stands in `area` (city metres).
func any_in(area: Rect2) -> bool:
	return _bodies.values().any(func(b: Node3D) -> bool: return area.has_point(Vector2(b.global_position.x, b.global_position.z) / look.metre))


## Shows `units` (id -> {unit, at: city metres, tint, hollow: its symbol is lit only at its edge, look: the way it goes, ram: 1 as it strikes a wall, aims: it looks exactly that way, runs: 1 as it runs for its life, presses: it stands against what is before it, does: an act of RaidBoardActsPlay by name, since: seconds since that began, in_step: it sets off with the same foot as the others, from: the city point it comes from}) at `near` (0 = symbols on the map, 1 = models).
func place(units: Dictionary, near: float, delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	_let_go(delta)
	_come_apart(delta)
	visible = near > 0.01
	blows.advance(delta)
	if not visible:
		knocks.clear()
		blows.clear()
		for st: Dictionary in _states.values():
			st["new"] = true  # whatever happens meanwhile has happened when they are seen again
		return
	for id: int in _bodies.keys():
		if not units.has(id):
			(_bodies[id] as Node).queue_free()
			_bodies.erase(id)
			_states.erase(id)
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	var stand := Basis(upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), LEAN * (1.0 - low)))
	var shine := torches.duplicate()  # of a moment ago
	torches.clear()
	var glows := glow_at.w > 0.0 or _glowed
	_glowed = glow_at.w > 0.0
	for id: int in units:
		var q: Dictionary = units[id]
		var u: Dictionary = q["unit"]
		if not _bodies.has(id):
			_add(id, u["kind"], q["at"])
		var b: Node3D = _bodies[id]
		var st := _live(id, q, delta)
		var gives := blows.given(id)
		b.transform = Transform3D(stand.scaled(Vector3.ONE * maxf(near, 0.01) * look.body_high * bulk * look.metre), Vector3(q["at"].x + gives.x, ROAD * low, q["at"].y + gives.y) * look.metre + facing.z * IN_FRONT * maxf(0.0, 1.0 - low * 8.0))
		var model: Node3D = b.get_node("Model")
		var turned: float = st["yaw"] + clampf(st["to"], -FACE_MOST, FACE_MOST) * float(st["pose"].get("face", 0.0))
		var pose := RaidBoardActs.both(st["pose"], st["play"])
		if q.has("pose"):
			pose = pose.merged(q["pose"], true)  # a part has it do something of its own
		var places := RaidBoardRig.solve(u["kind"], st["rest"], st, pose, st["to"], st["lead"], Basis(Vector3.UP, turned).inverse() * (stand.inverse() * facing.z))
		model.transform = Transform3D(stand.inverse() * blows.leans(id) * stand, Vector3.ZERO) * Transform3D(Basis(Vector3.UP, turned).scaled(Vector3(1.0, q.get("flat", 1.0), 1.0)), Vector3.ZERO) * (q.get("place", Transform3D.IDENTITY) as Transform3D) * (places["root"] as Transform3D)
		for part: Node3D in model.get_children():
			part.transform = places[part.name]
		var mat: ShaderMaterial = st["mat"]
		blows.paint(id, model, mat)
		mat.set_shader_parameter(&"sign_color", q["tint"])
		mat.set_shader_parameter(&"hollow", 1.0 if q.get("hollow", false) else 0.0)
		mat.set_shader_parameter(&"fire_color", look.fire)
		mat.set_shader_parameter(&"lamp_at", _where(st, "lamp", q["at"], _lamp_by))
		mat.set_shader_parameter(&"fire_spots", fires)
		mat.set_shader_parameter(&"strike", Vector4(strike.x, strike.y, strike.z, strike.w * float(q.get("heeds", 1.0))))
		mat.set_shader_parameter(&"strike_color", strike_color)
		mat.set_shader_parameter(&"lamp_color", look.lamp)
		var shop := _shop_by(id, st, int(u["corner"]) if u.has("corner") else id, u["dark"], delta)
		mat.set_shader_parameter(&"shop", shop)
		if glows or q.has("glow_at") or st.get("own_glow", false):  # a light of its own goes before the one in the street
			var tone: Color = q.get("glow_color", glow_color)
			mat.set_shader_parameter(&"door_at", q.get("glow_at", glow_at))
			mat.set_shader_parameter(&"door_color", Vector3(tone.r, tone.g, tone.b))
			st["own_glow"] = q.has("glow_at")
		var free: bool = knocks.has(id) and float(knocks[id]["after"]) > 0.0
		mat.set_shader_parameter(&"flash", 1.0 if q.get("white", false) or knocks.has(id) and not free and float(knocks[id]["white"]) > 0.0 else 0.0)
		mat.set_shader_parameter(&"hot", 1.0 if not free and u["by"] == "FIRE" and int(u["hold"]) > 0 else 0.0)
		mat.set_shader_parameter(&"dim", lerpf(look.dark_body, 1.0, maxf(_shone_on(q["at"], shine), float(q.get("lit", 0.0)))) if u["dark"] else float(q.get("dim", 1.0)) * float(q.get("dims", 1.0)))
		if q.has("blind"):  # its visor and its lamps are out
			mat.set_shader_parameter(&"dark", q["blind"])
		st["soot"] = maxf(st["soot"], float(q.get("soot", 0.0)))
		if st["soot"] > 0.0:
			mat.set_shader_parameter(&"paint_all", Palette.NO_TINT.lerp(look.soot.darkened(look.number(&"SOOT_DARK")).lerp(look.soot_stain, float(q.get("charred", 0.0))), st["soot"]))
			mat.set_shader_parameter(&"stain", look.soot_first.lerp(look.soot_stain, st["soot"]))
			mat.set_shader_parameter(&"wear", lerpf(WEAR, SOOT_WEAR, st["soot"]))
		var on_it: Vector2 = touched.call(q["at"]) if touched.is_valid() and low > 0.5 else Vector2.ZERO  # until the blow has come it stands in it as before
		if u["by"] == "FIRE" and int(u["hold"]) > 0 and not free:  # who burns has no foam on any more
			on_it = Vector2(0.0, maxf(on_it.y, smoothstep(0.0, look.number(&"SOOT_AFTER"), float(st["since"]))) if low > 0.5 else 0.0)
		st["charred"] = maxf(st.get("charred", 0.0), on_it.y)
		mat.set_shader_parameter(&"foamed", on_it.x * look.number(CLINGS.get(u["kind"], &"CLINGS")))
		mat.set_shader_parameter(&"charred", float(st["charred"]) * look.number(&"SOOT_HIGH"))
		mat.set_shader_parameter(&"foam_tone", look.foam_body)
		var over: Vector4 = _where(st, "deck", q["at"], _deck_by) if low > 0.5 else Vector4.ZERO
		var waits: bool = free and on_it.x > 0.0 and u["kind"] != "SCOUT"  # the blow is on its way, and it stands in foam: thighs, and no feet
		var sunk: float = look.number(&"SEAT_SUNK") * on_it.x if waits else sunk_in(u["kind"], st["since"]) if not free and u["by"] == "FOAM" and int(u["hold"]) > 0 else -100.0
		var about: bool = not waits and int(u["back"]) > 0 and on_it.x > 0.0 and u["kind"] != "SCOUT"  # it turns round in the foam: all of it shows, no limb lies apart
		if about:
			sunk = -100.0
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"deck", over)
			m.set_shader_parameter(&"deck_size", Vector2(look.deck_half, look.deck_height - look.deck_deep) * look.metre)
			m.set_shader_parameter(&"from_world", Projection(b.global_transform.affine_inverse()))
			m.set_shader_parameter(&"sunk", sunk)
			m.set_shader_parameter(&"seat", look.number(&"SEAT") * on_it.x if waits else look.number(&"SEAT_TURNED") * minf(1.0, on_it.x * 4.0) if about else 0.0)
		if about:  # the foam ends its legs, not a line of ink
			mat.set_shader_parameter(&"foamed", on_it.x * look.number(&"CLINGS_TURNED"))
			(mat.next_pass as ShaderMaterial).set_shader_parameter(&"sunk", on_it.x * look.number(&"INKED_TURNED"))
		if waits:  # only tongues of foam drag up where it goes in
			mat.set_shader_parameter(&"foamed", sunk * look.number(&"SEAT_DRAGS"))
		var pool: MeshInstance3D = b.get_node("Pool")
		var mid: Vector3 = model.transform * MIDDLE if q.has("place") else model.position  # in the air its foot is anywhere
		pool.global_transform = global_transform * Transform3D(Basis.from_scale(Vector3.ONE * look.pool_wide * bulk * look.metre * near), Vector3(q["at"].x, ROAD + 0.1, q["at"].y) * look.metre + b.basis * Vector3(mid.x, 0.0, mid.z))
		pool.visible = true
		var under: ShaderMaterial = pool.material_override
		under.set_shader_parameter(&"sign_color", q["tint"])
		under.set_shader_parameter(&"strength", (0.0 if u["dark"] and near > 0.5 else look.pool_turned) if int(u["back"]) > 0 else look.pool_strength)
		under.set_shader_parameter(&"wet", low)
		under.set_shader_parameter(&"foot", FEET.get(u["kind"], Vector2(0.5, 0.4)))
		var nose := model.global_transform.basis.z
		under.set_shader_parameter(&"way", Vector2(nose.x, nose.z).normalized())
		_torch(q, near)
		_alight(b, id, not free and u["by"] == "FIRE" and int(u["hold"]) > 0, BURNS_AT.get(u["kind"], 1.0))
		if b.has_node("Flames"):  # they go with it when it is pushed
			(b.get_node("Flames") as Node3D).position = Vector3(model.position.x, 0.0, model.position.z)
		_fume(b, not free and u["by"] == "FIRE" and int(u["hold"]) > 0, BURNS_AT.get(u["kind"], 1.0), float(st["since"]) >= RaidBoardActs.ALL * 0.5, delta)


## Unit `id` of `kind` is out: its model stands white for a moment, then comes apart into digits. Without a model of it
## in the picture nothing happens (false). `flat` = what is left of its height, under a container (which hides it).
func break_up(id: int, kind: String, tint: Color, flat: float = 1.0, falls: Dictionary = {}) -> bool:
	if not visible or not _bodies.has(id):
		return false
	var b: Node3D = _bodies[id]
	var model: Node3D = b.get_node("Model")
	if flat < 1.0 and pins.has(id):
		_pin(id, kind, tint)
		return true
	b.scale_object_local(Vector3(1.0 if flat >= 1.0 else SPREAD, flat, 1.0 if flat >= 1.0 else SPREAD))
	var count: int = falls.get("bits", look.model_bits)
	var takes: float = falls.get("takes", look.break_seconds)
	var goes := Transform3D.IDENTITY  # from the figure as it stands to: x 0 what comes off first, 1 what comes off last
	var slides := Vector3.ZERO
	if not falls.is_empty():
		var ends: Array = falls["way"]
		var turned := b.global_transform.affine_inverse() * model.global_transform
		var first := turned * (ends[0] as Vector3)
		var over := turned * (ends[1] as Vector3) - first
		goes = Transform3D(Basis(over / over.length_squared(), Vector3.UP, Vector3.BACK).transposed(), Vector3(-first.dot(over) / over.length_squared(), 0, 0))
		slides = Vector3(falls["to"].x, 0.0, falls["to"].y) * look.metre
	if not _surfaces.has([kind, count]):
		_surfaces[[kind, count]] = RaidBoardBits.surface_of(model.get_children(), count)
	var spots: Array[Dictionary] = []
	var i := id * 180 if flat < 1.0 else 0  # those that stood together do not throw the same
	for q: Dictionary in _surfaces[[kind, count]]:
		i += 1
		if flat < 1.0 and i % UNDER_BOX != 0:
			continue  # the container keeps the rest under it
		var at: Vector3 = (model.get_node(String(q["part"])) as Node3D).global_transform * (q["at"] as Vector3)
		var own := b.global_transform.affine_inverse() * at
		var paint: Color = q["color"]
		var thrown := RaidBoardBits.thrown(Vector2(own.x, own.y - 0.5), i)
		if flat < 1.0:  # they fly out from under its edges, as it lands
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * RaidBoardEffects.luck(i + 23))
			at = b.global_position + out * look.box_size.x * lerpf(0.62, 0.8, RaidBoardEffects.luck(i + 29)) * bulk * look.metre
			thrown = Vector2(out.dot(facing.x), out.dot(facing.y)) * lerpf(0.55, 1.6, RaidBoardEffects.luck(i + 37))
			paint = Color(tint, 0.5) if i % (UNDER_BOX * 2) == 0 else paint
		var after := SEEN_FOR + RaidBoardEffects.luck(i + 5) * 0.05 + pressed_for if flat < 1.0 else look.break_flash + look.break_seconds * (clampf(own.y / 1.35, 0.0, 1.0) * 0.7 + 0.3 * RaidBoardEffects.luck(i))
		if not falls.is_empty():  # each stays on the road where it came off
			var share := clampf((goes * own).x, 0.0, 1.0) * 0.7 + 0.3 * RaidBoardEffects.luck(i)
			after = takes * share
			at += slides * _slid(share)
			thrown = Vector2(thrown.x, absf(thrown.y)) * FALLS_FAR
		if falls.has("ring"):  # down on the street, in a ring round there
			var out := Vector2.RIGHT.rotated(TAU * RaidBoardEffects.luck(i + 23)) * float(falls["ring"]) * lerpf(0.85, 1.2, RaidBoardEffects.luck(i + 29)) * look.body_high * bulk
			var to := Vector3(falls["round"].x + out.x, ROAD, falls["round"].y + out.y) * look.metre - at
			thrown = (Vector2(to.dot(facing.x), to.dot(facing.y)) / (look.body_high * bulk * look.metre * RING_FAR)).limit_length(1.0)
		spots.append({"at": at, "color": tint if paint.a > 0.1 and paint.a < 0.9 else Color(paint, 1.0), "after": after, "way": thrown})
	bits.burst(spots, look.model_bit_high * look.body_high * bulk * look.metre, look.body_high * bulk * look.metre * (RING_FAR if falls.has("ring") else 0.6), falls.get("lasts", look.bit_seconds), 0.0 if falls.has("ring") else 1.0)
	(b.get_node("Pool") as Node3D).visible = false
	_breaking.append({"body": b, "mat": _states[id]["mat"], "id": id, "age": 0.0, "boxed": flat < 1.0, "from": b.position, "slides": slides, "takes": takes, "white": look.break_flash if falls.is_empty() else 0.0})
	if not falls.is_empty():
		for m: ShaderMaterial in [_states[id]["mat"], (_states[id]["mat"] as ShaderMaterial).next_pass]:
			m.set_shader_parameter(&"gone_way", Vector4(goes.basis.x.x, goes.basis.y.x, goes.basis.z.x, goes.origin.x))
	_bodies.erase(id)
	_states.erase(id)
	return true


## Unit `id` lies there with its lamps blinking, half under the container.
func _pin(id: int, kind: String, tint: Color) -> void:
	var b: Node3D = _bodies[id]
	var p: Dictionary = pins[id]
	var high := look.body_high * bulk * look.metre
	b.transform = _pinned_at(p.get("first", p), high)
	(b.get_node("Model") as Node3D).transform = Transform3D.IDENTITY
	(b.get_node("Pool") as Node3D).visible = false
	for burning in ["Flames", "Fumes"]:
		if b.has_node(burning):
			(b.get_node(burning) as Node3D).visible = false
	var mat: ShaderMaterial = _states[id]["mat"]
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter(&"from_world", Projection(b.global_transform.affine_inverse()))
		m.set_shader_parameter(&"sunk", -100.0)
		m.set_shader_parameter(&"seat", 0.0)
	mat.set_shader_parameter(&"blink", 1.0)
	mat.set_shader_parameter(&"flash", 0.0)
	mat.set_shader_parameter(&"foamed", 0.0)  # the blow shook it off
	mat.set_shader_parameter(&"sign_color", tint)
	_pinned.append({"body": b, "id": id, "kind": kind, "tint": tint, "mat": mat, "t": pressed_for, "pin": p, "age": 0.0})
	pins.erase(id)
	_bodies.erase(id)
	_states.erase(id)


## Where pin `p` has its unit, `high` world units being its height.
func _pinned_at(p: Dictionary, high: float) -> Transform3D:
	return Transform3D((p["basis"] as Basis) * Basis.from_scale(Vector3(1.0, p["flat"], 1.0) * high), Vector3(p["at"].x * look.metre, float(p["high"]) * high, p["at"].y * look.metre))


## What lies on pinned unit `q` falls over it.
func _press(q: Dictionary, delta: float) -> void:
	var p: Dictionary = q["pin"]
	q["age"] += delta
	if not p.has("first"):
		return
	var falls: Vector2 = p["falls"]
	var share := clampf((float(q["age"]) - falls.x) / (falls.y - falls.x), 0.0, 1.0)
	var high := look.body_high * bulk * look.metre
	var from := _pinned_at(p["first"], high)
	var to := _pinned_at(p, high)
	var body: Node3D = q["body"]
	body.transform = from.interpolate_with(to, share * share)
	var mat: ShaderMaterial = q["mat"]
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter(&"from_world", Projection(body.global_transform.affine_inverse()))
	if share >= 1.0 and p.has("hit"):
		var way: Vector3 = p["hit"]
		p.erase("hit")
		blows.strike(q["id"], body.get_node("Model"), body.global_position + (p["struck"] as Vector3) * high, way, PRESSED, false)
	blows.paint(q["id"], body.get_node("Model"), mat)


func _unpin() -> void:
	for q in _pinned:
		(q["body"] as Node).queue_free()
	_pinned.clear()
	pins.clear()
	pressed_for = 0.0


## Whoever lies under a container goes to pieces when his time is up, as everybody does.
func _let_go(delta: float) -> void:
	for q in _pinned:
		q["t"] = float(q["t"]) - delta
		_press(q, delta)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"fire_spots", fires)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"strike", strike)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"strike_color", strike_color)
		if float(q["t"]) <= 0.0:
			_bodies[q["id"]] = q["body"]
			_states[q["id"]] = {"mat": q["mat"]}
			if not break_up(q["id"], q["kind"], q["tint"]):  # back on the map nobody sees it: it is simply gone
				_bodies.erase(q["id"])
				_states.erase(q["id"])
				(q["body"] as Node).queue_free()
	_pinned = _pinned.filter(func(q: Dictionary) -> bool: return float(q["t"]) > 0.0)


func _come_apart(delta: float) -> void:
	for q in _breaking:
		q["age"] += delta
		var share := clampf((q["age"] - q["white"]) / q["takes"], 0.0, 1.0)
		var body: Node3D = q["body"]
		body.position = q["from"] + (q["slides"] as Vector3) * _slid(share)
		var mat: ShaderMaterial = q["mat"]
		mat.set_shader_parameter(&"flash", 1.0 if q["age"] < q["white"] and not q["boxed"] else 0.0)
		if q["boxed"] and (q["age"] > UNDER_FOR or wrecks.has(q["id"])):  # it is all under the container now
			body.visible = false
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"gone", share)
			if q["slides"] != Vector3.ZERO:
				m.set_shader_parameter(&"from_world", Projection(body.global_transform.affine_inverse()))
		if share >= 1.0:
			body.queue_free()
	_breaking = _breaking.filter(func(q: Dictionary) -> bool: return q["age"] < float(q["white"]) + float(q["takes"]))


## How far (0 to 1) what slides has come after `share` of its time: ever slower.
static func _slid(share: float) -> float:
	return 1.0 - pow(1.0 - share, 2.0)


## The shadow of what falls on them (raid_board_boxes.gd).
func shadow(boxes: PackedVector4Array, ways: PackedVector4Array) -> void:
	for st: Dictionary in _states.values():
		(st["mat"] as ShaderMaterial).set_shader_parameter(&"drop_box", boxes)
		(st["mat"] as ShaderMaterial).set_shader_parameter(&"drop_way", ways)


## Whoever slides and comes apart has done so.
func fallen() -> void:
	_unpin()
	for q in _breaking:
		if q["slides"] != Vector3.ZERO:
			(q["body"] as Node).queue_free()
	_breaking = _breaking.filter(func(q: Dictionary) -> bool: return q["slides"] == Vector3.ZERO)


## Moves the state of unit `id` on by `delta` and the way it went since the last time.
func _live(id: int, q: Dictionary, delta: float) -> Dictionary:
	var st: Dictionary = _states[id]
	var kind: String = q["unit"]["kind"]
	var went: float = (q["at"] as Vector2).distance_to(st["at"])
	st["at"] = q["at"]
	var held := 1.0 if int(q["unit"]["hold"]) > 0 else 0.0
	if Settings.reduce_motion:
		_plays(id, q, st, held > 0.0, false, delta)
		var act := _holds(kind, q["unit"]["by"], id) if held > 0.0 else ""
		st.merge(RaidBoardPoses.rest(), true)
		st.merge({"held": held, "name": act, "since": RaidBoardActs.ALL, "act": held, "new": true, "soot": 1.0 if held > 0.0 and q["unit"]["by"] == "FIRE" else st["soot"]}, true)
		st["pose"] = _mirrored(RaidBoardActs.end_pose(act, id), st["lead"]) if act != "" else {}
		st["yaw"] = _yaw(q, st["yaw"])
		return st
	var stops: bool = st["go"] > 0.5 and went <= 0.01 and low > 0.5 and delta > 0.0
	st["gait"] = fmod(st["gait"] + went / (look.body_high * bulk * RaidBoardPoses.long(kind, st)) * TAU, TAU * 1000.0)
	if q.has("in_step") and went <= 0.01:
		st["gait"] = 0.0
	st["go"] = move_toward(st["go"], 1.0 if went > 0.01 and float(q.get("ram", 0.0)) <= 0.0 else 0.0, delta / START)
	st["ram"] = q.get("ram", 0.0)
	st["run"] = move_toward(st.get("run", 0.0), q.get("runs", 0.0), delta / START)
	st["t"] = _t + id * 1.9
	_act(id, q, st, held, went > 0.01, stops, delta)
	_plays(id, q, st, held > 0.0, went > 0.01, delta)
	var goal := _yaw(q, st["way"])
	st["way"] = goal
	if q.has("aims"):  # its whole body is behind the gun
		st["yaw"] = rotate_toward(st["yaw"], goal, delta * TURN)
		return st
	if went <= 0.01 and q["unit"]["kind"] == "TROOPER" and not q.has("presses"):  # who stands looks about, more or less to us: from there it has two legs
		goal = wrapf(goal, -PI, PI) * lerpf(1.0, STAND_TURN, low) + STAND_ASIDE * low * [1.0, -1.0, 0.35][floori(RaidBoardEffects.luck(id + 17) * 3.0) % 3]
	if went <= 0.01 and kind == "SCOUT" and held == 0.0 and not q.has("presses"):
		goal = lerpf(goal, squared(goal), low)
	if q["unit"]["kind"] == "TROOPER":  # no two look quite the same way
		goal += (RaidBoardEffects.luck(id + 61) - 0.5) * LOOK_APART
	if q["unit"]["kind"] == "TROOPER" and not q.has("presses"):  # who walks across the picture is half turned to us, or its far leg is lost behind it
		var side := wrapf(goal, -PI, PI)
		goal = side * lerpf(1.0, lerpf(WALK_TURN, 1.0, smoothstep(1.3, 2.9, absf(side))), low)
	st["yaw"] = rotate_toward(st["yaw"], goal, delta * TURN)
	return st


## What unit `id` does about what happens to it: the act that is on, `delta` later.
func _act(id: int, q: Dictionary, st: Dictionary, held: float, walks: bool, stops: bool, delta: float) -> void:
	var kind: String = q["unit"]["kind"]
	var before := float(st["since"])
	st["since"] = minf(before + delta, RaidBoardActs.ALL)
	for heave: float in RaidBoardActs.heaves(st["name"]):
		if before < heave and st["since"] >= heave:
			pulled.emit(q["at"])
	st["hit"] = move_toward(st["hit"], 0.0, delta / HIT)
	if knocks.has(id):
		var k: Dictionary = knocks[id]
		var act := RaidBoardActs.named(kind, k["by"], _rank(id)) if held > 0.0 else ""
		var waits: bool = float(k["after"]) > 0.0
		if waits:
			k["after"] = float(k["after"]) - delta
			held = 0.0 if float(k["after"]) > 0.0 else held
			if float(k["after"]) <= 0.0 and act == "":
				st["hit"] = 1.0
				st["by"] = k["by"]
		else:
			k["after"] = float(k["after"]) - delta
			k["white"] -= delta
		if act != "" and -float(k["after"]) >= RaidBoardActs.begins(act) and not k.has("on"):
			k["on"] = true
			_danger(id, q, st, k)
			_begin(st, act, 0.0)
		if k.has("on") and waits:  # it counts from the blow, whose moment may yet shift
			st["since"] = -float(k["after"])
	if held > st["held"] and not knocks.has(id) and (delta > 0.0 or st["new"]):
		_begin(st, _holds(kind, q["unit"]["by"], id), RaidBoardActs.ALL if st["new"] or Settings.reduce_effects else 0.0)
	elif held > 0.0 and held > st["held"] and knocks.has(id) and not knocks[id].has("on"):
		_begin(st, RaidBoardActs.HELD, 0.0)
	elif held < st["held"] and not knocks.has(id):
		_begin(st, RaidBoardActs.FREE, RaidBoardActs.ALL if st["new"] else 0.0)
	elif held <= 0.0 and not (knocks.has(id) and knocks[id].has("on")):
		if stops:
			_begin(st, RaidBoardActs.named(kind, RaidBoardActs.STOP), 0.0)
		elif walks and st["name"] != "" and st["name"] != RaidBoardActs.GO:
			_begin(st, RaidBoardActs.GO, 0.0)
	if st["name"] in [RaidBoardActs.FREE, RaidBoardActs.GO] and st["since"] >= RaidBoardActs.ends(st["name"], id):
		st["name"] = ""
	st["held"] = held
	if delta > 0.0:
		st["new"] = false
	st["pose"] = _mirrored(RaidBoardActs.pose(st["name"], st["since"], st["from"], id), st["lead"])
	st["act"] = move_toward(st["act"], 0.0 if st["name"] in ["", RaidBoardActs.GO] else 1.0, delta / ACT_TAKES) if float(st["since"]) < RaidBoardActs.ALL * 0.5 else 1.0
	st["spun"] = fmod(float(st["spun"]) + float(st["pose"].get("spin", 0.0)) * delta, TAU * 1000.0)
	if held > 0.0 and q["unit"]["by"] == "FIRE":
		st["soot"] = move_toward(st["soot"], 1.0, delta / SOOT_SECONDS) if float(st["since"]) < RaidBoardActs.ALL * 0.5 else 1.0


## What unit `id` does because a part of the board asks for it, and without that how a trooper stands and carries its rifle. What holds it goes first.
func _plays(id: int, q: Dictionary, st: Dictionary, held: bool, walks: bool, delta: float) -> void:
	var kind: String = q["unit"]["kind"]
	var does: String = q.get("does", "")
	var since := float(q.get("since", 0.0))
	var own := does == ""
	if own and kind == "TROOPER" and low > 0.5 and not q.has("pose") and float(q.get("runs", 0.0)) <= 0.0:
		does = CARRIES if walks else WATCHES
		since = float(st["t"]) + 1.0
	if held or not (st["name"] in ["", RaidBoardActs.GO, RaidBoardActs.FREE]):
		does = ""
	var act := RaidBoardActs.named(kind, does, _rank(id) if not own else floori(RaidBoardEffects.luck(id + 83) * 12.0)) if does != "" else ""
	if act != st["does"]:
		st["does"] = act
		if act != "":
			st["to"] = wrapf(_yaw({"look": ((q["from"] as Vector2) - (q["at"] as Vector2)).normalized()}, 0.0) - float(st["yaw"]), -PI, PI) if q.has("from") else 0.0
	var goal := {} if act == "" else _mirrored(RaidBoardActs.end_pose(act, id) if Settings.reduce_motion else RaidBoardActs.pose(act, since, {}, id), st["lead"])
	var share := 1.0 if st["new"] or Settings.reduce_motion else 1.0 - exp(-delta * PLAYS_FAST)
	st["play"] = RaidBoardActs.blend(st["play"], goal, share) if act != "" or float(st["minds"]) > 0.02 else {}
	st["minds"] = lerpf(st["minds"], 0.0 if act == "" else 1.0, share)
	st["plays"] = lerpf(st["plays"], 0.0 if act == "" or walks else 1.0, share)


## Which of its kind unit `id` is among those that stand together, by their ids: no two of three do the same.
func _rank(id: int) -> int:
	var n := 0
	for other: int in _states:
		if other < id and _states[other]["kind"] == _states[id]["kind"] and (_states[other]["at"] as Vector2).distance_to(_states[id]["at"]) < TOGETHER:
			n += 1
	return n


## Where (city metres) a machine came down on its knee in the last `delta` seconds.
func slams(delta: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for id: int in _states:
		var st: Dictionary = _states[id]
		if st.get("name", "") == "" or float(st["since"]) >= RaidBoardActs.ALL * 0.5:
			continue
		var at := float(RaidBoardActs.of(st["name"]).get("slams", INF))
		if float(st["since"]) >= at and float(st["since"]) - delta < at:
			out.append(st["at"])
	return out


## Unit `id` is hit at world point `at` on the way `way`: a dent, a plate of its armour, and it gives way (RaidBoardBlows.strike).
func hit(id: int, at: Vector3, way: Vector3, force: float, gives: bool = true, flies: Vector3 = Vector3.ZERO, burns: bool = false, sparks: bool = true) -> void:
	if _bodies.has(id):
		blows.strike(id, _bodies[id].get_node("Model"), at, way, force, gives, flies, burns, sparks)


## The act of a unit of `kind` that `by` holds: any hold has one.
func _holds(kind: String, by: String, id: int) -> String:
	var own := RaidBoardActs.named(kind, by, _rank(id)) if by != "" else ""
	return own if own != "" else RaidBoardActs.HELD


## Act `act` begins, `since` seconds after its blow, in the pose the unit is in.
func _begin(st: Dictionary, act: String, since: float) -> void:
	st["from"] = _mirrored(st["pose"], st["lead"])
	st["name"] = act
	st["since"] = since


## Acts are written for a unit that leads with its left; `lead` 0 leads with its right.
func _mirrored(pose: Dictionary, lead: int) -> Dictionary:
	if lead == 1:
		return pose
	var out := pose.duplicate()
	for c: String in ["hip", "turn", "whole", "head"]:
		if out.has(c):
			var v: Vector3 = out[c]
			out[c] = Vector3(-v.x, v.y, v.z) if c == "hip" else Vector3(v.x, -v.y, -v.z)
	return out


## Where what is about to strike unit `id` comes from: what is right under it has it by its lead foot.
func _danger(id: int, q: Dictionary, st: Dictionary, k: Dictionary) -> void:
	var from: Vector2 = k.get("from", Vector2.INF)
	var way := from - (q["at"] as Vector2)
	if from == Vector2.INF or way.length() < look.body_high * bulk * UNDERFOOT:
		var feet: Array = RaidBoardRig.FEET.get(q["unit"]["kind"], [Vector3.BACK, Vector3.BACK])
		var foot: Vector3 = feet[int(RaidBoardRig.LEADS.get(q["unit"]["kind"], [0, 0])[st["lead"]])] if q["unit"]["kind"] == "SCOUT" else Vector3.BACK
		st["to"] = atan2(foot.x, foot.z)
		return
	st["to"] = wrapf(_yaw({"look": way.normalized()}, 0.0) - float(st["yaw"]), -PI, PI)


## How much of a machine of `kind` (share of its height) is in the foam `since` seconds after that caught it.
static func sunk_in(kind: String, since: float) -> float:
	return (SUNK_LOW if kind == "SCOUT" else SUNK) * smoothstep(SINKS.x, SINKS.y, since)


## Where a scout that would stand turned by `yaw` (radians) stands instead: nearer the next quarter turn.
static func squared(yaw: float) -> float:
	var quarter := roundf(yaw / (PI * 0.5)) * PI * 0.5
	return quarter + (yaw - quarter) * SQUARE


## The way it faces: where it goes, or as it did.
func _yaw(q: Dictionary, was: float) -> float:
	var d: Vector2 = q["look"]
	return was if d == Vector2.ZERO else Vector3(d.x, 0, d.y).signed_angle_to(facing.x.cross(Vector3.UP), Vector3.DOWN)


## The light of the shops beside unit `id` at corner `corner`: its colour, and from which side it comes; in a BLACKOUT the pale blue of the night, for the shops are out. Down in the street only. It changes slowly as they walk on.
func _shop_by(id: int, st: Dictionary, corner: int, dark: bool, delta: float) -> Vector4:
	var by := corner if corner >= 0 else id
	var tone: Color = look.tubes[floori(RaidBoardEffects.luck(by * 7 + 3) * look.tubes.size()) % look.tubes.size()].srgb_to_linear()
	if dark:
		tone = Color(Palette.VINYL_INK, 1.0).darkened(1.0)  # the tubes are out
	var to := Vector4(tone.r, tone.g, tone.b, 1.0 if RaidBoardEffects.luck(by * 11 + 5) > 0.5 else -1.0)
	st["shop"] = (st["shop"] as Vector4).lerp(to, 1.0 if st["new"] or dark else 1.0 - exp(-delta * SHOP_FAST)) if st.has("shop") else to
	var on: Vector4 = st["shop"]
	return Vector4(on.x, on.y, on.z, on.w * low)


## The street lamp whose light reaches city point `at`, as a place in the world; w = 0 when none does.
func _lamp_by(at: Vector2) -> Vector4:
	var best := Vector2.ZERO
	var least := look.lamp_reach
	for p in lamps:
		if p.distance_to(at) < least:
			least = p.distance_to(at)
			best = p
	return Vector4(best.x * look.metre, look.lamp_high * look.metre, best.y * look.metre, 1.0 - least / look.lamp_reach)


## Flames cling to a unit the fire holds.
func _alight(b: Node3D, id: int, on: bool, tall: float) -> void:
	var fire := b.get_node_or_null("Flames") as MultiMeshInstance3D
	if not on or Settings.reduce_effects:
		if fire != null:
			fire.queue_free()
			fire.name = "Gone"
		return
	if fire != null:
		return
	var card := QuadMesh.new()
	card.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	GlLight.fill(mm, BURNS.size())
	var from := 0.0  # it burns at once
	for i in BURNS.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(BURN_SIZE.x * BURNS_BIG[i], BURN_SIZE.y * BURNS_BIG[i], 1.0)), BURNS[i] * Vector3(1.0 if id % 2 == 0 else -1.0, tall, 1.0)))
		mm.set_instance_custom_data(i, Color(from, RaidBoardEffects.luck(i + id * 7) * 0.5, BURNS_BEFORE if i < BURNS.size() - 1 else BEHIND_IT))
	fire = MultiMeshInstance3D.new()
	fire.name = "Flames"
	fire.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardEffects.FLAME
	mat.render_priority = ORDER + 1
	mat.set_shader_parameter(&"front", 1000.0)
	fire.material_override = mat
	b.add_child(fire)


## Smoke rises from a unit the fire holds, as long as it does.
func _fume(b: Node3D, on: bool, tall: float, at_once: bool, delta: float) -> void:
	var smoke := b.get_node_or_null("Fumes") as MultiMeshInstance3D
	if not on or Settings.reduce_effects:
		if smoke != null:
			smoke.queue_free()
			smoke.name = "Blown"
		return
	if smoke == null:
		var card := QuadMesh.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = card
		GlLight.fill(mm, FUMES)
		for i in FUMES:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((RaidBoardEffects.luck(i + 3) - 0.5) * 0.35, FUME_FROM.x * tall, FUME_FROM.y)))
			mm.set_instance_custom_data(i, Color(FUMES_AFTER, RaidBoardEffects.luck(i + 17), float(i) / FUMES, FUME_HIGH * look.body_high * bulk * look.metre))
		smoke = MultiMeshInstance3D.new()
		smoke.name = "Fumes"
		smoke.multimesh = mm
		smoke.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
		var mat := ShaderMaterial.new()
		mat.shader = RaidBoardEffects.PLUME
		mat.render_priority = ORDER + 2
		mat.set_shader_parameter(&"tone", look.smoke_color)
		mat.set_shader_parameter(&"wide", FUME_WIDE)
		mat.set_shader_parameter(&"thin", FUME_WIDE * 0.35)
		mat.set_shader_parameter(&"bulk", FUME_BULK)
		smoke.material_override = mat
		b.add_child(smoke)
	var age := float(smoke.get_meta(&"age", FUMES_AFTER * 2.0 if at_once else 0.0)) + delta
	smoke.set_meta(&"age", age)
	(smoke.material_override as ShaderMaterial).set_shader_parameter(&"front", age)


## How brightly one of the torches `shine` falls on who stands at city point `at`, 0 to 1; its own does not.
func _shone_on(at: Vector2, shine: PackedVector4Array) -> float:
	var most := 0.0
	for s in shine:
		var to := at - Vector2(s.x, s.y) / look.metre
		var far := to.length() / look.torch_far
		if far > 0.03 and far < SHONE_FAR and absf(Vector2(s.z, s.w).angle_to(to)) < SHONE_WIDE:
			most = maxf(most, 1.0 - smoothstep(SHONE_FAR * 0.6, SHONE_FAR, far))
	return most


## Where the head of unit `id` is in the world and how it is turned; the identity when it has none.
func head_of(id: int) -> Transform3D:
	var head := (_bodies[id] as Node3D).get_node_or_null("Model/head") as Node3D if _bodies.has(id) else null
	return head.global_transform if head != null else Transform3D.IDENTITY


## In a BLACKOUT they go by torchlight, on the street the way they look: the street itself draws it.
func _torch(q: Dictionary, near: float) -> void:
	if q["unit"]["dark"] and q["look"] != Vector2.ZERO and q.get("torch", q["look"]) != Vector2.ZERO and near > 0.5 and torches.size() < 12:
		var d: Vector2 = (q.get("torch", q["look"]) as Vector2).rotated(sin(_t * 1.7 + int(q["unit"]["id"])) * (0.0 if q.has("torch") else 0.22))
		torches.append(Vector4(q["at"].x * look.metre, q["at"].y * look.metre, d.x, d.y))


func _add(id: int, kind: String, at: Vector2) -> void:
	var node := Node3D.new()
	var model: Node3D = (MODELS[kind] as PackedScene).instantiate()
	model.name = "Model"
	node.add_child(model)
	var mat := RaidBoardParts.skin(look.body_high * bulk * look.metre, ORDER, true)
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter(&"whole", 1.0)
	var rest := {}
	for part: MeshInstance3D in model.get_children():
		part.material_override = mat
		rest[part.name] = part.position
	if _pool == null:
		_pool = _flat([[Vector2(-0.5, -0.5), Vector2(0, 0)], [Vector2(0.5, -0.5), Vector2(1, 0)], [Vector2(0.5, 0.5), Vector2(1, 1)], [Vector2(-0.5, -0.5), Vector2(0, 0)], [Vector2(0.5, 0.5), Vector2(1, 1)], [Vector2(-0.5, 0.5), Vector2(0, 1)]], Vector2.ONE)
	var pool := _on_street("Pool", _pool, POOL, ORDER - 1)
	(pool.material_override as ShaderMaterial).set_shader_parameter(&"color", look.pool_color)
	(pool.material_override as ShaderMaterial).set_shader_parameter(&"strength", look.pool_strength)
	node.add_child(pool)
	add_child(node)
	_bodies[id] = node
	_states[id] = RaidBoardPoses.rest().merged({"at": at, "gait": id * OUT_OF_STEP, "way": 0.0, "yaw": AT_REST * (1.0 if id % 2 == 0 else -1.0), "mat": mat, "rest": rest,
		"kind": kind, "name": "", "since": 0.0, "from": {}, "pose": {}, "play": {}, "plays": 0.0, "minds": 0.0, "does": "", "to": 0.0, "held": 0.0, "soot": 0.0, "new": true, "lead": int(RaidBoardEffects.luck(id + 7) * 2.0)}, true)


func _on_street(called: String, mesh: Mesh, shader: Shader, order: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = order
	node.name = called
	node.mesh = mesh
	node.material_override = mat
	node.top_level = true
	node.visible = false
	return node


## Triangles flat on the street from `corners` ([place, uv] each), `size` big.
func _flat(corners: Array, size: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in corners:
		st.set_uv(q[1])
		st.add_vertex(Vector3(q[0].x * size.x, 0, q[0].y * size.y))
	return st.commit()
