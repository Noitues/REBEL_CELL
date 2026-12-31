class_name TakeoverOpImmune
extends TakeoverOpHandler
## `immune`: a standing row: the engine reads it where its hook is (TakeoverHooks; the seal checks of hit0 / giveSt / canTarget); as a step it does
## nothing.

func op_id() -> String:
	return "immune"
