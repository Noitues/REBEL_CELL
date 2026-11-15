class_name TakeoverOpHandler
extends RefCounted
## Base of one operation handler (one subclass per operation id, registered by id in TakeoverEffects).
## `apply` changes the fight state as the operation's parameters say; it never branches on a content id.
## Its result (an int) is what the next op of the list reads as `prev` (0 when the op has no result).
## Standing operations (damage_mod, cost_mod, rule_mod, trigger, ...) are rows the engine reads through
## TakeoverHooks; running one as a step does nothing.


## The operation id this handler implements.
func op_id() -> String:
	return ""


## Runs the operation `op` (its parameter dictionary, `op` key included) in context `x`; returns its result.
func apply(_op: Dictionary, _x: TakeoverOpContext) -> int:
	return 0
