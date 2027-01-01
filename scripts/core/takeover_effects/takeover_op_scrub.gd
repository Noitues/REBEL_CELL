class_name TakeoverOpScrub
extends TakeoverOpHandler
## `scrub`: removes up to n virus (all: every virus) from every corp segment.

func op_id() -> String:
	return "scrub"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var all: bool = bool(op.get("all", false))
	var n: int = 0 if all else int(TakeoverAmt.value(op.get("n", 0), x, x.C))
	var tot: int = 0
	for i in x.s.segs.size():
		var g: TakeoverSegmentState = x.s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0 and g.virus > 0 and not TakeoverEffects.is_sealed(x.s, i):
			var r: int = g.virus if all else mini(n, g.virus)
			g.virus -= r
			tot += r
	return tot
