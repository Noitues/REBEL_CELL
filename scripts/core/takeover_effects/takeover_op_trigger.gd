class_name TakeoverOpTrigger
extends TakeoverOpHandler
## `trigger`: a standing row: the engine reads it where its hook is (TakeoverHooks; fire); as a step it does
## nothing.

func op_id() -> String:
	return "trigger"
