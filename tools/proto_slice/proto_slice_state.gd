class_name ProtoSliceState
extends RefCounted
## The live state of one slice prototype P2 fight (docs/design/proto/SLICE_PROTO.md). Plain data; ProtoSliceRules changes it.

## Rings.
const INNER := 0
const OUTER := 1

## The fight's seed (Restart replays it).
var seed: int = 0
var hp: int = 0
## One per socket (= sector): {kind: "" (empty) | "gun" | "shield", hp, life (END TURNs left; 0 = no lifetime)}.
var sockets: Array = []
## Each enemy: {id, ring, sector, hp, step, kind}. Kept sorted by id.
var enemies: Array = []
var next_id: int = 0
var energy: int = 0
## Card kinds in hand, in draw order.
var hand: Array = []
## Card kinds still to draw (drawn from the back).
var draw_pile: Array = []
var discard: Array = []
## 1-based turn number.
var turn: int = 1
## Pre-rolled waves: each an Array of {sector, step}.
var waves: Array = []
## The lanes (sectors) each pre-rolled wave was drawn from, one sorted Array per wave ([] = every sector, lanes off).
var lanes: Array = []
## Index of the next wave to appear on OUTER.
var next_wave: int = 0
## RandomNumberGenerator state for reshuffles (so a copy resolves exactly like the original).
var rng_state: int = 0
## "", "won" or "lost".
var outcome: String = ""
## Buff cards played this turn, in play order: {kind, socket (the arc's first socket; -1 = no pick)}. They act at END
## TURN on the slices standing then (PROTO2e), so the order of a turn's cards never matters.
var buffs: Array = []
## Consistency moves (PROTO2g): swaps made this turn, redraws made this fight, and the card kinds marked to stay in hand
## for next turn (keep; one entry per card).
var swaps: int = 0
var redraws: int = 0
var keep: Array = []
## Snapshots taken before each card this turn (Undo pops one).
var undo_stack: Array = []


## A deep copy; `with_undo` false leaves the copy's undo stack empty (a preview copy needs none).
func copy(with_undo: bool = true) -> ProtoSliceState:
	var c := ProtoSliceState.new()
	c.seed = seed
	c.hp = hp
	c.sockets = sockets.duplicate(true)
	c.enemies = enemies.duplicate(true)
	c.next_id = next_id
	c.energy = energy
	c.hand = hand.duplicate()
	c.draw_pile = draw_pile.duplicate()
	c.discard = discard.duplicate()
	c.turn = turn
	# Waves and lanes are rolled once at the fight's start and never changed after (only replaced whole), so copies
	# share them: a deep copy of every wave per state was most of the solver's memory (2026-11-04 crashes).
	c.waves = waves
	c.lanes = lanes
	c.next_wave = next_wave
	c.rng_state = rng_state
	c.outcome = outcome
	c.buffs = buffs.duplicate(true)
	c.swaps = swaps
	c.redraws = redraws
	c.keep = keep.duplicate()
	if with_undo:
		for snap in undo_stack:
			c.undo_stack.append(snap)
	return c


## Every field except the undo stack, as one canonical string (equal strings = equal states).
func signature() -> String:
	return "%d|%s|%d|%s|%d" % [seed, board_key(), next_id, var_to_str([energy, hand, draw_pile, discard, turn, waves,
			next_wave, rng_state, outcome, swaps, redraws, keep]), hp]


## signature() without the waves (they follow from the seed and the config): the solver's cache key, where the config is
## fixed for the run. A much shorter string than signature().
func solver_key() -> String:
	return "%d|%s|%d|%s|%d" % [seed, board_key(), next_id, var_to_str([energy, hand, draw_pile, discard, turn,
			next_wave, rng_state, outcome, swaps, redraws, keep]), hp]


## What a turn's cards can change on the board (the sockets; drones too, for safety): two card lines with the same key
## end the turn identically.
func board_key() -> String:
	var parts: PackedStringArray = []
	for e in enemies:
		parts.append("%d:%d:%d:%d:%d:%s" % [e.id, e.ring, e.sector, e.hp, e.step, String(e.get("kind", ""))])
	return "%s;%s;%s" % [socket_key(), ",".join(parts), buff_key()]


## This turn's buffs as a canonical string (sorted: their order never matters).
func buff_key() -> String:
	var parts: PackedStringArray = []
	for b in buffs:
		parts.append("%s@%d" % [String(b.kind), int(b.socket)])
	parts.sort()
	return ",".join(parts)


## The sockets alone, e.g. "g1.s2.-.-.s1.-".
func socket_key() -> String:
	var parts: PackedStringArray = []
	for k in sockets:
		var life := int(k.get("life", 0))
		parts.append("-" if String(k.kind) == "" else "%s%d%s" % [String(k.kind).left(1), int(k.hp),
				"" if life <= 0 else "@%d" % life])
	return ".".join(parts)


## The enemy with id `id`, or {} when it is gone.
func enemy(id: int) -> Dictionary:
	for e in enemies:
		if int(e.id) == id:
			return e
	return {}
