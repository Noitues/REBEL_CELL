class_name RaidBComboData
extends Resource
## A combo of the slow-burn raid: two pieces, or a piece and a state, that do more together.

@export var id: String = ""
@export var title: String = ""
## What it takes, in short; what it does: {n}, {r} ... are its numbers, what stands in [ ] is left out where its number is 0.
@export var needs: String = ""
@export var text: String = ""
## How to bring it about, for the twelve the player reads by name; empty: it works as well, and is told in ordinary words. {soon}: blocks.
@export_multiline var hint: String = ""
## Pieces that set it off, and those it goes with: a kind of trap, BOX (container), WALL (roadblock), STALL (of the MARKET), GATE, BRIDGE, DOOR, ONEWAY, RUBBLE, GRID.
@export var by: Array[String] = []
@export var with: Array[String] = []
## The upgrade that makes it stronger, what somebody has to be doing, and what it does to them.
@export var family: String = ""
@export var state: String = ""
@export var effect: String = ""
## Its numbers, without that upgrade and at rank I, II and III: steps or blocks, blocks round it, times, and a second one. Empty: it has none.
@export var n: PackedInt32Array = PackedInt32Array()
@export var r: PackedInt32Array = PackedInt32Array()
@export var x: PackedInt32Array = PackedInt32Array()
@export var b: PackedInt32Array = PackedInt32Array()


## What is wrong with it, in words; empty when nothing is.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty() or title.is_empty() or by.is_empty() or family.is_empty():
		errors.append("raid combo %s: no id, title, piece or family" % id)
	for l: PackedInt32Array in [n, r, x, b]:
		if not l.is_empty() and l.size() != 4:
			errors.append("raid combo %s: a number needs four ranks" % id)
	return errors
