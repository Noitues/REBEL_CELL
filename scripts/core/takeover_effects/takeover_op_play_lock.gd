class_name TakeoverOpPlayLock
extends TakeoverOpHandler
## `play_lock`: a standing row: the engine reads it where its hook is (TakeoverHooks; TakeoverSession.why_not); as a step it does
## nothing.

func op_id() -> String:
	return "play_lock"
