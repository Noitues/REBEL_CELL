class_name TakeoverOpStartStatus
extends TakeoverOpHandler
## `start_status`: a standing row: the engine reads it where its hook is (TakeoverHooks; TakeoverSetup at fight start); as a step it does
## nothing.

func op_id() -> String:
	return "start_status"
