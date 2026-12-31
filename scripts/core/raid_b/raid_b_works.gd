class_name RaidBWorks
extends RefCounted
## What stands in the streets for a raid, in the form its ways need: streets closed for this raid, and the lasting works
## we left there (RAID_RULES.md 10). Made from a list like the browser's: {kind, e: street or n: corner, from: corner it
## cannot be walked from, all: every street or corner of it}.

const DEAD: Array[String] = ["DEAD", "WRECK"]

## Per street: 1 = nobody gets through (closed for this raid, or a DEAD END).
var shut: PackedByteArray = []
## Per street: 1 = one of the lasting works closed it; 1 = a STEEL GATE; 1 = RUBBLE.
var dead: PackedByteArray = []
var steel: PackedByteArray = []
var slow: PackedByteArray = []
## Per street: the corner it cannot be walked from (ONE WAY), or -1.
var one: PackedInt32Array = []
## Corners of a GRIDLOCK. No way takes it into account.
var jam: PackedInt32Array = []


func _init(streets: int, lasting: Array[Dictionary] = []) -> void:
	dead.resize(streets)
	steel.resize(streets)
	slow.resize(streets)
	one.resize(streets)
	one.fill(-1)
	for q in lasting:
		_add(q)
	shut = dead.duplicate()


func _add(q: Dictionary) -> void:
	var kind: String = q["kind"]
	if kind == "ONEWAY":
		for x: Array in q.get("all", [[q.get("e", -1), q.get("from", -1)]]):
			one[int(x[0])] = int(x[1])
		return
	for x: int in q.get("all", [q["e"]] if q.has("e") else []):
		if kind == "GRID":
			jam.append(x)
		elif kind in DEAD:
			dead[x] = 1
		elif kind == "STEEL":
			steel[x] = 1
		elif kind == "RUBBLE":
			slow[x] = 1


## The same with these streets closed for the raid.
func closing(streets: PackedInt32Array) -> RaidBWorks:
	var w := RaidBWorks.new(0)
	w.dead = dead
	w.steel = steel
	w.slow = slow
	w.one = one
	w.jam = jam
	w.shut = dead.duplicate()
	for e in streets:
		w.shut[e] = 1
	return w


## Whether street `e` is as the city has it: no lasting work on it.
func bare(e: int) -> bool:
	return not (dead[e] or steel[e] or slow[e] or one[e] >= 0)
