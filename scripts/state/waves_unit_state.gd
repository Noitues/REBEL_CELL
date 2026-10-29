class_name WavesUnitState
extends RefCounted
## One unit on the Waves board (or the Adjuster, id 0). Covers `sector` .. `sector + width - 1` (mod sectors).
## Dict keys: docs/design/v2/waves_port/FIXTURES.md.

var id: int = 0
var kind: StringName = &""
var width: int = 1
var sector: int = 0
var hp: int = 0
var max_hp: int = 0
var barrier: int = 0
var barrier_max: int = 0
var growth: int = 0
## Hit since the last END TURN (a hit unit does not grow this step).
var was_hit: bool = false


## A deep copy.
func duplicate_unit() -> WavesUnitState:
	var u := WavesUnitState.new()
	u.id = id; u.kind = kind; u.width = width; u.sector = sector; u.hp = hp; u.max_hp = max_hp
	u.barrier = barrier; u.barrier_max = barrier_max; u.growth = growth; u.was_hit = was_hit
	return u


## The FIXTURES.md unit dict.
func to_dict() -> Dictionary:
	return {"id": id, "kind": String(kind), "width": width, "sector": sector, "hp": hp, "max_hp": max_hp,
		"barrier": barrier, "barrier_max": barrier_max, "growth": growth, "was_hit": was_hit}


## Reads a unit dict (JSON numbers may arrive as floats).
static func from_dict(d: Dictionary) -> WavesUnitState:
	var u := WavesUnitState.new()
	u.id = int(d["id"]); u.kind = StringName(d["kind"]); u.width = int(d["width"]); u.sector = int(d["sector"])
	u.hp = int(d["hp"]); u.max_hp = int(d["max_hp"]); u.barrier = int(d["barrier"]); u.barrier_max = int(d["barrier_max"])
	u.growth = int(d["growth"]); u.was_hit = bool(d["was_hit"])
	return u
