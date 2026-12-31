class_name RaidBNotes
extends RefCounted
## Everything RUN has told in a raid. A raid that looks ahead only reads it.

## By key_of.
var pieces: Dictionary[String, RaidBNote] = {}
## They are close to the site: when they would be there, -1 when they are not close; told a second time.
var near_at: int = -1
var near_twice: bool = false
## The round in which a move of a roadblock was told; a container for a roadblock was; the units a commander was said to free; the step in which one was said to walk in.
var move_round: int = -1
var swap: bool = false
var freed: PackedInt32Array = []
var door_step: int = -1
## Combos of which a near miss was told.
var missed: PackedStringArray = []


## What the note on a piece is kept under: a kind of piece (RaidBUse.What) and its number.
static func key_of(what: int, number: int) -> String:
	return "%d:%d" % [what, number]


## The same, for a raid that is worked on somewhere else.
func copy() -> RaidBNotes:
	var c := RaidBNotes.new()
	c.pieces = pieces.duplicate()
	c.near_at = near_at
	c.near_twice = near_twice
	c.move_round = move_round
	c.swap = swap
	c.freed = freed
	c.door_step = door_step
	c.missed = missed
	return c
