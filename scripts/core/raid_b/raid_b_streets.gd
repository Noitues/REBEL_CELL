class_name RaidBStreets
extends RefCounted
## Where one raid is fought: where they start, what they want, the streets in play. Made by RaidBDraw, RaidBDrawLast or
## RaidBSearch and never changed after that. Corners and streets have the whole city's numbers.

var seed_number: int = 0
## The corp district they come from and its corner; the site they want, its corner and its house. In the last raid the target is our HQ.
var start: int = 0
var from: int = 0
var target: int = 0
var site: int = 0
var house: int = 0
## Blocks they walk, and how many of them lie before our border.
var way: int = 0
var outside: int = 0
## Streets closed for this raid.
var works: PackedInt32Array = []
## The part of the city it is fought in, from corner to corner.
var low: Vector2 = Vector2.ZERO
var high: Vector2 = Vector2.ZERO
## How far from the goal the first round ends, and the second.
var lines: PackedInt32Array = []
## Streets over our border that are in reach.
var gates: PackedInt32Array = []
## Where the second and the third group come in, and from which corp districts.
var joins: PackedInt32Array = []
var comes: PackedInt32Array = []
## Every corner in play, by number.
var corners: PackedInt32Array = []
## How many tries failed before; each loosens the rules a little.
var loose: int = 0

## Only in the last raid: the sites they want before the HQ, by district; all goals by corner, the HQ last; the goal of each group; every way somebody may have to take, [from, to].
var last: bool = false
var pair: PackedInt32Array = []
var goals: PackedInt32Array = []
var aims: PackedInt32Array = []
var legs: Array[Vector2i] = []
## Which of the views it needs.
var view: int = 0


## The same streets with these corners in play: for lasting works that came after they were drawn.
func with_corners(list: PackedInt32Array) -> RaidBStreets:
	var b := RaidBStreets.new()
	for q in get_property_list():
		if q["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			b.set(q["name"], get(q["name"]))
	b.corners = list
	return b
