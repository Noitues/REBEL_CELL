class_name WavesRingState
extends RefCounted
## One wave ring: the lineup wave it holds (-1 = none) and its units, in placement order.

var wave: int = -1
var units: Array[WavesUnitState] = []


## A deep copy.
func duplicate_ring() -> WavesRingState:
	var r := WavesRingState.new()
	r.wave = wave
	for u in units:
		r.units.append(u.duplicate_unit())
	return r


## The unit with `uid`, or null.
func find(uid: int) -> WavesUnitState:
	for u in units:
		if u.id == uid:
			return u
	return null


## Drops the unit with `uid` (order of the rest kept).
func remove(uid: int) -> void:
	for i in units.size():
		if units[i].id == uid:
			units.remove_at(i)
			return


## The FIXTURES.md ring dict.
func to_dict() -> Dictionary:
	var us: Array = []
	for u in units:
		us.append(u.to_dict())
	return {"wave": wave, "units": us}


## Reads a ring dict.
static func from_dict(d: Dictionary) -> WavesRingState:
	var r := WavesRingState.new()
	r.wave = int(d["wave"])
	for ud in d["units"]:
		r.units.append(WavesUnitState.from_dict(ud))
	return r
