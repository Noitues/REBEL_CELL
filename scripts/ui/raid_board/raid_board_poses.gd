class_name RaidBoardPoses
extends RefCounted
## How the raid's unit models move: for each part of a model (tools/art_pipeline/raid/build_raid_units.py) its turn and
## shift from where it was built, 1 = the model's height. Pure functions of a unit's state, so the same moment always
## looks the same:
##   gait  radians walked: one turn is two steps. It comes from the distance covered, so feet and wheels never slide.
##   go    0 stands, 1 walks.
##   way   where it goes: x right, y towards the viewer.
##   t     seconds, for what it does while it stands. held 0 or 1. hit 1 at the moment a trap catches it, falling to 0.
##   by    the piece that hit it: fire throws it up, a jam pitches it forward, orders spin it round, the dark makes it duck.
##   ram   1 as it strikes a wall, falling to 0.

const STEP_SWING := 0.42
const STEP_LIFT := 0.09
const BOB := 0.03
## Radians a wheel turns for one of the gait: a model covers GAIT_LONG heights in a full turn of it.
const GAIT_LONG := 1.3
const WHEEL_R := {"BIKE": 0.345, "TRUCK": 0.205}
const RAM_BACK := 0.24
## What hits do: how high fire throws, how far a jam pitches forward, how deep the dark makes them duck.
const FIRE_UP := 0.45
const JAM_PITCH := 0.7
const DUCK := 0.35


## The state of a unit that stands still.
static func rest() -> Dictionary:
	return {"gait": 0.0, "go": 0.0, "way": Vector2.DOWN, "t": 0.0, "held": 0.0, "hit": 0.0, "by": "", "ram": 0.0}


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
	var up := 0.0
	var squash: float = 1.0 - 0.2 * s["hit"]
	match kind:
		"BIKE":
			# up on its back wheel as it pulls away; held, that wheel slips
			tilt.z = 0.16 * s["go"] + s["held"] * 0.05 * sin(s["t"] * 21.0)
			up = 0.02 * absf(sin(s["gait"] * 2.0)) * s["go"]
			var back := Vector3(-0.35, 0, 0)
			return Transform3D(Basis.IDENTITY, back) * Transform3D(Basis.from_euler(tilt).scaled(Vector3(1.0, squash, 1.0)), Vector3(0, up, 0) - back)
		"TRUCK":
			tilt.x = -0.2 * s["ram"] + 0.06 * sin(s["gait"] * 2.0) * s["go"]
			tilt.z = 0.03 * sin(s["gait"]) * s["go"] + 0.035 * sin(s["t"] * 23.0) * s["held"]
			up = 0.05 * s["ram"] + 0.03 * absf(sin(s["gait"] * 2.0)) * s["go"]
		"TROOPER":
			tilt.z = 0.07 * sin(s["gait"]) * s["go"] + 0.05 * sin(s["t"] * 6.0) * s["held"]
			up = BOB * absf(cos(s["gait"])) * s["go"]
		_:
			tilt.z = 0.05 * sin(s["t"] * 7.0) * s["held"]
	return Transform3D(Basis.from_euler(tilt).scaled(Vector3(2.0 - squash, squash, 2.0 - squash)), Vector3(0, up, 0))


## How `part` of a model of `kind` moves in state `s`, about the point it turns on.
static func part(kind: String, part: String, s: Dictionary) -> Transform3D:
	if part.begins_with("leg"):
		return _leg(kind, part.right(1).to_int(), s)
	if part.begins_with("wheel"):
		var spin: float = s["gait"] * GAIT_LONG / TAU / WHEEL_R[kind] + s["held"] * s["t"] * 9.0
		return Transform3D(Basis(Vector3.FORWARD if kind == "BIKE" else Vector3.RIGHT, spin), Vector3.ZERO)
	var t: float = s["t"]
	var way := Vector3(s["way"].x, 0, s["way"].y)
	match part:
		"body":
			if kind == "SCOUT" or kind == "COMMANDER":
				return _at(Vector3(0.03 * way.z, 0, -0.05 * way.x) * s["go"], Vector3(0, BOB * (sin(s["gait"] * 2.0) * s["go"] + 0.5 * sin(t * 2.1) * (1.0 - s["go"])) - 0.1 * s["held"], 0))
		"head":
			return _at(Vector3(0, 0.35 * way.x * s["go"] + 0.4 * sin(t * 0.9) * (1.0 - s["go"]), 0.12 * s["held"]))
		"arm":
			if kind == "COMMANDER":  # points where they are to go, and beats time while they stand
				return _at(Vector3(0, 0, -0.5 * way.x * s["go"] + 0.22 * maxf(0.0, sin(t * 3.2)) * (1.0 - s["go"]) + 0.4 * s["held"]))
			return _at(Vector3(-0.45 * sin(s["gait"]) * s["go"], 0, -0.1 * absf(sin(t * 1.6)) + s["held"] * 0.45 * sin(t * 9.0)))
		"shield":
			# braced: up and forward when a trap hits, held high while it lasts
			var brace := maxf(s["held"], s["hit"])
			return _at(Vector3(-0.16 * brace + 0.05 * sin(s["gait"]) * s["go"], 0, 0.06 * sin(t * 1.3)), Vector3(0.0, 0.1 * brace + 0.012 * sin(t * 2.0), 0.08 * s["hit"]))
		"rider":
			return _at(Vector3(0, 0, -0.16 * s["go"] + 0.05 * sin(t * 1.8) + 0.12 * s["held"] * sin(t * 13.0)))
		"ram":
			return _at(Vector3.ZERO, Vector3(0, 0.0, -RAM_BACK * s["ram"]))
		"eye":
			var look := Vector3(sin(t * 0.8), 0.6 * sin(t * 1.27), 0).lerp(Vector3(way.x, -way.z, 0), s["go"])
			return _at(Vector3(-0.3 * look.y, 0.4 * look.x, 0), Vector3(0.03 * look.x, 0.03 * look.y, 0))
		"aerial":
			return _at(Vector3(0, 0, 0.14 * sin(t * 5.0) * (0.3 + s["go"]) + 0.3 * s["hit"]))
		"officer":
			return _at(Vector3(0.05 * sin(t * 2.1), 0.3 * way.x * s["go"] + 0.2 * sin(t * 0.7) * (1.0 - s["go"]), 0))
		"horn0", "horn1":
			var shout := maxf(0.0, sin(t * 12.0)) * maxf(0.0, sin(t * 1.9))
			return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (1.0 + 0.22 * shout)), Vector3.ZERO)
	return Transform3D.IDENTITY


static func _at(turn: Vector3, shift: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), shift)


## Leg `i` swings along the way it walks and lifts on the way back; many legs take turns. Held, they strain.
static func _leg(kind: String, i: int, s: Dictionary) -> Transform3D:
	var turns := {"SCOUT": 1.0 / 3.0, "COMMANDER": 2.0 / 5.0}
	var at: float = s["gait"] + TAU * i * float(turns.get(kind, 0.5))
	var way := Vector3(s["way"].x, 0, s["way"].y)
	var axis := way.cross(Vector3.UP)
	var swing: float = STEP_SWING * sin(at) * s["go"] + 0.1 * s["held"] * sin(s["t"] * 11.0 + i * 2.0)
	var basis := Basis(axis.normalized(), swing) if axis.length() > 0.01 else Basis.IDENTITY
	return Transform3D(basis, Vector3(0, STEP_LIFT * maxf(0.0, cos(at)) * s["go"], 0))
