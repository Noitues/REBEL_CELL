class_name RaidBUse
extends RefCounted
## A piece to be set off: the trap on a corner, a bridge or overpass, or the FREIGHT YARD's container over a street.

enum What { TRAP, SPAN, YARD }

var what: What = What.TRAP
## The corner, the number of the bridge or overpass (RaidBMap.spans), or the street.
var number: int = 0
## The roadblock removed for the FREIGHT YARD's container (-1: none).
var off: int = -1


## The trap on corner `n`.
static func trap(n: int) -> RaidBUse:
	return _of(What.TRAP, n)


## Bridge or overpass `i`.
static func span(i: int) -> RaidBUse:
	return _of(What.SPAN, i)


## The FREIGHT YARD's container on street `e`; `remove`: the roadblock that goes for it.
static func yard(e: int, remove: int = -1) -> RaidBUse:
	var x := _of(What.YARD, e)
	x.off = remove
	return x


static func _of(kind: What, i: int) -> RaidBUse:
	var x := RaidBUse.new()
	x.what = kind
	x.number = i
	return x
