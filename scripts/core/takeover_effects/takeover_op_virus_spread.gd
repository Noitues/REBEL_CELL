class_name TakeoverOpVirusSpread
extends TakeoverOpHandler
## `virus_spread`: every listed infected corp segment (list taken first) gives n virus to each corp neighbor its
## effect reaches (nbx "p": a WALL stops it).

func op_id() -> String:
	return "virus_spread"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(TakeoverAmt.value(op["n"], x, x.C))
	var tot: int = 0
	for i in TakeoverEffects.select({"sel": String(op.get("from", "corp_infected"))}, x):
		for j in TakeoverRules.nbx(s, i, "p"):
			if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP:
				s.segs[j].virus += n
				tot += n
	return tot
