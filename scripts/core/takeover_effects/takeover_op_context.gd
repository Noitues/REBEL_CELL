class_name TakeoverOpContext
extends RefCounted
## What an operation runs against: the fight, the content, the card being played (or null for a hook),
## its tier, the chosen target segment and the segment a hook fires for (`it`).

var s: TakeoverState = null
var C: TakeoverContent = null
var card: TakeoverCardState = null
## 0 base, 1 "+", 2 "++".
var tier: int = 0
## Target segment index, -1 = none.
var target: int = -1
## The segment a hook fires for (selector "it" / "self"), -1 = none.
var it: int = -1


## A context with no card.
static func make(p_s: TakeoverState, p_C: TakeoverContent) -> TakeoverOpContext:
	var x := TakeoverOpContext.new()
	x.s = p_s
	x.C = p_C
	return x
