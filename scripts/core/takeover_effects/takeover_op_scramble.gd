class_name TakeoverOpScramble
extends TakeoverOpHandler
## `scramble`: the selected corp segments are SCRAMBLED for this END TURN (their protocol does not run).

func op_id() -> String:
	return "scramble"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		x.s.scram.append(i)
		n += 1
	return n
