class_name TakeoverBoss1
extends RefCounted
## SY26: the AUTOCLAVE HQ boss (ENGINE_ORDER sections W and W2; docs/design/campaign_b/HQ_BOSSES.md section 1; page
## campaign_auto.html b1*). A dev scenario fight only (campaign lever bossProto 1; the campaign's HQ fight stays the stub).
## State: `s.b1` (empty = no AUTOCLAVE): {held (site -> 1), hp0 (start integrity per wedge), q (the outline cursor), out (the
## outline of the coming END TURN), life (wedge -> seal turns left), p3at (the turn phase 3 began, or null), r (boss1Ruled at
## the start)}. Every number is a lever boss1*. No rng anywhere: the quarantine order is fixed.

## The plan the AUTOCLAVE is built on and its own key (page B1KEY).
const BASE_PLAN_KEY := "boss:boss"
const PLAN_KEY := "boss:autoclave"
## HQB1 / SY34: this boss's id in the HQ boss pool (campaign_rules boss_pool, data/boss_pool.json).
const BOSS_ID := "boss1"
## Page B1PLAN: per boss phase, the plan steps replaced (no WALL `wl` or SEAL `sl` step: the barrier and the quarantine are
## the wheel's own). Content ids, not tuning.
const PLAN_SUBS: Array[Dictionary] = [{"wl": "st1"}, {"sl": "st1"}, {"wl": "frg", "sl": "trc"}]
## Page B1HELD: the sites a spec without `held` holds (boss_autoclave.json sites.default_held).
const DEFAULT_HELD: Array[String] = ["A3", "B3", "C3"]
## Ability index in the page's B1ABIL order (b1On(s, k)).
const AB_BARRIER2 := 0
const AB_LONGSEAL := 1
const AB_REGROW := 2
const AB_FASTMEND := 3
const AB_DEFUSE := 4
const PERCENT := 100


## The boss the abilities of `boss_ability_rows` belong to (the other bosses' rows are not ported).
const AUTOCLAVE := "AUTOCLAVE"


## The abilities {id, site} in the export's row order (= the page's B1ABIL order) from the tag vocabulary.
static func abilities_of(v: BTagVocabData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if v == null:
		return out
	for r in v.boss_ability_rows:
		if String(r.get("boss", AUTOCLAVE)) != AUTOCLAVE:  # SY35: the table also holds the BLOOM / WARD rows (BOSS2 / BOSS3, not ported)
			continue
		out.append({"id": String(r["id"]), "site": String(r["switched_off_by"])})
	return out


## Page B1PLAN: a copy of the BLOCK SERVER's plan with PLAN_SUBS applied to each phase's step column (null without the base).
static func plan_from(base: BFightPlanData) -> BFightPlanData:
	if base == null:
		return null
	var p: BFightPlanData = base.duplicate(true)
	p.proto_id = PLAN_KEY
	var phases: Array = []
	for k in base.phases.size():
		var m: Dictionary = PLAN_SUBS[mini(k, PLAN_SUBS.size() - 1)]
		var ph: Dictionary = (base.phases[k] as Dictionary).duplicate(true)
		for part in ["opening", "loop"]:
			var rows: Array = []
			for r in ph[part]:
				var rr: Array = (r as Array).duplicate()
				rr[BFightPlanData.T_STEP] = m.get(String(rr[BFightPlanData.T_STEP]), rr[BFightPlanData.T_STEP])
				rows.append(rr)
			ph[part] = rows
		phases.append(ph)
	p.phases = phases
	return p


## Page b1Spec: the held sites of a scenario spec, the known ones only, sorted (DEFAULT_HELD when the spec names none).
static func spec_of(held: Variant, C: TakeoverContent) -> Dictionary:
	var src: Array = held if held is Array else DEFAULT_HELD
	var sites: Array[String] = []
	for a in C.boss1_abilities:
		sites.append(String(a["site"]))
	var out: Array = []
	for k in src:
		if sites.has(String(k)) and not out.has(String(k)):
			out.append(String(k))
	IdSort.sort_ids(out)
	return {"held": out}


## Page b1New: the AUTOCLAVE state of a new fight (boss1Hp on every corp wedge first) and its first outline.
static func start(s: TakeoverState, C: TakeoverContent) -> void:
	var held: Dictionary = {}
	for k in s.cfg.b1.get("held", []):
		held[String(k)] = 1
	if C.lv("boss1Hp") > 0:
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				g.hp += C.lv("boss1Hp")
	var hp0: Array = []
	for g in s.segs:
		hp0.append(g.hp)
	s.b1 = {"held": held, "hp0": hp0, "q": 0, "out": [], "life": {}, "p3at": null, "r": 1 if C.lv("boss1Ruled") > 0 else 0}
	next_outline(s, C)


## Dev panel (page b1panel, between END TURNs; not a move, not in a golden): site `site` held or not. Unknown sites are ignored.
static func set_held(s: TakeoverState, site: String, held: bool, C: TakeoverContent) -> void:
	if not on(s):
		return
	for a in C.boss1_abilities:
		if String(a["site"]) == site:
			if held:
				s.b1["held"][site] = 1
			else:
				(s.b1["held"] as Dictionary).erase(site)
			return


## True for an AUTOCLAVE fight.
static func on(s: TakeoverState) -> bool:
	return not s.b1.is_empty()


## Page b1On(s, k): ability k (AB_*) is ON when its tier 3 site is not held.
static func ability_on(s: TakeoverState, k: int, C: TakeoverContent) -> bool:
	if not on(s) or k >= C.boss1_abilities.size():
		return false
	return not (s.b1["held"] as Dictionary).has(String(C.boss1_abilities[k]["site"]))


## The ability ids that are on, in B1ABIL order (digest `abilities_on`).
static func abilities_on(s: TakeoverState, C: TakeoverContent) -> Array:
	var out: Array = []
	for k in C.boss1_abilities.size():
		if ability_on(s, k, C):
			out.append(String(C.boss1_abilities[k]["id"]))
	return out


## Page stubOn(s): the BLOCK SERVER's own phase effects (PURGE integrity, the 4th pointer, FINAL PROTOCOL counter +1 and CORE
## fire) run on every wheel except an AUTOCLAVE one, where lever boss1Stub 1 brings them back (cfg.b1_stub).
static func stub_on(s: TakeoverState) -> bool:
	return s.cfg.b1.is_empty() or s.cfg.b1_stub


## Page qSealed(s, i) (W2): with boss1Ruled, your wedge under the quarantine counts as sealed by your own SEAL (isPS).
static func q_sealed(s: TakeoverState, i: int) -> bool:
	return on(s) and int(s.b1["r"]) == 1 and s.segs[i].is_ours() and s.sealed.has(i)


## The phase thresholds of a boss fight: [p2, p3] (bossP2 / bossP3, or boss1P2 / boss1P3 on an AUTOCLAVE wheel).
static func phase_at(s: TakeoverState, C: TakeoverContent) -> Array:
	if on(s):
		return [C.lv("boss1P2"), C.lv("boss1P3")]
	return [C.lv("bossP2"), C.lv("bossP3")]


## Page bossCheck (both the card play and END TURN): the phase moves by owned count; PURGE integrity only while stub_on;
## an AUTOCLAVE records the turn phase 3 began. Returns [purged, phase3] for the event.
static func boss_check(s: TakeoverState, C: TakeoverContent) -> Array:
	var res: Array = [false, false]
	if not s.cfg.boss or s.outcome != "":
		return res
	var o: int = s.owned()
	var at: Array = phase_at(s, C)
	if s.bp == 1 and o >= int(at[0]):
		s.bp = 2
		if stub_on(s):
			res[0] = true
			for g in s.segs:
				if g.owner == TakeoverSegmentState.OWNER_CORP:
					g.hp += s.cfg.purge
	if s.bp == 2 and o >= int(at[1]):
		s.bp = 3
		res[1] = true
		if on(s):
			s.b1["p3at"] = s.turn
	return res


## Page b1Barriers(s): the boundaries in force for the END TURN of s.turn (boundary b lies between screen slot b and b + 1).
static func barriers(s: TakeoverState, C: TakeoverContent) -> Array:
	var l: Array = [C.lv("boss1B1")]
	var p3: bool = s.bp >= 3
	if ability_on(s, AB_BARRIER2, C) or p3:
		l.append(C.lv("boss1B2"))
	if p3 and s.b1["p3at"] != null and s.turn - int(s.b1["p3at"]) >= C.lv("boss1P3Turns"):
		l.append(C.lv("boss1B3"))
	var out: Array = []
	for b in l:
		if not out.has(b):
			out.append(b)
	return out


## Page b1Crossers(r0, d, b): the wedges a spin d from rotation r0 carries over boundary b (wedge i stands on slot (i + rot)).
static func crossers(r0: int, d: int, b: int) -> Array:
	var l: Array = []
	if d > 0:
		for k in mini(d, TakeoverState.N):
			l.append(TakeoverState.wrap(TakeoverState.wrap(b - k) - r0))
	elif d < 0:
		for k in mini(-d, TakeoverState.N):
			l.append(TakeoverState.wrap(TakeoverState.wrap(b + 1 + k) - r0))
	return l


## Page b1Cross(s, ev, r0, d): before the rotation changes, every wedge that crosses a barrier is cleansed once, ascending.
static func cross(s: TakeoverState, ev: TakeoverEvent, r0: int, d: int, C: TakeoverContent) -> void:
	if d == 0:
		return
	var done: Array = []
	for bd in barriers(s, C):
		for i in crossers(r0, d, int(bd)):
			if not done.has(i):
				done.append(i)
	IdSort.sort_ids(done)
	ev.b1x.append_array(done)
	for i in done:
		_cleanse(s, ev, int(i), C)


## Page b1Cleanse: virus, every segment status but SEALED, mark, guard and countermeasure go; AC_DEFUSE removes the charges on
## it, AC_REGROW gives a corp wedge boss1Regain % of its start integrity (capped at it). A sealed wedge is skipped.
static func _cleanse(s: TakeoverState, ev: TakeoverEvent, i: int, C: TakeoverContent) -> void:
	if TakeoverEffects.is_sealed(s, i) or TakeoverHit.is_ps(s, i):
		return
	var g: TakeoverSegmentState = s.segs[i]
	var st: Array = []
	var ks: Array = g.st.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		if String(k) != TakeoverHit.ST_SEALED and int(g.st[k]) > 0:
			st.append(String(k))
	var row: Dictionary = {"i": i, "own": g.owner, "virus": g.virus, "st": st, "mark": s.marks.has(i), "guard": int(s.guard.get(i, 0)),
		"cm": int(s.cm.get(i, 0)), "charges": 0, "regain": 0}
	g.virus = 0
	for k in g.st.keys():
		if String(k) != TakeoverHit.ST_SEALED:
			g.st.erase(k)
	s.marks.erase(i)
	s.guard.erase(i)
	s.cm.erase(i)
	if ability_on(s, AB_DEFUSE, C):
		var keep: Array = []
		var n: int = 0
		for c in s.charges:
			if int(c["i"]) == i:
				n += 1
			else:
				keep.append(c)
		if n > 0:
			s.charges = keep
			row["charges"] = n
	if ability_on(s, AB_REGROW, C) and g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
		var mx: int = int(s.b1["hp0"][i])
		var add: int = mini(ceili(float(mx * C.lv("boss1Regain")) / PERCENT), maxi(0, mx - g.hp))
		if add > 0:
			g.hp += add
			row["regain"] = add
	if int(row["virus"]) > 0 or not st.is_empty() or bool(row["mark"]) or int(row["guard"]) > 0 or int(row["cm"]) > 0 \
			or int(row["charges"]) > 0 or int(row["regain"]) > 0:
		ev.b1.append(row)


## Page b1Ord(): wedge ids stepped by boss1Step around the ring (a step not coprime with 12 is completed in id order).
static func order(C: TakeoverContent) -> Array:
	var o: Array = []
	for k in TakeoverState.N:
		var i: int = TakeoverState.wrap(k * C.lv("boss1Step"))
		if not o.has(i):
			o.append(i)
	for i in TakeoverState.N:
		if not o.has(i):
			o.append(i)
	return o


## Page b1Count(s, t): the outline size for the END TURN of turn t.
static func count(s: TakeoverState, t: int, C: TakeoverContent) -> int:
	if s.bp <= 1:
		return C.lv("boss1Q1")
	if s.bp == 2:
		return C.lv("boss1Q2")
	return C.lv("boss1Q3b") if s.b1["p3at"] != null and t - int(s.b1["p3at"]) >= C.lv("boss1P3Turns") else C.lv("boss1Q3a")


## Page b1Life(s): the seal life the quarantine gives now (AC_LONGSEAL adds boss1LongSeal).
static func life(s: TakeoverState, C: TakeoverContent) -> int:
	var l: int = C.lv("boss1S1") if s.bp <= 1 else (C.lv("boss1S2") if s.bp == 2 else C.lv("boss1S3"))
	return l + (C.lv("boss1LongSeal") if ability_on(s, AB_LONGSEAL, C) else 0)


## Page b1CoreT(s, t) (boss1Ruled 0 only): this phase 3 outline starts with the CORE.
static func core_first(s: TakeoverState, t: int, C: TakeoverContent) -> bool:
	return int(s.b1["r"]) == 0 and s.bp >= 3 and C.lv("boss1CoreEvery") > 0 and s.b1["p3at"] != null \
			and (t - int(s.b1["p3at"])) % C.lv("boss1CoreEvery") == 0


## Page b1Pick(s, q, n, core): {pick, q}. Ruled: any live unsealed wedge; else corp wedges only, boss1MinOpen kept open.
static func pick(s: TakeoverState, q: int, n: int, core: bool, C: TakeoverContent) -> Dictionary:
	var o: Array = order(C)
	var ruled: bool = int(s.b1["r"]) == 1
	var ok := func(i: int) -> bool:
		var g: TakeoverSegmentState = s.segs[i]
		return (ruled or g.owner == TakeoverSegmentState.OWNER_CORP) and g.hp > 0 and not s.sealed.has(i)
	var corp: int = 0
	for g in s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
			corp += 1
	if not ruled:
		n = mini(n, maxi(0, corp - C.lv("boss1MinOpen") - s.sealed.size()))
	var out: Array = []
	if core and not ruled and n > 0:
		for i in s.segs.size():
			if s.segs[i].type == TakeoverResolver.TYPE_CORE and ok.call(i):
				out.append(i)
				break
	var k: int = 0
	while k < TakeoverState.N and out.size() < n:
		var i: int = int(o[(q + k) % TakeoverState.N])
		if ok.call(i) and not out.has(i):
			out.append(i)
		k += 1
	return {"pick": out, "q": (q + k) % TakeoverState.N}


## Page b1Next(s): the outline for the coming END TURN (at the start and after every END TURN that leaves the fight open).
static func next_outline(s: TakeoverState, C: TakeoverContent) -> void:
	var t: int = s.turn
	var r: Dictionary = pick(s, int(s.b1["q"]), count(s, t, C), core_first(s, t, C), C)
	s.b1["out"] = r["pick"]
	s.b1["q"] = r["q"]


## Page b1Look(s, L): the outlines of the next L END TURNs as the board stands (the first is the current outline).
static func look(s: TakeoverState, l: int, C: TakeoverContent) -> Array:
	var out: Array = [(s.b1["out"] as Array).duplicate()]
	var q: int = int(s.b1["q"])
	for j in range(1, l):
		var t: int = s.turn + j
		var r: Dictionary = pick(s, q, count(s, t, C), core_first(s, t, C), C)
		out.append(r["pick"])
		q = int(r["q"])
	return out


## Page b1Seal(s, ev) (after the plan step): the outlined wedges still live and unsealed (corp only unless ruled) are sealed
## for life(s) END TURNs; unruled, never the last open corp wedge.
static func seal(s: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> void:
	var ruled: bool = int(s.b1["r"]) == 1
	var live: Array = []
	for i in s.b1["out"]:
		var g: TakeoverSegmentState = s.segs[int(i)]
		if (ruled or g.owner == TakeoverSegmentState.OWNER_CORP) and g.hp > 0 and not s.sealed.has(int(i)):
			live.append(int(i))
	if not ruled:
		var corp: int = 0
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
				corp += 1
		while not live.is_empty() and corp - s.sealed.size() - live.size() < 1:
			live.pop_back()
	if live.is_empty():
		return
	var l: int = life(s, C)
	TakeoverPlan.seal_set(s, live)
	for i in live:
		s.b1["life"][i] = l
	ev.seals_up.append_array(live)


## Page b1SealDrop(s, ev, prev) (replaces sealDrop): wedges sealed during the turn mend boss1Rep (phase 2 on, corp; x boss1RepX with
## AC_FASTMEND), lose one turn of seal life; a seal at 0 falls, the others stand (with their snapshots).
static func seal_drop(s: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> void:
	var prev: Array = s.sealed.duplicate()
	var keep: Array = []
	var drop: Array = []
	var lf: Dictionary = s.b1["life"]
	for i in prev:
		var g: TakeoverSegmentState = s.segs[int(i)]
		if s.bp >= 2 and g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
			var r: int = C.lv("boss1Rep") * (C.lv("boss1RepX") if ability_on(s, AB_FASTMEND, C) else 1)
			if r > 0:
				g.hp += r
		lf[i] = int(lf.get(i, 1)) - 1
		if int(lf[i]) > 0:
			keep.append(i)
		else:
			drop.append(i)
	for i in drop:
		s.segs[int(i)].st.erase(TakeoverHit.ST_SEALED)
		lf.erase(i)
	s.flags["sealPrev"] = drop
	s.sealed = keep
	var snap: Dictionary = s.flags.get("sealSnap", {})
	var sn: Dictionary = {}
	for i in keep:
		if snap.has(i):
			sn[i] = snap[i]
	s.flags["sealSnap"] = sn
	ev.seals_down = drop


## The digest's `boss1` key (page replay_golden.js fightDigest).
static func digest(s: TakeoverState, C: TakeoverContent) -> Dictionary:
	var held: Array = (s.b1["held"] as Dictionary).keys()
	IdSort.sort_ids(held)
	var lf: Dictionary = {}
	for k in s.b1["life"]:
		lf[str(k)] = s.b1["life"][k]
	return {"held": held, "outline": (s.b1["out"] as Array).duplicate(), "seal_life": lf, "cursor": s.b1["q"], "phase3_at": s.b1["p3at"],
		"barriers": barriers(s, C), "abilities_on": abilities_on(s, C)}


## SY34 (page BOSS_POOL): the boss id the campaign of `campaign_seed` meets: the pool's only entry (no draw, no stream made), or with
## two or more entries ONE draw on the named stream "boss" (ProtoRng.boss_pool_seed: floor(rnd * pool size)). The stream is private to the
## pick and made from the seed, so the draw is the same whenever it is read (the page draws it at campaign start) and no other stream moves.
static func hq_pick(campaign_seed: int, C: TakeoverContent) -> String:
	if C.boss_pool.is_empty():
		return ""
	if C.boss_pool.size() == 1:
		return C.boss_pool[0]
	return C.boss_pool[ProtoRng.from_state(ProtoRng.boss_pool_seed(campaign_seed)).next_below(C.boss_pool.size())]


## SY34 (page bossHeldIds): the tier 3 sites the cell holds: state "claimed" (a site the corp retook is "taken" and does not count),
## kept to the sites the boss's abilities name, sorted. Read at the start of EVERY boss fight attempt.
static func held_ids(sites: Array[Dictionary], C: TakeoverContent, top_tier: int) -> Array:
	var held: Array = []
	for s in sites:
		if int(s["tier"]) == top_tier and String(s["state"]) == "claimed":
			held.append(String(s["id"]))
	return spec_of(held, C)["held"]


## SY34 (page bossB1): the AUTOCLAVE spec of the campaign's HQ fight: `held` as held_ids. {} when boss1Camp is 0 or the pick is not "boss1".
static func hq_spec(sites: Array[Dictionary], campaign_seed: int, C: TakeoverContent, top_tier: int) -> Dictionary:
	if C.lv("boss1Camp") <= 0 or hq_pick(campaign_seed, C) != BOSS_ID:
		return {}
	return {"held": held_ids(sites, C, top_tier)}
