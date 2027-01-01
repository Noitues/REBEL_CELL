class_name TakeoverOpCancel
extends TakeoverOpHandler
## `cancel`: inside a trigger, the hooked event does not happen: records it in the state (flags "cancel" = what) for
## the engine step that fired the hook to read.

func op_id() -> String:
	return "cancel"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	x.s.flags["cancel"] = String(op["what"])
	return 1
