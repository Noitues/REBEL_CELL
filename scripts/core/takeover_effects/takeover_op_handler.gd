class_name TakeoverOpHandler
extends RefCounted
## Base of one operation handler (one subclass per operation id, registered by id in TakeoverEffects).
## `apply` changes the fight state as the operation's parameters say; it never branches on a content id.


## The operation id this handler implements.
func op_id() -> String:
	return ""


## Runs the operation `op` (its parameter dictionary, `op` key included) in context `x`.
func apply(_op: Dictionary, _x: TakeoverOpContext) -> void:
	pass
