class_name TakeoverOpNamed
extends TakeoverOpHandler
## `named`: the one-off behaviors of vocabulary.json named_ops (each with its reason there): bastion,
## detonate_marks, syn_block_hp, kill_list, virus_seed_nb, rider_virus.

func op_id() -> String:
	return "named"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var C: TakeoverContent = x.C
	var a: Dictionary = op.get("args", {})
	match String(op["id"]):
		"syn_block_hp":
			# FIXER: a GUARD card also gives synBlockHp integrity to the selected segments of yours (sel, default
			# the target; BULWARK: ours_all)
			if s.cfg.syn_block_hp <= 0:
				return 0
			var k: int = 0
			for i in TakeoverEffects.select({"sel": a.get("sel", "target")}, x):
				if s.segs[i].is_ours():
					s.segs[i].hp += s.cfg.syn_block_hp
					k += 1
			return k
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
		"kill_list":
			# KILL LIST: clear the marks, then per mark (index order) take it (+refund energy) at hp or less, else hit
			var L: Array = s.marks.keys()
			IdSort.sort_ids(L)
			s.marks = {}
			var lim: int = int(TakeoverAmt.value(a["hp"], x, C))
			var dmg: int = int(TakeoverAmt.value(a["dmg"], x, C))
			var refund: int = int(TakeoverAmt.value(a["refund"], x, C))
			for i in L:
				var g: TakeoverSegmentState = s.segs[i]
				if g.owner != TakeoverSegmentState.OWNER_CORP or g.hp <= 0:
					continue
				if g.hp <= lim:
					TakeoverHit.flip(s, i, x)
					s.en += refund
				else:
					TakeoverHit.hit(s, i, dmg, x)
			return L.size()
		"virus_seed_nb":
			# PANDEMIC: each corp neighbor (nbx 'p') of the snapshotted list with no virus gets exactly n
			var n: int = int(TakeoverAmt.value(a["n"], x, C))
			var k: int = 0
			for i in TakeoverEffects.select({"sel": a["from"]}, x):
				for j in TakeoverRules.nbx(s, i, "p"):
					if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and s.segs[j].virus == 0:
						s.segs[j].virus = n
						k += 1
			return k
		"rider_virus":
			# the ++ rider 'vir' (page up2Run): +n on a corp target, else +n on each infected corp segment
			var n: int = int(TakeoverAmt.value(a["n"], x, C))
			var t: int = x.target
			if t >= 0 and s.segs[t].owner == TakeoverSegmentState.OWNER_CORP:
				s.segs[t].virus += n
				return 1
			var k: int = 0
			for i in TakeoverRules.corp_segs(s):
				if s.segs[i].virus > 0:
					s.segs[i].virus += n
					k += 1
			return k
	assert(false, "named op %s is not ported yet" % str(op["id"]))
	return 0
