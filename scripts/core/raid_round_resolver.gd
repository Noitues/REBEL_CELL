class_name RaidRoundResolver
extends RefCounted
## One raid round (prototype `AM.resolveRound`, ENGINE_ORDER B), deterministic: wave entry, then per tick the corp's
## ranged units, every operative act / turret / sentry in spot order, corp movement every `stepTicks`, walls taking
## pressure, the tick frame; then the round end (fronts, pay, XP, devices overrun, contested sites, the no-go
## relocation, the result or the next round's shop). Mutates the state; the forecast runs it on a clone
## (`forecast`), so preview = result. Unit, device and chain behavior is chosen by data (unit row flags, the
## device's `r_dev_*` rules, the chain's `r_ch_*` rule); no content id is named here. The chain callouts of every
## tick are recorded as data (`frames[].calls`) for the playback (PORT_SPEC 7.3).

## The page's track scale L: the scalar front is the worst path scaled to 0..FRONT_SCALE.
const FRONT_SCALE: int = 24
## Ranged unit kinds (unit row `rng`).
const RNG_SNIPE := "snipe"
const RNG_MORTAR := "mortar"
const RNG_EMP := "emp"
## Proc and tag labels the engine writes (the page's own words; chain labels come from the chain rows).
const P_COOL := "COOL HAND"
const P_STRIKE_MARKED := "STRIKE MARKED"
const P_STRIKE_LANDS := "STRIKE LANDS"
const P_PHANTOM := "PHANTOM"
const P_LONG_SHOT := "LONG SHOT"
const P_OVERRIDE := "OVERRIDE"
const P_CHAIN_RUNNER := "CHAIN RUNNER"
const P_CROSSING := "CROSSING"
const P_OPPORTUNIST := "OPPORTUNIST"
const P_PIN_DOWN := "PIN DOWN"
const P_FOCUS := "FOCUS FIRE"
const P_COVER := "COVER FIRE"
const P_BEACON := "BEACON"
const P_COVERING := "COVERING %d%%"
const P_BREACHER := "BREACHER"
const P_BLACKOUT := "BLACKOUT"
const P_OVERLOAD := "OVERLOAD"
const P_HAIR := "HAIR TRIGGER"
const P_DEMOLITION := "DEMOLITION"
const P_MORTAR := "MORTAR"
const P_RESONANCE := "RESONANCE"
const P_PIERCING := "PIERCING SLUG"
const P_KNOCKBACK := "KNOCKBACK"
const P_RICOCHET := "RICOCHET"
const P_DEADEYE := "DEADEYE"
const P_HOSE := "BULLET HOSE"
const P_GUNNER_ASSIST := "GUNNER ASSIST"
const P_KILL_BOX := "KILL BOX"
const P_REFLECT := "REFLECT"
const P_STATIC := "STATIC"
const P_DUG := "DUG IN"
const P_SHORT := "SHORT RANGE"
const P_BENCH := "BENCH"
const P_IMPLANT := "IMPLANT"
const P_LONG := "LONG RANGE"
const P_EXEC := "EXECUTIONER"
## Chain rules (vocabulary `r_ch_*`).
const CH_HELD_BOMBARD := "r_ch_held_bombard"
const CH_BLOCK_MEND := "r_ch_block_mend"
const CH_PIN_SNIPE := "r_ch_pin_snipe"
const CH_SHRED_ANY := "r_ch_shred_any"
const CH_REDIRECT := "r_ch_redirect_held"
const CH_SUPPORT := "r_ch_support_reach"
const CH_ECON := "r_ch_econ_combo"

## The record of a road device the front passed (counted as acted in the device tally, as the page counts it).
const FX_OVERRUN := "overrun"
## A Sentry's end-of-round record: it hit something this round (page "fired: N hits", counted as acted) or it did not.
const FX_SENTRY_FIRED := "fired"
const FX_SENTRY_HELD := "held fire"
## SY23 (C5, the page's type table, closed enumeration of the rules): damage types, the tags the pipeline reads, the bodies, the SPOTTER trait,
## and the unit-state keys of a shield pool.
const DT_KINETIC := "KINETIC"
const DT_ENERGY := "ENERGY"
const DT_BURN := "BURN"
const DT_CRYO := "CRYO"
const DT_SONIC := "SONIC"
const DT_VIRUS := "VIRUS"
const TG_PIERCE := "PIERCE"
const TG_DISRUPT := "DISRUPT"
const BODY_INFANTRY := "INFANTRY"
const BODY_ROBOT := "ROBOT"
const BODY_VEHICLE := "VEHICLE"
const TRAIT_SPOTTER := "SPOTTER"
const K_SH := "sh"
## SY24 (C6): the six unit states (ticks left, per unit, one round) and the acts that carry the last burn / corruption.
const ST_DIS := "dis"
const ST_STN := "stn"
const ST_CRY := "cry"
const ST_FRZ := "frz"
const ST_BRN := "brn"
const ST_COR := "cor"
const C6_KEYS: Array[String] = ["dis", "stn", "cry", "frz", "brn", "cor", "cp", "brnA", "corA"]
const P_THERMITE := "THERMITE"
const P_COR_SPREAD := "CORRUPTED SPREAD"
const P_RAMP := "RAMP"
const TG_ARC := "ARC"
const TG_DOT := "DOT"
const K_SHMAX := "shMax"
## The id of a swarm pack's first body (view: bodies left = live units sharing it).
const K_PACK := "pk"

var s: BRaidState = null
var k: RaidContent = null
var g: RaidGrid = null
var A: RaidActs = null
var lv: BRaidConfigData = null
# round-local
var ev: Dictionary = {}
var U: Array = []
var F: Array = []
var ost: Dictionary = {}
var acts: Array = []
var walls: Dictionary = {}
var wall_order: Array = []
var DV: Array = []
var dh: Dictionary = {}
var dstat: Dictionary = {}
var LNK: Array = []
var front0: Array = []
var clay: Variant = null
var pops: Array = []
var fired: Array = []
var tcalls: Array = []
var ramp_n: Dictionary = {}
var traps: Dictionary = {}
var CH: bool = true
var chain_ids: Dictionary = {}
var _lbl: Dictionary = {}
## SY33 (C6b, page SF): the frames of this round with no new mark (the Strike Marker scout); empty when no marker is in the crew.
var scout: Array = []


## Resolves the round of `state` in place; returns the round record `ev` (null when the round cannot start).
static func resolve(state: BRaidState, content: RaidContent) -> Variant:
	var r := RaidRoundResolver.new()
	return r._run(state, content)


## The forecast: the same round on a clone (page `AM.forecast`). The state is untouched.
static func forecast(state: BRaidState, content: RaidContent) -> Variant:
	if String(state.d.get("phase", "")) != "plan" or state.d.get("result") != null:
		return null
	return resolve(state.clone(), content)


## Resolves the round of `state` on this resolver (its round-local records, e.g. `acts`, stay readable afterwards).
func run(state: BRaidState, content: RaidContent) -> Variant:
	return _run(state, content)


func _label(rule: String) -> String:
	return String(_lbl.get(rule, ""))


func _run(state: BRaidState, content: RaidContent) -> Variant:
	s = state
	k = content
	g = s.grid
	lv = s.lv
	if s.d.get("result") != null or String(s.d.get("phase", "")) != "plan":
		return null
	A = RaidActs.make(s, k)
	scout = _orb_scout(content)
	CH = not bool(s.d.get("noChain", false))
	for rule in k.chain_by_rule:
		_lbl[rule] = k.chain_by_rule[rule]
		chain_ids[String(k.chain_by_rule[rule])] = true
	s.d["moveNote"] = []
	var rnd_no: int = int(s.d["round"])
	ev = {"round": rnd_no, "from": s.d["front"], "coreFrom": s.d["core"], "frames": [], "kills": [], "breaches": [], "benched": [], "units": [],
		"walls": [], "clay": null, "procs": {}, "cred": [], "xp": [], "lvUp": [], "devs": [], "dlog": [], "sup": [], "snipes": [], "links": [],
		"dug": [], "paths": [], "noWall": [], "chains": {}}
	DV = s.d["dev"]
	for d in DV:
		dstat[d["id"]] = {"id": d["id"], "k": d["k"], "cell": d["cell"], "hp0": d["hp"], "hp": d["hp"], "fx": []}
	# 1. the wave of this round enters
	var waves: Array = s.d["waves"]
	if rnd_no - 1 < waves.size():
		for x in waves[rnd_no - 1]:
			if bool(x.get("cut", false)):
				continue
			var ln: int = mini(int(s.d["lanes"]), int(x.get("lane", 1)) if x.get("lane") != null else 1)
			var urow: BUnitData = k.units[String(x["k"])]
			var pos: int = maxi(1, g.paths[ln - 1].n - lv.flank_back) if urow.flank else int(s.d["lf"][ln - 1])
			# SY23 (C5, rBehavior): a SWARM wave entry brings swarmPack bodies (own ids, in order)
			var pack: int = lv.swarm_pack if lv.r_behavior != 0 and urow.swarm != 0 else 1
			var pack_id: int = int(s.d["uid"])
			for _q in pack:
				var nu: Dictionary = {"id": s.d["uid"], "k": x["k"], "hp": unit_hp(String(x["k"])), "pos": pos, "lane": ln, "fresh": true}
				if pack > 1:
					nu[K_PACK] = pack_id
				if lv.r_shield != 0 and urow.shield != "":
					nu[K_SH] = shield_of(s, k, String(x["k"]))
					nu[K_SHMAX] = nu[K_SH]
				s.d["corp"].append(nu)
				s.d["uid"] = int(s.d["uid"]) + 1
	U = s.d["corp"]
	for u in U:
		if u.get("lane") == null or int(u["lane"]) == 0:
			u["lane"] = 1
		u["start"] = u["pos"]
		u["hp0"] = u["hp"]
		u["max"] = u["pos"]
		u["hits"] = {}
		u["jt"] = 0
		u["bt"] = 0
		u["kb"] = 0
		u["kbBy"] = null
		u["jam"] = false
		u["jamBy"] = null
		u["btBy"] = null
		u["dead"] = false
		u["breach"] = false
		u["hurt"] = false
		u["on"] = false
		u["slow"] = 0
		u["tt"] = 0
		u["wr"] = 0
		u["shred"] = 0
		u["lured"] = false
		u["exp"] = false
		u.erase("mk")  # SY28d (AE 1): MARKED resets with the other per-round fields
		u["combo"] = false
		u["cn"] = null
		u["tar"] = false
		u["rdr"] = false
		for ck in C6_KEYS:
			u.erase(ck)  # SY24 (C6): the states are per unit and one round; none is carried
		if lv.r_behavior != 0:
			u["rev"] = false
			u["sp"] = 0
	# 2. entry order
	var order: Array = U.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa: int = 1 if bool(a.get("fresh", false)) else 0
		var fb: int = 1 if bool(b.get("fresh", false)) else 0
		return fa < fb or (fa == fb and int(a["id"]) < int(b["id"])))
	var ei: int = 0
	for u in order:
		if _urow(u).flank:
			u["enter"] = lv.flank_tick
		else:
			u["enter"] = 1 + lv.entry_stagger * (int(u["lane"]) - 1) + ei / maxi(1, lv.entry)
			ei += 1
	# 3. operatives -> acts, walls
	F = A.fielded()
	F.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["spot"]) < int(b["spot"]))
	var T: Dictionary = A.team_of(F)
	front0 = (s.d["lf"] as Array).duplicate()
	LNK = A.links_of(F)
	for l in LNK:
		ev["links"].append({"a": l["a"]["cs"], "b": l["b"]["cs"], "as": l["a"]["spot"], "bs": l["b"]["spot"], "id": l["fx"]["id"], "tx": ""})
	for o in F:
		var oc: Dictionary = A.op_calc(o, F, T)
		ost[o["id"]] = {"cool": false, "kills": 0, "head": false, "cred": 0, "sup": 0, "lost": 0, "pinned": 0, "frac": 0.0, "bs": 0,
			"armor": oc["armor"], "dug": oc["dug"], "dugBase": A.dug_base(o)}
		ev["dug"].append({"cs": o["cs"], "spot": o["spot"], "steps": oc["dug"], "armor": oc["armor"]})
		for c in oc["list"]:
			if int(c.get("wall", 0)) > 0:
				var wc: Variant = wall_cell_for(int(c["cell"]) if c.get("cell") != null else int(o["spot"]))
				if wc == null:
					ev["noWall"].append(o["cs"])
				else:
					var w: Dictionary = _wall_at(int(wc))
					w["hp"] = int(w["hp"]) + int(c["wall"])
					w["src"].append(c["label"])
					if int(c.get("spikes", 0)) > int(w["spikes"]):
						w["spikes"] = int(c["spikes"])
						w["spikeBy"] = c
					if int(c.get("blast", 0)) > 0:
						w["blasts"].append(c)
					if int(c.get("reflect", 0)) != 0:
						w["reflect"] = c
					if int(c.get("crowd", 0)) != 0 and int(c.get("spikes", 0)) > 0:
						w["crowd"] = true
					if int(c.get("wall_mend", 0)) > 0:
						w["mend"] = maxi(int(w.get("mend", 0)), int(c["wall_mend"]))
			if c.get("trap") != null:  # SY24 (C6): THERM places a trap on its wall cell, trapUses uses a round
				var tc: Variant = wall_cell_for(int(c["cell"]) if c.get("cell") != null else int(o["spot"]))
				if tc == null:
					ev["noWall"].append(o["cs"])
				else:
					var tr: Dictionary = traps.get(int(tc), {"cell": int(tc), "n": 0, "a": c})
					tr["n"] = int(tr["n"]) + int((c["trap"] as Dictionary)["n"])
					traps[int(tc)] = tr
			if int(c.get("shots", 0)) > 0 or int(c.get("jam", 0)) > 0:
				acts.append(c)
	for d in DV:
		if k.device_has(String(d["k"]), "r_dev_wall") and int(d["hp"]) > 0:
			var w2: Dictionary = _wall_at(int(d["cell"]))
			w2["hp"] = int(w2["hp"]) + int(d["hp"])
			w2["src"].append(String(d["k"]))
			w2["dev"] = d
	for d in DV:
		if k.device_has(String(d["k"]), "r_dev_beacon"):
			var cv: Array = []
			for o in F:
				if _beacon_covers(o, d):
					cv.append(o["cs"])
			_dfx(d, "covers %s" % ", ".join(cv) if not cv.is_empty() else "covers nobody")
	# wall auras of operatives (FORTIFIER: +hp within 1), then the starting hp, then mends (MENDER)
	for o in F:
		for op in _aura_ops(o, RaidActs.TO_WALLS, "wall_hp"):
			for c in wall_order:
				var w3: Dictionary = walls[c]
				if _reach_from(o, int(w3["cell"]), _n(op.get("radius", 0))):
					w3["hp"] = int(w3["hp"]) + _n(op.get("n", 0))
					w3["src"].append(String(o["cs"]))
	for c in wall_order:
		walls[c]["hp0"] = walls[c]["hp"]
		walls[c]["broke"] = 0
	if int(s.d["round"]) <= lv.g1_fort_rounds:  # SY28d (AE 6, wheel2 FORTIFIER): a wall next to the operative stops at the floor
		for o in F:
			if TalentWheel.fx_ids(o, k).has("G_FORT"):
				for c in wall_order:
					if int(walls[c]["hp"]) > 0 and _reach_from(o, int(walls[c]["cell"]), 1):
						walls[c]["floor"] = lv.g1_fort_floor
	for o in F:
		# SY12 (page: hv = MENDER's menderHeal + tc(W_PATCH), walls within menderR): PATCH KIT is a talent act op, one per boost
		var patch_ops: Array = []
		for t in TalentWheel.fx_ids(o, k):
			patch_ops.append_array(RaidActs._ops(k.talents.get(String(t))))
		var patch: int = A._sum_ops(patch_ops, "wall_mend", o, null)
		var mend_auras: Array = _aura_ops(o, RaidActs.TO_WALLS, "wall_mend")
		for op in mend_auras:
			for c in wall_order:
				var w4: Dictionary = walls[c]
				if _reach_from(o, int(w4["cell"]), _n(op.get("radius", 0))):
					w4["mend"] = maxi(int(w4.get("mend", 0)), _n(op.get("n", 0)) + patch)
		if patch > 0 and mend_auras.is_empty():
			for c in wall_order:
				var w6: Dictionary = walls[c]
				if _reach_from(o, int(w6["cell"]), lv.mender_r):
					w6["mend"] = maxi(int(w6.get("mend", 0)), patch)
	for d in DV:
		if int(d["hp"]) <= 0:
			continue
		for op in RaidContent.ops_of(k.devices[String(d["k"])], "base"):
			if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == RaidActs.TO_WALLS and String(op["field"]) == "wall_mend":
				var nn: int = 0
				for c in wall_order:
					var w5: Dictionary = walls[c]
					if g.cheb(int(w5["cell"]), int(d["cell"])) <= _n(op.get("radius", 0)) + A.g1_relay(d):
						w5["mend"] = int(w5.get("mend", 0)) + _n(op.get("n", 0))
						nn += 1
				_dfx(d, "mends %d" % nn if nn > 0 else "no barricade in reach")
	# 4. turrets and sentries
	var tur: Array = (s.d["turrets"] as Array).duplicate()
	IdSort.sort_ids(tur)
	for n in tur:
		acts.append({"label": "Turret@" + RaidLayout.cell_name(int(n), g.w), "cell": n, "shots": 1, "dmg": lv.turd, "rng": lv.turret_reach,
			"silent_mul": 1, "syn": [], "t1extra": 0, "opId": null, "blackout": T["blackout"]}.merged(_kinetic()))
	for d in DV:
		if k.device_has(String(d["k"]), "r_dev_sentry") and int(d["hp"]) > 0:
			acts.append({"label": "Sentry@" + RaidLayout.cell_name(int(d["cell"]), g.w), "cell": d["cell"], "shots": 1,
				"dmg": lv.dev_sentry_dmg + (lv.dev_tink_sentry if _tink(d) else 0), "rng": lv.sentry_reach + A.g1_relay(d), "silent_mul": 1, "syn": [],
				"t1extra": 0, "opId": null, "blackout": T["blackout"], "devId": d["id"], "snipe": true}.merged(_kinetic()))
	clay = {"cell": s.d["clay"], "used": 0} if s.d.get("clay") != null else null
	_bench_orders()
	# 5. the ticks; SY28d (AE 2, wheel2 QUICK DRAW): tick 0, one action each of the quick actions against the first entry batch, before
	# anything enters or moves (kills carry tick 0; its pops / fired / tcalls go into the tick-1 frame)
	var quick: Array = acts.filter(func(a: Dictionary) -> bool: return bool(a.get("quick", false)))
	if not quick.is_empty():
		var pre0: Array = []
		for u in U:
			if not bool(u["on"]) and int(u["enter"]) <= 1:
				pre0.append(u)
				u["on"] = true
		_acts_phase(0, quick, true)
		for u in pre0:
			u["on"] = false
	for t in range(1, lv.ticks + 1):
		if t > 1 or quick.is_empty():
			pops = []
			fired = []
			tcalls = []
		for u in U:
			if int(u["enter"]) == t:
				u["on"] = true
		for q in s.d.get("asq", []):  # SY30 (G3): a HACKER assist jams every unit on its node in ticks 1 to asJam
			if String(q["k"]) == RaidAssist.ORDER_JAM and t <= lv.as_jam:
				for u in _live():
					if _uc(u) == int(q["cell"]) and not bool(u["jam"]):
						u["jam"] = true
						u["jamBy"] = "HACKER assist (%s)" % String(q["cs"])
		if lv.r_behavior != 0:
			_reveal_phase()
		_dot_phase(t)
		_ranged_phase(t)
		_orb_strikes(t)
		_acts_phase(t)
		if t % lv.step_ticks == 0:
			_move_phase(t)
		for c in wall_order:
			var w: Dictionary = walls[c]
			if int(w.get("press", 0)) != 0:
				if lv.wall_erode > 0 and int(w.get("held", 0)) >= lv.wall_erode_from:
					w["press"] = int(w["press"]) + lv.wall_erode
				w["hp"] = maxi(int(w.get("floor", 0)), int(w["hp"]) - int(w["press"]))  # SY28d (AE 6): FORTIFIER floor
				w["press"] = 0
				if int(w["hp"]) <= 0 and int(w["broke"]) == 0:
					w["broke"] = t
					for b in w["blasts"]:
						var rad: int = int(b.get("blast_radius", 0))
						if rad == 0:
							rad = 2 if bool(b.get("deep", false)) else 1
						for v in _live():
							if g.cheb(_uc(v), int(w["cell"])) <= rad:
								var tags: Array = [P_DEMOLITION] if bool(b.get("deep", false)) else []
								_hit(b, v, maxi(0, int(b["blast"]) - _urow(v).armor), t, tags, "blast")
		for c in wall_order:
			var w: Dictionary = walls[c]
			if int(w.get("mend", 0)) > 0 and int(w["hp"]) > 0 and int(w["hp"]) < int(w["hp0"]):
				var ex: int = lv.ch_mend_per * mini(lv.ch_mend_cap, int(w.get("ht", 0))) if CH else 0
				w["hp"] = mini(int(w["hp0"]), int(w["hp"]) + int(w["mend"]) + ex)
				if ex > 0:
					_chn(_label(CH_BLOCK_MEND), null, 1, w["cell"])
			w["ht"] = 0
		for u in U:
			if bool(u["jam"]) and bool(u["dead"]):
				u["jam"] = false
		_age_states()
		var fu: Array = []
		var queued: int = 0
		for u in U:
			if not bool(u["dead"]) and not bool(u["on"]):
				queued += 1
			if not bool(u["dead"]) and bool(u["on"]):
				fu.append({"id": u["id"], "k": u["k"], "hp": u["hp"], "pos": u["pos"], "lane": u["lane"], "cell": _uc(u),
					"st": ("H" if _held(u) else "") + ("S" if int(u["slow"]) > 0 else "") + ("J" if bool(u["jam"]) else "") + _c6_letters(u),
					"sh": int(u.get(K_SH, 0)), "hid": _hid(u), "bodies": bodies_left(U, u), "pk": int(u.get(K_PACK, -1))})
		var fw: Array = []
		for c in wall_order:
			fw.append({"cell": walls[c]["cell"], "hp": walls[c]["hp"]})
		var nk: int = 0
		for x in ev["kills"]:
			if int(x["tick"]) == t:
				nk += 1
		var frame: Dictionary = {"t": t, "queued": queued, "units": fu, "walls": fw, "pops": pops, "fired": fired, "calls": tcalls, "kills": nk}
		var pend: Array = s.d.get("orb", []) as Array
		if not pend.is_empty():  # SY33 (C6b): the frame key `orb` only while a charge exists
			var ofr: Array = []
			for oc in pend:
				ofr.append({"cell": oc["cell"], "left": oc["left"], "rad": oc["rad"]})
			frame["orb"] = ofr
		ev["frames"].append(frame)
	_round_end()
	for cu in U:
		for ck in C6_KEYS:
			cu.erase(ck)  # SY24 (C6): no state or state source is carried to the next round
	return ev


# --- units ------------------------------------------------------------------------------------------------

## A unit's health at entry: its hp lever scaled by the raid's hpPct (at least 1).
func unit_hp(key: String) -> int:
	var row: BUnitData = k.units[key]
	return maxi(1, ProtoNum.js_round(float(k.lever(lv, row.hp_lever)) * float(int(s.d.get("hpPct", 100)) if s.d.get("hpPct") != null and int(s.d["hpPct"]) != 0 else 100) / 100.0))


func _urow(u: Dictionary) -> BUnitData:
	return k.units[String(u["k"])]


func _ulane(u: Dictionary) -> int:
	return int(u["lane"]) - 1


func _uc(u: Dictionary) -> int:
	return g.paths[_ulane(u)].cells[int(u["pos"])]


func _rem(u: Dictionary) -> int:
	return g.paths[_ulane(u)].n - int(u["pos"])


## The page's ld: remaining distance ascending, then id.
func _ld(a: Dictionary, b: Dictionary) -> bool:
	var ra: int = _rem(a)
	var rb: int = _rem(b)
	return ra < rb or (ra == rb and int(a["id"]) < int(b["id"]))


func _live() -> Array:
	var out: Array = []
	for u in U:
		if not bool(u["dead"]) and bool(u["on"]):
			out.append(u)
	return out


func _lead_id() -> Variant:
	var b: Variant = null
	for u in U:
		if not bool(u["dead"]) and bool(u["on"]) and not _urow(u).flank:
			if b == null or _rem(u) < _rem(b) or (_rem(u) == _rem(b) and int(u["id"]) < int(b["id"])):
				b = u
	return b["id"] if b != null else null


func _held(u: Dictionary) -> bool:
	return int(u["bt"]) > 0 or int(u["slow"]) > 0 or bool(u["jam"]) or int(u.get(ST_DIS, 0)) > 0 or int(u.get(ST_STN, 0)) > 0 or int(u.get(ST_FRZ, 0)) > 0


## SY24 (C6, page end of tick): every state loses one tick; the tick it landed counts, so a state of N ticks shows on N - 1 frames.
func _age_states() -> void:
	for u in U:
		for sk in [ST_DIS, ST_STN, ST_CRY, ST_FRZ, ST_BRN, ST_COR]:
			if int(u.get(sk, 0)) > 0:
				u[sk] = int(u[sk]) - 1


## SY24 (C6): the frame letters of the six states: D DISRUPTED, U STUNNED, F FROZEN, L SLOWED, B BURNING, C CORRUPTED.
func _c6_letters(u: Dictionary) -> String:
	return ("D" if int(u.get(ST_DIS, 0)) > 0 else "") + ("U" if int(u.get(ST_STN, 0)) > 0 else "") + ("F" if int(u.get(ST_FRZ, 0)) > 0 else "") \
		+ ("L" if int(u.get(ST_CRY, 0)) > 0 else "") + ("B" if int(u.get(ST_BRN, 0)) > 0 else "") + ("C" if int(u.get(ST_COR, 0)) > 0 else "")


func _is_front(u: Dictionary) -> bool:
	for x in _live():
		if x != u and _ulane(x) == _ulane(u) and int(x["pos"]) > int(u["pos"]):
			return false
	return true


func _in_r(a: Dictionary, u: Dictionary) -> bool:
	return not _hid(u) and g.in_shape(int(a["cell"]), _uc(u), int(a["rng"]), _shape(a))


## The bodies of unit `u`'s swarm pack still alive (0 for a unit with no pack). View read only (the icon's swarm / swarm2 / swarm1).
static func bodies_left(units: Array, u: Dictionary) -> int:
	if u.get(K_PACK) == null:
		return 0
	var n: int = 0
	for o in units:
		if o.get(K_PACK) == u[K_PACK] and not bool(o.get("dead", false)):
			n += 1
	return maxi(1, n)


## SY23 (C5, page `hid`): a STEALTH unit nobody has revealed this round (behaviorRule): no weapon or jam picks it.
func _hid(u: Dictionary) -> bool:
	return lv.r_behavior != 0 and _urow(u).stealth != 0 and not bool(u.get("rev", false))


## SY30 (G3, page resolveRound, before QUICK DRAW): the bench assists' orders that act at tick 0.
func _bench_orders() -> void:
	var q: Array = s.d.get("asq", [])
	if q.is_empty():
		return
	for o in q:  # FAST LEARNER: the first fielded operative (lowest spot) with a shooting action gets one more tick-1 action
		if String(o["k"]) != RaidAssist.ORDER_ACT:
			continue
		var hit_a: Variant = null
		for op in F:
			for a in acts:
				if a.get("opId") != null and int(a["opId"]) == int(op["id"]) and int(a.get("shots", 0)) > 0:
					hit_a = a
					break
			if hit_a != null:
				break
		if hit_a != null:
			hit_a["t1extra"] = int(hit_a.get("t1extra", 0)) + int(o["n"])
	for o in q:  # GUNNER: one shot at tick 0 at the unit ordered (KINETIC, armor and shield apply)
		if String(o["k"]) != RaidAssist.ORDER_SHOT:
			continue
		var tu: Variant = null
		for u in U:
			if int(u["id"]) == int(o["uid"]):
				tu = u
		if tu == null or bool(tu["dead"]):
			continue
		var a: Dictionary = {"label": "GUNNER assist (%s)" % String(o["cs"]), "cell": null, "syn": []}
		a.merge(_kinetic())
		var d: int = lv.as_shot
		if lv.r_dmg_type != 0:
			d = _dt_adj(DT_KINETIC, tu, d)
		d = maxi(0, d - maxi(0, _urow(tu).armor - int(tu["shred"])))
		_proc(a, P_GUNNER_ASSIST)
		_hit(a, tu, d, 0, null, "")


## SY23 (C5): the damage type of a shot that has no weapon (turret, sentry, mine, shock fence); {} while both type levers are 0.
func _kinetic(ty: String = DT_KINETIC) -> Dictionary:
	if lv.r_dmg_type != 0 or lv.r_shield != 0:
		return {"dt": ty, "dtg": []}
	return {}


## SY23 (C5): the body of unit `u` (enemies.json) the type table reads.
func _body_of(u: Dictionary) -> String:
	return (k.enemies[String(u["k"])] as BEnemyData).body


## SY23 (C5, page `shOf`): the shield pool of unit type `key` at this raid's hp scale (0 = none).
static func shield_of(st: BRaidState, content: RaidContent, key: String) -> int:
	var row: BUnitData = content.units[key]
	if row.shield == "":
		return 0
	var pct: int = int(st.d.get("hpPct", 100)) if st.d.get("hpPct") != null and int(st.d["hpPct"]) != 0 else 100
	return maxi(1, ProtoNum.js_round(float(content.lever(st.lv, row.shield)) * float(pct) / 100.0))


## SY23 (C5, page `dtAdj`, TYPE step): STRONG adds floor(d x (dtStrongPct - 100) / 100), WEAK cuts floor(d x (100 - dtWeakPct) / 100)
## but never below 1; a hit with no type, or a type with no pairing, is unchanged.
func _dt_adj(ty: Variant, u: Dictionary, d: int) -> int:
	if ty == null or d <= 0:
		return d
	var row: BUnitData = _urow(u)
	var body: String = _body_of(u)
	var strong: bool = false
	var weak: bool = false
	match String(ty):
		DT_KINETIC:
			strong = body == BODY_INFANTRY and row.armor == 0
		DT_ENERGY:
			pass
		DT_BURN:
			strong = body == BODY_INFANTRY
			weak = body == BODY_ROBOT
		DT_CRYO:
			strong = row.spd > 1
			weak = body == BODY_VEHICLE
		DT_SONIC:
			strong = row.rng != "" or row.swarm != 0
			weak = row.armor != 0
		DT_VIRUS:
			strong = body == BODY_ROBOT or body == BODY_VEHICLE
			weak = body == BODY_INFANTRY
		_:
			return d
	if strong:
		return d + floori(float(d * (lv.dt_strong_pct - 100)) / 100.0)
	if weak:
		return maxi(1, d - floori(float(d * (100 - lv.dt_weak_pct)) / 100.0))
	return d


## SY23 (C5, page `shAbs`, SHIELD step): PIERCE passes the pool; SONIC and DISRUPT empty it and the whole hit lands; otherwise the pool
## takes min(d, ceil(pool / m)) damage (m = shEnergyMul for an ENERGY hit, else 1) and loses m points for each. Returns what reaches hp.
func _sh_abs(a: Dictionary, u: Dictionary, d: int) -> int:
	var tg: Array = a.get("dtg", [])
	if tg.has(TG_PIERCE):
		return d
	if a.get("dt") == DT_SONIC or tg.has(TG_DISRUPT):
		u[K_SH] = 0
		return d
	var m: int = lv.sh_energy_mul if a.get("dt") == DT_ENERGY else 1
	var pool: int = int(u[K_SH])
	var ab: int = mini(d, (pool + m - 1) / m)
	u[K_SH] = maxi(0, pool - ab * m)
	return d - ab


## SY23 (C5, page STEALTH reveal): at the start of a tick a hidden unit becomes visible when an operative (any of its sockets with the
## dock rule) is within stealthR cells (+ stealthSpot with the SPOTTER trait) or a live BEACON device is within beaconReach.
func _reveal_phase() -> void:
	for u in _live():
		if _urow(u).stealth == 0 or bool(u.get("rev", false)):
			continue
		var cu: int = _uc(u)
		var seen: bool = false
		for o in F:
			if _reach_from(o, cu, lv.stealth_r + (lv.stealth_spot if A.has_trait(o, TRAIT_SPOTTER) else 0)):
				seen = true
				break
		if not seen:
			for d in DV:
				if k.device_has(String(d["k"]), "r_dev_beacon") and int(d["hp"]) > 0 and g.cheb(int(d["cell"]), cu) <= lv.beacon_reach:
					seen = true
					break
		if not seen and lv.r_weapon6 != 0:  # SY24 (C6): a TURRET asset reveals STEALTH units within stealthR cells
			for n in s.d["turrets"]:
				if g.cheb(int(n), cu) <= lv.stealth_r:
					seen = true
					break
		if seen:
			u["rev"] = true


static func _shape(a: Dictionary) -> String:
	var sh: Variant = a.get("shape")
	if sh == null:
		return ""
	if sh is int:
		return "row" if int(sh) == 1 else ("diamond" if int(sh) == 2 else "")
	return String(sh)


# --- walls, devices ---------------------------------------------------------------------------------------

func _wall_at(c: int) -> Dictionary:
	if not walls.has(c):
		walls[c] = {"cell": c, "hp": 0, "src": [], "spikes": 0, "spikeBy": null, "blasts": []}
		wall_order.append(c)
	return walls[c]


## The road cell a BUILD weapon's barricade goes on (page wallCellFor): within wallReach, not lost; most paths, then
## nearest the entrance, then cell id.
func wall_cell_for(c: int) -> Variant:
	var best: Variant = null
	var bk: Array = []
	for r in g.cells:
		if not r.road or r.hq or r.entry >= 0:
			continue
		if g.cheb(c, r.id) > lv.wall_reach:
			continue
		if cell_lost(r.id):
			continue
		if RaidDock.wall_piece(s) and RaidDock.weapon_on(s, r.id):
			continue  # v42 route slots: a BUILD wall skips a slot that holds a weapon
		var mi: int = 1 << 30
		for p in r.paths:
			mi = mini(mi, int(r.idx[p]))
		var key: Array = [-r.paths.size(), mi, r.id]
		if best == null or key[0] < bk[0] or (key[0] == bk[0] and (key[1] < bk[1] or (key[1] == bk[1] and key[2] < bk[2]))):
			best = r.id
			bk = key
	return best


## A road cell is lost when the front of a path through it has reached it.
func cell_lost(c: int) -> bool:
	var cl: RaidGrid.Cell = g.cells[c]
	for p in cl.paths:
		if int(cl.idx[p]) <= int(s.d["lf"][p]):
			return true
	return false


## A device fx record that counts as the device acting (page /burst|slows|shocks|shot by|smashed|fired|covers [A-Z]/).
static func _acted(t: String) -> bool:
	for w in ["burst", "slows", "shocks", "shot", "smashed", "fired", FX_OVERRUN]:
		if t.contains(w):
			return true
	var i: int = t.find("covers ")
	if i >= 0 and t.length() > i + 7:
		var ch: String = t.substr(i + 7, 1)
		return ch == ch.to_upper() and ch != ch.to_lower()
	return false


func _dfx(d: Dictionary, t: String) -> void:
	if dstat.has(d["id"]):
		dstat[d["id"]]["fx"].append(t)


## A device has a tinker within reach (an operative with a `tinker` aura on devices).
func _tink(d: Dictionary) -> bool:
	for o in F:
		for op in _aura_ops(o, RaidActs.TO_DEVICES, "tinker"):
			if _reach_from(o, int(d["cell"]), _n(op.get("radius", 0))):
				return true
	return false


func _beacon_on(a: Dictionary) -> bool:
	if a.get("cell") == null:
		return false
	for d in DV:
		if k.device_has(String(d["k"]), "r_dev_beacon") and int(d["hp"]) > 0 and g.cheb(int(d["cell"]), int(a["cell"])) <= lv.beacon_reach + A.g1_relay(d):
			return true
	return false


## Road device on cell `c` (alive), or null.
func _dev_at(c: int) -> Variant:
	for d in s.d["dev"]:
		if int(d["cell"]) == c and int(d["hp"]) > 0:
			return d
	return null


## The `r_aura` ops of operative `o`'s live traits and talents aimed at `to` on `field`.
func _aura_ops(o: Dictionary, to: String, field: String) -> Array:
	var out: Array = []
	var srcs: Array = []
	for t in A.live_traits(o):
		srcs.append(k.traits.get(t))
	for t in TalentWheel.fx_ids(o, k):
		srcs.append(k.talents.get(String(t)))
	for res in srcs:
		for op in RaidContent.ops_of(res, "base"):
			if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == to and String(op.get("field", "")) == field:
				out.append(op)
	return out


func _n(v: Variant) -> int:
	if v is Dictionary and (v as Dictionary).has("lv"):
		return k.lever(lv, String(v["lv"]))
	return int(v) if v != null else 0


# --- procs, chains, hits ----------------------------------------------------------------------------------

func _proc(a: Variant, id: String) -> void:
	ev["procs"][id] = int(ev["procs"].get(id, 0)) + 1
	if a != null and (a as Dictionary).get("cell") != null:
		for f in fired:
			if String(f["id"]) == id and f["cell"] == a["cell"]:
				return
		fired.append({"id": id, "cell": a["cell"]})


func _chn(nm: String, u: Variant, n: int = 1, cell_at: Variant = null) -> void:
	if not ev["chains"].has(nm):
		ev["chains"][nm] = {"n": 0, "units": [], "kills": 0}
	var c: Dictionary = ev["chains"][nm]
	c["n"] = int(c["n"]) + n
	if u != null and not (c["units"] as Array).has(u["id"]):
		c["units"].append(u["id"])
	tcalls.append({"nm": nm, "cell": _uc(u) if u != null else cell_at, "n": n})


func _kill(u: Dictionary, t: int, a: Variant, how: String) -> void:
	u["dead"] = true
	if int(u.get(ST_COR, 0)) > 0:  # SY24 (C6): CORRUPTED passes to the nearest unit within corSpreadR cells when its carrier dies
		var cu: int = _uc(u)
		var cands: Array = []
		for x in _live():
			if x != u and not (int(x.get(ST_COR, 0)) > 0) and g.cheb(_uc(x), cu) <= lv.cor_spread_r:
				cands.append(x)
		cands.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var dx: int = g.cheb(_uc(x), cu)
			var dy: int = g.cheb(_uc(y), cu)
			return dx < dy or (dx == dy and int(x["id"]) < int(y["id"])))
		if not cands.is_empty():
			var nx: Dictionary = cands[0]
			var ca: Variant = u.get("corA")
			nx[ST_COR] = int((ca as Dictionary)["cor"]) if ca != null else lv.cor_ticks
			nx["corA"] = ca
			if ca != null:
				_proc(ca, P_COR_SPREAD)
	if CH and a != null and bool(a.get("snipe", false)) and _held(u) and _is_front(u):
		var ln: int = _ulane(u)
		ramp_n[ln] = int(ramp_n.get(ln, 0)) + 1
		var bh: Array = []
		for x in _live():
			if _ulane(x) == ln and int(x["pos"]) <= int(u["pos"]) and not _urow(x).flank:
				bh.append(x)
		bh.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["pos"]) > int(y["pos"]) or (int(x["pos"]) == int(y["pos"]) and int(x["id"]) < int(y["id"])))
		for x in bh.slice(0, lv.ch_stagger_n):
			x["slow"] = maxi(int(x["slow"]), lv.ch_stagger)
		if lv.ch_carry != 0 and int(u["hp"]) < 0 and not bh.is_empty() and not bool(a.get("carrying", false)):
			var v: Dictionary = bh[0]
			a["carrying"] = true
			var arm: int = 0 if bool(a.get("ap", false)) else maxi(0, _urow(v).armor - int(v["shred"]))
			var dd: int = maxi(0, -int(u["hp"]) - arm)
			if dd > 0:
				_hit(a, v, dd, t, [_label(CH_PIN_SNIPE)], "carry")
			a["carrying"] = false
	if u.get("cn") != null:
		for q in u["cn"]:
			ev["chains"][q]["kills"] = int(ev["chains"][q]["kills"]) + 1
	ev["kills"].append({"id": u["id"], "k": u["k"], "cell": _uc(u), "path": _ulane(u), "tick": t, "how": how, "by": a["label"] if a != null else "?"})
	if a != null and a.get("opId") != null and int(a.get("wind", 0)) > 0:
		for l in LNK:
			if String(l["fx"]["k"]) == "wind" and (int(l["a"]["id"]) == int(a["opId"]) or int(l["b"]["id"]) == int(a["opId"])):
				var p: Dictionary = l["b"] if int(l["a"]["id"]) == int(a["opId"]) else l["a"]
				ost[p["id"]]["bs"] = int(ost[p["id"]]["bs"]) + 1
				_proc(a, String(l["fx"]["id"]))
	if a != null and a.get("opId") != null and ost.has(a["opId"]):
		var os: Dictionary = ost[a["opId"]]
		os["kills"] = int(os["kills"]) + 1
		var c: int = int(a.get("kill_pay", 0)) + int(a.get("pay", 0)) + int(a.get("till", 0))
		# the kill-pay synergies proc in reverse synergy order (the page tests SCRAPPER before BOUNTY; the pay itself is
		# the first in synergy order)
		var kpb: Array = (a.get("kill_pay_by", []) as Array).duplicate()
		kpb.reverse()
		for sid in kpb:
			_proc(a, String(sid))
		if int(a.get("head_pay", 0)) > 0 and not bool(os["head"]):
			c += int(a["head_pay"])
			os["head"] = true
		if CH and bool(u["combo"]) and bool(a.get("econ", false)):
			c += lv.ch_econ_pay
			_chn(_label(CH_ECON), u)
			_proc(a, _label(CH_ECON))
		os["cred"] = int(os["cred"]) + c


## One hit's damage (page dmgOf): adds, then multipliers, then armor.
func _dmg_of(a: Dictionary, u: Dictionary, base: int, main: bool, cool: bool, lid: Variant, tags: Variant) -> int:
	var d: int = base
	var pin_hit: bool = false
	var near: bool = a.get("cell") != null and g.cheb(int(a["cell"]), _uc(u)) <= 1
	var row: BUnitData = _urow(u)
	var tg: bool = tags != null
	var ut: Dictionary = k.raid_rules().unit_tags
	if int(a.get("pointman", 0)) > 0 and lid != null and int(u["id"]) == int(lid):
		d += int(a["pointman"])
	if near:
		d += int(a.get("near_dmg", 0))
	if a.has("cqb_n") and (near or (int(a["cqb_r"]) > 1 and a.get("cell") != null and g.cheb(int(a["cell"]), _uc(u)) <= int(a["cqb_r"]))):
		d += int(a["cqb_n"])  # SY28d (page a.cqbN / a.cqbR, wheel2 CLOSE QUARTERS)
	if int(a.get("tank_dmg", 0)) > 0 and TagReads.is_tank(row.armor, String(u["k"]), ut.get("tank", []) as Array, s.tag_hooks):  # SY19 (U1, tagHooks): armor above 0
		d += int(a["tank_dmg"])
	if int(a.get("skeet_dmg", 0)) > 0 and TagReads.is_skeet_target(row.air, row.fast, String(u["k"]), ut.get("skeet", []) as Array, ut.get("skeet_tags", []) as Array, s.tag_reads2):
		d += int(a["skeet_dmg"])
	if int(a.get("far_dmg", 0)) > 0 and a.get("cell") != null and g.cheb(int(a["cell"]), _uc(u)) >= lv.long_shot_min:
		d += int(a["far_dmg"])
		if tg: tags.append(P_LONG_SHOT)
	if int(a.get("vs_jam_dmg", 0)) > 0 and bool(u["jam"]):
		d += int(a["vs_jam_dmg"])
		if tg: tags.append(P_OVERRIDE)
	if int(a.get("vs_hurt_dmg", 0)) > 0 and bool(u["hurt"]):
		d += int(a["vs_hurt_dmg"])
		if tg: tags.append(P_CHAIN_RUNNER)
	if int(a.get("cross_dmg", 0)) > 0 and g.cells[_uc(u)].paths.size() > 1:
		d += int(a["cross_dmg"])
		if tg: tags.append(P_CROSSING)
	if int(a.get("opp", 0)) > 0 and (bool(u["jam"]) or int(u["slow"]) > 0 or int(u["bt"]) > 0):
		d += int(a["opp"])
		if tg: tags.append(P_OPPORTUNIST)
	if int(a.get("vs_held_dmg", 0)) > 0 and int(u["bt"]) > 0:
		d += int(a["vs_held_dmg"])
		if tg: tags.append(P_PIN_DOWN)
	if bool(a.get("ramp", false)) and a.get("rampU") != null and int(a["rampU"]) == int(u["id"]) and int(a["rampN"]) > 0:
		d += mini(lv.ramp_max, int(a["rampN"])) * lv.ramp_step  # SY24 (C6): the Prism Laser grows on the same unit
		if tg: tags.append(P_RAMP)
	if CH:
		if bool(a.get("supChain", false)):
			d += lv.ch_sup_dmg
			if tg: tags.append(_label(CH_SUPPORT))
		if int(a.get("supRb", 0)) > 0 and a.get("cell") != null:
			var outside: bool = not g.in_shape(int(a["cell"]), _uc(u), maxi(0, int(a["rng"]) - int(a["supRb"])), _shape(a))
			d += int(ceil(float(d) * lv.ch_sup_pct / 100.0 - 1e-9)) + (lv.ch_sup_out if outside else 0)
			if tg and not (tags as Array).has(_label(CH_SUPPORT)): tags.append(_label(CH_SUPPORT))
		if bool(a.get("snipe", false)):
			if _held(u) and _is_front(u):
				pin_hit = true
				d += lv.ch_pin + mini(lv.ch_ramp_max, int(ramp_n.get(_ulane(u), 0))) * lv.ch_ramp + (int(ceil(float(int(u["hp0"])) * lv.ch_pin_pct / 100.0 - 1e-9)) if lv.ch_pin_pct != 0 else 0)
				if tg: tags.append(_label(CH_PIN_SNIPE))
			var nxt: int = int(u["pos"]) + 1
			var pc: PackedInt32Array = g.paths[_ulane(u)].cells
			if nxt < pc.size() and walls.has(pc[nxt]):
				var wb: Dictionary = walls[pc[nxt]]
				if _held(u) and int(wb.get("mend", 0)) > 0 and int(wb["hp"]) > 0:
					d += lv.ch_box
					if tg: tags.append(_label(CH_PIN_SNIPE))
			if (ut.get("snipe_resist", []) as Array).has(String(u["k"])) and not bool(u["exp"]) and not (int(u["shred"]) > 0) and not bool(a.get("ap", false)) and not pin_hit:
				d -= lv.ch_snipe_resist
		if bool(a.get("bombard", false)) and _held(u):
			var nb: int = 0
			for x in _live():
				if x != u and _uc(x) == _uc(u) and _held(x):
					nb += 1
			d += mini(lv.ch_bunch_max, nb) * lv.ch_bunch
		if bool(u["exp"]) and not bool(a.get("shredder", false)):
			d += int(ceil(float(d) * lv.ch_expose_pct / 100.0 - 1e-9))
			if tg: tags.append(_label(CH_SHRED_ANY))
		if bool(u.get("rdr", false)) and lv.ch_redir_pct != 0:
			d += int(ceil(float(d) * lv.ch_redir_pct / 100.0 - 1e-9))
			if tg: tags.append(_label(CH_REDIRECT))
	if a.get("opId") != null:
		if int(a.get("focus", 0)) > 0 and bool(u["hurt"]):
			d += int(a["focus"])
			if tg: tags.append(P_FOCUS)
		if int(a.get("cover1", 0)) > 0 and bool(a.get("isFirst", false)):
			d += int(a["cover1"])
			if tg: tags.append(P_COVER)
		if _beacon_on(a):
			d += lv.dev_beacon_dmg
			if tg: tags.append(P_BEACON)
	var m: int = 1
	if cool and main:
		m *= 2
		if tg: tags.append(P_COOL)
	var sx: int = int(a.get("silent_mul", 1))
	if sx > 1 and not bool(u["hurt"]):
		m *= sx
		if tg and sx > 2: tags.append(P_PHANTOM)
	var brk: bool = int(a.get("breacher", 0)) > 0 and near and bool(a.get("heavy", false))
	if brk:
		m *= int(a["breacher"])
		if tg: tags.append(P_BREACHER)
	if int(a.get("blackout", 0)) > 0 and bool(u["jam"]):
		m *= int(a["blackout"])
		if tg: tags.append(P_BLACKOUT)
	if CH and bool(a.get("bombard", false)) and _held(u):
		m *= lv.ch_held_mul
		if tg: tags.append(_label(CH_HELD_BOMBARD))
	if int(a.get("vs_jam_mul", 0)) > 0 and bool(u["jam"]):
		m *= int(a["vs_jam_mul"])
		if tg: tags.append(P_OVERLOAD)
	if int(a.get("opener_mul", 0)) > 0 and not bool(a.get("openDone", false)) and tg:
		m *= int(a["opener_mul"])
		tags.append(P_HAIR)
	d *= m
	if lv.r_dmg_type != 0:
		d = _dt_adj(a.get("dt"), u, d)  # SY23 (C5): the type step comes before armor
	var arm: int = maxi(0, row.armor - int(u["shred"]))
	var energy: bool = lv.r_dmg_type != 0 and a.get("dt") == DT_ENERGY
	var pn: bool = (pin_hit and lv.ch_pin_ap != 0) or brk
	if not (bool(a.get("ap", false)) or pn or energy):
		d -= arm
	elif lv.r_dmg_type != 0 and bool(a.get("ap", false)) and not pn and not energy and lv.dt_ap_pct < 100:
		d -= int(ceil(float(arm * (100 - lv.dt_ap_pct)) / 100.0 - 1e-9))  # dtApPct below 100: an AP hit ignores only that percent of the armor
	# v41 dockSupPct: a supporter's docked gun in a neighbor's fight deals this percent of the final hit (at least 1)
	if a.get("supPct") != null and d > 0:
		var sp: int = int(a["supPct"])
		if tg: tags.append(P_COVERING % sp)
		d = 0 if sp <= 0 else maxi(1, floori(float(d * sp) / 100.0 + 1e-9))
	return maxi(0, d)


func _hit(a: Dictionary, u: Dictionary, dmg: int, t: int, tags: Variant, how: String) -> bool:
	var d: int = dmg
	if d <= 0 or bool(u["dead"]):
		return false
	if a.get("devId") != null:
		dh[a["devId"]] = int(dh.get(a["devId"], 0)) + 1
	var jam0: bool = bool(u["jam"])
	if int(u.get("mk", 0)) > 0:  # SY28d (AE 5, wheel2): a MARKED unit takes +n from the next hit, then EDGE (once per operative a round)
		d += int(u["mk"])
		u["mk"] = 0
	if int(a.get("edge", 0)) > 0 and a.get("opId") != null and ost.has(a["opId"]) and not bool(ost[a["opId"]].get("edgeD", false)):
		ost[a["opId"]]["edgeD"] = true
		d += int(a["edge"])
	var pct: float = float(int(a.get("dugP", 0)) + int(a.get("band_pct", 0))) + float(a.get("talP", 0.0)) + float(a.get("impP", 0))
	if pct != 0 and a.get("opId") != null:
		var os: Dictionary = ost[a["opId"]]
		os["frac"] = float(os["frac"]) + float(d) * pct / 100.0
		var fr: float = float(os["frac"])
		var ex: int = int(fr + (1e-9 if fr >= 0.0 else -1e-9))
		os["frac"] = fr - ex
		if ex != 0:
			d += ex
			if tags == null:
				tags = []
			if int(a.get("dugP", 0)) > 0 and ex > 0: tags.append(P_DUG)
			if int(a.get("band_pct", 0)) > 0 and ex > 0: tags.append(P_SHORT)
			if int(a.get("band_pct", 0)) < 0 and ex < 0: tags.append(P_LONG)
			if float(a.get("talP", 0.0)) != 0.0 and ex > 0: tags.append(P_BENCH)
			if int(a.get("impP", 0)) != 0 and ex > 0: tags.append(P_IMPLANT)
		if d <= 0:
			return false
	var d_int: int = d
	var sh_on: bool = lv.r_shield != 0 and int(u.get(K_SH, 0)) > 0
	if sh_on:
		d_int = _sh_abs(a, u, d)
	u["hp"] = int(u["hp"]) - d_int
	if not sh_on or d_int > 0:
		u["hurt"] = true
	if lv.r_behavior != 0:
		u["rev"] = true  # any hit shows a STEALTH unit
	if int(a.get("dis", 0)) > 0:
		if _body_of(u) != BODY_INFANTRY:
			u[ST_DIS] = maxi(int(u.get(ST_DIS, 0)), int(a["dis"]))  # SY24 (C6): DISRUPTED (the old jam of the tag is skipped)
	elif lv.r_dmg_type != 0 and (a.get("dtg", []) as Array).has(TG_DISRUPT) and _body_of(u) != BODY_INFANTRY:
		u["jam"] = true  # DISRUPT jams a ROBOT or VEHICLE
		_jam_by(u, a)
	if int(u["hp"]) > 0:
		if int(a.get("cor", 0)) > 0:  # SY24 (C6): CORRUPTED
			u[ST_COR] = maxi(int(u.get(ST_COR, 0)), int(a["cor"]))
			u["corA"] = a
		if bool(a.get("cryo", false)):  # SLOWED, then a second hit FREEZES
			if int(u.get(ST_FRZ, 0)) > 0:
				pass
			elif int(u.get(ST_CRY, 0)) > 0:
				u[ST_FRZ] = lv.frz_ticks
				u[ST_CRY] = 0
			else:
				u[ST_CRY] = lv.slow_ticks
	if CH and bool(a.get("shredder", false)):
		u["exp"] = true
		if lv.ch_expose_spread != 0:
			for v in _live():
				if v != u and _uc(v) == _uc(u):
					v["exp"] = true
	if int(a.get("shred", 0)) > 0:
		u["shred"] = mini(_urow(u).armor, int(u["shred"]) + int(a["shred"]))
	var key: String = String(a["label"]) + (" " + how if how != "" else "")
	u["hits"][key] = int(u["hits"].get(key, 0)) + 1
	var gl: bool = (tags != null and not (tags as Array).is_empty()) or (not (a.get("syn", []) as Array).is_empty())
	pops.append({"cell": _uc(u), "d": d, "g": gl, "from": a.get("cell"), "id": u["id"]})
	if a.has("g1sig") and int(u["hp"]) > 0 and _sig_hit(a, u, how, jam0):  # SY28d (AE 5): the core signature's tags
		var sg: Dictionary = a["g1sig"]
		if bool(sg["exp"]):
			u["exp"] = true
		if int(sg["mark"]) > 0:
			u["mk"] = maxi(int(u.get("mk", 0)), int(sg["mark"]) * lv.g1_mark_dmg)
		if int(sg["acid"]) > 0:
			u["shred"] = mini(_urow(u).armor, int(u["shred"]) + int(sg["acid"]) * lv.g1_acid_shred)
		if bool(sg["spike"]):
			u["slow"] = maxi(int(u["slow"]), lv.md_slow)
	if tags != null:
		for tg in tags:
			if chain_ids.has(tg):
				_chn(tg, u)
				u["combo"] = true
				if u.get("cn") == null:
					u["cn"] = []
				if not (u["cn"] as Array).has(tg):
					u["cn"].append(tg)
			if tg != P_COOL:
				_proc(a, tg)
	if int(a.get("wired_hits", 0)) != 0 and int(u["hp"]) > 0 and not bool(u["jam"]):
		u["jam"] = true
		u["jamBy"] = a["label"]
		_jam_by(u, a)
	if int(a.get("exec", 0)) > 0 and int(u["hp"]) > 0 and int(u["hp"]) <= int(a["exec"]):
		u["hp"] = 0
		u["hits"][String(a["label"]) + " " + P_EXEC] = 1
	if int(u["hp"]) <= 0:
		_kill(u, t, a, key)
		return true
	return false


## SY28d (AE 4, wheel2 OVERRIDE): the action that jammed `u` (only an action with an OVERRIDE number is kept, so lever 0 adds no key).
func _jam_by(u: Dictionary, a: Dictionary) -> void:
	if int(a.get("ovr", 0)) > 0:
		u["jamA"] = a
	elif u.has("jamA"):
		u.erase("jamA")


## SY28d (page sigHit): is this hit a hit OF the core signature (the tags STAR POWER / TRACER / ACID / SPIKE follow it).
func _sig_hit(a: Dictionary, u: Dictionary, how: String, jam0: bool) -> bool:
	var sk: String = String(a["g1sig"]["k"])
	var sh: bool = how in ["", "splash", "arc", "pierce", "aura", "carry"]
	var dist: int = g.cheb(int(a["cell"]), _uc(u)) if a.get("cell") != null else 99
	if sk == RaidActs.W2_CQB:
		return sh and dist <= maxi(1, int(a.get("cqb_r", 1)))
	if sk == RaidActs.W2_SHRAPNEL:
		return how == "splash" or how == "blast"
	if sk == RaidActs.W2_WRECK:
		return sh
	if sk == RaidActs.W2_STATIC:
		return how == "static"
	if sk == RaidActs.W2_SWARM:
		return sh and TagReads.weapon_has(PackedStringArray(a.get("tags", [])), RaidActs.TAG_AUTO, s.tag_hooks)
	if sk == RaidActs.W2_GHOST:
		return sh and jam0
	if sk == RaidActs.W2_RANGEFINDER:
		return sh and bool(a.get("rf_long", false))
	if sk == RaidActs.W2_VETHANDS:
		return sh and int(a.get("st", 1)) > 1
	if sk == RaidActs.W2_DEADSHOT:
		return sh and dist >= lv.long_shot_min
	return false


# --- the tick phases ---------------------------------------------------------------------------------------

## SY24 (C6, page tick start): BURNING and CORRUPTED units take their damage at the start of every tick after the one they landed (no armor
## step), in unit id order; BURN / VIRUS go through the type step with dmgTypeRule.
func _dot_phase(t: int) -> void:
	var us: Array = _live()
	us.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for u in us:
		if bool(u["dead"]):
			continue
		if int(u.get(ST_BRN, 0)) > 0 and u.get("brnA") != null:
			var A0: Dictionary = u["brnA"]
			var a2: Dictionary = {"label": String(A0["label"]) + " (BURNING)", "cell": null, "syn": [], "opId": A0.get("opId"), "dt": DT_BURN, "dtg": [TG_DOT]}
			var d: int = int((A0["trap"] as Dictionary)["dot"])
			if lv.r_dmg_type != 0:
				d = _dt_adj(DT_BURN, u, d)
			_hit(a2, u, d, t, null, "burn")
		if not bool(u["dead"]) and int(u.get(ST_COR, 0)) > 0 and u.get("corA") != null:
			var A1: Dictionary = u["corA"]
			var a3: Dictionary = {"label": String(A1["label"]) + " (CORRUPTED)", "cell": null, "syn": [], "opId": A1.get("opId"), "dt": DT_VIRUS, "dtg": [TG_DOT]}
			var d2: int = lv.cor_dot * int(A1["st"])
			if lv.r_dmg_type != 0:
				d2 = _dt_adj(DT_VIRUS, u, d2)
			_hit(a3, u, d2, t, null, "corrupt")


func _ranged_phase(t: int) -> void:
	var rs: Array = []
	for u in _live():
		if _urow(u).rng != "" and int(u.get(ST_STN, 0)) <= 0 and int(u.get(ST_DIS, 0)) <= 0:  # SY24 (C6): a stunned or disrupted unit does not fire
			rs.append(u)
	rs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for u in rs:
		var kind: String = _urow(u).rng
		var R: int = lv.snipe_reach if kind == RNG_SNIPE else (lv.mortar_reach if kind == RNG_MORTAR else (lv.emp_reach if kind == RNG_EMP else lv.flank_reach))
		var dcs: Array = []
		for d in DV:
			if k.device_has(String(d["k"]), "r_dev_decoy") and int(d["hp"]) > 0 and g.cheb(int(d["cell"]), _uc(u)) <= R:
				dcs.append(d)
		dcs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da: int = g.cheb(int(a["cell"]), _uc(u))
			var db: int = g.cheb(int(b["cell"]), _uc(u))
			return da < db or (da == db and int(a["id"]) < int(b["id"])))
		if not dcs.is_empty():
			var dc: Dictionary = dcs[0]
			var fr: bool = _tink(dc) and not bool(dstat[dc["id"]].get("fr", false))
			if fr:
				dstat[dc["id"]]["fr"] = true
			if not fr:
				dc["hp"] = int(dc["hp"]) - lv.decoy_take
			_dfx(dc, "shot")
			ev["snipes"].append({"t": t, "u": "%s #%d" % [_urow(u).display_name, int(u["id"])], "at": "DECOY@" + RaidLayout.cell_name(int(dc["cell"]), g.w)})
			if int(dc["hp"]) <= 0:
				_dfx(dc, "destroyed")
			continue
		var tgs: Array = []
		for o in F:
			if (not RaidDock.on(s) or lv.dock_hit != 0) and g.cheb(int(o["spot"]), _uc(u)) <= R:
				tgs.append(o)
		if tgs.is_empty():
			continue
		var uc: int = _uc(u)
		tgs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ka: Array = _sup_key(a, kind, uc)
			var kb: Array = _sup_key(b, kind, uc)
			for i in ka.size():
				if ka[i] != kb[i]:
					return ka[i] < kb[i]
			return false)
		var tg: Dictionary = tgs[0]
		var set: Array = [tg]
		if kind == RNG_MORTAR:
			for o in F:
				if o != tg and g.cheb(int(o["spot"]), int(tg["spot"])) <= lv.link_reach:
					set.append(o)
		var pw: int = lv.snipe_sup if kind == RNG_SNIPE else (lv.mortar_sup if kind == RNG_MORTAR else (lv.emp_sup if kind == RNG_EMP else lv.flank_sup))
		var at: PackedStringArray = PackedStringArray()
		var sp_s: PackedStringArray = PackedStringArray()
		for o in set:
			var sp: int = maxi(0, pw - int(ost[o["id"]]["armor"]))
			ost[o["id"]]["sup"] = int(ost[o["id"]]["sup"]) + sp
			ost[o["id"]]["pinned"] = int(ost[o["id"]]["pinned"]) + sp
			at.append(String(o["cs"]))
			sp_s.append(str(sp))
		ev["snipes"].append({"t": t, "u": "%s #%d" % [_urow(u).display_name, int(u["id"])], "at": "+".join(at), "sup": "/".join(sp_s)})


## The suppression target order of a ranged unit: EMP first TECH holders, mortar clusters (lever), GHOST last,
## then distance, spot, id.
func _sup_key(o: Dictionary, kind: String, uc: int) -> Array:
	var tech: int = 0
	if kind == RNG_EMP:
		tech = 1
		for w in A.in_hand(o):
			if (k.weapons[String(w["k"])] as BWeaponData).type_tags.has(RaidActs.TAG_TECH):
				tech = 0
				break
	var cl: int = 0
	if kind == RNG_MORTAR and lv.mortar_cluster != 0:
		for x in F:
			if g.cheb(int(x["spot"]), int(o["spot"])) <= lv.link_reach:
				cl -= 1
	var gh: int = 1 if _sup_last(o) else 0
	return [tech, cl, gh, g.cheb(int(o["spot"]), uc), int(o["spot"]), int(o["id"])]


## The operative is picked last by ranged units (a live trait with `sup_order_last`).
func _sup_last(o: Dictionary) -> bool:
	for t in A.live_traits(o):
		for op in RaidContent.ops_of(k.traits.get(t), "base"):
			if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == "sup_order_last":
				return true
	return false


func _acts_phase(t: int, list: Array = [], pre: bool = false) -> void:
	for a in (list if pre else acts):
		var reps: int = 1 if pre else 1 + (int(a.get("t1extra", 0)) if t == 1 else 0) + (1 if int(a.get("hose", 0)) != 0 else 0)
		for rep in reps:
			if rep > 0 and int(a.get("hose", 0)) != 0 and not (t == 1 and rep <= int(a.get("t1extra", 0))):
				_proc(a, P_HOSE)
			if int(a.get("jam", 0)) > 0:
				var os0: Variant = ost.get(a["opId"]) if a.get("opId") != null else null
				if os0 != null and int(os0["sup"]) > 0 and int(a.get("unpin", 0)) == 0:
					os0["sup"] = int(os0["sup"]) - 1
					os0["lost"] = int(os0["lost"]) + 1
					continue
				var c: Array = []
				for u in _live():
					if _in_r(a, u) and not bool(u["jam"]) and (lv.jam_cap == 0 or int(u["jt"]) < lv.jam_cap):
						c.append(u)
				c.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
					var sx: int = _urow(x).spd
					var sy: int = _urow(y).spd
					return sx > sy or (sx == sy and _ld(x, y)))
				for u in c.slice(0, int(a["jam"])):
					u["jam"] = true
					u["jamBy"] = a["label"]
					_jam_by(u, a)
					if int(a.get("jam_dmg", 0)) > 0:
						_hit(a, u, int(a["jam_dmg"]), t, [P_STATIC], "static")
				continue
			if bool(a.get("aura", false)):
				# SY24 (C6): the Sonic Resonator hits every visible unit in reach, no aim; a RANGED unit it hits is STUNNED
				var os1: Variant = ost.get(a["opId"]) if a.get("opId") != null else null
				if os1 != null and int(os1["sup"]) > 0 and int(a.get("unpin", 0)) == 0:
					os1["sup"] = int(os1["sup"]) - 1
					os1["lost"] = int(os1["lost"]) + 1
					continue
				var lid1: Variant = _lead_id()
				var av: Array = []
				for u in _live():
					if _in_r(a, u):
						av.append(u)
				av.sort_custom(_ld)
				for v in av:
					var tg1: Array = []
					var d1: int = _dmg_of(a, v, int(a["dmg"]), false, false, lid1, tg1)
					if d1 > 0:
						_hit(a, v, d1, t, tg1, "aura")
					if not bool(v["dead"]) and _urow(v).rng != "":
						v[ST_STN] = maxi(int(v.get(ST_STN, 0)), lv.stun_ticks)
				continue
			if int(a.get("split", 0)) > 0:
				_split_salvo(a, t)
				continue
			if a.get("orbit") != null:
				_orb_mark(a, t)
				continue
			var shots: int = int(a["shots"])
			var chain: int = 0
			if a.get("opId") != null and ost.has(a["opId"]):
				var osb: Dictionary = ost[a["opId"]]
				if int(osb["bs"]) > 0:
					shots += 1
					osb["bs"] = int(osb["bs"]) - 1
			var base0: int = shots
			var kk: int = 0
			while kk < shots:
				var os: Variant = ost.get(a["opId"]) if a.get("opId") != null else null
				if os != null and int(os["sup"]) > 0 and int(a.get("unpin", 0)) == 0:
					os["sup"] = int(os["sup"]) - 1
					os["lost"] = int(os["lost"]) + 1
					kk += 1
					continue
				a["isFirst"] = kk == 0
				var cool: bool = int(a.get("cool", 0)) != 0 and os != null and not bool(os["cool"])
				var lid: Variant = _lead_id()
				var spl: int = int(a.get("splash_add", 0)) if int(a.get("splash", 0)) != 0 else 0
				var c: Array = []
				for u in _live():
					if _in_r(a, u) and _dmg_of(a, u, int(a["dmg"]) + spl, true, cool, lid, null) > 0:
						c.append(u)
				if c.is_empty():
					break
				if cool or bool(a.get("big", false)):
					c.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["hp"]) > int(y["hp"]) or (int(x["hp"]) == int(y["hp"]) and _ld(x, y)))
				else:
					c.sort_custom(_ld)
				var tg: Dictionary = c[0]
				if cool:
					os["cool"] = true
				var killed: bool = false
				if int(a.get("splash", 0)) != 0 or (int(a.get("cross_splash", 0)) != 0 and g.cells[_uc(tg)].paths.size() > 1):
					var tp: RaidGrid.Path = g.paths[_ulane(tg)]
					var nodes: Dictionary = {_uc(tg): true}
					if int(a.get("splash_behind", 0)) != 0 and int(tg["pos"]) > 0:
						nodes[tp.cells[int(tg["pos"]) - 1]] = true
					if int(a.get("splash_ahead", 0)) != 0 and int(tg["pos"]) < tp.n:
						nodes[tp.cells[int(tg["pos"]) + 1]] = true
					var sr: int = int(a.get("splash_radius", 0))
					var vs: Array = []
					for u in _live():
						if nodes.has(_uc(u)) or (sr > 0 and g.cheb(_uc(u), _uc(tg)) <= sr):
							vs.append(u)
					vs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
						var ax: int = 0 if x == tg else 1
						var ay: int = 0 if y == tg else 1
						return ax < ay or (ax == ay and int(x["id"]) < int(y["id"])))
					var smul: int = int(a.get("splash_mul", 1)) if a.get("splash_mul") != null else 1
					var sadd: int = int(a.get("splash_add", 0))
					for v in vs:
						var tags: Array = []
						if smul > 1:
							tags.append(P_DEMOLITION)
						if int(a.get("splash_ahead", 0)) != 0 and _uc(v) != _uc(tg):
							tags.append(P_MORTAR)
						var rsn: int = mini(lv.reson_max, vs.size() - 1) if int(a.get("reson", 0)) != 0 else 0
						if rsn > 0:
							tags.append(P_RESONANCE)
						var dd: int = _dmg_of(a, v, (int(a["dmg"]) + sadd) * smul + rsn, v == tg, cool, lid, tags)
						if _hit(a, v, dd, t, tags, "" if v == tg else "splash"):
							killed = true
						if int(a.get("slick", 0)) > 0 and not bool(v["dead"]):
							v["slow"] = maxi(int(v["slow"]), int(a["slick"]))
				else:
					var tags2: Array = []
					var d1: int = _dmg_of(a, tg, int(a["dmg"]), true, cool, lid, tags2)
					if _hit(a, tg, d1, t, tags2, ""):
						killed = true
					if int(a.get("slick", 0)) > 0 and not bool(tg["dead"]):
						tg["slow"] = maxi(int(tg["slow"]), int(a["slick"]))
					if bool(a.get("ramp", false)):  # SY24 (C6): the count restarts at 1 on a new target
						if a.get("rampU") != null and int(a["rampU"]) == int(tg["id"]):
							a["rampN"] = int(a["rampN"]) + 1
						else:
							a["rampU"] = tg["id"]
							a["rampN"] = 1
					if int(a.get("jump", 0)) > 0:  # SY24 (C6): TESLA arcs to the nearest other visible units within teslaR cells of the target
						var tc0: int = _uc(tg)
						var arc: Array = []
						for y in _live():
							if y != tg and not _hid(y) and g.cheb(_uc(y), tc0) <= lv.tesla_r:
								arc.append(y)
						arc.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
							var dx: int = g.cheb(_uc(x), tc0)
							var dy: int = g.cheb(_uc(y), tc0)
							return dx < dy or (dx == dy and int(x["id"]) < int(y["id"])))
						for x in arc.slice(0, int(a["jump"])):
							var tg2: Array = [TG_ARC]
							var d2a: int = _dmg_of(a, x, int(a["dmg"]), false, false, lid, tg2)
							if d2a > 0:
								_hit(a, x, d2a, t, tg2, "arc")
					if int(a.get("pierce_line", 0)) > 0:
						var nn: int = 0
						var line: Array = []
						for x in _live():
							if x != tg and _ulane(x) == _ulane(tg) and int(x["pos"]) < int(tg["pos"]) and _in_r(a, x):
								line.append(x)
						line.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["pos"]) > int(y["pos"]) or (int(x["pos"]) == int(y["pos"]) and int(x["id"]) < int(y["id"])))
						for v in line:
							if nn >= int(a["pierce_line"]):
								break
							var d2: int = _dmg_of(a, v, int(a["dmg"]), false, false, lid, [])
							if d2 > 0:
								_hit(a, v, d2, t, [P_PIERCING], "pierce")
								nn += 1
				if int(a.get("opener_mul", 0)) > 0:
					a["openDone"] = true
				if int(a.get("pierce_behind", 0)) > 0 and int(tg["pos"]) > 0:
					var pc: int = g.paths[_ulane(tg)].cells[int(tg["pos"]) - 1]
					for v in _live():
						if _uc(v) == pc:
							_hit(a, v, maxi(0, int(a["pierce_behind"]) - (0 if bool(a.get("ap", false)) else _urow(v).armor)), t, null, "pierce")
				if killed and int(a.get("knock", 0)) > 0 and bool(a.get("heavy", false)):
					var l2: Variant = _lead_id()
					var lu: Variant = null
					if l2 != null:
						for x in U:
							if int(x["id"]) == int(l2):
								lu = x
								break
					if lu != null and int(lu["pos"]) > int(front0[_ulane(lu)]):
						lu["pos"] = maxi(int(front0[_ulane(lu)]), int(lu["pos"]) - int(a["knock"]))
						lu["kb"] = int(lu["kb"]) + 1
						lu["kbBy"] = a["label"]
						_proc(a, P_KNOCKBACK)
				if killed and bool(a.get("runner", false)) and kk < base0:  # SY28d (AE 3): CHAIN RUNNER, a base shot that kills buys one more
					shots += 1
					_proc(a, P_CHAIN_RUNNER)
				var cmax: int = int(a.get("chain_max", 0))
				if cmax == 0:
					cmax = 3
				if killed and ((int(a.get("chain", 0)) != 0 and bool(a.get("heavy", false))) or int(a.get("chain_any", 0)) != 0) and chain < cmax:
					shots += 1
					chain += 1
					_proc(a, P_RICOCHET if int(a.get("chain_any", 0)) != 0 else P_DEADEYE)
				kk += 1


## SY33 (C6b, page runActs `a.split`): one salvo of `split` missiles, each on a DIFFERENT visible unit in reach, nearest to the weapon first
## (ties by unit id); a spare missile is lost; a suppressed weapon loses the salvo.
func _split_salvo(a: Dictionary, t: int) -> void:
	var os2: Variant = ost.get(a["opId"]) if a.get("opId") != null else null
	if os2 != null and int(os2["sup"]) > 0 and int(a.get("unpin", 0)) == 0:
		os2["sup"] = int(os2["sup"]) - 1
		os2["lost"] = int(os2["lost"]) + 1
		return
	var lid2: Variant = _lead_id()
	var tg: Array = []
	for u in _live():
		if _in_r(a, u):
			tg.append(u)
	tg.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var dx: int = g.cheb(int(a["cell"]), _uc(x))
		var dy: int = g.cheb(int(a["cell"]), _uc(y))
		return dx < dy or (dx == dy and int(x["id"]) < int(y["id"])))
	for v in tg.slice(0, int(a["split"])):
		if bool(v["dead"]):
			continue
		var tg2: Array = []
		var d2: int = _dmg_of(a, v, int(a["dmg"]), false, false, lid2, tg2)
		if d2 > 0:
			_hit(a, v, d2, t, tg2, "missile")


## SY33 (C6b, page SF): when a fielded operative holds a Strike Marker (and this is not itself a scout), the same round on a clone with no new
## mark; its frames are what the marks read. The forecast scouts from the same state, so preview == result.
func _orb_scout(content: RaidContent) -> Array:
	if bool(s.d.get("noOrb", false)):
		return []
	var has_orbit: bool = false
	for o in A.fielded():
		for w in A.in_hand(o):
			var row: BWeaponData = k.weapons.get(String(w["k"]))
			if row != null and row.orbit:
				has_orbit = true
	if not has_orbit:
		return []
	var c0: BRaidState = s.clone()
	c0.d["noOrb"] = true
	var r: Variant = RaidRoundResolver.resolve(c0, content)
	return (r as Dictionary)["frames"] if r != null else []


## SY33 (C6b, page runActs `a.orbit`): DELAYED. One charge at a time per weapon; the mark is the cell in reach holding the most corp hp in the scouted
## frame of the strike tick (ties: lowest cell id); no unit in reach = no mark (it tries again next tick); a scout never marks.
func _orb_mark(a: Dictionary, t: int) -> void:
	var os3: Variant = ost.get(a["opId"]) if a.get("opId") != null else null
	if os3 != null and int(os3["sup"]) > 0 and int(a.get("unpin", 0)) == 0:
		os3["sup"] = int(os3["sup"]) - 1
		os3["lost"] = int(os3["lost"]) + 1
		return
	var pend: Array = s.d.get("orb", []) as Array
	if bool(s.d.get("noOrb", false)):
		return
	for c in pend:
		if c["wid"] == a["wid"]:
			return
	var od: Dictionary = a["orbit"]
	var idx: int = maxi(1, mini(t + int(od["delay"]) - 1, lv.ticks)) - 1
	if idx >= scout.size():
		return
	var hp_at: Dictionary = {}
	for u in (scout[idx]["units"] as Array):
		if g.in_shape(int(a["cell"]), int(u["cell"]), int(a["rng"]), _shape(a)):
			hp_at[int(u["cell"])] = int(hp_at.get(int(u["cell"]), 0)) + int(u["hp"])
	var cells: Array = hp_at.keys()
	IdSort.sort_ids(cells)  # cell ids are ints: natural order, lowest first
	var best: Variant = null
	for c in cells:
		if best == null or int(hp_at[c]) > int(hp_at[best]):
			best = c
	if best == null:
		return
	pend.append({"wid": a["wid"], "cell": int(best), "left": int(od["delay"]), "rad": int(od["rad"]), "dmg": int(a["dmg"]), "label": a["label"],
		"opId": a["opId"], "dt": a.get("dt"), "dtg": a.get("dtg", [])})
	s.d["orb"] = pend
	_proc(a, P_STRIKE_MARKED)


## SY33 (C6b, page orbStrikes): every pending charge counts down one at the start of each tick (after the corp's ranged phase, before any action);
## at 0 it hits every live unit within `rad` cells of the marked cell, in lead order, whoever stands there now, even with its carrier gone.
func _orb_strikes(t: int) -> void:
	var pend: Array = s.d.get("orb", []) as Array
	if pend.is_empty():
		return
	var keep: Array = []
	for c in pend:
		c["left"] = int(c["left"]) - 1
		if int(c["left"]) > 0:
			keep.append(c)
			continue
		var oid: Variant = c["opId"] if c["opId"] != null and ost.has(c["opId"]) else null
		var sa: Dictionary = {"label": "%s (STRIKE)" % String(c["label"]), "cell": null, "syn": [], "opId": oid, "dt": c.get("dt"), "dtg": c.get("dtg", [])}
		_proc(sa, P_STRIKE_LANDS)
		if not ev.has("strikes"):
			ev["strikes"] = []
		(ev["strikes"] as Array).append({"t": t, "cell": c["cell"], "rad": c["rad"]})
		var lid: Variant = _lead_id()
		var vs: Array = []
		for u in _live():
			if g.cheb(_uc(u), int(c["cell"])) <= int(c["rad"]):
				vs.append(u)
		vs.sort_custom(_ld)
		for v in vs:
			if bool(v["dead"]):
				continue
			var tg: Array = []
			var d: int = _dmg_of(sa, v, int(c["dmg"]), false, false, lid, tg)
			if d > 0:
				_hit(sa, v, d, t, tg, "strike")
	s.d["orb"] = keep


func _move_phase(t: int) -> void:
	var mv: Array = _live()
	mv.sort_custom(_ld)
	for u in mv:
		if bool(u["dead"]):
			continue
		if bool(u["jam"]):
			u["jam"] = false
			u["jt"] = int(u["jt"]) + 1
			if u.has("jamA") and int(u["jamA"].get("ovr", 0)) > 0:  # SY28d (AE 4): OVERRIDE, a raw hit when the jam wears off
				var ja: Dictionary = u["jamA"]
				_hit({"label": String(ja["label"]) + " (OVERRIDE)", "cell": null, "syn": [], "opId": ja.get("opId")}, u, int(ja["ovr"]), t, null, "override")
			continue
		if int(u.get(ST_DIS, 0)) > 0 or int(u.get(ST_STN, 0)) > 0 or int(u.get(ST_FRZ, 0)) > 0:
			continue  # SY24 (C6): DISRUPTED, STUNNED and FROZEN units do not move
		if int(u.get(ST_CRY, 0)) > 0:  # SLOWED moves on every slowEvery-th step (its own counter)
			u["cp"] = int(u.get("cp", 0)) + 1
			if int(u["cp"]) % lv.slow_every != 0:
				continue
		var d: BUnitData = _urow(u)
		var pp: RaidGrid.Path = g.paths[_ulane(u)]
		if d.flank:
			u["pos"] = maxi(0, int(u["pos"]) - 1)
			continue
		if d.wreck:
			var cands: Array = []
			for x in DV:
				if int(x["hp"]) > 0 and g.cheb(int(x["cell"]), _uc(u)) <= lv.wreck_reach:
					cands.append(x)
			if not cands.is_empty():
				var uc: int = _uc(u)
				cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					var da: int = g.cheb(int(a["cell"]), uc)
					var db: int = g.cheb(int(b["cell"]), uc)
					return da < db or (da == db and int(a["id"]) < int(b["id"])))
				var tg: Dictionary = cands[0]
				tg["hp"] = int(tg["hp"]) - lv.wreck_dmg
				u["wr"] = int(u["wr"]) + 1
				if k.device_has(String(tg["k"]), "r_dev_wall") and walls.has(int(tg["cell"])):
					var ww: Dictionary = walls[int(tg["cell"])]
					ww["hp"] = maxi(int(ww.get("floor", 0)), int(ww["hp"]) - lv.wreck_dmg)
					if int(ww.get("floor", 0)) > 0:
						tg["hp"] = maxi(int(tg["hp"]), int(ww["floor"]))
				_dfx(tg, "smashed")
				if int(tg["hp"]) <= 0:
					_dfx(tg, "destroyed")
				continue
		if int(u["slow"]) > 0:
			u["slow"] = int(u["slow"]) - 1
			u["tt"] = int(u["tt"]) + 1
			continue
		if lv.r_behavior != 0 and d.slow_n != 0:  # SY23 (C5): a SLOW unit moves on every slowEvery-th step only
			u["sp"] = int(u.get("sp", 0)) + 1
			if int(u["sp"]) % lv.slow_every != 0:
				continue
		for _step in d.spd:
			var nx: int = int(u["pos"]) + 1
			var tarred: bool = bool(u.get("tar", false))
			u["tar"] = false
			var tm: int = lv.tar_mul if tarred else 1
			if nx >= pp.n:
				u["dead"] = true
				u["breach"] = true
				u["pos"] = pp.n
				s.d["core"] = maxi(0, int(s.d["core"]) - d.br)
				ev["breaches"].append({"id": u["id"], "k": u["k"], "tick": t, "dmg": d.br, "path": _ulane(u)})
				break
			var nc: int = pp.cells[nx]
			if not d.air and walls.has(nc) and int(walls[nc]["hp"]) > 0:
				var w: Dictionary = walls[nc]
				w["press"] = int(w.get("press", 0)) + d.smash if lv.wallsum != 0 else maxi(int(w.get("press", 0)), d.smash)
				u["bt"] = int(u["bt"]) + 1
				u["btBy"] = " + ".join(PackedStringArray(w["src"]))
				w["held"] = int(w.get("held", 0)) + 1
				w["ht"] = int(w.get("ht", 0)) + 1
				if CH and int(w.get("mend", 0)) > 0 and int(u["hp"]) > 0:
					_hit({"label": "MENDED BLOCK@" + RaidLayout.cell_name(int(w["cell"]), g.w), "cell": null, "syn": []}, u, lv.ch_counter, t, [_label(CH_BLOCK_MEND)], "counter")
				if int(w["spikes"]) > 0:
					_hit(w["spikeBy"], u, int(w["spikes"]), t, [P_KILL_BOX], "spikes")
				if bool(w.get("crowd", false)) and int(w["spikes"]) > 0:
					for v in _live():
						if v != u and _uc(v) == _uc(u):
							_hit(w["spikeBy"], v, int(w["spikes"]), t, [P_KILL_BOX], "spikes")
				if w.get("reflect") != null:
					_hit(w["reflect"], u, d.smash, t, [P_REFLECT], "reflect")
				break
			u["pos"] = nx
			u["max"] = maxi(int(u["max"]), nx)
			if not d.air and traps.has(nc) and int((traps[nc] as Dictionary)["n"]) > 0:  # SY24 (C6): a THERM trap fires once for each unit that steps onto its cell
				var trp: Dictionary = traps[nc]
				trp["n"] = int(trp["n"]) - 1
				u[ST_BRN] = int((trp["a"]["trap"] as Dictionary)["ticks"])
				u["brnA"] = trp["a"]
				_proc(trp["a"], P_THERMITE)
			var dv0: Variant = _dev_at(nc) if not d.air else null
			var dv: Variant = dv0 if dv0 != null and k.device_on_road(String(dv0["k"])) else null
			if dv != null:
				var dk: String = String(dv["k"])
				if k.device_has(dk, "r_dev_mine"):
					dv["hp"] = 0
					var ma: Dictionary = {"label": "MINE@" + RaidLayout.cell_name(nc, g.w), "cell": null, "syn": []}.merged(_kinetic())
					_hit(ma, u, (lv.dev_mine_dmg + (lv.dev_tink_mine if _tink(dv) else 0)) * tm, t, null, "")
					for v in _live():
						if v != u and not _urow(v).air and g.cheb(_uc(v), nc) <= lv.mine_splash_r:
							var hb: bool = CH and _held(v)
							_hit(ma, v, lv.dev_mine_splash * (lv.tar_mul if bool(v.get("tar", false)) else 1) * (lv.ch_held_mul if hb else 1), t, [_label(CH_HELD_BOMBARD)] if hb else null, "splash")
					_dfx(dv, "bursts")
					if bool(u["dead"]):
						break
				elif k.device_has(dk, "r_dev_tar"):
					if lv.tar_cap == 0 or int(u["tt"]) < lv.tar_cap:
						u["slow"] = lv.tar_turns + (lv.dev_tink_tar if _tink(dv) else 0)
						u["tar"] = true
						_dfx(dv, "slows")
					else:
						_dfx(dv, "already tarred")
					if d.spd > 1:
						break
				elif k.device_has(dk, "r_dev_shock"):
					var sa: Dictionary = {"label": "SHOCK@" + RaidLayout.cell_name(nc, g.w), "cell": null, "syn": []}.merged(_kinetic(DT_ENERGY))
					_hit(sa, u, (lv.dev_shock_dmg + (lv.dev_tink_shock if _tink(dv) else 0)) * tm, t, null, "")
					_dfx(dv, "shocks")
					if bool(u["dead"]):
						break
			if not d.air:
				var lu: Variant = null
				for x in DV:
					if k.device_has(String(x["k"]), "r_dev_lure") and int(x["hp"]) > 0 and g.cheb(int(x["cell"]), nc) <= lv.lure_reach + A.g1_relay(x):
						lu = x
						break
				if lu != null and not bool(u["lured"]):
					u["lured"] = true
					u["slow"] = maxi(int(u["slow"]), lv.lure_turns)
					lu["hp"] = int(lu["hp"]) - lv.lure_take
					_dfx(lu, "catches")
					if int(lu["hp"]) <= 0:
						_dfx(lu, "destroyed")
					if d.spd > 1:
						break
			if not d.air:
				var gv: Variant = _dev_at(nc)
				if gv != null and k.device_has(String(gv["k"]), "r_dev_gate"):
					var cl: RaidGrid.Cell = g.cells[nc]
					var bp: int = int(u["lane"]) - 1
					var br: int = g.paths[bp].n - int(cl.idx[bp])
					for p in cl.paths:
						var rm: int = g.paths[p].n - int(cl.idx[p])
						if rm > br:
							br = rm
							bp = p
					if bp != int(u["lane"]) - 1:
						_dfx(gv, "redirects")
						u["lane"] = bp + 1
						u["pos"] = cl.idx[bp]
						u["max"] = u["pos"]
						pp = g.paths[bp]
						if CH:
							u["slow"] = maxi(int(u["slow"]), lv.ch_redir_slow)
							u["rdr"] = true
							_chn(_label(CH_REDIRECT), u)
						if d.spd > 1:
							break
			if clay != null and int(clay["used"]) == 0 and nc == int(clay["cell"]) and not d.air:
				clay["used"] = t
				var ca: Dictionary = {"label": "Claymore", "cell": null, "syn": []}
				for v in _live():
					if _uc(v) == nc and not _urow(v).air:
						_hit(ca, v, lv.clayd, t, null, "")
				if bool(u["dead"]):
					break


# --- the round end ------------------------------------------------------------------------------------------

func _round_end() -> void:
	var nlf: Array = (s.d["lf"] as Array).duplicate()
	var far: int = int(s.d["front"])
	var lead: Variant = null
	for u in U:
		if not bool(u["breach"]) and not _urow(u).flank and (lv.frontdead != 0 or not bool(u["dead"])):
			var p: int = _ulane(u)
			if int(u["max"]) > int(nlf[p]):
				nlf[p] = int(u["max"])
			var sc: int = ProtoNum.js_round(float(int(u["max"]) * FRONT_SCALE) / float(g.paths[p].n))
			if sc > far:
				far = sc
				lead = u["id"]
	if lead == null:
		for u in U:
			if not bool(u["breach"]) and not bool(u["dead"]) and not _urow(u).flank and ProtoNum.js_round(float(int(u["max"]) * FRONT_SCALE) / float(g.paths[_ulane(u)].n)) == far and lead == null:
				lead = u["id"]
	for c in wall_order:
		var w: Dictionary = walls[c]
		if w.get("dev") != null:
			w["dev"]["hp"] = maxi(0, mini(int(w["dev"]["hp"]), int(w["hp"])))
	for d in DV:
		var st: Dictionary = dstat[d["id"]]
		st["hp"] = maxi(0, int(d["hp"]))
		# page: a SENTRY's round record says whether it hit anything (dh); "fired" matches the tally regex (SY5c, seed 3)
		if k.device_has(String(d["k"]), "r_dev_sentry"):
			st["fx"].append(FX_SENTRY_FIRED if int(dh.get(d["id"], 0)) > 0 else FX_SENTRY_HELD)
	ev["to"] = far
	ev["lead"] = lead
	for c in wall_order:
		var w: Dictionary = walls[c]
		ev["walls"].append({"cell": w["cell"], "hp0": w["hp0"], "hp": w["hp"], "broke": w["broke"], "src": w["src"]})
	ev["clay"] = clay
	for u in U:
		var pp: RaidGrid.Path = g.paths[_ulane(u)]
		var r: Dictionary = {"id": u["id"], "k": u["k"], "fresh": bool(u.get("fresh", false)), "path": _ulane(u), "start": u["start"], "hp0": u["hp0"],
			"hp": maxi(0, int(u["hp"])), "max": u["max"], "maxCell": pp.cells[mini(int(u["max"]), pp.n)], "end": (pp.n if bool(u["breach"]) else u["pos"]) if bool(u["dead"]) else u["pos"],
			"dead": u["dead"], "breach": u["breach"], "jt": u["jt"], "jamBy": u["jamBy"], "bt": u["bt"], "btBy": u["btBy"], "kb": u["kb"], "kbBy": u["kbBy"],
			"tt": u["tt"], "wr": u["wr"], "hits": u["hits"], "lead": lead != null and int(u["id"]) == int(lead), "on": u["on"], "enter": u["enter"]}
		ev["units"].append(r)
	s.d["front"] = far
	s.d["lf"] = nlf
	var corp: Array = []
	for u in U:
		if not bool(u["dead"]) and not _urow(u).flank:
			var cu: Dictionary = {"id": u["id"], "k": u["k"], "hp": u["hp"], "pos": nlf[int(u["lane"]) - 1], "lane": u["lane"]}
			if u.get("shMax") != null:
				cu[K_SH] = u[K_SH]
				cu[K_SHMAX] = u[K_SHMAX]
			if u.get(K_PACK) != null:
				cu[K_PACK] = u[K_PACK]
			corp.append(cu)
	s.d["corp"] = corp
	for p in g.np:
		var ks: Array = []
		for x in ev["kills"]:
			if int(x["path"]) == p:
				ks.append(x)
		var entered: int = 0
		for u in U:
			if _ulane(u) == p and bool(u["on"]) and not _urow(u).flank:
				entered += 1
		var leaked: int = 0
		for b in ev["breaches"]:
			if int(b["path"]) == p:
				leaked += 1
		ev["paths"].append({"p": p, "name": g.paths[p].name, "entered": entered, "killed": ks.size(), "leaked": leaked, "front": nlf[p]})
	# pay, XP, level-ups
	var trainer: int = 0
	for q in F:
		if A.has_rule(q, RaidActs.RULE_XP_TEAM):
			trainer = A.rule_n(q, RaidActs.RULE_XP_TEAM)
			break
	for o in F:
		var os: Dictionary = ost[o["id"]]
		if int(os["cred"]) != 0:
			s.d["credits"] = int(s.d["credits"]) + int(os["cred"])
			ev["cred"].append({"cs": o["cs"], "c": os["cred"]})
		var mul: int = A.rule_n(o, RaidActs.RULE_XP_MUL) if A.has_rule(o, RaidActs.RULE_XP_MUL) else 1
		var gx: int = (int(os["kills"]) + 1) * mul + trainer
		var x0: int = int(o["xp"])
		var l0: int = int(o["lv"])
		o["xp"] = x0 + gx
		ev["xp"].append({"cs": o["cs"], "g": gx, "kills": os["kills"], "from": x0, "to": o["xp"], "lv0": l0, "need": next_xp(l0)})
		while next_xp(int(o["lv"])) != null and int(o["xp"]) >= int(next_xp(int(o["lv"]))):
			o["lv"] = int(o["lv"]) + 1
			RaidRolls.level_up(s, k, o)
			ev["lvUp"].append({"cs": o["cs"], "lv": o["lv"]})
	for o in s.d["ops"]:
		if o.get("spot") != null and ost.has(o["id"]):
			o["dug"] = ost[o["id"]]["dugBase"]
			o["at"] = o["spot"]
		else:
			o["dug"] = 0
			o["at"] = null
	for o in F:
		if int(ost[o["id"]]["lost"]) != 0 or int(ost[o["id"]]["pinned"]) != 0:
			ev["sup"].append({"cs": o["cs"], "pinned": ost[o["id"]]["pinned"], "lost": ost[o["id"]]["lost"]})
	var keep: Array = []
	for d in s.d["dev"]:
		if int(d["hp"]) <= 0:
			continue
		if k.device_on_road(String(d["k"])) and cell_lost(int(d["cell"])):
			# page: "overrun: the front passed it, so it is gone (... lost, fired or not)"; that text matches the page's
			# tally regex (`fired`), so a road device lost to the front counts as one that acted (SY3, found by the v40 goldens)
			_dfx(d, FX_OVERRUN)
			continue
		keep.append(d)
	s.d["dev"] = keep
	# the round's device records (page ev.devs, ids in numeric order) and the raid's device tally s.dt {kind: {n, act}}:
	# a device acted when it burst, slowed, shocked, was shot or smashed, or covered someone (slice S7 part 2)
	var ids: Array = dstat.keys()
	IdSort.sort_ids(ids)
	var tally: Dictionary = s.d.get("dt", {}) if s.d.get("dt") is Dictionary else {}
	for id in ids:
		var x: Dictionary = (dstat[id] as Dictionary).duplicate(true)
		x["gone"] = not keep.any(func(q: Dictionary) -> bool: return int(q["id"]) == int(id))
		ev["devs"].append(x)
		var q: Dictionary = tally.get(x["k"], {"n": 0, "act": 0})
		q["n"] = int(q["n"]) + 1
		if (x["fx"] as Array).any(func(t: String) -> bool: return _acted(t)):
			q["act"] = int(q["act"]) + 1
		tally[x["k"]] = q
	s.d["dt"] = tally
	# contested sites
	ev["contested"] = []
	if lv.site_slots != 0 and lv.site_retake != 0:
		for sl in s.d.get("slots", []):
			if (s.d["contested"] as Dictionary).has(sl["id"]):
				continue
			if slot_depth(sl) >= 0 and slot_def(sl) == null:
				s.d["contested"][sl["id"]] = ev["round"]
				ev["contested"].append(sl["id"])
	# the no-go relocation (v40 dockOverrun 1: the docked weapons move instead; the beacons stay)
	if RaidDock.on(s) and lv.dock_overrun != 0:
		ev["benched"].append_array(RaidDock.overrun(s, k))
	else:
		_relocate()
	s.d["moveNote"] = (ev["benched"] as Array).duplicate()
	s.d["leak"] = int(s.d.get("leak", 0)) + (ev["breaches"] as Array).size()
	if not s.d.has("leakK") or s.d["leakK"] == null:
		s.d["leakK"] = {}
	for b in ev["breaches"]:
		s.d["leakK"][b["k"]] = int(s.d["leakK"].get(b["k"], 0)) + 1
	ev["coreTo"] = s.d["core"]
	s.d["hist"].append({"round": ev["round"], "from": ev["from"], "to": ev["to"], "kills": (ev["kills"] as Array).size(), "core": int(ev["coreFrom"]) - int(ev["coreTo"]), "left": (s.d["corp"] as Array).size()})
	s.d["walls"] = []
	s.d["clay"] = null
	s.d["fwLeft"] = 0
	s.d["auction"] = null
	if s.d.has("asq"):
		s.d["asq"] = []  # SY30 (G3): the bench assists' orders last one round
	if int(s.d["core"]) <= 0:
		s.d["result"] = make_result(s, "lost")
	elif int(s.d["round"]) >= lv.rounds:
		s.d["result"] = make_result(s, "won")
	else:
		s.d["round"] = int(s.d["round"]) + 1
		var it: int = RaidRolls.interest(s, k)
		s.d["bank"] = int(s.d.get("bank", 0)) + maxi(0, int(s.d["credits"]))
		s.d["credits"] = int(s.d["credits"]) + it
		s.d["intTot"] = int(s.d.get("intTot", 0)) + it
		ev["interest"] = it
		s.d["credits"] = int(s.d["credits"]) + lv.income + (1 if bool((s.d.get("kit", {}) as Dictionary).get("fence", false)) else 0)
		s.d["freeRR"] = int(s.d["assets"]["RELAY"]) if (s.d.get("assets", {}) as Dictionary).has("RELAY") else 0
		s.d["rrN"] = 0
		if lv.armory_rule != 0:
			RaidRolls.roll_resupply(s, k)
		else:
			RaidRolls.roll_shop(s, k)
		if int(s.d["round"]) == lv.auction and (lv.armory_rule == 0 or lv.resupply_auction != 0):
			RaidRolls.open_auction(s, k)


## XP needed for the next level after `level` (null at the top).
func next_xp(level: int) -> Variant:
	if level >= 5:
		return null
	return int(lv.get("xp%d" % (level + 1)))


## How far the front is past a site cell on its deepest path (>= 0: reached).
func slot_depth(sl: Dictionary) -> int:
	var cl: RaidGrid.Cell = g.cells[int(sl["cell"])]
	var d: int = -99
	for p in cl.paths:
		d = maxi(d, int(s.d["lf"][p]) - int(cl.idx[p]))
	return d


## What defends a site (a name) or null: an operative within slotHold, a barricade on it, a turret beside it the
## front has not overrun.
func slot_def(sl: Dictionary) -> Variant:
	for o in s.d["ops"]:
		if o.get("spot") != null and g.cheb(int(o["spot"]), int(sl["cell"])) <= lv.slot_hold:
			return o["cs"]
	for d in s.d["dev"]:
		if k.device_has(String(d["k"]), "r_dev_wall") and int(d["cell"]) == int(sl["cell"]) and int(d["hp"]) > 0:
			return "barricade"
	for c in s.d["turrets"]:
		if g.cheb(int(c), int(sl["cell"])) <= 1 and slot_depth(sl) < lv.slot_turret_hold:
			return "turret"
	return null


## The raid result as facts (page mkResult).
static func make_result(st: BRaidState, outcome: String) -> Dictionary:
	var units: int = 0
	for w in st.d["waves"]:
		for x in w:
			if not bool(x.get("cut", false)):
				units += 1
	var killed: int = 0
	for h in st.d["hist"]:
		killed += int(h["kills"])
	return {"outcome": outcome, "units": units, "killed": killed, "leaked": int(st.d.get("leak", 0)), "leakK": (st.d.get("leakK", {}) as Dictionary).duplicate(),
		"kept": FRONT_SCALE - int(st.d["front"]), "front": st.d["front"], "core": st.d["core"], "coreMax": st.lv.core, "rounds": (st.d["hist"] as Array).size(),
		"fight": st.d.get("fight"), "seed": st.d.get("seed"), "doctrine": st.d.get("doctrine")}


## The no-go relocation (page resolveRound): an operative whose cell closed moves to the nearest free legal cell, else it is benched; the lines go to the result.
func _relocate() -> void:
	var lost: Array = []
	for o in s.d["ops"]:
		if o.get("spot") != null and not RaidPlacement.spot_free(s, k, int(o["spot"]), o):
			lost.append(o)
	lost.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["spot"]) < int(b["spot"]) or (int(a["spot"]) == int(b["spot"]) and int(a["id"]) < int(b["id"])))
	for o in lost:
		o["last"] = o["spot"]
		o["spot"] = null
	for o in lost:
		var cand: Array = []
		for c in g.spot_cells:
			if not RaidPlacement.spot_free(s, k, c, o):
				continue
			var taken: bool = false
			for x in s.d["ops"]:
				if x.get("spot") != null and int(x["spot"]) == c:
					taken = true
			for dv in s.d["dev"]:
				if int(dv["cell"]) == c and int(dv["hp"]) > 0 and not k.device_on_road(String(dv["k"])):
					taken = true
			if not taken:
				cand.append(c)
		var last: int = int(o["last"])
		cand.sort_custom(func(a: int, b: int) -> bool:
			var da: int = g.cheb(a, last)
			var db: int = g.cheb(b, last)
			return da < db or (da == db and a < b))
		if not cand.is_empty():
			o["spot"] = cand[0]
			# the page's record line, kept as written so the state compares (S6b); the view maps it to text (S8)
			ev["benched"].append("%s moved %s → %s (the corp took the ground beside %s)" % [o["cs"], RaidLayout.cell_name(last, g.w), RaidLayout.cell_name(int(cand[0]), g.w), RaidLayout.cell_name(last, g.w)])
		else:
			ev["benched"].append("%s benched (no free legal cell near %s)" % [o["cs"], RaidLayout.cell_name(last, g.w)])


## An operative's works reach `cell` within `r` (page anc: from the beacon, and with the dock on from every socket of
## its own docked weapons).
func _reach_from(o: Dictionary, cell: int, r: int) -> bool:
	for c in RaidDock.anchors(s, o):
		if g.cheb(int(c), cell) <= r:
			return true
	return false


## Whom a BEACON device covers (page): the operative's cell within beaconReach; with the dock on, any of its acts'
## cells (the docked weapons that fire).
func _beacon_covers(o: Dictionary, d: Dictionary) -> bool:
	if not RaidDock.on(s):
		return g.cheb(int(o["spot"]), int(d["cell"])) <= lv.beacon_reach + A.g1_relay(d)
	for a in acts:
		if a.get("opId") != null and int(a["opId"]) == int(o["id"]) and a.get("cell") != null and g.cheb(int(a["cell"]), int(d["cell"])) <= lv.beacon_reach + A.g1_relay(d):
			return true
	return false
