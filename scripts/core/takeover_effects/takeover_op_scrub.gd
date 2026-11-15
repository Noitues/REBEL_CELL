class_name TakeoverOpScrub
extends TakeoverOpHandler
## `scrub`: removes up to n virus (all: every virus) from every corp segment.

func op_id() -> String:
	return "scrub"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var all: bool = bool(op.get("all", false))
	var n: int = 0 if all else int(TakeoverAmt.value(op.get("n", 0), x, x.C))
	var tot: int = 0
	for g in x.s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.virus > 0:
			var r: int = g.virus if all else mini(n, g.virus)
			g.virus -= r
			tot += r
	return tot
