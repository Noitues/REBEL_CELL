class_name TakeoverOpVirusPurgeHit
extends TakeoverOpHandler
## `virus_purge_hit`: removes all virus from the segment, then hits it for `per` x the virus removed (src virus).

func op_id() -> String:
	return "virus_purge_hit"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var tot: int = 0
	for i in TakeoverEffects.select(op, x):
		var v: int = x.s.segs[i].virus
		x.s.segs[i].virus = 0
		if v > 0:
			tot += TakeoverHit.hit(x.s, i, v * int(TakeoverAmt.value(op["per"], x, x.C)), x, TakeoverHit.SRC_VIRUS)
	return tot
