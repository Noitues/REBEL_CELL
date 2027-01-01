class_name TakeoverOpVirus
extends TakeoverOpHandler
## `virus`: virus on the selected segments: add n, double, seed1 (1 where 0), add_up_to_own (min(n, own)), remove n.

func op_id() -> String:
	return "virus"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var side: String = TakeoverEffects.sel_side(op, x)
	var mode: String = String(op.get("mode", "add"))
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		var g: TakeoverSegmentState = s.segs[i]
		if side != "" and g.owner != side:
			continue
		var n: int = int(TakeoverAmt.value(op.get("n", 0), x.derive(i), x.C))
		var v0: int = g.virus
		match mode:
			"add": g.virus += n
			"double": g.virus *= 2
			"seed1": g.virus = 1 if g.virus == 0 else g.virus
			"add_up_to_own": g.virus += mini(n, g.virus)
			"remove": g.virus = maxi(0, g.virus - n)
		tot += g.virus - v0
	return tot
