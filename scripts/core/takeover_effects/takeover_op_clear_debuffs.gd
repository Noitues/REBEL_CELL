class_name TakeoverOpClearDebuffs
extends TakeoverOpHandler
## `clear_debuffs`: removes runner debuffs in the statuses' debuff order (n 0 = all, else the first n present);
## our_virus also clears the virus on your segments. Result: debuffs removed.

func op_id() -> String:
	return "clear_debuffs"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var n: int = int(op.get("n", 0))
	var ids: Array = []
	for k in x.C.statuses.keys():
		if (x.C.statuses[k] as BStatusData).runner_debuff:
			ids.append(k)
	IdSort.sort_ids(ids)
	var done: int = 0
	for k in ids:
		if n > 0 and done >= n:
			break
		if int(s.rs.get(k, 0)) > 0:
			s.rs.erase(k)
			done += 1
	if bool(op.get("our_virus", false)):
		for g in s.segs:
			if g.is_ours():
				g.virus = 0
	return done
