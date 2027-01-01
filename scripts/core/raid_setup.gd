class_name RaidSetup
extends RefCounted
## The raid's opening state (prototype `AM.newState`, the core of `makeRaid`; raids PROVISIONAL). Pure: the seed and
## the option record the campaign hands over (fight tier, doctrine, assets, kit, lever overrides, roster, slots, lanes,
## turret sites, layout spec) give one state, the same as the page's, field for field. Order (ENGINE_ORDER C,
## `newState`): levers, assets and the record; the layout spec and the grid; turrets; unit health; doctrine; the waves
## (doctrine rewrite, flankers, the lane plan); the SPAWNER strikes; the roster with its starter and kept weapons and
## the cells it held last raid; signature devices and the FIREWALL barricades; the shops (the only draws of a raid that
## has a roster and a valid doctrine); the round-3 offer when it opens at once.
##
## Not ported: the page's standalone recruit phase (a raid without a roster rolls recruits); the campaign always hands
## the roster over (an empty one for a dormant site raid). The page's record strings (device `src`, `startLog`) are
## kept as the page writes them so the state compares one to one; the view maps them to text (slice S8).

## Emplacement asset kinds (the keys of the page's `assets` record; their effects are the raid rules' ops).
const ASSET_KEYS: Array[String] = ["TURRET", "RELAY", "NODE", "SPAWNER", "CACHE", "FIREWALL"]
## The asset rules newState reads (raid rules `emplacement_ops`).
const R_CREDITS := "r_asset_credits"
const R_BARRICADE := "r_asset_barricade"
const R_REROLL := "r_asset_reroll"
const R_STRIKE := "r_asset_strike"
const R_TURRET := "r_asset_turret"
const R_PEEK := "r_asset_peek"
## The device rule of the barricade a FIREWALL asset adds; the doctrine rule that brings flankers early.
const R_DEV_WALL := "r_dev_wall"
const R_UNIT_FLANK := "r_unit_flank"
const OP_WAVE := "r_wave"
const OP_WAVE_APPEND := "r_wave_append"
## The page's fixed engine numbers: the raid fields at most this many turrets, has 1..3 lanes on a generated layout,
## and sends a round's units down its main lane with this chance.
const TURRET_MAX: int = 4
const LANES_MAX: int = 3
const MAIN_LANE_P: float = 0.6
## Lane plan hash salts (page lanePlan): the main-lane draw, a flanker's lane, a scattered unit's lane.
const SALT_MAIN: int = 9001
const SALT_FLANK: int = 100
const SALT_SCATTER: int = 500
const FLANKER := "F"
const DEFAULT_FIGHT := "medium"
const DEFAULT_DOCTRINE := "STANDARD"
const PHASE_PLAN := "plan"
const PHASE_RECRUIT := "recruit"
const SRC_FIREWALL := "FIREWALL asset"
const SRC_SIGNATURE := "%s's signature device"


## The opening state of a raid with seed `seed` and option record `opt` (the page's `opt` keys).
static func new_state(seed: int, opt: Dictionary, k: RaidContent) -> BRaidState:
	opt = BRaidState.normalize(opt.duplicate(true))
	seed = maxi(1, seed)
	var s := BRaidState.new()
	s.lv = k.cfg.duplicate()
	BRaidState.apply_levers(s.lv, opt.get("lv", {}))
	var lv: BRaidConfigData = s.lv
	var fight: String = String(opt.get("fight", ""))
	if not k.levels.has(fight):
		fight = DEFAULT_FIGHT
	var assets: Dictionary = {}
	for a in ASSET_KEYS:
		assets[a] = 0
	var oa: Dictionary = opt.get("assets", {}) if opt.get("assets") is Dictionary else {}
	for a in oa:
		assets[a] = int(oa[a])
	var lanes: int = int(opt.get("lanes", 0)) if opt.get("lanes") != null else 0
	if lanes == 0:
		lanes = 1
	lanes = maxi(1, mini(LANES_MAX, lanes))
	var raid_no: int = int(opt.get("raidNo", 1)) if opt.get("raidNo") != null else 1
	if raid_no == 0:
		raid_no = 1
	var d: Dictionary = {
		"seed": seed, "fight": fight, "assets": assets, "kit": (opt.get("kit", {}) as Dictionary).duplicate(true) if opt.get("kit") is Dictionary else {},
		"ban": (opt.get("ban", []) as Array).duplicate() if opt.get("ban") is Array else [],
		"noTraits": bool(opt.get("noTraits", false)), "noSyn": bool(opt.get("noSyn", false)),
		"tOnly": opt.get("tOnly") if opt.get("tOnly") is Array else null,
		"rng": ProtoRng.raid_round_state_seed(seed), "round": 1, "front": 0, "core": lv.core,
		"credits": lv.start + _asset_n(k, R_CREDITS, lv) * int(assets.get(_asset_of(k, R_CREDITS), 0)),
		"uid": 1, "oid": 1, "wid": 1, "corp": [], "ops": [], "wpns": [], "walls": [], "dev": [], "dinv": [], "dshop": [],
		"did": 1, "clay": null, "fwLeft": 0, "freeRR": int(assets.get(_asset_of(k, R_REROLL), 0)) * _asset_n(k, R_REROLL, lv),
		"turrets": [], "shop": [], "hist": [], "result": null, "phase": PHASE_RECRUIT, "recruits": [], "auction": null,
		"doctrine": DEFAULT_DOCTRINE, "waves": [], "raidNo": raid_no, "lanes": lanes, "lf": [], "mid": 1, "minv": [],
		"mshop": [], "rrN": 0, "trained": 0, "fort": 0,
	}
	s.d = d
	var gs: Dictionary = {"seed": seed, "np": lanes, "names": [], "sites": []}
	var ogs: Variant = opt.get("gspec")
	if ogs is Dictionary:
		for key in ogs:
			gs[key] = (ogs as Dictionary)[key]
	d["gspec"] = gs
	if gs.get("layout") != null:
		s.build_grid(k)
		lanes = s.grid.np
		d["lanes"] = lanes
	var lf: Array = []
	lf.resize(lanes)
	lf.fill(0)
	d["lf"] = lf
	gs["np"] = lanes
	var slots: Array = []
	for x in opt.get("slots", []):
		slots.append((x as Dictionary).duplicate(true))
	d["slots"] = slots
	d["contested"] = {}
	if int(gs.get("seed", 0)) == 0:
		gs["seed"] = seed
	s.build_grid(k)
	d["turrets"] = _turrets(s, k, opt.get("turretSites", []), assets)
	var lvl: BRaidLevelData = k.levels[fight]
	d["hpPct"] = lvl.hp if lvl.hp != 0 else 100
	var doc: String = String(opt.get("doctrine", ""))
	if not k.doctrines.has(doc):
		var order: Array = Array(k.raid_rules().doctrine_order)
		doc = order[floori(RaidRolls.rnd(s) * order.size())]
	d["doctrine"] = doc
	var flank: Dictionary = flank_rule(k, doc, raid_no, lv)
	var waves: Array = []
	for r in lv.rounds:
		var base: String = lvl.waves[mini(r, lvl.waves.size() - 1)]
		var ks: String = doctrine_wave(base, k.doctrines[doc])
		if r + 1 >= int(flank["from"]):
			ks += FLANKER.repeat(int(flank["n"]))
		var letters: Array = []
		for ch in ks:
			letters.append(ch)
		var pl: Array = lane_plan(seed, r + 1, lanes, letters)
		var w: Array = []
		for i in letters.size():
			w.append({"k": letters[i], "cut": false, "lane": pl[i]})
		waves.append(w)
	d["waves"] = waves
	d["flankFrom"] = flank["from"]
	strike(waves, int(assets.get(_asset_of(k, R_STRIKE), 0)) * _asset_n(k, R_STRIKE, lv), k.raid_rules().strike_rank)
	d["why"] = String(opt.get("why", "")) if opt.get("why") != null else ""
	d["startLog"] = []
	var roster: Array = opt.get("roster", []) if opt.get("roster") is Array else []
	if not roster.is_empty() or bool(opt.get("emptyRoster", false)):
		_roster(s, k, roster)
	if d["phase"] == PHASE_PLAN:
		_devices(s, k, assets)
	RaidRolls.roll_shop(s, k)
	if lv.auction == 1:
		RaidRolls.open_auction(s, k)
	return s


## The page's doctrineWave: each letter of `wave` is rewritten by the first `r_wave` op of the doctrine whose letter
## and index (i % every == at) match; `r_wave_append` letters go at the end.
static func doctrine_wave(wave: String, doc: BDoctrineData) -> String:
	var ops: Array = RaidContent.ops_of(doc, "base")
	var out: String = ""
	for i in wave.length():
		var c: String = wave[i]
		var to: String = c
		for op in ops:
			if String(op.get("op", "")) != OP_WAVE or String(op["from"]) != c:
				continue
			if i % int(op["every"]) == int(op["at"]):
				to = String(op["to"])
				break
		out += to
	for op in ops:
		if String(op.get("op", "")) == OP_WAVE_APPEND:
			out += String(op["to"])
	return out


## When flankers join and how many: a doctrine carrying the flank rule brings flankNDoc from round flankFromDoc;
## otherwise flankN from flankFrom1 in the first raid, flankFrom later.
static func flank_rule(k: RaidContent, doc: String, raid_no: int, lv: BRaidConfigData) -> Dictionary:
	for op in RaidContent.ops_of(k.doctrines.get(doc), "base"):
		if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == R_UNIT_FLANK:
			return {"from": lv.flank_from_doc, "n": lv.flank_ndoc}
	return {"from": lv.flank_from1 if raid_no == 1 else lv.flank_from, "n": lv.flank_n}


## The corp's seeded, stateless split of a round's wave across lanes (page lanePlan): a main lane for the round
## (MAIN_LANE_P of the units), the rest scattered; a flanker takes any lane. Lanes are 1-based.
static func lane_plan(seed: int, round: int, lanes: int, ks: Array) -> Array:
	var out: Array = []
	if lanes < 2:
		for _x in ks:
			out.append(1)
		return out
	var main: int = 1 + floori(_h(seed, round, SALT_MAIN) * lanes)
	for i in ks.size():
		if String(ks[i]) == FLANKER:
			out.append(1 + floori(_h(seed, round, i + SALT_FLANK) * lanes))
		elif _h(seed, round, i) < MAIN_LANE_P:
			out.append(main)
		else:
			out.append(1 + floori(_h(seed, round, i + SALT_SCATTER) * lanes))
	return out


## SPAWNER: `n` times, the toughest unit (strike rank) of the biggest wave (the later one on a tie) is struck.
static func strike(waves: Array, n: int, rank: Dictionary) -> void:
	for _i in n:
		var b: int = -1
		var bn: int = 0
		for r in waves.size():
			var cnt: int = 0
			for x in waves[r]:
				if not bool(x["cut"]):
					cnt += 1
			if cnt > 0 and cnt >= bn:
				bn = cnt
				b = r
		if b < 0:
			break
		var w: Array = waves[b]
		var jb: int = -1
		for j in w.size():
			if bool(w[j]["cut"]):
				continue
			if jb < 0 or (rank.has(w[j]["k"]) and rank.has(w[jb]["k"]) and int(rank[w[j]["k"]]) > int(rank[w[jb]["k"]])):
				jb = j
		if jb >= 0:
			w[jb]["cut"] = true


## The last round whose incoming wave the plan shows (page incoming view): the next round, one more per NODE asset
## (rule r_asset_peek), never past the last round.
## SY29 (G2 EARLY WARNING, page `wavePre`): `extra` rounds further ahead (BCampaignRaid.wave_pre; the raid engine never reads it).
static func peek_last_round(s: BRaidState, k: RaidContent, extra: int = 0) -> int:
	var nodes: int = int((s.d.get("assets", {}) as Dictionary).get(_asset_of(k, R_PEEK), 0)) * _asset_n(k, R_PEEK, s.lv)
	return mini(s.lv.rounds, int(s.d["round"]) + 1 + nodes + extra)


static func _turrets(s: BRaidState, k: RaidContent, sites: Array, assets: Dictionary) -> Array:
	var out: Array = []
	var all: Array = sites.duplicate()
	all.append_array(Array(s.grid.turret_cells))
	for c in all:
		if not out.has(int(c)):
			out.append(int(c))
	var n: int = mini(TURRET_MAX, int(assets.get(_asset_of(k, R_TURRET), 0)))
	return out.slice(0, n)


static func _roster(s: BRaidState, k: RaidContent, roster: Array) -> void:
	var d: Dictionary = s.d
	for r in roster:
		var o: Dictionary = (r as Dictionary).duplicate(true)
		o["id"] = int(d["oid"])
		d["oid"] = int(d["oid"]) + 1
		o["spot"] = null
		o["last"] = null
		(d["ops"] as Array).append(o)
	var A := RaidActs.make(s, k)
	for o in d["ops"]:
		# v43 weapon locker: what the operative held at the end of its last raid is equipped first (entries with lk; eq 0
		# = a spare, added after the starters, in the inventory).
		for e in o.get("keep", []):
			if e.get("lk") and not _spare(e):
				var wl: Dictionary = {"id": int(d["wid"]), "k": e["k"], "st": e["st"], "mod": _mod_of(e),
					"hold": o["id"] if A.held(o).size() < A.slots(o) else null, "lk": o["id"]}
				d["wid"] = int(d["wid"]) + 1
				(d["wpns"] as Array).append(wl)
				(d["startLog"] as Array).append("%s locker: %s%s." % [o["cs"], (k.weapons[String(e["k"])] as BWeaponData).display_name, RaidActs._stars(int(e["st"]))])
		var sst: Array = o.get("sst", []) if o.get("sst") is Array else []
		var smod: Array = o.get("smod", []) if o.get("smod") is Array else []
		var starters: Array = o.get("starters", []) if o.get("starters") is Array else []
		for i in starters.size():
			var st: int = int(sst[i]) if i < sst.size() and sst[i] != null and int(sst[i]) != 0 else 1
			var w: Dictionary = {"id": int(d["wid"]), "k": starters[i], "st": maxi(1, mini(s.lv.star_max, st)),
				"mod": smod[i] if i < smod.size() and smod[i] != null and String(smod[i]) != "" else null,
				"hold": o["id"] if A.held(o).size() < A.slots(o) else null, "own": o["id"]}
			d["wid"] = int(d["wid"]) + 1
			(d["wpns"] as Array).append(w)
		for e in o.get("keep", []):
			if e.get("lk"):
				if _spare(e):
					var wsp: Dictionary = {"id": int(d["wid"]), "k": e["k"], "st": e["st"], "mod": _mod_of(e), "hold": null, "lk": o["id"]}
					d["wid"] = int(d["wid"]) + 1
					(d["wpns"] as Array).append(wsp)
					(d["startLog"] as Array).append("%s locker spare: %s%s (in the inventory)." % [o["cs"], (k.weapons[String(e["k"])] as BWeaponData).display_name, RaidActs._stars(int(e["st"]))])
				continue
			var w2: Dictionary = {"id": int(d["wid"]), "k": e["k"], "st": e["st"], "hold": o["id"] if A.held(o).size() < A.slots(o) else null}
			d["wid"] = int(d["wid"]) + 1
			(d["wpns"] as Array).append(w2)
			(d["startLog"] as Array).append("%s kept %s%s." % [o["cs"], (k.weapons[String(e["k"])] as BWeaponData).display_name, RaidActs._stars(int(e["st"]))])
	for o in d["ops"]:
		var hm: Variant = o.get("home")
		if hm == null:
			continue
		var taken: bool = false
		for x in d["ops"]:
			if x != o and x.get("spot") != null and int(x["spot"]) == int(hm):
				taken = true
		if RaidPlacement.spot_free(s, k, int(hm), o) and not taken:
			o["spot"] = int(hm)
			(d["startLog"] as Array).append("%s returns to %s (the cell %s held at the end of the last raid; move %s if the layout calls for it)." % [o["cs"], RaidLayout.cell_name(int(hm), s.grid.w), o["cs"], o["cs"]])
	RaidPlacement.normalize(s, k)
	d["phase"] = PHASE_PLAN


## Page `x.mod || null`: a weapon's mod id, or null for none.
static func _mod_of(e: Dictionary) -> Variant:
	return e["mod"] if e.get("mod") != null and String(e["mod"]) != "" else null


## v43: a locker entry kept unequipped (page `e.eq === 0`; an entry without eq counts as equipped).
static func _spare(e: Dictionary) -> bool:
	return e.get("eq") != null and int(e["eq"]) == 0


## Signature devices of each operative's class (sigDevices each) and one barricade per FIREWALL asset.
static func _devices(s: BRaidState, k: RaidContent, assets: Dictionary) -> void:
	var order: Array = Array(k.raid_rules().device_order)
	for o in s.d["ops"]:
		var sig: String = ""
		for dk in order:
			if (k.devices[dk] as BDeviceData).signature_for_classes.has(String(o["cls"])):
				sig = dk
				break
		if sig == "":
			continue
		for _i in s.lv.sig_devices:
			_add_dev(s, sig, SRC_SIGNATURE % String(o["cs"]))
	var bar: String = ""
	for dk in order:
		if k.device_has(dk, R_DEV_WALL):
			bar = dk
			break
	for _i in int(assets.get(_asset_of(k, R_BARRICADE), 0)):
		_add_dev(s, bar, SRC_FIREWALL)


static func _add_dev(s: BRaidState, dk: String, src: String) -> void:
	(s.d["dinv"] as Array).append({"id": int(s.d["did"]), "k": dk, "src": src})
	s.d["did"] = int(s.d["did"]) + 1


## The asset kind whose emplacement (asset) ops carry rule `rule`.
static func _asset_of(k: RaidContent, rule: String) -> String:
	var eo: Dictionary = k.raid_rules().emplacement_ops
	for a in ASSET_KEYS:
		for op in (eo.get(a, {}) as Dictionary).get("asset", []):
			if String(op.get("rule", "")) == rule:
				return a
	return ""


## The amount of an asset rule per asset (a literal or a lever); the count rules (barricade, strike, reroll, peek)
## read 1 per asset whatever their amount names (r_asset_barricade's amount is the barricade's hp lever).
static func _asset_n(k: RaidContent, rule: String, lv: BRaidConfigData) -> int:
	if rule != R_CREDITS:
		return 1
	var eo: Dictionary = k.raid_rules().emplacement_ops
	for a in ASSET_KEYS:
		for op in (eo.get(a, {}) as Dictionary).get("asset", []):
			if String(op.get("rule", "")) == rule:
				var n: Variant = op.get("n", 1)
				return k.lever(lv, String(n["lv"])) if n is Dictionary else int(n)
	return 0


## The page's lanePlan hash, a float in [0, 1).
static func _h(a: int, b: int, c: int) -> float:
	var t: int = ProtoNum.imul(a ^ ProtoNum.to_int32(0x9E3779B1), ProtoNum.to_int32(0x85EBCA6B)) \
		^ ProtoNum.imul(b + 0x27D4EB2F, ProtoNum.to_int32(0xC2B2AE35)) \
		^ ProtoNum.imul(c + 0x165667B1, ProtoNum.to_int32(0x9E3779B1))
	t = ProtoNum.to_int32(t)
	t = ProtoNum.to_int32(t ^ (ProtoNum.to_uint32(t) >> 15))
	t = ProtoNum.imul(t, 0x2C1B3A55)
	t = ProtoNum.to_int32(t ^ (ProtoNum.to_uint32(t) >> 13))
	return float(ProtoNum.to_uint32(t)) / ProtoNum.TWO32
