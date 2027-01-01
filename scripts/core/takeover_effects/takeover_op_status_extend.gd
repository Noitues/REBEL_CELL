class_name TakeoverOpStatusExtend
extends TakeoverOpHandler
## `status_extend`: a standing row: the engine reads it where its hook is (TakeoverHooks; TakeoverHit.give_status); as a step it does
## nothing.

func op_id() -> String:
	return "status_extend"
