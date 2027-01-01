class_name RaidBoardRigs
extends RaidBoardPart
## What is done to a trap that lies there (board plan_extras): DOUBLE UP slaps on it and a second of its kind slides out under it, TRIPWIRES
## stand a peg left, a peg right, and the wire between them snaps tight and hums. Its numbers are in content/config/raid_shots/hand.tres.

const DOUBLED := "doubled"
const WIRED := "wired"
## How much longer a peg is as it comes down, and how often the wire swings.
const PEG_FROM := 2.4
const SWINGS := 2.0
const POINTS := 14
## How far (radii of the trap) a peg stands from the middle, and how thick wire and pegs are (px), each on its dark rim.
const LONG := 2.15
const WIRE := Vector2(4.5, 9.0)
const POST := Vector2(7.0, 12.0)

var _new: Dictionary = {}  # corner -> {what, t: seconds since it was done}


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_new.clear()


func takes(what: StringName) -> bool:
	return what == RIGS


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_new.clear()
	if jump or before.is_empty() or Settings.reduce_motion or not frame["did"] in [DOUBLED, WIRED]:
		return
	var had := {}
	for t: Dictionary in before["traps"]:
		had[int(t["corner"])] = t
	for t: Dictionary in frame["traps"]:
		var n := int(t["corner"])
		var key := "twin" if frame["did"] == DOUBLED else "wired"
		if had.has(n) and t[key] and not had[n][key]:
			_new[n] = {"what": frame["did"], "t": 0.0}


func finishes() -> void:
	_new.clear()


func advance(delta: float) -> void:
	for n: int in _new.keys():
		_new[n]["t"] = float(_new[n]["t"]) + delta
		if float(_new[n]["t"]) >= (_n(&"TWIN_SLAP") + _n(&"TWIN_SLIDE") if _new[n]["what"] == DOUBLED else _n(&"PEG") * 2.0 + _n(&"WIRE_SNAP") + _n(&"WIRE_HUM")):
			_new.erase(n)


## Seconds since `what` was done to the trap on corner `n` (INF: before now).
func since(n: int, what: String) -> float:
	return float(_new[n]["t"]) if _new.has(n) and _new[n]["what"] == what else INF


func draws(layer: StringName, on: Control) -> void:
	var marks := view.marks
	if not layer in [&"pieces", &"over"] or marks.frame().is_empty() or view.stage.near() >= 0.5:
		return
	var flat := marks._tipped()
	for t: Dictionary in marks.frame()["traps"]:
		var n := int(t["corner"])
		var told := marks._told_trap(t)
		if not (t["twin"] or t["wired"]) or told.get("hide", false):
			continue
		var at: Vector2 = marks.fan.at(n) + told.get("by", Vector2.ZERO)
		on.draw_set_transform(at * Vector2(0.0, 1.0 - flat), 0.0, Vector2(1.0, flat))
		var r := view.look.trap_px * marks.k()
		if layer == &"over":
			_slap(on, at, r, since(n, DOUBLED))
		else:
			if t["wired"]:
				_wire(on, at, r, since(n, WIRED))
			if t["twin"]:
				_twin(on, t, at, r, since(n, DOUBLED))
	on.draw_set_transform(Vector2.ZERO)


## DOUBLE UP comes down on the trap; as its twin slides out it is gone.
func _slap(on: Control, at: Vector2, r: float, t: float) -> void:
	var down := t / _n(&"TWIN_SLAP")
	var left := 1.0 - clampf((t - _n(&"TWIN_SLAP")) / _n(&"TWIN_SLIDE"), 0.0, 1.0)
	if t == INF or left <= 0.0:
		return
	var big := lerpf(_n(&"HAND_NEAR"), 1.0, minf(1.0, down * down))
	RaidBoardGlyphs.trap_sticker(on, RaidBoardHands.DOUBLE, at, r * big, view.look.piece_color(RaidBoardHands.DOUBLE), 1.0 - minf(1.0, down), 0.0, left)


func _twin(on: Control, t: Dictionary, at: Vector2, r: float, since_done: float) -> void:
	var out := clampf((since_done - _n(&"TWIN_SLAP")) / _n(&"TWIN_SLIDE"), 0.0, 1.0)
	if out <= 0.0:
		return
	out = 1.0 - (1.0 - out) * (1.0 - out)
	var tone := view.look.trap_color(t["kind"]).darkened(0.25) if int(t["cool"]) == 0 else Palette.DISABLED
	RaidBoardGlyphs.trap_sticker(on, t["kind"], at + RaidBoardMarks.TWIN_AT * r * out, r, view.look.piece_color(RaidBoardHands.DOUBLE).lerp(tone, out), 0.0)


## The wire and its pegs, `t` seconds after it was set.
func _wire(on: Control, at: Vector2, r: float, t: float) -> void:
	var k := view.marks.k()
	var ends: Array[Vector2] = [at + Vector2(-LONG, 0.5) * r, at + Vector2(LONG, -0.35) * r]
	var tight := clampf((t - _n(&"PEG") * 2.0) / _n(&"WIRE_SNAP"), 0.0, 1.0)
	if tight > 0.0:
		var hum := clampf((t - _n(&"PEG") * 2.0 - _n(&"WIRE_SNAP")) / _n(&"WIRE_HUM"), 0.0, 1.0)
		var far := sin(hum * TAU * SWINGS) * (1.0 - hum) * _n(&"WIRE_SWING") * k if t < INF else 0.0
		var side := (ends[1] - ends[0]).normalized().orthogonal()
		var line := PackedVector2Array()
		for i in POINTS + 1:
			var share := float(i) / POINTS
			line.append(ends[0].lerp(ends[1], share * tight) + side * far * sin(share * PI))
		var flash := t - _n(&"PEG") * 2.0 < _n(&"WIRE_SNAP") + _n(&"WIRE_FLASH")
		on.draw_polyline(line, Palette.VINYL_EXTRUDE, WIRE.y * k, true)
		on.draw_polyline(line, Palette.STICKER_DIE_CUT if flash else view.look.upgrade_color(&"WIRES"), WIRE.x * (1.4 if flash else 1.0) * k, true)
	for i in 2:
		var down := clampf((t - _n(&"PEG") * i) / _n(&"PEG"), 0.0, 1.0)
		if down <= 0.0:
			continue
		var high := lerpf(PEG_FROM, 1.0, down * down)
		on.draw_line(ends[i] + Vector2(0, -0.8 * high) * r, ends[i] + Vector2(0, 0.4) * r, Palette.VINYL_EXTRUDE, POST.y * k, true)
		on.draw_line(ends[i] + Vector2(0, -0.72 * high) * r, ends[i] + Vector2(0, 0.35) * r, Palette.STICKER_DIE_CUT, POST.x * k, true)
