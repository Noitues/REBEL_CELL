class_name RaidBUnit
extends RefCounted
## A unit of the corp's column in the slow-burn raid. Corners and streets have the numbers of the raid's own map; -1: none.

enum Kind { SCOUT, TROOPER, TRUCK, BIKE, COMMANDER }

const NAMES: Array[String] = ["SCOUT", "TROOPER", "TRUCK", "BIKE", "COMMANDER"]

## Its place in the column; its number among those of its kind, 0 when it is the only one.
var id: int = 0
var kind: Kind = Kind.TROOPER
var number: int = 0
## The round it comes in, and the corner it comes in at.
var group: int = 0
var door: int = 0
## Where it stands (-1: not in the streets yet), and the site of the last raid it goes to (-1: the site of the raid, or our HQ).
var corner: int = -1
var goal: int = -1
var trail: RaidBTrail = null
## Out for good.
var out: bool = false
## Steps until it comes in.
var wait: int = 0
## Steps it is held, and by which kind of trap ("": by something else); a hold no commander's voice ends.
var hold: int = 0
var held_by: String = ""
var firm: bool = false
## Steps it is stuck in a GRIDLOCK or stands still in the dark; steps it wades through FOAM at half speed.
var jam: int = 0
var goo: int = 0
## Blocks it still walks back, and how many it was sent back with; the number of the spring that sent it, and of the wave it belongs to.
var back: int = 0
var turn: int = 0
var run: int = 0
var wave: int = 0
## It takes along whoever it meets (herd), takes nobody (lone), passes it on once (passes); it has been turned back before (turned).
var herd: bool = false
var lone: bool = false
var passes: bool = false
var turned: bool = false
## A truck of ours, by the number of the spring that made it so, and the street it drove last.
var ram: int = 0
var last_street: int = -1
## The street of a roadblock it is smashing or of RUBBLE it climbs over (climbs), and the steps left.
var smash_street: int = -1
var smash_left: int = 0
var climbs: bool = false
## The street whose RUBBLE it is over.
var over: int = -1
## A truck sent back: the roadblock it will ram, and the corner before that.
var aim_street: int = -1
var aim_corner: int = -1
## Steps a scout still cuts the trap on its corner.
var cut: int = 0
var span: int = 0
## Combos that caught it, each with the number of its spring; bridges it ran back over.
var caught: PackedStringArray = []
var ran_over: PackedInt32Array = []


## The same unit once more.
func copy() -> RaidBUnit:
	var u := RaidBUnit.new()
	u.id = id
	u.kind = kind
	u.number = number
	u.group = group
	u.door = door
	u.corner = corner
	u.goal = goal
	u.trail = trail
	u.out = out
	u.wait = wait
	if out:
		u.caught = caught
		return u
	u.hold = hold
	u.held_by = held_by
	u.firm = firm
	u.jam = jam
	u.goo = goo
	u.back = back
	u.turn = turn
	u.run = run
	u.wave = wave
	u.herd = herd
	u.lone = lone
	u.passes = passes
	u.turned = turned
	u.ram = ram
	u.last_street = last_street
	u.smash_street = smash_street
	u.smash_left = smash_left
	u.climbs = climbs
	u.over = over
	u.aim_street = aim_street
	u.aim_corner = aim_corner
	u.cut = cut
	u.span = span
	u.caught = caught
	u.ran_over = ran_over
	return u


## Where it stands, or will come in.
func spot() -> int:
	return corner if corner >= 0 else door


## What decides its way: 0 on foot, 1 a truck, 2 a bike, and 3 more for every number of the corner it goes to.
func way_key() -> int:
	return (1 if kind == Kind.TRUCK else 2 if kind == Kind.BIKE else 0) + 3 * (goal + 1)


## Blocks it walks in a step.
func pace() -> int:
	return 2 if kind == Kind.BIKE else 1


## Held so many steps, by a kind of trap or by something else. False when it is held that long already, or out.
func stick(steps: int, by: String = "") -> bool:
	if out or steps <= hold:
		return false
	hold = steps
	span = steps
	held_by = by
	firm = false
	return true


## Free to walk and to speak: in the streets, not held, not sent back.
func is_free() -> bool:
	return not out and corner >= 0 and not hold and not back


## Held, or standing in a GRIDLOCK or in the dark.
func is_stuck() -> bool:
	return hold > 0 or jam > 0


## It smashes the roadblock on street `e`, so many steps.
func start_smashing(e: int, steps: int) -> void:
	smash_street = e
	smash_left = steps
	climbs = false


## It is not smashing or climbing any more.
func stop_smashing() -> void:
	smash_street = -1
	smash_left = 0
	climbs = false
