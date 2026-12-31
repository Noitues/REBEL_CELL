class_name RaidBoardPoses
extends RefCounted
## How the raid's unit models stand, walk and ram: for each part of a model (tools/art_pipeline/raid/build_raid_units.py) its turn and
## shift about its own joint, 1 = a trooper's height. RaidBoardRig hangs the parts on each other and adds what an act wants
## (RaidBoardActs). Pure functions of a unit's state, so the same moment always looks the same. Models face +z:
##   gait  radians walked: one turn is two steps. It comes from the distance covered, so feet and wheels never slide.
##   go    0 stands, 1 walks.
##   run   1 runs as fast as it can: long strides, bent forward; none: it walks.
##   t     seconds, for what it does while it stands. act 0 to 1: an act has it, and it does nothing of its own.
##   hit   1 at the moment a trap without an act of its own catches it, falling to 0; by = the piece: a jam pitches it forward, orders spin it
##         round, the dark makes it duck.
##   plays its legs do what an act asked for says (RaidBoardActsPlay), 0 to 1; minds: so does the rest of it.
##   spun  radians its wheels have turned by themselves.
##   ram   1 as it strikes a wall, falling to 0.

const STEP_SWING := 0.36
const KNEE_BEND := 0.55
## A trooper that stands has both feet about level: a foot that is set back goes behind the body, seen from so high up.
const STAND: Array[float] = [-0.1, 0.06]
const BOB := 0.03
## Who runs: how far its thighs swing, its knees bend, it bobs and is bent forward, and how much longer its strides are.
const RUN_SWING := 0.85
const RUN_KNEE := 1.5
const RUN_BOB := 0.09
const RUN_BENT := 0.42
const RUN_LONG := 0.8
## A model covers so many heights in a full turn of its gait: many legs take long, heavy strides.
const GAIT_LONG := {"SCOUT": 1.6, "TROOPER": 1.3, "BIKE": 1.3, "TRUCK": 1.3, "COMMANDER": 1.5}
## A foot of who has many is on the street for so much of a stride, and that high at most between.
const ON_GROUND := {"SCOUT": 0.32, "COMMANDER": 0.36}
const LIFTS := {"SCOUT": 0.13, "COMMANDER": 0.12}
## How deep a scout's body sinks as its feet come down, and nods and rolls with it (radians).
const SINKS := 0.05
const NODS := 0.07
const WHEEL_R := {"BIKE": 0.245, "TRUCK": 0.155}
const RAM_BACK := 0.16
## What hits do: how far a jam pitches forward, how deep the dark makes them duck.
const JAM_PITCH := 0.7
const DUCK := 0.35


## The state of a unit that stands still.
static func rest() -> Dictionary:
	return {"gait": 0.0, "go": 0.0, "t": 0.0, "act": 0.0, "hit": 0.0, "by": "", "ram": 0.0, "spun": 0.0}


## How the whole model of a unit of `kind` moves in state `s`: about the ground it stands on.
static func root(kind: String, s: Dictionary) -> Transform3D:
	return blow(s["by"], s["hit"]) * _own(kind, s)


## What a hit by piece `by` does to any model, `hit` 1 as it strikes and 0 when it has passed.
static func blow(by: String, hit: float) -> Transform3D:
	if hit <= 0.0:
		return Transform3D.IDENTITY
	match by:
		"JAM":
			return _at(Vector3(JAM_PITCH * sin(PI * hit) * hit, 0, 0))
		"ORDERS":
			return _at(Vector3(0, TAU * hit * hit, 0), Vector3(0, 0.12 * sin(PI * hit), 0))
		"DARK":
			return Transform3D(Basis.IDENTITY.scaled(Vector3(1.0 + 0.15 * hit, 1.0 - DUCK * hit, 1.0 + 0.15 * hit)), Vector3(0.05 * sin(hit * 30.0) * hit, 0, 0))
	return Transform3D(Basis.IDENTITY.scaled(Vector3(1.0 + 0.2 * hit, 1.0 - 0.25 * hit, 1.0 + 0.2 * hit)), Vector3.ZERO)


## Its own way to walk and ram.
static func _own(kind: String, s: Dictionary) -> Transform3D:
	var tilt := Vector3.ZERO
	var shift := Vector3.ZERO
	match kind:
		"BIKE":  # it leans as it goes
			tilt.z = 0.1 * sin(s["gait"] * 0.5) * s["go"]
		"TRUCK":
			tilt.x = 0.09 * s["ram"] + 0.02 * sin(s["gait"] * 2.0) * s["go"]
			tilt.z = 0.012 * sin(s["gait"]) * s["go"]
			shift.y = 0.03 * s["ram"]
		"TROOPER":
			tilt.z = 0.05 * sin(s["gait"]) * s["go"]
			tilt.x = lerpf(0.08, RUN_BENT, _runs(s)) * s["go"]
			shift.y = lerpf(BOB, RUN_BOB, _runs(s)) * (absf(cos(s["gait"])) - 1.0) * s["go"]
		"COMMANDER":
			tilt.x = 0.35 * RUN_BENT * _runs(s) * s["go"]
			tilt.z = 0.08 * sin(s["gait"]) * _runs(s) * s["go"]
	return Transform3D(Basis.from_euler(tilt), shift)


## How `part` of a model of `kind` moves in state `s`, about the point it turns on.
static func part(kind: String, part: String, s: Dictionary) -> Transform3D:
	if part.begins_with("shin"):
		return _at(Vector3(lerpf(KNEE_BEND, RUN_KNEE, _runs(s)) * maxf(0.0, -cos(s["gait"] + PI * part.right(1).to_int())) * s["go"], 0, 0)) if kind == "TROOPER" else Transform3D.IDENTITY
	if part.begins_with("leg"):
		return _at(Vector3(_thigh(part.right(1).to_int(), s), 0, 0)) if kind == "TROOPER" else Transform3D.IDENTITY
	if part.begins_with("wheel"):
		return _at(Vector3(s["gait"] * GAIT_LONG[kind] / TAU / WHEEL_R[kind] + (s["spun"] if part == "wheel1" or kind == "TRUCK" else 0.0), 0, 0))
	var t: float = s["t"]
	var still: float = (1.0 - s["go"]) * (1.0 - s["act"]) * (1.0 - float(s.get("minds", 0.0)))
	match part:
		"body":
			if kind == "SCOUT":  # two legs at a time come down and take its weight, and it rolls over them
				var down := cos((s["gait"] - PI * ON_GROUND["SCOUT"]) * 2.0)
				return _at(Vector3(-NODS * down * s["go"], 0, NODS * 0.8 * sin(s["gait"]) * s["go"]), Vector3(0, -SINKS * maxf(down, -0.4) * s["go"] + BOB * 0.4 * sin(t * 2.1) * still, 0))
			if kind == "COMMANDER":  # its body stays level
				return _at(Vector3.ZERO, Vector3(0, BOB * 0.4 * sin(t * 1.7) * still, 0))
		"head":
			return _at(Vector3(0, 0.5 * sin(t * 0.9) * still, 0))
		"arm":  # the rifle swings a little as it walks
			return _at(Vector3(0.05 * sin(t * 1.6) * still, lerpf(0.12, 0.4, _runs(s)) * sin(s["gait"]) * s["go"], 0))
		"ram":
			return _at(Vector3.ZERO, Vector3(0, 0.0, -RAM_BACK * s["ram"]))
		"aerial":
			return _at(Vector3(0.1 * sin(t * 6.0) * (0.2 + s["go"]), 0, 0.05 * sin(t * 5.0)))
	return Transform3D.IDENTITY


static func _at(turn: Vector3, shift: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), shift)


## How much it runs, 0 to 1.
static func _runs(s: Dictionary) -> float:
	return s.get("run", 0.0)


## How many heights a model of `kind` covers in a full turn of its gait.
static func long(kind: String, s: Dictionary) -> float:
	return float(GAIT_LONG[kind]) * (1.0 + RUN_LONG * _runs(s))


## How far (radians) thigh `i` of a trooper is swung: forward is less than 0.
static func _thigh(i: int, s: Dictionary) -> float:
	return lerpf(STEP_SWING, RUN_SWING, _runs(s)) * sin(s["gait"] + PI * i) * s["go"] + STAND[i % 2] * (1.0 - s["go"])


## Where foot `i` of a machine with many legs is in its stride, from where it stands: on the street it stays on its spot while the body goes on,
## then it is swung forward. Every other leg takes turns.
static func stride(kind: String, i: int, s: Dictionary) -> Vector3:
	if not ON_GROUND.has(kind) or s["go"] <= 0.0:
		return Vector3.ZERO
	var on: float = ON_GROUND[kind]
	var half: float = on * long(kind, s) * 0.5
	var c := fposmod(s["gait"] / TAU + 0.5 * (i % 2), 1.0)
	if c < on:
		return Vector3(0, 0, lerpf(half, -half, c / on)) * s["go"]
	var swing := (c - on) / (1.0 - on)
	return Vector3(0, LIFTS[kind] * (1.0 + _runs(s)) * sin(PI * swing), lerpf(-half, half, smoothstep(0.0, 1.0, swing))) * s["go"]
