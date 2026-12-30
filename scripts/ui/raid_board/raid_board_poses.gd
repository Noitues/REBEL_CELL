class_name RaidBoardPoses
extends RefCounted
## How the raid's unit models move: for each part of a model (tools/art_pipeline/raid/build_raid_units.py) its turn and
## shift from where it was built, 1 = the model's height. Pure functions of a unit's state, so the same moment always
## looks the same. Models face +z:
##   gait  radians walked: one turn is two steps. It comes from the distance covered, so feet and wheels never slide.
##   go    0 stands, 1 walks.
##   t     seconds, for what it does while it stands. held 0 or 1. hit 1 at the moment a trap catches it, falling to 0.
##   by    the piece that hit it: fire throws it up, a jam pitches it forward, orders spin it round, the dark makes it duck.
##   ram   1 as it strikes a wall, falling to 0.

const STEP_SWING := 0.36
const KNEE_BEND := 0.55
## A trooper that stands has both feet about level: a foot that is set back goes behind the body, seen from so high up.
const STAND: Array[float] = [-0.1, 0.06]
const CROUCH := 0.0
const TURNED := 0.0
const STEP_LIFT := 0.09
const BOB := 0.03
## From a trooper's hip to its knee, for the leg on +x (as build_raid_units.py places them).
const THIGH := Vector3(0.055, -0.245, 0.045)
## Radians a wheel turns for one of the gait: a model covers GAIT_LONG heights in a full turn of it.
const GAIT_LONG := 1.3
const WHEEL_R := {"BIKE": 0.245, "TRUCK": 0.155}
const RAM_BACK := 0.16
## What hits do: how high fire throws, how far a jam pitches forward, how deep the dark makes them duck.
const FIRE_UP := 0.45
const JAM_PITCH := 0.7
const DUCK := 0.35


## The state of a unit that stands still.
static func rest() -> Dictionary:
	return {"gait": 0.0, "go": 0.0, "t": 0.0, "held": 0.0, "hit": 0.0, "by": "", "ram": 0.0}


## How the whole model of a unit of `kind` moves in state `s`: about the ground it stands on.
static func root(kind: String, s: Dictionary) -> Transform3D:
	return blow(s["by"], s["hit"]) * _own(kind, s)


## What a hit by piece `by` does to any model, `hit` 1 as it strikes and 0 when it has passed.
static func blow(by: String, hit: float) -> Transform3D:
	if hit <= 0.0:
		return Transform3D.IDENTITY
	match by:
		"FIRE":
			return _at(Vector3(0, 0, 0.25 * sin(hit * TAU)), Vector3(0, FIRE_UP * sin(PI * hit), 0))
		"JAM":
			return _at(Vector3(JAM_PITCH * sin(PI * hit) * hit, 0, 0))
		"ORDERS":
			return _at(Vector3(0, TAU * hit * hit, 0), Vector3(0, 0.12 * sin(PI * hit), 0))
		"DARK":
			return Transform3D(Basis.IDENTITY.scaled(Vector3(1.0 + 0.15 * hit, 1.0 - DUCK * hit, 1.0 + 0.15 * hit)), Vector3(0.05 * sin(hit * 30.0) * hit, 0, 0))
	return Transform3D(Basis.IDENTITY.scaled(Vector3(1.0 + 0.2 * hit, 1.0 - 0.25 * hit, 1.0 + 0.2 * hit)), Vector3.ZERO)


## Its own way to walk, hold and ram.
static func _own(kind: String, s: Dictionary) -> Transform3D:
	var tilt := Vector3.ZERO
	var shift := Vector3.ZERO
	match kind:
		"BIKE":
			# it leans as it goes; held, it stands on its brakes and its back wheel slips
			tilt.z = 0.1 * sin(s["gait"] * 0.5) * s["go"] + s["held"] * 0.09 * sin(s["t"] * 19.0)
			tilt.x = 0.04 * s["held"]
		"TRUCK":
			tilt.x = 0.09 * s["ram"] + 0.02 * sin(s["gait"] * 2.0) * s["go"]
			tilt.z = 0.012 * sin(s["gait"]) * s["go"] + 0.02 * sin(s["t"] * 23.0) * s["held"]
			shift.y = 0.03 * s["ram"]
		"TROOPER":
			tilt.z = 0.05 * sin(s["gait"]) * s["go"] + 0.05 * sin(s["t"] * 6.0) * s["held"]
			tilt.x = 0.09 * s["go"]
			tilt.y = TURNED * (1.0 - s["go"])
			shift.y = BOB * (absf(cos(s["gait"])) - 1.0) * s["go"] - CROUCH * (1.0 - s["go"])
		_:
			tilt.z = 0.04 * sin(s["t"] * 7.0) * s["held"]
	return Transform3D(Basis.from_euler(tilt), shift)


## How `part` of a model of `kind` moves in state `s`, about the point it turns on.
static func part(kind: String, part: String, s: Dictionary) -> Transform3D:
	if part.begins_with("shin"):
		return _shin(part.right(1).to_int(), s)
	if part.begins_with("leg"):
		return _at(Vector3(_thigh(part.right(1).to_int(), s), 0, 0)) if kind == "TROOPER" else _leg(kind, part.right(1).to_int(), s)
	if part.begins_with("wheel"):
		return _at(Vector3(s["gait"] * GAIT_LONG / TAU / WHEEL_R[kind] + s["held"] * s["t"] * (9.0 if part == "wheel1" or kind == "TRUCK" else 0.0), 0, 0))
	var t: float = s["t"]
	var still: float = 1.0 - s["go"]
	match part:
		"body":
			if kind == "SCOUT" or kind == "COMMANDER":
				return _at(Vector3(0.03 * sin(s["gait"]) * s["go"], 0, 0.03 * s["held"] * sin(t * 13.0)), Vector3(0, BOB * (0.5 * sin(s["gait"] * 2.0) * s["go"] + 0.4 * sin(t * 2.1) * still) - 0.08 * s["held"], 0))
		"head":
			var stoop: float = BOB * 0.4 * sin(t * 2.1) * still - 0.08 * s["held"] if kind == "COMMANDER" else 0.0
			return _at(Vector3(0, 0.5 * sin(t * 0.9) * still, 0.12 * s["held"] * sin(t * 5.0)), Vector3(0, stoop, 0))
		"arm":
			# the rifle swings a little as it walks; caught, it is wrenched about
			return _at(Vector3(0.05 * sin(t * 1.6) * still - 0.35 * s["hit"], 0.12 * sin(s["gait"]) * s["go"] + 0.35 * s["held"] * sin(t * 4.3), 0))
		"ram":
			return _at(Vector3.ZERO, Vector3(0, 0.0, -RAM_BACK * s["ram"]))
		"aerial":
			return _at(Vector3(0.1 * sin(t * 6.0) * (0.2 + s["go"]) - 0.4 * s["hit"], 0, 0.08 * sin(t * 5.0)))
	return Transform3D.IDENTITY


static func _at(turn: Vector3, shift: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), shift)


## How far (radians) thigh `i` of a trooper is swung: forward is less than 0. Held, it strains.
static func _thigh(i: int, s: Dictionary) -> float:
	return STEP_SWING * sin(s["gait"] + PI * i) * s["go"] + STAND[i % 2] * (1.0 - s["go"]) - 0.12 * s["held"] * maxf(0.0, sin(s["t"] * 5.0 + i * PI))


## The shin hangs from its thigh and bends as the leg comes forward.
static func _shin(i: int, s: Dictionary) -> Transform3D:
	var turn := Basis(Vector3.RIGHT, _thigh(i, s))
	var thigh := THIGH * Vector3(-1.0 if i == 0 else 1.0, 1, 1)
	return Transform3D(turn * Basis(Vector3.RIGHT, KNEE_BEND * maxf(0.0, -cos(s["gait"] + PI * i)) * s["go"]), turn * thigh - thigh)


## Leg `i` of a machine with many: it sweeps along the way it walks and lifts on the way back; every other one takes turns.
static func _leg(kind: String, i: int, s: Dictionary) -> Transform3D:
	var at: float = s["gait"] + PI * (i % 2)
	var side: float = -1.0 if i in ([1, 2] if kind == "SCOUT" else [0, 1, 2]) else 1.0  # those on +x sweep the other way round
	var sweep: float = 0.38 * sin(at) * s["go"] * side + 0.06 * s["held"] * sin(s["t"] * 11.0 + i * 2.0)
	return Transform3D(Basis(Vector3.UP, sweep), Vector3(0, STEP_LIFT * maxf(0.0, cos(at)) * s["go"], 0))
