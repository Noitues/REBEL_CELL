class_name RaidBoardHits
extends Control
## The moment a trap springs, a container lands or a wall breaks: a flat print in the piece's own shape stands for a blink, then opens
## as the effect rushes out from under it; whoever is caught reacts as it reaches them, and the camera takes a knock. FOAM splats, FIRE
## bursts in spikes, a JAM slams like a stop sign and brakes down its streets, FALSE ORDERS turn backwards like a saw, a BLACKOUT pops
## and falls into itself. View only, and gone in a third of a second.

const POINTS := 72
const BITS := 11
## The dark rim and the white die-cut round the print (shares of its radius).
const RIM := 1.13
const CUT := 1.06
## How far it opens, and how flat dust lies on the street.
const OPEN := 1.5
const FLAT := 0.6
## Knocks of the camera in one hit.
const SHAKES := 2.5
## A container is this much heavier than a trap.
const HEAVY := 1.8

var look: RaidBoardLookData
var stage: RaidBoardStage
var model: RaidBoardModel
## Where the camera is knocked to now (px).
var kick := Vector2.ZERO
var _list: Array[Dictionary] = []  # {kind, at: city metres, corner (-1 = none), t: seconds since it struck, less than 0 before}
var _reached: Dictionary = {}  # unit id -> seconds since it was caught, less than 0 before


func _init(p_look: RaidBoardLookData, p_stage: RaidBoardStage) -> void:
	look = p_look
	stage = p_stage
	name = "Hits"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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
		_list.append({"kind": q["kind"], "at": at, "corner": q["corner"], "t": -look.drop_seconds if box else 0.0})
		for u: Dictionary in now["units"]:
			var id := int(u["id"])
			if (q["us"] as Array).has(id):
				var wait := maxf(walk, look.hit_hold + model.corners[int(u["corner"])].distance_to(at) / look.spread_speed)
				_reached[id] = -wait
				stage.figures.knock(id, wait, q["kind"])


func clear() -> void:
	_list.clear()
	_reached.clear()
	stage.figures.knocks.clear()
	kick = Vector2.ZERO
	queue_redraw()


## True while a print is on the board or due.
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
			kick += way * cos(share * TAU * SHAKES) * pow(1.0 - share, 2.0) * look.hit_kick * size.y / 1080.0 * lerpf(0.5, 1.0, stage.near()) * (HEAVY if q["kind"] == "BOX" else 1.0)
	_list = _list.filter(func(q: Dictionary) -> bool: return float(q["t"]) < look.hit_seconds)
	if _list.is_empty():
		kick = Vector2.ZERO
	queue_redraw()


# --- the prints ----------------------------------------------------------------------------

## How far the edge of `kind`'s print is from its middle (0 to 1) in direction `turn` (0 to 1 round it).
static func edge(kind: String, turn: float) -> float:
	match kind:
		"FOAM":
			return 0.76 + 0.24 * pow(absf(sin(turn * PI * 9.0)), 0.6)
		"FIRE":
			var spike := turn * 12.0
			var i := int(spike) % 12
			return lerpf(0.5, 0.78 + 0.22 * RaidBoardEffects.luck(i + 17), 1.0 - absf(fposmod(spike, 1.0) * 2.0 - 1.0))
		"JAM":
			return 0.92 / cos((fposmod(turn * 8.0, 1.0) - 0.5) * TAU / 8.0)
		"ORDERS":
			return 0.68 + 0.32 * fposmod(turn * 8.0, 1.0)
		"DARK":
			var a := turn * TAU
			return pow(pow(absf(cos(a)), 0.66) + pow(absf(sin(a)), 0.66), -1.5)
	return 0.74 + 0.26 * absf(sin(turn * PI * 7.0 + 0.6))


func _draw() -> void:
	for q in _list:
		if float(q["t"]) >= 0.0:
			_print(q)


func _print(q: Dictionary) -> void:
	var kind: String = q["kind"]
	var at := stage.pixel(q["at"])
	var r := maxf(stage.px(look.hit_wide), look.trap_px * 2.6 * size.y / 1080.0)
	var tone := look.trap_color(kind) if not kind in ["BOX", "WALL"] else look.stone.lightened(0.45)
	var t: float = q["t"]
	var share := clampf((t - look.hit_hold) / (look.hit_seconds - look.hit_hold), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - share, 3.0)
	var grown := lerpf(0.7, 1.0, clampf(t / (look.hit_hold * 0.5), 0.0, 1.0))
	var hole := ease_out
	if kind == "DARK":  # falls into itself
		grown *= 1.0 - ease_out
		hole = 0.0
	else:
		grown *= lerpf(1.0, OPEN, ease_out)
	var turn := -0.35 * ease_out if kind == "ORDERS" else 0.0
	if kind == "JAM":
		_brakes(int(q["corner"]), at, r, ease_out)
	if hole < 0.98 and grown > 0.02:
		_shape(kind, at, r * grown * RIM, hole, turn, Palette.VINYL_EXTRUDE)
		_shape(kind, at, r * grown * CUT, hole, turn, Palette.STICKER_DIE_CUT)
		_shape(kind, at, r * grown, minf(1.0, hole * 1.03), turn, tone)
		if share <= 0.0:
			_shape(kind, at, r * grown * 0.62, 0.0, turn, Palette.STICKER_DIE_CUT)
	if kind != "JAM" and share > 0.0:
		_scatter(kind, at, r, share, ease_out, tone)


## `kind`'s print, `r` px in radius, open from the middle by `hole` (0 to 1).
func _shape(kind: String, at: Vector2, r: float, hole: float, turn: float, color: Color) -> void:
	var flat := Vector2(1.0, FLAT) if kind in ["BOX", "WALL"] else Vector2.ONE
	var pts := PackedVector2Array()
	var order := PackedInt32Array()
	for i in POINTS:
		var far := (Vector2.UP * r * edge(kind, float(i) / POINTS)).rotated(TAU * (float(i) / POINTS + turn)) * flat
		pts.append(at + far)
		pts.append(at + far * hole)
		var n := (i + 1) % POINTS * 2
		order.append_array([i * 2, n, i * 2 + 1, i * 2 + 1, n, n + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, pts, PackedColorArray([color]))


## A JAM's brake marks: two bars down each street that meets there.
func _brakes(corner: int, at: Vector2, r: float, gone: float) -> void:
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if int(s["a"]) != corner and int(s["b"]) != corner:
			continue
		var line := model.course(i)
		var d := (line[1] - line[0] if int(s["a"]) == corner else line[line.size() - 2] - line[line.size() - 1]).normalized()
		var side := d.orthogonal() * r * 0.2
		for k: float in [-1.0, 1.0]:
			var a := at + side * k + d * r * lerpf(0.9, 2.1, gone)
			var b := at + side * k + d * r * lerpf(1.5, 2.2, gone)
			if a.distance_to(b) > 1.0:
				draw_line(a, b, Palette.VINYL_EXTRUDE, r * 0.17)
				draw_line(a, b, look.enemy, r * 0.1)


## What flies off: drops of foam, sparks, arrowheads that turn back, broken lamps, chips of stone.
func _scatter(kind: String, at: Vector2, r: float, share: float, gone: float, tone: Color) -> void:
	for i in BITS:
		var d := Vector2.UP.rotated(TAU * (i + 0.7 * RaidBoardEffects.luck(i + 5)) / BITS)
		var far := r * lerpf(0.9, 1.7 + 0.7 * RaidBoardEffects.luck(i + 23), gone)
		var big := r * (0.07 + 0.08 * RaidBoardEffects.luck(i + 41)) * (1.0 - share)
		var p := at + d * far
		if big < 0.5:
			continue
		match kind:
			"FOAM":
				draw_circle(p, big * 1.4, Palette.VINYL_EXTRUDE, true, -1.0, true)
				draw_circle(p, big * 1.1, tone, true, -1.0, true)
			"FIRE":
				draw_line(p - d * big * 3.0, p + d * big * 2.0, Palette.VINYL_EXTRUDE, big * 1.3)
				draw_line(p - d * big * 2.6, p + d * big * 1.6, Palette.RESIST_GOLD, big * 0.7)
			"ORDERS":
				var n := d.orthogonal() * big * 1.8
				var arrow := PackedVector2Array([p + d * big + n, p - d * big, p + d * big - n])
				draw_polyline(arrow, Palette.VINYL_EXTRUDE, big * 1.7)
				draw_polyline(arrow, tone, big)
			_:
				var turn := share * 5.0 + i
				var chip := PackedVector2Array()
				for k in 3:
					chip.append(p + Vector2.UP.rotated(turn + k * TAU / 3.0) * big * (1.7 if k == 0 else 1.1))
				draw_colored_polygon(chip, Palette.NOTE_YELLOW if kind == "DARK" else tone)
