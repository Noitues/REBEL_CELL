class_name RaidBZone
extends RefCounted
## Corners, or streets, on which something of ours still works: a fire, the dark, FOAM on the ground, a JAM. Never
## changed: another one takes its place.

## Where it was set off, the corners it covers, in their order, and streets of its own.
var corner: int = -1
var area: PackedInt32Array = []
var streets: PackedInt32Array = []
## Steps left; of the dark: steps in all, and how many of them are over.
var length: int = 0
var age: int = 0
## The number of the spring that made it (0: nobody asks).
var spring: int = 0
## The dark: of `every` steps `skip` are lost; nobody hears the commander in it any more.
var every: int = 1
var skip: int = 0
var mute: bool = false


func _init(at: int, corners: PackedInt32Array, steps: int, id: int = 0) -> void:
	corner = at
	area = corners
	length = steps
	spring = id


## A copy to be changed before anybody sees it.
func copy() -> RaidBZone:
	var z := RaidBZone.new(corner, area, length, spring)
	z.streets = streets
	z.age = age
	z.every = every
	z.skip = skip
	z.mute = mute
	return z


## The same with one step less to go.
func shorter() -> RaidBZone:
	var z := copy()
	z.length -= 1
	return z


## The same dark a step older.
func older() -> RaidBZone:
	var z := copy()
	z.age += 1
	return z
