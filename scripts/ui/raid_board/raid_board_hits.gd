class_name RaidBoardHits
extends Control
## The moment a trap springs, a container lands or a wall breaks: a trap's own light falls on the street for a blink as its effect rushes
## out, foam is flung about; whoever is caught reacts as it reaches them, and the camera takes a knock. Dust and stones are
## RaidBoardDebris'. View only, and over in a third of a second.

## What has a light of its own.
const LIT := ["FOAM", "FIRE", "JAM", "ORDERS", "DARK"]
## Light on the street, as steep as the camera sees it.
const FLAT := 0.8
## Knocks of the camera in one hit.
const SHAKES := 2.5
## A container is this much heavier than a trap.
const HEAVY := 1.8
const FOAM_FLUNG := 14

var look: RaidBoardLookData
var stage: RaidBoardStage
var model: RaidBoardModel
## Where the camera is knocked to now (px).
var kick := Vector2.ZERO
var _glow: GradientTexture2D
var _list: Array[Dictionary] = []  # {kind, at: city metres, corner (-1 = none), t: seconds since it struck, less than 0 before}
var _reached: Dictionary = {}  # unit id -> seconds since it was caught, less than 0 before


func _init(p_look: RaidBoardLookData, p_stage: RaidBoardStage) -> void:
	look = p_look
	stage = p_stage
	name = "Hits"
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
	var box := RaidBoardMarks.fresh_box(before, now)
	if box >= 0:
		out.append({"kind": "BOX", "corner": -1, "street": box, "us": []})
	for e: float in before["roadblocks"]:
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
		var at: Vector2 = model.corners[int(q["corner"])] if int(q["corner"]) >= 0 else model.middle(int(q["street"]))[0]
		_list.append({"kind": q["kind"], "at": at, "corner": q["corner"], "t": -look.drop_seconds if box else (-look.ram_charge if q["kind"] == "WALL" else 0.0)})
		if q["kind"] in ["WALL", "BOX"]:
			stage.quiet(at, look.effect_radius * 1.6)
		if q["kind"] == "FOAM":
			stage.props.debris.throw(Vector3(at.x, 0, at.y) * look.metre, FOAM_FLUNG, "FOAM")
		for u: Dictionary in now["units"]:
			var id := int(u["id"])
			if (q["us"] as Array).has(id):
				var wait := maxf(walk, look.hit_hold + (0.0 if q["kind"] == "ORDERS" else model.corners[int(u["corner"])].distance_to(at) / look.spread_speed))  # orders come by radio
				_reached[id] = -wait
				stage.figures.knock(id, wait, q["kind"])


func clear() -> void:
	_list.clear()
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
	if _list.is_empty():
		return
	kick = Vector2.ZERO
	for q in _list:
		q["t"] += delta
		var share := float(q["t"]) / look.hit_seconds
		if share >= 0.0 and share < 1.0:
			var way := Vector2(0.35, 1.0) if q["kind"] == "BOX" else Vector2.RIGHT.rotated(RaidBoardEffects.luck(int(q["corner"]) + 3) * TAU)
			kick += way * cos(share * TAU * SHAKES) * pow(1.0 - share, 2.0) * look.hit_kick * size.y / 1080.0 * lerpf(0.5, 1.0, stage.near()) * (HEAVY if q["kind"] in ["BOX", "WALL"] else 1.0)
	_list = _list.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.hit_seconds)
	if _list.is_empty():
		kick = Vector2.ZERO
	queue_redraw()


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
			var share := clampf((float(q["t"]) - look.hit_hold) / (look.hit_seconds - look.hit_hold), 0.0, 1.0)
			var r := maxf(stage.px(look.hit_wide), look.trap_px * 3.0 * size.y / 1080.0) * lerpf(0.75, 1.2, share)
			var tone := look.trap_color(q["kind"])
			if share <= 0.0:
				tone = tone.lerp(Palette.NO_TINT, 0.5)
			draw_texture_rect(_glow, Rect2(stage.pixel(q["at"]) - Vector2(r, r * FLAT), Vector2(r, r * FLAT) * 2.0), false, Color(tone, look.hit_light * pow(1.0 - share, 2.0)))
