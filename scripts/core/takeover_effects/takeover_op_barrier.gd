class_name TakeoverOpBarrier
extends TakeoverOpHandler
## `barrier`: a standing row: the engine reads it where its hook is (TakeoverHooks; the WALL / PWALL lists read by nbx / withinx); as a step it does
## nothing.

func op_id() -> String:
	return "barrier"
