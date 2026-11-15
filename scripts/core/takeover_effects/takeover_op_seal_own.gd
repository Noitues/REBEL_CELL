class_name TakeoverOpSealOwn
extends TakeoverOpHandler
## `seal_own`: your SEAL on each selected segment of yours (page sealMine): immune to the corp's next END TURN;
## `pay` energy next turn per absorbed hit, up to `pay_n` hits.

func op_id() -> String:
	return "seal_own"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = 0
	for i in TakeoverEffects.select(op, x):
		var ps: Array = s.flags.get("ps", [])
		ps.append(i)
		s.flags["ps"] = ps
		s.segs[i].st[TakeoverHit.ST_SEALED] = 1
		var pay: int = int(TakeoverAmt.value(op.get("pay", 0), x, x.C))
		if pay > 0:
			var pp: Dictionary = s.flags.get("psPay", {})
			pp[i] = [pay, int(TakeoverAmt.value(op.get("pay_n", 0), x, x.C))]
			s.flags["psPay"] = pp
		n += 1
	return n
