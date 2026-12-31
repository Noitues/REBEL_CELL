class_name TakeoverOpDamageMod
extends TakeoverOpHandler
## `damage_mod`: a standing row: the engine reads it where its hook is (TakeoverHooks; damage, the E1 stages); as a step it does
## nothing.

func op_id() -> String:
	return "damage_mod"
