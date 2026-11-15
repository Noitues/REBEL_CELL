class_name TakeoverEffects
extends RefCounted
## The operation registry of the Takeover fight: one TakeoverOpHandler per operation id, registered by id,
## plus the shared selectors, conditions and counts of the vocabulary. Rule code runs a card's (or a hook's)
## op list through `run`; nothing here branches on a content id. An op id with no handler, or a selector,
## condition or count that is not ported, fails loudly.

const HANDLER_DIR := "res://scripts/core/takeover_effects"
## Card tags the engine reads (vocabulary design rule 5: hooks name tags, never card ids).
const TAG_ANSWER := "answer"
const TAG_AOE := "aoe"
## Segment types the selectors name (protocol types).
const GUN_TYPES: Array[String] = ["TURRET", "NODE"]
const ECON_TYPES: Array[String] = ["SPAWNER", "CACHE"]
const TYPE_FIREWALL := "FIREWALL"
## The segment statuses a stack sum counts (page stackSum).
const STACK_STATUSES: Array[String] = ["EXPOSED", "WEAKENED", "CORRODE", "TETHER", "BRITTLE"]
## Ops whose `if` is their own parameter (not the op_mods guard).
const OWN_IF: Array[String] = ["branch", "trigger", "damage_mod", "r_act", "r_aura"]
const ST_CORRODE := "CORRODE"
const ST_EXPOSED := "EXPOSED"
## The wheel status whose take hook the seg_rebootable condition belongs to.
const ST_REBOOTW := "REBOOTW"
const ST_STUN := "STUN"
const ST_STUNCD := "STUNCD"

static var _registry: Dictionary = {}


## The handlers by op id (built once from the takeover_op_*.gd files of this folder).
static func registry() -> Dictionary:
	if _registry.is_empty():
		var names: Array = Array(DirAccess.get_files_at(HANDLER_DIR))
		IdSort.sort_ids(names)
		for f in names:
			var fn: String = String(f).trim_suffix(".remap")
			if not fn.begins_with("takeover_op_") or fn.get_extension() != "gd" or fn in ["takeover_op_handler.gd", "takeover_op_context.gd"]:
				continue
			var h: Object = (load(HANDLER_DIR.path_join(fn)) as GDScript).new()
			if h is TakeoverOpHandler:
				var id: String = (h as TakeoverOpHandler).op_id()
				assert(not _registry.has(id), "two handlers for op %s" % id)
				_registry[id] = h
	return _registry


## True when operation `id` has a handler.
static func has_handler(id: String) -> bool:
	return registry().has(id)


## Runs a list of operations in order. An op with `if` (op_mods) runs only when its condition holds. Each op's
## result (an int: junk exhausted, integrity spent) is the next op's `prev` (count prev, condition prev_gt0).
static func run(_s: TakeoverState, ops: Array, x: TakeoverOpContext) -> void:
	for op in ops:
		var d: Dictionary = op
		if d.has("if") and not OWN_IF.has(String(d["op"])) and not cond(d["if"], x):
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
			var st: String = String(op["st"])
			out = TakeoverRules.corp_segs(s).filter(func(i: int) -> bool: return int(s.segs[i].st.get(st, 0)) > 0)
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
				out = TakeoverRules.nb(me)
		"self_and_corp_nb":
			if me >= 0:
				out = [me] + TakeoverRules.nb(me)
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
		_:
			assert(false, "selector %s is not ported yet" % sel)
	if op.has("n_sel"):
		out = out.slice(0, int(op["n_sel"]))
	return out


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
	if sel.begins_with("ours") or sel in ["self_ours_nb"]:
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
			return int(s.kinds.get(String(d["kind"]), 0)) > 0 or (bool(d.get("or_chain_free", false)) and s.flags.get("chainFree", false))
		"chain_active":
			if s.chain > 0 or s.flags.get("chainFree", false):
				return true
			return d.has("or_kind") and int(s.kinds.get(String(d["or_kind"]), 0)) > 0
		"prev_gt0":
			return x.prev > 0
		"taken_gt0":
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
			if x.card == null or not C.card(x.card.k).ops_tags.has(String(d["tag"])):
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
			return not s.flags.get("inDead", false)
		"runner_has_status":
			return int(s.rs.get(String(d["st"]), 0)) > 0
		"wheel_has_status":
			return s.cs.has(String(d["st"]))
		"energy_zero":
			return s.en == 0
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
		"seg_fresh_free":
			return not x.ev.fresh.has(i)
		"seg_virus_ge":
			return g.virus >= int(TakeoverAmt.value(d["n"], x, C))
		"seg_infected":
			return g.virus > 0
	assert(false, "condition %s is not ported yet" % k)
	return false


## Evaluates a count (vocabulary `counts`).
static func count(d: Dictionary, x: TakeoverOpContext) -> int:
	var k: String = String(d["count"])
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
		"owned_spawner_cache":
			return TakeoverRules.ours(s).filter(func(j: int) -> bool: return ECON_TYPES.has(s.segs[j].type)).size()
		"other_powers":
			return s.powers.size() - 1
		"powers_in_play":
			return s.powers.size()
		"cards_played_turn":
			return int(s.flags.get("nPlayed", 0))
		"energy_left":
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


static func _has_charge(s: TakeoverState, i: int) -> bool:
	for c in s.charges:
		if int(c["i"]) == i:
			return true
	return false


static func _corp_live(s: TakeoverState, i: int) -> bool:
	return i >= 0 and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0
