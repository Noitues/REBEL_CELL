class_name FightExample
extends RefCounted
## ONE turn as data, made up by hand for the board of the turn (group_fight.md): NOT the rules and not a recording. Two things in it are
## assumptions until the rules are here: the twelve act clockwise from the top, and the wheel turns two wedges. A recorded turn replaces it.

## Clockwise from the top: side, kind, health, what it does, how often, block, jam (actions to skip).
const WEDGES: Array = [["them", "attack", 12, 2, 2, 0, 0], ["us", "attack", 8, 1, 1, 0, 0], ["them", "defend", 9, 1, 1, 0, 0], ["us", "defend", 8, 1, 1, 0, 0],
	["them", "attack", 5, 2, 2, 0, 2], ["us", "attack", 6, 1, 1, 0, 0], ["them", "attack", 3, 2, 1, 0, 0], ["us", "attack", 8, 1, 1, 0, 0],
	["us", "heal", 8, 1, 2, 0, 0], ["us", "defend", 7, 1, 1, 0, 0], ["them", "status", 12, 1, 1, 0, 1], ["us", "status", 8, 0, 1, 0, 0]]
const NEEDLES: Array[int] = [0, 4, 8]
const WHEEL_STEP := 2 ## ASSUMPTION: wedges the wheel turns after the twelve have acted
const CARD_ON := 7 ## the wedge the card goes on
const CARD_PASS := 5 ## the wedge it is held over on the way
## Per action, in order: who, and [whom, "hp" | "block" | "flip", the value after it]. `CARD` = with the card on wedge 7.
const EVENTS: Array = [[0, [[1, "hp", 4], [11, "hp", 4]]], [1, [[0, "hp", 11], [2, "hp", 8]]], [2, [[0, "block", 1], [4, "block", 1]]],
	[3, [[1, "block", 1], [5, "block", 1]]], [4, []], [5, [[4, "block", 0], [6, "hp", 2]]], [6, [[5, "hp", 5], [7, "hp", 6]]],
	[7, [[6, "flip", 8], [10, "hp", 10]]], [8, [[7, "hp", 8], [9, "hp", 8]]], [9, [[8, "block", 1], [11, "block", 1]]], [10, []], [11, []]]
const CARDS: Array = [["AMP", ["+1", "+1", "+1", "+1"], 1], ["AMP", ["+1", "+1", "+1", "+1"], 1], ["RANGE", ["2 a side", "2 a side", "2 a side", "2 a side"], 1],
	["AMP", ["+1", "+1", "+1", "+1"], 1], ["FOLLOW-UP", ["If the target", "has it already,", "it acts again."], 1]]


## Health after the turn, by wedge, with the card on `on` (-1: no card). Without the card on wedge 7 its neighbours lose one less.
static func after(on: int) -> Array[int]:
	var hp: Array[int] = []
	for w: Array in WEDGES:
		hp.append(w[2])
	for e: Array in EVENTS:
		for hit: Array in e[1]:
			if hit[1] == "hp":
				hp[hit[0]] = hit[2]
			elif hit[1] == "flip":
				hp[hit[0]] = 0
	if on != CARD_ON:
		hp[6] = 1
		hp[10] = 11
	if on == CARD_PASS:
		hp[6] = 0
	return hp
