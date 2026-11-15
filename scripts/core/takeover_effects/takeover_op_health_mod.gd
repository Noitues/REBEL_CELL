class_name TakeoverOpHealthMod
extends TakeoverOpHandler
## `health_mod`: a standing row: the engine reads it where its hook is (TakeoverHooks; the END TURN health tick, slice S4); as a step it does
## nothing.

func op_id() -> String:
	return "health_mod"
