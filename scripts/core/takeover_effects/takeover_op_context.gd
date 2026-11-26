class_name TakeoverOpContext
extends RefCounted
## What an operation runs against: the fight, the content, the card being played (or null for a hook),
## its tier, the chosen target segment and the segment a hook fires for (`it`), the action's event, and the
## values a card's later ops read (X, the nudge direction, the previous op's result).

var s: TakeoverState = null
var C: TakeoverContent = null
var card: TakeoverCardState = null
## 0 base, 1 "+", 2 "++".
var tier: int = 0
## Target segment index, -1 = none.
var target: int = -1
## The segment a hook fires for (selector "it" / "self"), -1 = none.
var it: int = -1
## The event of the action in progress (never null inside a fight action).
var ev: TakeoverEvent = null
## X of an X-cost card (the energy it spent), 0 otherwise.
var x_val: int = 0
## Direction of a "dir" card: +1 / -1, 0 = none.
var dir: int = 0
## The result of the previous op of the list (page local `n`: junk exhausted, integrity spent).
var prev: int = 0
## Hook values: the damage of the hooked hit, its overkill, the attacking corp segment (-1 none).
var hit_dmg: int = 0
var overkill: int = 0
var attacker: int = -1
## The corp_infected list of the first op of the card (selector corp_infected_snap), null = not taken yet.
var infected_snap: Variant = null
## Every segment's integrity when an op with `snap` ran (selector corp_lost_hp), null = none taken.
var hp_snap: Variant = null
## The counts a per-segment hit reads once before its first segment (guns_owned, marks_held_corp: the page counts
## before its loop); set by the hit op on its per-segment contexts only, null = read live.
var memo: Variant = null
## The U_ECHO multiplier of the POWER row that runs (TakeoverHooks.ECHO_HOOKS: page `n x echo(s)`); the amount ops
## that scale by it (draw, heal) multiply their evaluated n. 1 = none.
var pmul: int = 1
## PRP1 (CB22): the empowered multiplier of a pointed segment's fire (the default empowered action = the normal one x this);
## the amount ops of that fire (hit, heal, draw, energy, status) scale by it. 1 = the normal action. Never inherited by `derive`.
var emp: int = 1


## A context with no card.
static func make(p_s: TakeoverState, p_C: TakeoverContent) -> TakeoverOpContext:
	var x := TakeoverOpContext.new()
	x.s = p_s
	x.C = p_C
	x.ev = TakeoverEvent.new()
	return x


## A child context for a hook firing at segment `p_it` (same fight, content, card and event; tier 0).
func derive(p_it: int) -> TakeoverOpContext:
	var x := TakeoverOpContext.new()
	x.s = s
	x.C = C
	x.card = card
	x.tier = 0  # hook rows are one tier; the card keeps its own tier in `card`
	x.target = target
	x.ev = ev
	x.x_val = x_val
	x.dir = dir
	x.it = p_it
	x.attacker = attacker
	x.prev = prev
	x.hit_dmg = hit_dmg
	x.overkill = overkill
	x.hp_snap = hp_snap
	x.pmul = pmul
	return x
