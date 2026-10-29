class_name WavesSliceState
extends RefCounted
## One tower slice's live state (its type is WavesSliceData, looked up by `kind`).

var kind: StringName = &""
var hp: int = 0
var max_hp: int = 0
## Glitch ticks left; > 0 = disabled (no guns, no REPAIR, a SHIELD neither blocks nor chips).
var glitched: int = 0


## A deep copy.
func duplicate_slice() -> WavesSliceState:
	var s := WavesSliceState.new()
	s.kind = kind; s.hp = hp; s.max_hp = max_hp; s.glitched = glitched
	return s


## The FIXTURES.md tower entry.
func to_dict() -> Dictionary:
	return {"slice": String(kind), "hp": hp, "max_hp": max_hp, "glitched": glitched}


## Reads a tower entry.
static func from_dict(d: Dictionary) -> WavesSliceState:
	var s := WavesSliceState.new()
	s.kind = StringName(d["slice"]); s.hp = int(d["hp"]); s.max_hp = int(d["max_hp"]); s.glitched = int(d["glitched"])
	return s
