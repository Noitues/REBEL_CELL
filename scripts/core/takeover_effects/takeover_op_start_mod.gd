class_name TakeoverOpStartMod
extends TakeoverOpHandler
## `start_mod`: a standing row: the engine reads it where its hook is (TakeoverHooks; TakeoverSetup.fight_config); as a step it does
## nothing.

func op_id() -> String:
	return "start_mod"
