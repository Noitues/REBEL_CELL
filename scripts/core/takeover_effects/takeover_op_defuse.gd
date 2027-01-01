class_name TakeoverOpDefuse
extends TakeoverOpHandler
## `defuse`: removes n of your TIME BOMB charges (kind bomb), oldest first.

func op_id() -> String:
	return "defuse"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var keep: Array = []
	var done: int = 0
	for c in x.s.charges:
		if done < n and String(c["k"]) == "bomb":
			done += 1
		else:
			keep.append(c)
	x.s.charges = keep
	return done
