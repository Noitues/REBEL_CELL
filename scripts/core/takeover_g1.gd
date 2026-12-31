class_name TakeoverG1
extends RefCounted
## SY28 (prototype G1b, ENGINE_ORDER AD 1-8, lever wheel2): the runner's talents in the Takeover fight. The street builds `cfg.g1`
## (TalentWheel2.net_cfg: plain numbers) when the fight starts; the engine reads it at its existing hook points (new_fight, can_target,
## cost0, play, hit / hit_mods / hit0, the pointers, the counterattack, the charges, the END TURN clean-up, flip). Without `cfg.g1`
## nothing here runs. The forecast resolves a copy through the same functions, so forecast == result. Page names: g1Init, g1Dis,
## g1Within, g1Adj, g1Tag, g1Mods, g1After, g1Back, g1Cost, g1Snap, g1AfterPlay, g1PlayStart, g1PostPlay, g1Bomb, g1Wear, g1Carry.

## The source of a hit a talent deals itself (page src "g1": not a card hit, no talent rule follows it).
const SRC_G1 := "g1"
const ST_PLATING := "PLATING"
const ST_EXPOSED := "EXPOSED"
const ST_WEAKENED := "WEAKENED"
const ST_STUN := "STUN"
const TYPE_TURRET := "TURRET"
const TYPE_NODE := "NODE"
const TYPE_FIREWALL := "FIREWALL"
## The selector of page `shielded(s, i)` (a FIREWALL of the same owner next to it).
const SEL_SHIELDED := "corp_fw_nb"
## The resonance bonus cap (page RESONANCE: +min(3, wedges hit - 1)).
const RES_CAP := 3
## cfg.g1 keys that share a spelling with content ids (the takeover threshold, STATIC BURST).
const K_THR := "thr"
const K_STAT := "stat"


## True when the fight carries talent numbers.
static func on(s: TakeoverState) -> bool:
	return not s.cfg.g1.is_empty()


static func _n(s: TakeoverState, k: String) -> int:
	return int(s.cfg.g1.get(k, 0))


static func _b(s: TakeoverState, k: String) -> bool:
	var v: Variant = s.cfg.g1.get(k, false)
	return bool(v) if v is bool else int(v) != 0


## Page `g1Init(s, cfg)`: the talent state; SECOND HOLSTER moves the top copy of `g1.holster` to the top of the draw pile.
static func init(s: TakeoverState) -> void:
	s.g1ag = []
	s.g1sx = {}
	s.g1_head_done = false
	s.g1cr = 0
	s.g1ov = 0
	s.g1cd = 0
	s.g1edge = false
	s.g1sig = false
	s.g1card = null
	s.g1ign = false
	s.g1wr_now = false
	var h: String = String(s.cfg.g1.get("holster", ""))
	if h == "":
		return
	var dr: Array[TakeoverCardState] = s.deck.draw
	for q in range(dr.size() - 1, -1, -1):
		if dr[q].k == h:
			var c: TakeoverCardState = dr[q]
			dr.remove_at(q)
			dr.append(c)
			break


## Page `g1Dis(s, i)`: a corp wedge that is disabled (scrambled, STUN, sealed or its type disarmed).
static func dis(s: TakeoverState, i: int) -> bool:
	var g: TakeoverSegmentState = s.segs[i]
	return g.owner == TakeoverSegmentState.OWNER_CORP and (s.scram.has(i) or int(g.st.get(ST_STUN, 0)) > 0 \
		or TakeoverEffects.is_sealed(s, i) or s.disarm.has(g.type))


## Page `g1Within(s, i, r)`: a wedge of yours within r steps either way round the ring.
static func within(s: TakeoverState, i: int, r: int) -> bool:
	for k in range(1, r + 1):
		if s.segs[TakeoverState.wrap(i - k)].is_ours() or s.segs[TakeoverState.wrap(i + k)].is_ours():
			return true
	return false


## Page `g1Adj(s, i)`: the target rule of an `adj` payload: RANGE FINDER (core) any corp wedge, else within 1 + tr of yours.
static func adj(s: TakeoverState, i: int) -> bool:
	if not on(s):
		return TakeoverRules.adj_ours(s, i)
	if _b(s, "any"):
		return true
	return within(s, i, 1 + _n(s, "tr"))


## Page `g1Tag(s, i, ev)`: the tags the CORE signature leaves on a corp wedge it hit (STAR POWER, TRACER, ACID, SPIKE).
static func tag(s: TakeoverState, i: int, x: TakeoverOpContext) -> void:
	var t: Dictionary = s.cfg.g1.get("tags", {})
	if t.is_empty():
		return
	var w: TakeoverSegmentState = s.segs[i]
	if w.owner != TakeoverSegmentState.OWNER_CORP or w.hp <= 0:
		return
	if int(t.get("exp", 0)) > 0:
		TakeoverHit.give_status(s, i, ST_EXPOSED, int(t["exp"]), x)
	if int(t.get("mark", 0)) > 0:
		s.marks[i] = 1
	if int(t.get("acid", 0)) > 0:
		w.virus += int(t["acid"])
	if int(t.get("spike", 0)) > 0:
		TakeoverHit.give_status(s, i, ST_WEAKENED, int(t["spike"]), x)


## Page `g1Mods(s, i, d, ev)` (the end of hitMods, card hits on a corp wedge): CLOSE QUARTERS, VETERAN HANDS, HOLLOW POINTS, EDGE,
## SKEET, TANK BUSTER; `s.g1sig` = a CORE-signature rule acted on this hit (its tags follow in after()).
static func mods(s: TakeoverState, i: int, d: int, x: TakeoverOpContext) -> int:
	var w: TakeoverSegmentState = s.segs[i]
	var a: int = 0
	if _n(s, "cqb") != 0 and within(s, i, _n(s, "cqbR")):
		a += _n(s, "cqb")
		if _b(s, "cqbCore"):
			s.g1sig = true
	if _n(s, "vet") != 0 and s.g1card != null and s.g1card.up > 0:
		a += _n(s, "vet") * s.g1card.up
		if _b(s, "vetCore"):
			s.g1sig = true
	if _n(s, "hollow") != 0 and int((s.flags.get("dmgSeg", {}) as Dictionary).get(i, 0)) > 0:
		a += _n(s, "hollow")
	if _n(s, "edge") != 0 and not s.g1edge:
		s.g1edge = true
		a += _n(s, "edge")
	if _n(s, "skeet") != 0 and (w.type == TYPE_TURRET or w.type == TYPE_NODE):
		a += _n(s, "skeet")
	if _n(s, "tank") != 0 and (w.type == TYPE_FIREWALL or TakeoverEffects.in_sel(SEL_SHIELDED, i, x.derive(i))):
		a += _n(s, "tank")
	if _b(s, "rfCore") and not within(s, i, 1):
		s.g1sig = true
	return d + a


## Page `g1ap` (hitMods / hit0): AP ROUNDS on a payload hit skips the FIREWALL shield, the ADAPT cut and the dampening.
static func ap(s: TakeoverState, src: String, x: TakeoverOpContext) -> bool:
	return on(s) and _n(s, "ap") != 0 and src == "" and not s.as_hit and s.ph == "play" and x != null and x.ev != null and x.ev.is_card_act()


## Page `g1After(s, i, r, ev, gx)` (a payload hit that dealt damage): the area list, the core tags, SWARM TACTICS, OVERPENETRATION,
## the takeover threshold. `mk` = the wedge was MARKED before the hit, `sig` = a CORE-signature rule acted on it.
static func after(s: TakeoverState, i: int, x: TakeoverOpContext, mk: bool, sig: bool) -> void:
	var w: TakeoverSegmentState = s.segs[i]
	if s.aoe:
		s.g1ag.append(i)
	if sig or s.g1wr_now:
		tag(s, i, x)
	if _n(s, "swarm") != 0 and mk:
		var ks: Array = s.marks.keys()
		IdSort.sort_ids(ks)
		for j in ks:
			var jj: int = int(j)
			if jj != i and s.segs[jj].owner == TakeoverSegmentState.OWNER_CORP and s.segs[jj].hp > 0:
				TakeoverHit.hit(s, jj, _n(s, "swarm"), x, SRC_G1)
				if _b(s, "swarmCore"):
					tag(s, jj, x)
	if _n(s, "pierce") != 0:
		var a: int = back(s, i)
		if a >= 0:
			TakeoverHit.hit(s, a, _n(s, "pierce"), x, SRC_G1)
	var thr: int = _n(s, K_THR)
	if thr > 0 and w.owner == TakeoverSegmentState.OWNER_CORP and w.hp > 0 and w.hp <= thr:
		TakeoverHit.flip(s, i, x)


## Page `g1Back(s, i)` (OVERPENETRATION): the next corp wedge on the far side of i from the nearest wedge you own (a tie: clockwise);
## -1 when there is none.
static func back(s: TakeoverState, i: int) -> int:
	var n: int = TakeoverState.N
	var dc: int = -1
	var da: int = -1
	for k in range(1, n):
		if dc < 0 and s.segs[TakeoverState.wrap(i + k)].is_ours():
			dc = k
		if da < 0 and s.segs[TakeoverState.wrap(i - k)].is_ours():
			da = k
	if dc < 0 and da < 0:
		return -1
	var away: int = 1 if dc < 0 else (-1 if da < 0 else (-1 if dc < da else 1))
	for k in range(1, n):
		var j: int = TakeoverState.wrap(i + away * k)
		if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and s.segs[j].hp > 0:
			return j
		if s.segs[j].is_ours():
			return -1
	return -1


## Page `g1Cost(s, c, d, v)` (the end of cost0): OVERSEER (the first `ov` POWER payloads cost 0; CROSS-TRAINED 1 less) and CHAIN
## RUNNER (after a take the next payload this turn costs 1 less).
static func cost(s: TakeoverState, power: bool, v: int) -> int:
	if _n(s, "ov") != 0 and s.g1ov < _n(s, "ov") and power:
		v = 0 if _n(s, "ovFull") != 0 else maxi(0, v - 1)
	if _n(s, "chain") != 0 and s.g1cd > 0:
		v = maxi(0, v - 1)
	return v


## Page `g1Snap(s)`: disabled wedges, GUARD and scrambles before a payload.
static func snap(s: TakeoverState) -> Dictionary:
	var d: Array = []
	for i in s.segs.size():
		d.append(dis(s, i))
	return {"dis": d, "guard": s.guard.duplicate(), "scram": s.scram.duplicate()}


## Page `g1PlayStart(s, c, d)`: the payload is about to resolve: the OVERSEER / CHAIN RUNNER discounts are used up; returns the
## snapshot the after-play rules read.
static func play_start(s: TakeoverState, c: TakeoverCardState, power: bool) -> Dictionary:
	s.g1card = c
	s.g1ag = []
	if _n(s, "ov") != 0 and s.g1ov < _n(s, "ov") and power:
		s.g1ov += 1
	if _n(s, "chain") != 0 and s.g1cd > 0:
		s.g1cd = 0
	return snap(s)


## Page `g1PostPlay` after WRECKER (TakeoverSession runs the repeats): RESONANCE, g1AfterPlay (STATIC BURST, SIGNAL BOOST, FOREMAN),
## CHAIN RUNNER (a take earns the discount).
static func post_play(s: TakeoverState, x: TakeoverOpContext, sn: Dictionary) -> void:
	if _n(s, "res") != 0:
		var u: Array = []
		for i in s.g1ag:
			if not u.has(int(i)):
				u.append(int(i))
		IdSort.sort_ids(u)
		if u.size() > 1:
			var b: int = mini(RES_CAP, u.size() - 1)
			for i in u:
				if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0:
					TakeoverHit.hit(s, i, b, x, SRC_G1)
	_after_play(s, x, sn)
	if _n(s, "chain") != 0 and not x.ev.took.is_empty():
		s.g1cd = 1
	s.g1card = null


## Page `g1AfterPlay(s, c, d, ev, sn)`.
static func _after_play(s: TakeoverState, x: TakeoverOpContext, sn: Dictionary) -> void:
	var n: int = s.segs.size()
	if _n(s, K_STAT) != 0:
		var was: Array = sn["dis"]
		for i in n:
			if dis(s, i) and not bool(was[i]):
				var sh: bool = s.g1ign
				s.g1ign = true
				TakeoverHit.hit(s, i, _n(s, K_STAT), x, SRC_G1)
				s.g1ign = sh
				if _b(s, "statCore"):
					tag(s, i, x)
	if _n(s, "signal") != 0:
		var sc0: Array = sn["scram"]
		for i in s.scram:
			if not sc0.has(i):
				s.g1sx[int(i)] = _n(s, "signal")
	if _n(s, "fore") != 0:
		var g0: Dictionary = sn["guard"]
		var add: Array = []
		var fr: int = _n(s, "foreR")
		for i in n:
			var dx: int = int(s.guard.get(i, 0)) - int(g0.get(i, 0))
			if dx > 0 and s.segs[i].is_ours():
				for k in range(1, fr + 1):
					for j in [TakeoverState.wrap(i - k), TakeoverState.wrap(i + k)]:
						if j != i and s.segs[j].is_ours() and int(s.guard.get(j, 0)) == int(g0.get(j, 0)):
							add.append([j, maxi(1, ceili(float(dx) / float(_n(s, "fore"))))])
		for e in add:
			s.guard[int(e[0])] = int(s.guard.get(int(e[0]), 0)) + int(e[1])


## Page `g1Bomb(s, c, ev, dmg)` (SHRAPNEL): when a TIME BOMB goes off, the corp wedges within shrapR of it take part of it.
static func bomb(s: TakeoverState, ci: int, x: TakeoverOpContext, dmg: int) -> void:
	if _n(s, "shrap") == 0:
		return
	var v: int = maxi(1, ceili(float(dmg) / float(_n(s, "shrap")))) + _n(s, "shrapAdd")
	for k in range(1, _n(s, "shrapR") + 1):
		for j in [TakeoverState.wrap(ci - k), TakeoverState.wrap(ci + k)]:
			if j != ci and s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and s.segs[j].hp > 0:
				TakeoverHit.hit(s, j, v, x, SRC_G1)
				if _b(s, "shrapCore"):
					tag(s, j, x)


## Page `g1Wear(s, ev)` (END TURN clean-up, OVERRIDE): a scramble that wears off a corp wedge hurts it.
static func wear(s: TakeoverState, x: TakeoverOpContext) -> void:
	if _n(s, "over") == 0:
		return
	var keep: Array = []
	for k in s.g1sx.keys():
		if int(s.g1sx[k]) > 0:
			keep.append(int(k))
	var sc: Array = s.scram.duplicate()
	IdSort.sort_ids(sc)
	for i in sc:
		var ii: int = int(i)
		if not keep.has(ii) and s.segs[ii].owner == TakeoverSegmentState.OWNER_CORP and s.segs[ii].hp > 0:
			TakeoverHit.hit(s, ii, _n(s, "over"), x, SRC_G1)


## Page `g1Carry(s)`: the scrambles SIGNAL BOOST keeps one more turn (the new scramble list); counts the carries down.
static func carry(s: TakeoverState) -> Array:
	var o: Array = []
	var nx: Dictionary = {}
	var ks: Array = s.g1sx.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		var kk: int = int(k)
		if int(s.g1sx[k]) > 0 and s.segs[kk].owner == TakeoverSegmentState.OWNER_CORP:
			o.append(kk)
			if int(s.g1sx[k]) > 1:
				nx[kk] = int(s.g1sx[k]) - 1
	s.g1sx = nx
	return o
