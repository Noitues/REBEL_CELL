class_name ProtoState
extends RefCounted
## The live state of one combat prototype P1 fight (docs/design/proto/COMBAT_PROTO.md). Plain data; ProtoRules changes it.

## Rings.
const INNER := 0
const OUTER := 1

## The fight's seed (Restart replays it).
var seed: int = 0
var hp: int = 0
## Slice i faces sector (i + rotation) mod sectors.
var rotation: int = 0
## Each enemy: {id, ring, sector, hp, step}. Kept sorted by id.
var enemies: Array = []
var next_id: int = 0
## One bool per slice: braced this turn (blocks like a SHIELD).
var braced: Array = []
var energy: int = 0
## Tower steps already taken this turn (the first `free_turns` are free, later ones cost energy).
var turns_made: int = 0
## Card kinds in hand, in draw order.
var hand: Array = []
## Card kinds still to draw (drawn from the back).
var draw_pile: Array = []
var discard: Array = []
## 1-based turn number.
var turn: int = 1
## Pre-rolled waves: each an Array of {sector, step}.
var waves: Array = []
## Index of the next wave to appear on OUTER.
var next_wave: int = 0
## RandomNumberGenerator state for reshuffles (so a copy resolves exactly like the original).
var rng_state: int = 0
## "", "won" or "lost".
var outcome: String = ""
## Snapshots taken before each card this turn (Undo pops one).
var undo_stack: Array = []


## A deep copy; `with_undo` false leaves the copy's undo stack empty (a preview copy needs none).
func copy(with_undo: bool = true) -> ProtoState:
	var c := ProtoState.new()
	c.seed = seed
	c.hp = hp
	c.rotation = rotation
	c.enemies = enemies.duplicate(true)
	c.next_id = next_id
	c.braced = braced.duplicate()
	c.energy = energy
	c.turns_made = turns_made
	c.hand = hand.duplicate()
	c.draw_pile = draw_pile.duplicate()
	c.discard = discard.duplicate()
	c.turn = turn
	c.waves = waves.duplicate(true)
	c.next_wave = next_wave
	c.rng_state = rng_state
	c.outcome = outcome
	if with_undo:
		for snap in undo_stack:
			c.undo_stack.append(snap)
	return c


## Every field except the undo stack, as one canonical string (equal strings = equal states).
func signature() -> String:
	return "%d|%s|%d|%s|%d" % [seed, board_key(), next_id, var_to_str([energy, turns_made, hand, draw_pile, discard, turn, waves,
			next_wave, rng_state, outcome]), hp]


## What a turn's cards can change on the board (rotation, enemies, braces): two card lines with the same key end the
## turn identically.
func board_key() -> String:
	var parts: PackedStringArray = []
	for e in enemies:
		parts.append("%d:%d:%d:%d:%d" % [e.id, e.ring, e.sector, e.hp, e.step])
	return "r%d;%s;b%s" % [rotation, ",".join(parts), str(braced)]


## The enemy with id `id`, or {} when it is gone.
func enemy(id: int) -> Dictionary:
	for e in enemies:
		if int(e.id) == id:
			return e
	return {}
