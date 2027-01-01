class_name RaidBoardHits
extends Control
## The moment a trap springs, a container lands or a wall breaks: a trap's own light falls on the street for a blink as its effect rushes
## out, foam is flung about; whoever is caught reacts as it reaches them, and the camera takes a knock. Dust and stones are
## RaidBoardDebris'. View only, and over in a third of a second.

## What has a light of its own.
const LIT := ["FOAM", "FIRE", "JAM", "ORDERS", "DARK"]
## The combo whose trap strikes on a step and is not used up.
const BACK := "BOOMERANG"
## Light on the street, as steep as the camera sees it.
const FLAT := 0.8
## Knocks of the camera in one hit.
const SHAKES := 2.5
## A container is this much heavier than a trap.
const HEAVY := 1.8
const FOAM_FLUNG := 26
## How hard the camera is knocked as a car goes up, and by the fire as it takes the first of them and those behind; the size of that light, and
## how much of it there is, and its sparks.
const CAR_KNOCK := 0.55
## The flash and the sparks of a car as it goes up.
const CAR_FLASH := 1.2
const CAR_SPARKS := 26
const FLARE_KNOCKS: Array[float] = [1.0, 0.45]
const FLARE_WIDE := 1.1
const FLARE_LIGHT := 0.8
## How far any light starts from white, and that of fire: it stays yellow.
const BLINK := 0.5
## The dust where a machine comes down on its knee, in shares of a container's.
const SLAM_DUST := 0.3
## In a flashover: how hard the camera is knocked (times a fire's), its light (on the map; from the street, where it lies over all that is drawn), the size of its flash, how far that light starts from white, how far (metres) it reaches from where the
## foam burst, and the bits of foam it throws.
const BOOM_KNOCK := 1.7
const BOOM_LIGHT := 1.9
const BOOM_LOW := 0.15
const BOOM_WIDE := 0.6
const BOOM_BLINK := 0.75
const BOOM_NEAR := 40.0
const BOOM_FLUNG := 34
const FIRE_BLINK := 0.15
const FLARE_SPARKS := 22
const JAM_SPARKS := 12

var look: RaidBoardLookData
var stage: RaidBoardStage
var model: RaidBoardModel
## Where the camera is knocked to now (px).
var kick := Vector2.ZERO
## Seconds from a frame to the crash of the roadblock that breaks in it.
var ram_after := 0.0
var _glow: GradientTexture2D
var _list: Array[Dictionary] = []  # {kind, at: city metres, corner (-1 = none), t: seconds since it struck, less than 0 before}
var _flares: Array[Dictionary] = []  # the fire takes a group: {at: city metres, t: as above, share: how hard}
var _knocks: Array[Dictionary] = []  # {t: seconds since, way, share}
var _reached: Dictionary = {}  # unit id -> seconds since it was caught, less than 0 before


func _init(p_look: RaidBoardLookData, p_stage: RaidBoardStage) -> void:
	look = p_look
	stage = p_stage
	name = "Hits"
	ram_after = look.ram_charge
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


## What struck between frames `before` and `now`: {kind (a trap's, "BOX", "WALL"), corner or -1, street or -1, us (whom a trap caught)}.
## A trap that a scout cut did not strike.
static func between(before: Dictionary, now: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if before.is_empty():
		return out
	var cools := {}
	for t: Dictionary in now["traps"]:
		cools[int(t["corner"])] = int(t["cool"])
	for t: Dictionary in before["traps"]:
		var n := int(t["corner"])
		var gone: bool = not cools.has(n) and now["did"] == "trap_sprung"
		if gone or (int(t["cool"]) == 0 and int(cools.get(n, 0)) > 0):
			out.append({"kind": t["kind"], "corner": n, "street": -1, "us": _caught(before, now, t["kind"])})
		elif (now["combos"] as Array).any(func(c: Dictionary) -> bool: return c["word"] == BACK and int(c["corner"]) == n):  # they ran into it, and it stays
			out.append({"kind": t["kind"], "corner": n, "street": -1, "us": _caught(before, now, t["kind"]), "ran_in": true})
	var box := RaidBoardMarks.fresh_box(before, now)
	if box >= 0:
		out.append({"kind": "BOX", "corner": -1, "street": box, "us": []})
	for e: float in before["roadblocks"] if not now["did"] in ["moved", "gate"] else []:  # lifted or opened, not broken
		if (now["roadblocks"] as Array).has(e) or (now["containers"] as Array).has(e):
			continue
		if (before["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) == int(e)):
			out.append({"kind": "WALL", "corner": -1, "street": int(e), "us": []})
	return out


## The ids of the units a trap of `kind` caught: held or sent back by it, or in its dark, and not before.
static func _caught(before: Dictionary, now: Dictionary, kind: String) -> Array[int]:
	var was := {}
	for u: Dictionary in before["units"]:
		was[int(u["id"])] = u
	var out: Array[int] = []
	for u: Dictionary in now["units"]:
		var w: Dictionary = was.get(int(u["id"]), {})
		if u["out"] or int(u["corner"]) < 0 or w.is_empty():
			continue
		var held: bool = int(u["hold"]) > int(w["hold"]) and (u["by"] == kind or u["by"] == "")
		if (kind == "ORDERS" and int(u["back"]) > int(w["back"])) or (kind == "DARK" and u["dark"] and not w["dark"]) or held:
			out.append(int(u["id"]))
	return out


## Plays what struck between two frames; `walk` = seconds the units still walk before a trap has them.
func strike(p_model: RaidBoardModel, before: Dictionary, now: Dictionary, walk: float) -> void:
	model = p_model
	clear()
	for q in between(before, now):
		var box: bool = q["kind"] == "BOX"
		var at: Vector2 = model.corners[int(q["corner"])] if int(q["corner"]) >= 0 else (RaidBoardDrops.spot(model, int(q["street"]), stage.look.number(&"DROP_IN")) if box else model.middle(int(q["street"]))[0])
		_list.append({"kind": q["kind"], "at": at, "corner": q["corner"], "t": -stage.props.boxes.takes if box else (-ram_after if q["kind"] == "WALL" else (-walk if q.has("ran_in") else (-stage.props.jam.contact() if q["kind"] == "JAM" else 0.0)))})
		if q["kind"] in ["WALL", "BOX"]:
			stage.quiet(at, look.effect_radius * 1.6)
		if q["kind"] == "FOAM" and not q.has("ran_in"):
			stage.props.debris.throw(Vector3(at.x, 0, at.y) * look.metre, FOAM_FLUNG, "FOAM")
		var lit := {}
		var stands := {}
		for u: Dictionary in now["units"]:
			var id := int(u["id"])
			if (q["us"] as Array).has(id):
				stands[id] = int(u["corner"])
				var far := model.corners[int(u["corner"])].distance_to(at)
				var run := look.hit_hold + (0.0 if q["kind"] == "ORDERS" else far / look.spread_speed)  # orders come by radio
				if q["kind"] in ["FOAM", "FIRE"]:
					run = stage.effects.takes(q["kind"], far)
				elif q["kind"] == "JAM":
					run = stage.props.jam.contact() + far / look.spread_speed
				var wait := maxf(walk, run)
				_reached[id] = -wait
				stage.figures.knock(id, wait, q["kind"], at)  # JOIN (acts): where it comes from
				if q["kind"] == "FIRE":
					lit[int(u["corner"])] = wait
		var groups := lit.keys()
		groups.sort_custom(func(a: int, b: int) -> bool: return lit[a] < lit[b] or (lit[a] == lit[b] and a < b))
		for i in groups.size():
			_flares.append({"at": model.corners[groups[i]], "t": -float(lit[groups[i]]), "corner": groups[i], "ids": (q["us"] as Array).filter(func(id: int) -> bool: return stands[id] == groups[i]), "share": FLARE_KNOCKS[mini(i, FLARE_KNOCKS.size() - 1)], "last": i > 0 and i == groups.size() - 1, "spots": {}})


## Unit `id`, which one of these is on its way to, stands at city point `at`: there it is in `wait` seconds.
func meet(id: int, wait: float, at: Vector2) -> void:
	if not _reached.has(id):
		return
	_reached[id] = -wait
	if stage.figures.knocks.has(id):  # none on the map: nobody stands there
		stage.figures.knocks[id]["after"] = wait
	for q in _flares:
		var ids: Array = q["ids"]
		if ids.has(id) and ids.all(func(other: int) -> bool: return float(_reached[other]) <= -wait):  # the first of its group
			q["t"] = -wait
			q["at"] = at
			if q["last"]:  # it takes all of them at once
				stage.effects.ends_at(at, wait)
		if q["last"] and ids.has(id):
			q["spots"][id] = at
			for other: int in q["spots"]:
				var due := -stage.effects.fire_at(q["spots"][other])
				if due == INF:
					continue
				_reached[other] = -due
				if stage.figures.knocks.has(other):
					stage.figures.knocks[other]["after"] = due


## Something else than a trap knocks the camera now: `way` it goes first (1 long), `share` of a trap's knock.
func knock(way: Vector2, share: float) -> void:
	_knocks.append({"t": 0.0, "way": way, "share": share})


func clear() -> void:
	_list.clear()
	_knocks.clear()
	_flares.clear()
	_reached.clear()
	stage.figures.knocks.clear()
	kick = Vector2.ZERO
	queue_redraw()


## True while a hit is on or due.
func striking() -> bool:
	return not _list.is_empty()


## Seconds until the first thing that struck is down.
func due() -> float:
	return 0.0 if _list.is_empty() else maxf(0.0, -float(_list[0]["t"])) + look.hit_hold


## How much unit `id` jumps on the map: 1 as it is caught, falling to 0.
func jolt(id: int) -> float:
	var t := float(_reached.get(id, INF))
	return 0.0 if t < 0.0 else clampf(1.0 - t / look.hit_seconds, 0.0, 1.0)


## True while a hit is on its way to unit `id`.
func coming(id: int) -> bool:
	return float(_reached.get(id, 0.0)) < 0.0


## True in the blink in which unit `id` is caught.
func white(id: int) -> bool:
	var t := float(_reached.get(id, INF))
	return t >= 0.0 and t < look.hit_hold


func advance(delta: float) -> void:
	for id: int in _reached:
		_reached[id] += delta
	for at in stage.figures.slams(delta):
		if stage.effects.fire_at(at) == -INF:  # where it burns there is no dust left to rise
			stage.props.debris.dust(Vector3(at.x, 0.0, at.y) * look.metre, SLAM_DUST)
	if _list.is_empty() and _flares.is_empty() and _knocks.is_empty():
		return
	kick = Vector2.ZERO
	for q in _flares:
		var was := float(q["t"])
		q["t"] = was + delta
		if was < 0.0 and float(q["t"]) >= 0.0:
			var there := Vector3(q["at"].x, 0.0, q["at"].y) * look.metre
			stage.props.debris.sparks(there, roundi(FLARE_SPARKS * float(q["share"])), Vector3.ZERO)
			var goes_up := stage.effects.booms(q["at"], BOOM_NEAR)
			stage.props.debris.flash(there, BOOM_WIDE if goes_up else FLARE_WIDE * float(q["share"]), look.fire)
			if goes_up:  # the last of them hits as hard as the first
				q["boom"] = true
				q["share"] = BOOM_KNOCK
				stage.props.debris.ring(there, look.boom_ring * look.metre, look.lamp)
				stage.props.debris.throw(there, BOOM_FLUNG, "EMBERS")
		var share := float(q["t"]) / look.hit_seconds
		if share >= 0.0 and share < 1.0:
			kick += Vector2(0.45, -1.0) * _swing(share) * float(q["share"])
	_flares = _flares.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.hit_seconds)
	for q in _knocks:
		q["t"] += delta
		kick += (q["way"] as Vector2) * _swing(minf(1.0, float(q["t"]) / look.hit_seconds)) * float(q["share"])
	_knocks = _knocks.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.hit_seconds)
	for q in _list:
		if q["kind"] == "JAM" and float(q["t"]) < 0.0 and float(q["t"]) + delta >= 0.0:
			stage.props.debris.sparks(Vector3(q["at"].x, 0.0, q["at"].y) * look.metre, JAM_SPARKS, Vector3.ZERO)
		if q["kind"] == "FIRE" and float(q["t"]) <= 0.0 and float(q["t"]) + delta > 0.0:
			var car := Vector3(q["at"].x, 0.0, q["at"].y) * look.metre
			stage.props.debris.flash(car, CAR_FLASH, look.fire)
			stage.props.debris.sparks(car, CAR_SPARKS, Vector3.ZERO)
		q["t"] += delta
		var share := float(q["t"]) / look.hit_seconds
		if share >= 0.0 and share < 1.0:
			var way := Vector2(0.35, 1.0) if q["kind"] == "BOX" else Vector2.RIGHT.rotated(RaidBoardEffects.luck(int(q["corner"]) + 3) * TAU)
			kick += way * _swing(share) * (HEAVY if q["kind"] in ["BOX", "WALL"] else CAR_KNOCK if q["kind"] == "FIRE" else 1.0)
	_list = _list.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.hit_seconds)
	if _list.is_empty() and _flares.is_empty() and _knocks.is_empty():
		kick = Vector2.ZERO
	queue_redraw()


## How far (px) the camera swings `share` (0 to 1) of the way through a hit.
func _swing(share: float) -> float:
	return cos(share * TAU * SHAKES) * pow(1.0 - share, 2.0) * look.hit_kick * size.y / 1080.0 * lerpf(0.5, 1.0, stage.near())


# --- the light -----------------------------------------------------------------------------

func _draw() -> void:
	if _glow == null:
		var fade := Gradient.new()
		fade.set_color(0, Palette.NO_TINT)
		fade.set_color(1, Color(Palette.NO_TINT, 0.0))
		fade.add_point(0.35, Color(Palette.NO_TINT, 0.42))
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
	for q in _list:
		if float(q["t"]) >= 0.0 and q["kind"] in LIT:
			_shine(q["at"], look.trap_color(q["kind"]), float(q["t"]), FLARE_LIGHT if q["kind"] == "FIRE" else 1.0, FIRE_BLINK if q["kind"] == "FIRE" else BLINK)
	for q in _flares:
		if float(q["t"]) >= 0.0:
			_shine(q["at"], look.fire, float(q["t"]), lerpf(BOOM_LIGHT, BOOM_LOW, stage.near()) if q.has("boom") else FLARE_LIGHT * float(q["share"]), BOOM_BLINK if q.has("boom") else FIRE_BLINK)


## The light of a hit at city point `at`, `t` seconds after it, `much` times as strong as a trap's: `blink` of the way to white for a moment, then `tone`.
func _shine(at: Vector2, tone: Color, t: float, much: float, blink: float = BLINK) -> void:
	var share := clampf((t - look.hit_hold) / (look.hit_seconds - look.hit_hold), 0.0, 1.0)
	var r := maxf(stage.px(look.hit_wide), look.trap_px * 3.0 * size.y / 1080.0) * lerpf(0.75, 1.2, share)
	if share <= 0.0:
		tone = tone.lerp(Palette.NO_TINT, blink)
	draw_texture_rect(_glow, Rect2(stage.pixel(at) - Vector2(r, r * FLAT), Vector2(r, r * FLAT) * 2.0), false, Color(tone, minf(1.0, look.hit_light * much) * pow(1.0 - share, 2.0)))
