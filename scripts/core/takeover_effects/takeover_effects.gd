class_name TakeoverEffects
extends RefCounted
## The operation registry of the Takeover fight: one TakeoverOpHandler per operation id, registered by id,
## plus the shared selectors, conditions and counts of the vocabulary. Rule code runs a card's (or a hook's)
## op list through `run`; nothing here branches on a content id. An op id with no handler, or a selector,
## condition or count that is not ported, fails loudly.

const HANDLER_DIR := "res://scripts/core/takeover_effects"
## Card tags the engine reads (vocabulary design rule 5: hooks name tags, never card ids).
const TAG_ANSWER := "answer"
## Corp status keys a condition reads (engine enumeration).
const ST_ENRAGE := "ENRAGE"
const ST_ADAPT := "ADAPT"
const TAG_AOE := "aoe"
## Segment types the selectors name (protocol types).
const GUN_TYPES: Array[String] = ["TURRET", "NODE"]
const ECON_TYPES: Array[String] = ["SPAWNER", "CACHE"]
const TYPE_FIREWALL := "FIREWALL"
## The segment statuses a stack sum counts (page stackSum).
const STACK_STATUSES: Array[String] = ["EXPOSED", "WEAKENED", "CORRODE", "TETHER", "BRITTLE"]
## Ops whose `if` is their own parameter (not the op_mods guard).
const OWN_IF: Array[String] = ["branch", "trigger", "damage_mod", "r_act", "r_aura"]
const CHARGE_BOMB := "bomb"
## Fight-wide counts a per-segment hit reads once (TakeoverOpContext.memo): GUNLINE, COLLECTOR, DOMINO.
const COUNT_ONCE: Array[String] = ["guns_owned", "marks_held_corp", "taken_this_turn"]
const ST_CORRODE := "CORRODE"
const ST_EXPOSED := "EXPOSED"
## The wheel status whose take hook the seg_rebootable condition belongs to.
const ST_REBOOTW := "REBOOTW"
const ST_STUN := "STUN"
const ST_STUNCD := "STUNCD"

static var _registry: Dictionary = {}
## PERF4: one build at a time (the loading veil's worker builds it before the first fight; ~0.8 s of handler scripts).
static var _registry_lock: Mutex = Mutex.new()


## The handlers by op id (built once from the takeover_op_*.gd files of this folder). PERF4: built whole, then published, so a
## reader on another thread sees none or all of it.
static func registry() -> Dictionary:
	if not _registry.is_empty():
		return _registry
	_registry_lock.lock()
	if _registry.is_empty():
		var built: Dictionary = {}
		var names: Array = Array(DirAccess.get_files_at(HANDLER_DIR))
		IdSort.sort_ids(names)
		for f in names:
			var fn: String = String(f).trim_suffix(".remap")
			if not fn.begins_with("takeover_op_") or fn.get_extension() != "gd" or fn in ["takeover_op_handler.gd", "takeover_op_context.gd"]:
				continue
			var h: Object = (load(HANDLER_DIR.path_join(fn)) as GDScript).new()
			if h is TakeoverOpHandler:
				var id: String = (h as TakeoverOpHandler).op_id()
				assert(not built.has(id), "two handlers for op %s" % id)
				built[id] = h
		_registry = built
	_registry_lock.unlock()
	return _registry


## True when operation `id` has a handler.
static func has_handler(id: String) -> bool:
	return registry().has(id)


## Runs a list of operations in order. An op with `if` (op_mods) runs only when its condition holds. Each op's
## result (an int: junk exhausted, integrity spent) is the next op's `prev` (count prev, condition prev_gt0).
static func run(_s: TakeoverState, ops: Array, x: TakeoverOpContext) -> void:
	for op in ops:
		var d: Dictionary = op
		if d.has("if") and not OWN_IF.has(String(d["op"])) and not per_seg_if(d, x) and not cond(d["if"], x):
			x.prev = 0
			continue
		var id: String = String(d["op"])
		var h: TakeoverOpHandler = registry().get(id, null)
		assert(h != null, "no handler for operation %s" % id)
		if h != null:
			x.prev = h.apply(d, x)


## Page `isSealed(s, i)`.
static func is_sealed(s: TakeoverState, i: int) -> bool:
	return s.sealed.has(i)


## The segment the seg_* conditions and counts test: the hook / branch segment, else the card's target.
static func seg_of(x: TakeoverOpContext) -> int:
	return x.it if x.it >= 0 else x.target


## The segment indexes a selector names, in the selector's stated order (vocabulary `selectors`). Lists are
## taken before the op changes anything (the page snapshots them the same way).
static func select(op: Dictionary, x: TakeoverOpContext) -> Array:
	var sel: String = String(op.get("sel", "target"))
	var s: TakeoverState = x.s
	var C: TakeoverContent = x.C
	var t: int = x.target
	var me: int = x.it
	var out: Array = []
	match sel:
		"target":
			if t >= 0:
				out = [t]
		"it", "self", "taken":
			if me >= 0:
				out = [me]
		"attacker":
			if x.attacker >= 0 and _corp_live(s, x.attacker):
				out = [x.attacker]
		"corp_all":
			out = TakeoverRules.corp_segs(s)
		"ours_all":
			out = TakeoverRules.ours(s)
		"corp_weakest":
			out = ProtoNum.sort_total(TakeoverRules.corp_segs(s), func(i: int) -> int: return s.segs[i].hp, func(i: int) -> int: return i)
			if bool(op.get("unmarked", false)):
				out = out.filter(func(i: int) -> bool: return not s.marks.has(i))
		"corp_strongest":
			out = ProtoNum.sort_total(TakeoverRules.corp_segs(s), func(i: int) -> int: return -s.segs[i].hp, func(i: int) -> int: return i)
		"corp_adj_ours":
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool: return TakeoverRules.adj_ours(s, i))
		"corp_infected":
			for i in s.segs.size():
				if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].virus > 0:
					out.append(i)
		"corp_infected_snap":
			if x.infected_snap == null:
				x.infected_snap = select({"sel": "corp_infected"}, x)
			out = (x.infected_snap as Array).duplicate()
		"corp_marked", "corp_marked_any":
			var ks: Array = s.marks.keys()
			IdSort.sort_ids(ks)
			for i in ks:
				if sel == "corp_marked_any" or s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
					out.append(int(i))
		"corp_with_status":
			# st: one status, or a list (any of them)
			var sts: Array = op["st"] if op["st"] is Array else [String(op["st"])]
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool:
				for k in sts:
					if int(s.segs[i].st.get(String(k), 0)) > 0:
						return true
				return false)
		"corp_with_charge_none_adj":
			if t >= 0:
				for i in [t] + TakeoverRules.nb(t):
					if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and not _has_charge(s, i):
						out.append(i)
		"ours_touching_corp":
			for i in TakeoverRules.ours(s):
				for j in TakeoverRules.nb(i):
					if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP:
						out.append(i)
						break
		"ours_type":
			var types: Array = op.get("types", [])
			out = TakeoverRules.ours(s).filter(func(i: int) -> bool: return types.has(s.segs[i].type))
		"ours_weakest_unguarded":
			out = ProtoNum.sort_total(TakeoverRules.ours(s).filter(func(i: int) -> bool: return int(s.guard.get(i, 0)) <= 0),
				func(i: int) -> int: return s.segs[i].hp, func(i: int) -> int: return i)
		"corp_exposed_no_charge":
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool: return int(s.segs[i].st.get(ST_EXPOSED, 0)) > 0 and not _has_charge(s, i))
		"own_bound_free":
			out = TakeoverOpWallOwn.free_bounds(s)
		"ours_weakest_any":
			var w: int = -1
			var skip: bool = bool(op.get("skip_sealed", false))
			# page LEAK: a segment at the floor (hp_over) is passed over, the next weakest one loses the integrity
			var over: int = int(TakeoverAmt.value(op["hp_over"], x, C)) if op.has("hp_over") else 0
			for i in TakeoverRules.ours(s):
				if s.segs[i].hp > over and not (skip and TakeoverHit.is_ps(s, i)) and (w < 0 or s.segs[i].hp < s.segs[w].hp):
					w = i
			if w >= 0:
				out = [w]
		"self_ours_within":
			if me >= 0 and s.segs[me].owner == TakeoverSegmentState.OWNER_CORP:
				out = TakeoverRules.withinx(s, me, int(TakeoverAmt.value(op.get("reach", 1), x, C)), "c")
		"self_ours_nb_open":
			if me >= 0:
				out = TakeoverRules.nb(me).filter(func(j: int) -> bool: return s.segs[j].is_ours() and not TakeoverHit.is_ps(s, j))
		"self_ours_nb_weakest":
			if me >= 0:
				var cap: int = int(TakeoverAmt.value(op["hp_max"], x, C)) if op.has("hp_max") else 1 << 30
				var w: int = -1
				var l: Array = TakeoverRules.nb(me)
				IdSort.sort_ids(l)
				for j in l:
					var h: TakeoverSegmentState = s.segs[j]
					if h.is_ours() and h.hp > 0 and h.hp <= cap and (w < 0 or h.hp < s.segs[w].hp):
						w = j
				if w >= 0:
					out = [w]
		"corp_unhit_turn":
			var ht: Dictionary = s.flags.get("hitT", {})
			for i in s.segs.size():
				if _corp_live(s, i) and not is_sealed(s, i) and not ht.has(i) and not x.ev.fresh.has(i):
					out.append(i)
		"corp_switched_off":
			var no_jam: bool = bool(op.get("no_jam", false))
			for i in TakeoverRules.corp_segs(s):
				var h: TakeoverSegmentState = s.segs[i]
				if (s.jam and not no_jam) or s.scram.has(i) or s.disarm.has(h.type) or s.perm_dis.has(h.type) or int(h.st.get(ST_STUN, 0)) > 0:
					out.append(i)
		"corp_damped":
			for i in s.segs.size():
				if s.segs[i].type != TYPE_FIREWALL:
					for j in TakeoverRules.nb(i):
						if s.segs[j].type == TYPE_FIREWALL and _corp_live(s, j):
							out.append(i)
							break
		"ours_weakest":
			var w: int = -1
			for i in TakeoverRules.ours(s):
				if w < 0 or s.segs[i].hp < s.segs[w].hp:
					w = i
			if w >= 0:
				out = [w]
		"target_and_corp_nb":
			if t >= 0:
				out = [t] + TakeoverRules.nbx(s, t, "p").filter(func(j: int) -> bool: return s.segs[j].owner == TakeoverSegmentState.OWNER_CORP)
		"target_corp_nb":
			if t >= 0:
				out = TakeoverRules.nbx(s, t, "p").filter(func(j: int) -> bool: return s.segs[j].owner == TakeoverSegmentState.OWNER_CORP)
		"target_nb_corp_raw":
			if t >= 0:
				out = TakeoverRules.nb(t)
		"target_within_2_corp":
			if t >= 0:
				out = TakeoverRules.withinx(s, t, 2, "p")
		"self_foe_reach":
			if me >= 0:
				out = TakeoverRules.nb(me)
				var r: int = TakeoverHooks.rule_n(s, C, "reach_add")
				if r > 0 and s.segs[me].is_ours():
					out = out + [TakeoverState.wrap(me - r), TakeoverState.wrap(me + r)]
		"self_own_nb", "self_ours_nb", "self_corp_nb":
			if me >= 0:
				out = TakeoverRules.nbx(s, me, "p") if bool(op.get("wall", false)) else TakeoverRules.nb(me)
		"self_and_corp_nb":
			if me >= 0:
				out = ([me] + TakeoverRules.nb(me)).filter(func(j: int) -> bool: return s.segs[j].owner == TakeoverSegmentState.OWNER_CORP)
		"self_link":
			if me >= 0:
				var link: int = int(TakeoverAmt.value(op.get("reach", 1), x, C))
				var p: int = TakeoverState.wrap(me + link)
				if _corp_live(s, p) and not TakeoverRules.wl_blocked(s.walls, me, 1 if link > 0 else -1, absi(link)):
					out = [p]
		"self_corp_nb_lowest":
			if me >= 0:
				var l: Array = TakeoverRules.nbx(s, me, "p").filter(func(j: int) -> bool: return _corp_live(s, j))
				IdSort.sort_ids(l)
				if not l.is_empty():
					out = [l[0]]
		"corp_lost_hp":
			# COVERFIRE: below the integrity of the snapshot an earlier op of the card took (fire `snap`)
			var snap: Array = x.hp_snap if x.hp_snap != null else []
			for i in mini(s.segs.size(), snap.size()):
				if _corp_live(s, i) and s.segs[i].hp < int(snap[i]):
					out.append(i)
		"corp_next_to_gun":
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool: return next_to_gun(s, i))
		"corp_with_bomb":
			# charge order; a segment with two bombs is listed twice (page loops the charges)
			for c in s.charges:
				if String(c["k"]) == CHARGE_BOMB and s.segs[int(c["i"])].owner == TakeoverSegmentState.OWNER_CORP:
					out.append(int(c["i"]))
		"corp_hit_this_turn":
			var ht: Dictionary = s.flags.get("hitT", {})
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool: return ht.has(i))
		"corp_ptr_now":
			# page ptrCorp: the distinct landing segments of this END TURN's spin, corp-owned, ascending
			var r: int = TakeoverState.wrap(s.rot + TakeoverRules.spin_now(s, C))
			for p in TakeoverRules.ptrs(s):
				var i: int = TakeoverState.wrap(p - r)
				if not out.has(i) and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
					out.append(i)
			IdSort.sort_ids(out)
		"corp_ptr_lands":
			out = TakeoverRules.pointer_lands(s, C).filter(func(i: int) -> bool: return s.segs[i].owner == TakeoverSegmentState.OWNER_CORP)
		"target_corp_nb_post":
			# read when the op runs, so after the op before it (HUNTER: after the take)
			if t >= 0:
				out = TakeoverRules.nbx(s, t, "p")
		_:
			assert(false, "selector %s is not ported yet" % sel)
	if per_seg_if(op, x):
		out = out.filter(func(i: int) -> bool: return cond(op["if"], x.derive(i)))
	if op.has("n_sel"):
		out = out.slice(0, int(TakeoverAmt.value(op["n_sel"], x, C)))
	return out


## True when an op's `if` is a segment condition and the op has no segment of its own (no hook segment, no target):
## the condition then filters the op's selected segments one by one (page PLATING: each of yours not freshly taken).
static func per_seg_if(op: Dictionary, x: TakeoverOpContext) -> bool:
	if not op.has("if") or not op.has("sel") or OWN_IF.has(String(op.get("op", ""))) or seg_of(x) >= 0:
		return false
	var c: Variant = op["if"]
	return String((c as Dictionary).get("c", "") if c is Dictionary else c).begins_with("seg_")


## The side a selector's segments must still be on when the op reaches each of them ("corp", "us", or "" =
## any): a segment taken or lost by an earlier part of the op is skipped (the page re-checks the owner).
static func sel_side(op: Dictionary, x: TakeoverOpContext) -> String:
	var sel: String = String(op.get("sel", "target"))
	if sel == "target":
		if x.card == null:
			return ""
		var t: String = x.C.card(x.card.k).target
		if t == "ours":
			return TakeoverSegmentState.OWNER_US
		return TakeoverSegmentState.OWNER_CORP if t in ["adj", "corp", "corpv"] else ""
	if sel.begins_with("corp") or sel.begins_with("target") or sel in ["attacker", "self_link", "self_corp_nb_lowest", "self_corp_nb"]:
		return TakeoverSegmentState.OWNER_CORP
	if sel.begins_with("ours") or sel in ["self_ours_nb", "self_ours_within", "self_ours_nb_open", "self_ours_nb_weakest"]:
		return TakeoverSegmentState.OWNER_US
	if sel == "self_foe_reach" and x.it >= 0:
		return TakeoverSegmentState.OWNER_CORP if x.s.segs[x.it].is_ours() else TakeoverSegmentState.OWNER_US
	if sel == "self_own_nb" and x.it >= 0:
		return x.s.segs[x.it].owner
	return ""


## True when segment `i` is in the set a damage_mod row's `sel` names (membership, not a list).
static func in_sel(sel: String, i: int, x: TakeoverOpContext) -> bool:
	var s: TakeoverState = x.s
	match sel:
		"self":
			return true
		"corp_fw_nb":
			# page shielded(s, i): a FIREWALL of the same owner next to it, unless a boss variant switches it off
			var pv: String = s.cfg.pv if s.cfg.boss else ""
			if (pv.contains("c") and x.C.lv("purgeCShield") == 0) or pv.contains("f"):
				return false
			for j in TakeoverRules.nb(i):
				if s.segs[j].type == TYPE_FIREWALL and s.segs[j].owner == s.segs[i].owner:
					return true
			return false
	return select({"sel": sel}, x.derive(i)).has(i)


## Evaluates a condition (vocabulary `conditions`).
static func cond(c: Variant, x: TakeoverOpContext) -> bool:
	var d: Dictionary = c if c is Dictionary else {"c": String(c)}
	var k: String = String(d.get("c", ""))
	var s: TakeoverState = x.s
	var C: TakeoverContent = x.C
	var i: int = seg_of(x)
	var g: TakeoverSegmentState = s.segs[i] if i >= 0 and i < s.segs.size() else null
	match k:
		"always":
			return true
		"never":
			return false
		"exists":
			var l: Array = select(d, x)
			if d.has("if"):
				for j in l:
					if cond(d["if"], x.derive(j)):
						return true
				return false
			return not l.is_empty()
		"power_absent":
			return not s.powers.has(String(d["id"]))
		"flag_unset":
			return not bool(_turn_flag(s, String(d["flag"])))
		"has_junk":
			return TakeoverRules.has_junk(s, C)
		"has_charges":
			return not s.charges.is_empty()
		"played_kind":
			return TagReads.kind_played(s.kinds, String(d["kind"]), s.cfg.tag_hooks) > 0 or (bool(d.get("or_chain_free", false)) and s.flags.get("chainFree", false))
		"chain_active":
			if s.chain > 0 or s.flags.get("chainFree", false):
				return true
			return d.has("or_kind") and TagReads.kind_played(s.kinds, String(d["or_kind"]), s.cfg.tag_hooks) > 0
		"prev_gt0":
			return x.prev > 0
		"wheel_enrage_or_adapt":
			return int(s.cs.get(ST_ENRAGE, 0)) > 0 or str(s.cs.get(ST_ADAPT, "")) != ""
		"taken_gt0":
			return maxi(s.chain, 1 if s.flags.get("chainFree", false) else 0) > 0
		"card_took":
			return not x.ev.took.is_empty()
		"ptr_lands_ours":
			for j in TakeoverRules.pointer_lands(s, C):
				if s.segs[j].is_ours():
					return true
			return false
		"phase_is":
			return s.ph == String(d["id"])
		"nth_in_turn":
			return int(s.flags.get("nPlayed", 0)) == int(TakeoverAmt.value(d["n"], x, C))
		"played_turn_ge":
			return int(s.flags.get("nPlayed", 0)) >= int(TakeoverAmt.value(d["n"], x, C))
		"nth_take_turn":
			return s.ph == "play" and s.chain == int(TakeoverAmt.value(d["n"], x, C))
		"card_is":
			return x.card != null and x.card.k == String(d["id"])
		"card_is_not":
			return x.card == null or x.card.k != String(d["id"])
		"card_has_tag":
			if x.card == null:
				return false
			if not TagReads.is_disabler(C.card(x.card.k).kind, C.card(x.card.k).ops_tags, String(d["tag"]), s.cfg.tag_reads2):
				return false
			if d.has("side"):
				return x.target >= 0 and s.segs[x.target].owner == String(d["side"])
			return true
		"card_targets_corp":
			if x.card == null:
				return false
			var cd: BCardData = C.card(x.card.k)
			return cd.archetype == String(d["arch"]) and cd.target == "corp" and x.target >= 0 and s.segs[x.target].owner == TakeoverSegmentState.OWNER_CORP
		"src_is":
			return x.ev.act_side == String(d["side"]) and x.attacker >= 0 and _corp_live(s, x.attacker)
		"never_nested":
			return not s.flags.get(TakeoverHooks.FLAG_IN_DEAD, false)
		"runner_has_status":
			return int(s.rs.get(String(d["st"]), 0)) > 0
		"wheel_has_status":
			return s.cs.has(String(d["st"]))
		"energy_zero":
			return s.en == 0
		"charge_left_gt1":
			for ch in s.charges:
				if int(ch["left"]) > 1:
					return true
			return false
		"runner_debuffed_or_our_virus":
			# DEBUG: a runner debuff (statuses' runner_debuff) on you, or virus on one of your segments
			for st in C.statuses.keys():
				if (C.statuses[st] as BStatusData).runner_debuff and int(s.rs.get(st, 0)) > 0:
					return true
			for h in s.segs:
				if h.is_ours() and h.virus > 0:
					return true
			return false
	# segment conditions
	if g == null:
		return false
	match k:
		"seg_owner_corp":
			return g.owner == TakeoverSegmentState.OWNER_CORP
		"seg_owner_us":
			return g.is_ours()
		"seg_adj_ours":
			return TakeoverRules.adj_ours(s, i)
		"seg_both_nb_ours":
			for j in TakeoverRules.nb(i):
				if not s.segs[j].is_ours():
					return false
			return true
		"seg_guarded":
			var gi: int = x.target if String(d.get("of", "")) == "target" else i
			return int(s.guard.get(gi, 0)) > 0
		"seg_unguarded":
			return not int(s.guard.get(i, 0)) > 0
		"seg_has_status":
			return int(g.st.get(String(d["st"]), 0)) > 0 or (bool(d.get("or_virus", false)) and g.virus > 0)
		"seg_status_le":
			return int(g.st.get(String(d["st"]), 0)) <= int(TakeoverAmt.value(d["n"], x, C))
		"seg_hp_le":
			return g.hp <= int(TakeoverAmt.value(d["n"], x, C))
		"seg_landing":
			return TakeoverRules.pointer_lands(s, C).has(i)
		"seg_marked":
			return s.marks.has(i)
		"seg_unmarked":
			return not s.marks.has(i)
		"seg_no_charge":
			return not _has_charge(s, i)
		"seg_no_cm":
			return not int(s.cm.get(i, 0)) > 0
		"seg_not_lockon":
			return not s.lockon.has(i)
		"seg_not_psealed":
			return not TakeoverHit.is_ps(s, i)
		"seg_not_scrambled":
			return not s.scram.has(i)
		"seg_stun_free":
			return int(g.st.get(ST_STUN, 0)) == 0 and int(g.st.get(ST_STUNCD, 0)) == 0
		"seg_type_in":
			return (d.get("types", []) as Array).has(g.type)
		"seg_taken_now":
			return g.is_ours() and x.ev.took.has(i)
		"seg_stack_sum_gt0":
			return stack_sum(g) > 0
		"seg_spill_ok":
			if not g.is_ours() or g.hp <= C.lv("spillKeepUp"):
				return false
			for j in TakeoverRules.nb(i):
				if _corp_live(s, j):
					return true
			return false
		"seg_rebootable":
			return int(s.cs.get(String(d.get("st", ST_REBOOTW)), 0)) > 0 and s.cfg.reboot_type == g.type
		"seg_armed_type_free":
			return TakeoverRules.armed_types(s, C).has(g.type) and not s.disarm.has(g.type)
		"seg_opposite_corp":
			return s.segs[TakeoverState.wrap(i + C.lv("stTetherLink"))].owner == TakeoverSegmentState.OWNER_CORP
		"seg_fresh_free":
			return not x.ev.fresh.has(i)
		"seg_virus_ge":
			return g.virus >= int(TakeoverAmt.value(d["n"], x, C))
		"seg_infected":
			return g.virus > 0
		"seg_next_to_gun":
			return next_to_gun(s, i)
		"seg_infected_or_marked":
			return g.virus > 0 or s.marks.has(i)
		"seg_wall_bound_free":
			# BULKHEAD: the boundary beside it can still take one of your walls (page ownWallB, not in pw)
			var b: int = TakeoverOpWallOwn.beside(s, i)
			return b >= 0 and not s.pw.has(b)
	assert(false, "condition %s is not ported yet" % k)
	return false


## Evaluates a count (vocabulary `counts`).
static func count(d: Dictionary, x: TakeoverOpContext) -> int:
	var k: String = String(d["count"])
	if x.memo != null and COUNT_ONCE.has(k):
		# a hit's amount reads these once, before its first segment (the page counts before its loop)
		var m: Dictionary = x.memo
		if not m.has(k):
			x.memo = null
			m[k] = count(d, x)
			x.memo = m
		return int(m[k])
	var s: TakeoverState = x.s
	var i: int = seg_of(x)
	match k:
		"status_stacks":
			var st: String = String(d["st"])
			var sel: String = String(d.get("sel", "runner"))
			if sel == "wheel":
				return int(s.cs.get(st, 0))
			if sel == "runner":
				return int(s.rs.get(st, 0))
			return int(s.segs[i].st.get(st, 0)) if i >= 0 else 0
		"x":
			return x.x_val
		"prev":
			return x.prev
		"discard_size":
			return s.deck.discard.size()
		"hand_size":
			return s.deck.hand.size()
		"drawn_this_turn":
			return int(s.flags.get("drawnT", 0))
		"owned":
			return s.owned()
		"owned_minus_1":
			return maxi(0, s.owned() - 1)
		"taken_this_turn":
			return maxi(s.chain, 1 if s.flags.get("chainFree", false) else 0)
		"guns_owned":
			return TakeoverRules.ours(s).filter(func(j: int) -> bool: return GUN_TYPES.has(s.segs[j].type)).size()
		"marks_held_corp":
			# COLLECTOR: the marked corp segments
			return TakeoverRules.corp_segs(s).filter(func(j: int) -> bool: return s.marks.has(j)).size()
		"disabled_n":
			# page disabledN: corp segments that will not run their protocol (JAM, scrambled, disarmed type)
			var dn: int = 0
			for j in s.segs.size():
				var h: TakeoverSegmentState = s.segs[j]
				if h.owner == TakeoverSegmentState.OWNER_CORP and (s.jam or s.scram.has(j) or s.disarm.has(h.type) or s.perm_dis.has(h.type)):
					dn += 1
			return dn
		"owned_spawner_cache":
			return TakeoverRules.ours(s).filter(func(j: int) -> bool: return ECON_TYPES.has(s.segs[j].type)).size()
		"other_powers":
			return s.powers.size() - 1
		"powers_in_play":
			return s.powers.size()
		"cards_played_turn":
			return int(s.flags.get("nPlayed", 0))
		"energy_left", "energy_unspent":
			return s.en
		"hit_dmg":
			return x.hit_dmg
		"overkill":
			return x.overkill
		"ptrs_near_target":
			if x.target < 0:
				return 0
			var near: Array = [x.target] + TakeoverRules.nb(x.target)
			var r: int = TakeoverState.wrap(s.rot + TakeoverRules.spin_now(s, x.C))
			var n: int = 0
			for p in TakeoverRules.ptrs(s):
				if near.has(TakeoverState.wrap(p - r)):
					n += 1
			return n
		"marks_held":
			return s.marks.size()
	if i < 0:
		return 0
	var g: TakeoverSegmentState = s.segs[i]
	match k:
		"seg_stack_sum":
			return stack_sum(g)
		"seg_virus", "virus_on_seg":
			return g.virus
		"seg_corrode":
			return int(g.st.get(ST_CORRODE, 0))
		"seg_exposed":
			return int(g.st.get(ST_EXPOSED, 0))
		"target_hp":
			return g.hp
	assert(false, "count %s is not ported yet" % k)
	return 0


## Page `stackSum(g)`: the stacks of the five corp debuffs on a segment.
static func stack_sum(g: TakeoverSegmentState) -> int:
	var n: int = 0
	for k in STACK_STATUSES:
		n += int(g.st.get(k, 0))
	return n


## A this-END-TURN switch of the state by its vocabulary flag name.
static func _turn_flag(s: TakeoverState, f: String) -> Variant:
	match f:
		"blackout": return s.blackout
		"jam": return s.jam
		"rev": return s.rev
		"stall": return s.stall
		"bulwark": return s.bulwark > 0
	return s.flags.get(f, false)


## True when segment `i` is next to one of your guns (selector corp_next_to_gun, condition seg_next_to_gun).
static func next_to_gun(s: TakeoverState, i: int) -> bool:
	for j in TakeoverRules.nb(i):
		if is_gun(s.segs[j]):
			return true
	return false


## Page `isGun(g)`: one of your TURRETs or NODEs.
static func is_gun(g: TakeoverSegmentState) -> bool:
	return g.is_ours() and GUN_TYPES.has(g.type)


static func _has_charge(s: TakeoverState, i: int) -> bool:
	for c in s.charges:
		if int(c["i"]) == i:
			return true
	return false


static func _corp_live(s: TakeoverState, i: int) -> bool:
	return i >= 0 and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0
