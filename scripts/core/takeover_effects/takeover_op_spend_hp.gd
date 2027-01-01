class_name TakeoverOpSpendHp
extends TakeoverOpHandler
## `spend_hp`: takes min(max, integrity - keep) integrity from the segment. Result: integrity spent.

func op_id() -> String:
	return "spend_hp"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		var g: TakeoverSegmentState = x.s.segs[i]
		var keep: int = int(TakeoverAmt.value(op["keep"], x, x.C))
		var n: int = mini(int(TakeoverAmt.value(op["max"], x, x.C)), maxi(0, g.hp - keep))
		g.hp -= n
		tot += n
	return tot
