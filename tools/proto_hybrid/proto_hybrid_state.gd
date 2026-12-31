class_name ProtoHybridState
extends RefCounted
## One hybrid fight as it stands (prototype P4). Plain data; ProtoHybridRules changes it.

## The fight's seed (Restart replays it).
var seed: int = 0
var hp: int = 0
## One per lane (the socket of our wheel facing that lane now): {kind: "" (empty) | slice kind, hp, life (END TURNs it
## still works, counting this one), wid (the socket's own number on the wheel, 0-5; it turns with the wheel, for the
## picture only)}; a MIRROR copy standing for one END TURN also has copy: true.
var sockets: Array = []
## Each enemy: {id, lane, col (1 = next to the wheel), hp, kind}. Kept sorted by id.
var enemies: Array = []
var next_id: int = 0
var energy: int = 0
## Card kinds in hand, in draw order.
var hand: Array = []
## Card kinds still to draw (drawn from the back).
var draw_pile: Array = []
var discard: Array = []
## Buff cards played this turn, acting at END TURN: [{kind, lane}] (lane -1 for a buff with no pick).
var buffs: Array = []
## Card kinds marked to stay in hand at this END TURN (consistency "keep").
var keep: Array = []
## Swaps made this turn (consistency "swap").
var swaps: int = 0
## 1-based turn number.
var turn: int = 1
## Pre-rolled waves: each an Array of {lane, kind}.
var waves: Array = []
## Index of the next wave to enter at the last column.
var next_wave: int = 0
## RandomNumberGenerator state for reshuffles (so a copy resolves exactly like the original).
var rng_state: int = 0
## "", "won" or "lost".
var outcome: String = ""
## Net wheel steps this turn (+ = down: every slice moves to the lane below; - = up).
var rot: int = 0
## Snapshots taken before each action this turn (Undo pops one; a swap or a draw clears it).
var undo_stack: Array = []


## A deep copy; `with_undo` false leaves the copy's undo stack empty (a preview copy needs none).
func copy(with_undo: bool = true) -> ProtoHybridState:
	var c := ProtoHybridState.new()
	c.seed = seed
	c.hp = hp
	c.sockets = sockets.duplicate(true)
	c.enemies = enemies.duplicate(true)
	c.next_id = next_id
	c.energy = energy
	c.hand = hand.duplicate()
	c.draw_pile = draw_pile.duplicate()
	c.discard = discard.duplicate()
	c.buffs = buffs.duplicate(true)
	c.keep = keep.duplicate()
	c.swaps = swaps
	c.turn = turn
	c.waves = waves
	c.next_wave = next_wave
	c.rng_state = rng_state
	c.outcome = outcome
	c.rot = rot
	if with_undo:
		c.undo_stack = undo_stack.duplicate()
	return c


## Every field except the undo stack, as one canonical string (equal strings = equal states).
func signature() -> String:
	return "%d|%d|%s|%s|%d|%d|%s|%s|%s|%s|%s|%d|%d|%d|%d|%s|%d" % [seed, hp, str(sockets), str(enemies), next_id,
			energy, str(hand), str(draw_pile), str(discard), str(buffs), str(keep), swaps, turn, next_wave, rng_state,
			outcome, rot]


## The sockets (kind, HP and life per lane, not the wheel numbers), this turn's buffs (sorted) and the enemies: two
## card lines with the same key end the turn identically (the hand aside).
func board_key() -> String:
	var parts: PackedStringArray = []
	for k in sockets:
		parts.append("%s%d.%d" % [String(k.kind).substr(0, 2), int(k.hp), int(k.get("life", 0))]
				if String(k.kind) != "" else "-")
	var bs: Array = buffs.map(func(b): return "%s%d" % [String(b.kind), int(b.lane)])
	bs.sort()
	var es: PackedStringArray = []
	for e in enemies:
		es.append("%d:%d,%d,%d" % [int(e.id), int(e.lane), int(e.col), int(e.hp)])
	return ",".join(parts) + "|" + ",".join(bs) + "|" + ";".join(es)


## The enemy with id `id`, or {} when it is gone.
func enemy(id: int) -> Dictionary:
	for e in enemies:
		if int(e.id) == id:
			return e
	return {}
