class_name TakeoverOpRetake
extends TakeoverOpHandler
## `retake`: the corp takes each selected segment of yours back whatever its integrity (flip); a selector with
## hp_max keeps only segments at or below it.

func op_id() -> String:
	return "retake"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		var g: TakeoverSegmentState = x.s.segs[i]
		if not g.is_ours():
			continue
		if op.has("hp_max") and g.hp > int(TakeoverAmt.value(op["hp_max"], x, x.C)):
			continue
		TakeoverHit.flip(x.s, i, x)
		n += 1
	return n
