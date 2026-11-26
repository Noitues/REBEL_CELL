class_name TakeoverOpHit
extends TakeoverOpHandler
## `hit`: damage to each selected segment through the E1 pipeline (TakeoverHit.hit; `src` tether / cm go straight
## to hit0 like the page's carried hits). `n` is evaluated per segment. A fire's own hits (src plain, your segment
## acting) take the fire_out modifiers first (not with no_fire_out: the CORE's flat 1); a corp protocol's hits (src protocol, a corp segment acting) take its
## proto_out modifiers (WEAKENED, never below 0) and stop when that segment is no longer the corp's (page proto dmg);
## a tick hit inside an END TURN tick stage (state flag tickStage) takes that stage's rows (corrode_tick: ETCHING). A segment that changed side since the list was taken is skipped.
## live_if: a segment condition checked when the hit reaches each segment (page GUNLINE, DOMINO: a segment taken by
## an earlier hit of the same op counts); the fight-wide counts of `n` are read once (TakeoverEffects.COUNT_ONCE).
## nb_sel / nb_n: the nb_sel list is taken before the main hits; each listed segment still the corp's then takes
## nb_n (SCATTER). Result: the total damage dealt.

const SRC_MAP: Dictionary = {"card": "", "plain": "", "area": "", "protocol": "pro", "virus": "virus", "counter": "counter", "tether": "tether", "cm": "cm", "tick": "virus", "plan": "pro"}


func op_id() -> String:
	return "hit"


func apply(op: Dictionary, x: TakeoverOpContext) -> int:
	var s: TakeoverState = x.s
	var src_id: String = String(op.get("src", "card"))
	var src: String = String(SRC_MAP.get(src_id, src_id))
	var side: String = TakeoverEffects.sel_side(op, x)
	var fire_hit: bool = src_id == "plain" and x.ev.act_side == TakeoverEvent.SIDE_US and x.ev.act_i >= 0 and not bool(op.get("no_fire_out", false))
	var pro_hit: bool = src_id == "protocol" and x.ev.act_side == TakeoverEvent.SIDE_CORP and x.ev.act_i >= 0
	var stage: String = String(s.flags.get("tickStage", ""))
	var tot: int = 0
	# src area: an area hit outside a card's own area flag (U_DEAD: the page sets s.aoe around its hits)
	var a0: bool = s.aoe
	if src_id == "area":
		s.aoe = true
	var memo: Dictionary = {}
	var nbs: Array = TakeoverEffects.select({"sel": op["nb_sel"]}, x) if op.has("nb_sel") else []
	for i in TakeoverEffects.select(op, x):
		if side != "" and s.segs[i].owner != side:
			continue
		if pro_hit and s.segs[x.ev.act_i].owner != TakeoverSegmentState.OWNER_CORP:
			continue
		if op.has("live_if") and not TakeoverEffects.cond(op["live_if"], x.derive(i)):
			continue
		var y: TakeoverOpContext = x.derive(i)
		y.memo = memo
		var n: int = int(TakeoverAmt.value(op.get("n", 0), y, x.C)) * x.emp
		if fire_hit:
			n = TakeoverHooks.damage(s, x.C, "fire_out", n, i, "", false, x)
		if pro_hit:
			n = maxi(0, TakeoverHooks.damage(s, x.C, "proto_out", n, x.ev.act_i, src, false, x.derive(x.ev.act_i)))
		if stage != "" and src == TakeoverHit.SRC_VIRUS:
			n = TakeoverHooks.damage(s, x.C, stage, n, i, src, false, x)
		if n <= 0:
			continue
		if src == TakeoverHit.SRC_TETHER or src == TakeoverHit.SRC_CM:
			tot += TakeoverHit.hit0(s, i, n, x, src)
		else:
			tot += TakeoverHit.hit(s, i, n, x, src)
	# nb_sel / nb_n (SCATTER): the neighbors listed before the main hit, each still the corp's, take nb_n after it
	for j in nbs:
		if s.segs[j].owner != TakeoverSegmentState.OWNER_CORP:
			continue
		var m: int = int(TakeoverAmt.value(op["nb_n"], x.derive(j), x.C)) * x.emp
		if m > 0:
			tot += TakeoverHit.hit(s, j, m, x, src)
	s.aoe = a0
	return tot
