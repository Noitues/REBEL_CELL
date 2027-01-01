class_name RaidBoardLaydown
extends RefCounted
## How a BIKE goes down on its side as it brakes for a roadblock (SPILL): docs/storyboards/raid/spill.md. Its front dips, its back wheel steps out, it
## leans over, strikes the roadblock with its front wheel, hangs there for a moment and falls on its side. It never leaves the road. Pure: the same second gives the same place. In the unit's own heights, as
## its model is built (it faces +z, the street is at 0); seconds count from the moment it brakes.

const MIDDLE := RaidBoardTumble.MIDDLE
const LIES_HIGH := 0.22
## How far (radians) its front dips, its back steps out while it brakes, it is turned as it lies, and lies over.
const DIPS := 0.2
const STEPS_OUT := 0.4
const TURNED := 0.5
const LIES := 1.38
## It leans over by this share of it as it strikes, and by this one before it falls.
const LEANS := Vector2(0.3, 0.42)
## So many times as fast as on average it comes at first: it is still fast as it strikes.
const FAST := 1.6
## Its path bows out so far to the side (metres).
const BOW := 5.0

var _look: RaidBoardLookData
var brakes := 0.0  # seconds it brakes on its wheels
var slides := 0.0  # seconds it slides on its side
var holds := 0.0  # seconds it hangs there after it has struck
var falls := 0.0  # seconds it falls
var far := 0.0  # metres it needs from the first to the last
var goes := 0.0  # metres it still goes after it has struck a stall; what does not break lets it no further (`before_a_wall`)


func _init(look: RaidBoardLookData) -> void:
	brakes = look.number(&"SPILL_BRAKES")
	slides = look.number(&"SPILL_SLIDES")
	holds = look.number(&"SPILL_HOLDS")
	falls = look.number(&"SPILL_FALLS")
	far = look.number(&"SPILL_FAR")
	_look = look
	before_a_wall(false)


## It strikes a roadblock that does not give way.
func before_a_wall(so: bool) -> void:
	goes = _look.number(&"SPILL_WALL" if so else &"SPILL_GOES") * _look.body_high * _look.low_bulk


## Seconds until its wheel strikes, until it falls, until it is on its side, and until it lies still.
func strikes() -> float:
	return brakes + slides


func gives() -> float:
	return strikes() + holds


func down() -> float:
	return gives() + falls * 0.8


func stops() -> float:
	return gives() + falls


## How fast (metres a second) it comes.
func speed() -> float:
	return FAST * (far - goes) / strikes()


## Metres it still has to go `t` seconds after it braked; before that it comes at full speed.
func left(t: float) -> float:
	if t < 0.0:
		return far - speed() * t
	var u := clampf(t / strikes(), 0.0, 1.0)
	return lerpf(far, goes, FAST * u - (FAST - 1.0) * u * u) - goes * (0.2 * smoothstep(strikes(), gives(), t) + 0.8 * smoothstep(gives(), stops(), t))


## Where it is then: `to` where it will lie, `way` the way it goes (city metres).
func at(t: float, to: Vector2, way: Vector2) -> Vector2:
	var gone := clampf(left(t) / far, 0.0, 1.0)
	return to - way * left(t) + way.orthogonal() * BOW * 4.0 * gone * (1.0 - gone)


## Which way it turns (x) and to which side it falls (y), 1 or -1 each, so that its saddle ends towards `eye` and its wheels away from it: the other way
## round it looks as if it stood. `way` = the way it goes, `eye` = to the camera (both over the ground).
static func fallen(way: Vector2, eye: Vector2) -> Vector2:
	var best := Vector2.ONE
	var most := -INF
	for turn: float in [1.0, -1.0]:
		for side: float in [1.0, -1.0]:
			var saddle := Vector2(way.y, -way.x) * -side * cos(TURNED) + way * side * turn * sin(TURNED)
			if saddle.dot(eye) > most + 0.001:
				most = saddle.dot(eye)
				best = Vector2(turn, side)
	return best


## How it stands or lies; `up` (0 to 1) = how far it has got up again, `how` = to which side (`fallen`).
func place(t: float, up: float = 0.0, how: Vector2 = Vector2.ONE) -> Transform3D:
	if t <= 0.0:
		return Transform3D.IDENTITY
	var brake := smoothstep(0.0, 1.0, t / brakes)
	var fall := LEANS.x * smoothstep(brakes, strikes(), t) + (LEANS.y - LEANS.x) * smoothstep(strikes(), gives(), t)
	fall = lerpf(fall, 1.0, pow(clampf((t - gives()) / falls, 0.0, 1.0), 2.0)) * (1.0 - up)
	var turn := lerpf(STEPS_OUT * brake, TURNED, smoothstep(strikes(), stops(), t)) * (1.0 - up) * how.x
	var way := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, LIES * fall * how.y) * Basis(Vector3.RIGHT, DIPS * brake * (1.0 - fall) * (1.0 - up))
	return Transform3D(way, Vector3(0.0, lerpf(MIDDLE.y, LIES_HIGH, fall), 0.0) - way * MIDDLE)
