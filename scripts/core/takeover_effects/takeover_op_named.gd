class_name TakeoverOpNamed
extends TakeoverOpHandler
## `named`: the one-off behaviors of vocabulary.json named_ops (each with its reason there): bastion,
## detonate_marks, syn_block_hp (ported); kill_list, virus_seed_nb, rider_virus fail loudly until a fight needs them.

func op_id() -> String:
	return "named"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var C: TakeoverContent = x.C
	var a: Dictionary = op.get("args", {})
	match String(op["id"]):
		"syn_block_hp":
			# FIXER: a GUARD card also gives synBlockHp integrity to its target
			if s.cfg.syn_block_hp > 0 and x.target >= 0:
				s.segs[x.target].hp += s.cfg.syn_block_hp
			return 0
		"bastion":
			var t: int = x.target
			var n0: int = mini(int(TakeoverAmt.value(a["max"], x, C)), s.owned() * int(TakeoverAmt.value(a["per"], x, C)))
			var n: int = int(a.get("guard_mul", 2)) * n0 if int(s.guard.get(t, 0)) > 0 else n0
			s.segs[t].hp += n
			for j in TakeoverRules.nb(t):
				if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP:
					TakeoverHit.hit(s, j, n, x)
			return n
		"detonate_marks":
			var L: Array = s.marks.keys()
			IdSort.sort_ids(L)
			s.marks = {}
			var dmg: int = int(TakeoverAmt.value(a["dmg"], x, C))
			var sp: int = int(TakeoverAmt.value(a["splash"], x, C))
			for i in L:
				if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0:
					TakeoverHit.hit(s, i, dmg, x)
					for j in TakeoverRules.nbx(s, i, "p"):
						if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP:
							TakeoverHit.hit(s, j, sp, x)
			return L.size()
	assert(false, "named op %s is not ported yet" % str(op["id"]))
	return 0
