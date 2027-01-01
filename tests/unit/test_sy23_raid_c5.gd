extends GutTest
## SY23 (prototype C5, page v65-1, master levers dmgTypeRule / shieldRule / behaviorRule, raid levers rDmgType / rShield / rBehavior): the
## damage pipeline (adds, TYPE, ARMOR, carry, SHIELD, hp), the shield pool, STEALTH reveal, SLOW, SWARM bodies, the C5 mix sets and the
## carry of a pool between stops. Every rule is behind its lever (0 = SY22 exactly). Nothing draws from a stream. Parity of the whole
## pipeline is test_pv1_golden_parity (the re-recorded raid goldens at levers 1) and test_raid_golden (the legacy set at levers 0).

const FIX := "res://tests/fixtures/b_raid_v51/raids.json"

var K: RaidContent = null
var _start: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	_start = (raids[0] as Dictionary)["start"]


## A raid state of the first golden raid with the three raid levers set and an empty field: `waves` replaces the wave of the round.
func _state(levers: Array, wave: Array) -> BRaidState:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.r_dmg_type = levers[0]
	s.lv.r_shield = levers[1]
	s.lv.r_behavior = levers[2]
	s.d["corp"] = []
	s.d["waves"][int(s.d["round"]) - 1] = wave
	for o in s.d["ops"]:
		o["spot"] = null
	return s


## A resolver ready for direct calls to its hit pipeline on state `s`.
func _resolver(s: BRaidState) -> RaidRoundResolver:
	var r := RaidRoundResolver.new()
	r.s = s
	r.k = K
	r.g = s.grid
	r.lv = s.lv
	r.A = RaidActs.make(s, K)
	r.CH = false
	r.ev = {"kills": [], "chains": {}}
	r.F = []
	r.DV = []
	return r


func _unit(key: String, hp: int = 50, sh: int = 0) -> Dictionary:
	var u: Dictionary = {"id": 1, "k": key, "hp": hp, "pos": 0, "lane": 1, "dead": false, "on": true, "hurt": false, "jam": false, "slow": 0, "bt": 0,
		"shred": 0, "exp": false, "hits": {}, "jt": 0, "enter": 1}
	if sh > 0:
		u["sh"] = sh
		u["shMax"] = sh
	return u


func _act(dt: Variant, tags: Array = [], extra: Dictionary = {}) -> Dictionary:
	var a: Dictionary = {"label": "T", "cell": null, "syn": []}
	if dt != null:
		a["dt"] = dt
		a["dtg"] = tags
	a.merge(extra, true)
	return a


# --- TYPE step ----------------------------------------------------------------------------------------------

func test_type_step_strong_weak_and_floor() -> void:
	var r: RaidRoundResolver = _resolver(_state([1, 0, 0], []))
	var T: Dictionary = _unit("T")  # INFANTRY, no armor
	var H: Dictionary = _unit("H")  # INFANTRY, armor 1
	var Bk: Dictionary = _unit("B")  # VEHICLE, speed 2
	var D: Dictionary = _unit("D")  # ROBOT
	var strong: int = r.lv.dt_strong_pct
	var weak: int = r.lv.dt_weak_pct
	assert_eq(r._dt_adj("KINETIC", T, 3), 3 + floori(3.0 * (strong - 100) / 100.0), "KINETIC +50% on an unarmored infantry unit, rounded down")
	assert_eq(r._dt_adj("KINETIC", T, 3), 4, "3 + floor(1.5) = 4 at the shipped numbers")
	assert_eq(r._dt_adj("KINETIC", H, 3), 3, "KINETIC: an armored infantry unit takes it plain (armor cuts it later)")
	assert_eq(r._dt_adj("ENERGY", T, 5), 5, "ENERGY has no percent step")
	assert_eq(r._dt_adj("BURN", T, 4), 6, "BURN strong vs infantry")
	assert_eq(r._dt_adj("BURN", D, 4), 4 - floori(4.0 * (100 - weak) / 100.0), "BURN weak vs a robot")
	assert_eq(r._dt_adj("BURN", D, 1), 1, "a weak hit never drops below 1")
	assert_eq(r._dt_adj("CRYO", Bk, 4), 6, "CRYO strong vs a fast unit")
	assert_eq(r._dt_adj("CRYO", _unit("W"), 4), 2, "CRYO weak vs a vehicle")
	assert_eq(r._dt_adj("SONIC", _unit("S"), 4), 6, "SONIC strong vs a ranged unit")
	assert_eq(r._dt_adj("SONIC", H, 4), 2, "SONIC weak vs armor")
	assert_eq(r._dt_adj("VIRUS", D, 4), 6, "VIRUS strong vs a robot")
	assert_eq(r._dt_adj("VIRUS", T, 4), 2, "VIRUS weak vs infantry")
	assert_eq(r._dt_adj(null, T, 4), 4, "no type: unchanged")
	assert_eq(r._dt_adj("KINETIC", T, 0), 0, "a zero hit stays zero")


func test_pipeline_order_type_then_armor() -> void:
	var s: BRaidState = _state([1, 0, 0], [])
	var r: RaidRoundResolver = _resolver(s)
	var H: Dictionary = _unit("H")
	var T: Dictionary = _unit("T")
	# KINETIC on an unarmored infantry unit: 3 -> 4 (type); on the armor 1 heavy: 3 stays 3, then armor -1 = 2
	assert_eq(r._dmg_of(_act("KINETIC"), T, 3, true, false, null, null), 4)
	assert_eq(r._dmg_of(_act("KINETIC"), H, 3, true, false, null, null), 2)
	# ENERGY and the AP flag ignore armor; BURN strong on the heavy: 3 -> 4 then armor -1 = 3
	assert_eq(r._dmg_of(_act("ENERGY"), H, 3, true, false, null, null), 3, "ENERGY ignores armor")
	assert_eq(r._dmg_of(_act("KINETIC", [], {"ap": true}), H, 3, true, false, null, null), 3, "AP ignores armor")
	assert_eq(r._dmg_of(_act("BURN"), H, 3, true, false, null, null), 3, "type step before armor: 4 - 1")
	# dtApPct below 100: an AP hit ignores only that percent of the armor
	s.lv.dt_ap_pct = 50
	assert_eq(r._dmg_of(_act("KINETIC", [], {"ap": true}), H, 3, true, false, null, null), 2, "AP at 50 percent: ceil(1 x 50 / 100) = 1 of armor still cuts")


func test_pipeline_lever_zero_is_the_old_formula() -> void:
	var r: RaidRoundResolver = _resolver(_state([0, 0, 0], []))
	var H: Dictionary = _unit("H")
	assert_eq(r._dmg_of(_act("KINETIC"), _unit("T"), 3, true, false, null, null), 3, "rDmgType 0: no type step")
	assert_eq(r._dmg_of(_act("ENERGY"), H, 3, true, false, null, null), 2, "rDmgType 0: ENERGY does not ignore armor")
	assert_eq(r._dmg_of(_act("KINETIC", [], {"ap": true}), H, 3, true, false, null, null), 3, "the AP flag always ignored armor")


# --- SHIELD step --------------------------------------------------------------------------------------------

func test_shield_pool_absorbs_before_hp() -> void:
	var s: BRaidState = _state([1, 1, 0], [])
	var r: RaidRoundResolver = _resolver(s)
	var u: Dictionary = _unit("A", 10, 5)
	r.U = [u]
	r.ost = {}
	assert_false(r._hit(_act("KINETIC"), u, 3, 1, null, ""), "a pool takes a whole hit")
	assert_eq([u["sh"], u["hp"], u["hurt"]], [2, 10, false], "pool 5 - 3, hp untouched, not hurt")
	r._hit(_act("KINETIC"), u, 4, 1, null, "")
	assert_eq([u["sh"], u["hp"], u["hurt"]], [0, 8, true], "the 2 points left absorb 2 of 4, the other 2 hit hp")
	r._hit(_act("KINETIC"), u, 2, 1, null, "")
	assert_eq(u["hp"], 6, "an empty pool absorbs nothing")


func test_shield_energy_pierce_sonic_disrupt() -> void:
	var s: BRaidState = _state([1, 1, 0], [])
	var r: RaidRoundResolver = _resolver(s)
	r.ost = {}
	var u: Dictionary = _unit("A", 10, 5)
	r.U = [u]
	r._hit(_act("ENERGY", ["AP"]), u, 2, 1, null, "")
	assert_eq([u["sh"], u["hp"]], [1, 10], "ENERGY: 2 damage is absorbed with 4 pool points (shEnergyMul 2)")
	r._hit(_act("ENERGY", ["AP"]), u, 2, 1, null, "")
	assert_eq([u["sh"], u["hp"]], [0, 9], "ceil(1 / 2) = 1 damage absorbed, the other 1 lands")
	var p: Dictionary = _unit("A", 10, 5)
	r.U = [p]
	r._hit(_act("KINETIC", ["PIERCE"]), p, 3, 1, null, "")
	assert_eq([p["sh"], p["hp"]], [5, 7], "PIERCE passes the pool")
	r._hit(_act("SONIC"), p, 3, 1, null, "")
	assert_eq([p["sh"], p["hp"]], [0, 4], "SONIC empties the pool and the whole hit lands")
	var q: Dictionary = _unit("A", 10, 5)
	r.U = [q]
	r._hit(_act("KINETIC", ["DISRUPT"]), q, 3, 1, null, "")
	assert_eq([q["sh"], q["hp"]], [0, 7], "DISRUPT empties the pool and the whole hit lands")
	assert_true(bool(q["jam"]), "the Aegis Walker (ROBOT) is jammed by DISRUPT")


func test_shield_off_when_lever_is_zero() -> void:
	var s: BRaidState = _state([1, 0, 0], [])
	var r: RaidRoundResolver = _resolver(s)
	r.ost = {}
	var u: Dictionary = _unit("A", 10, 5)
	r.U = [u]
	r._hit(_act("KINETIC"), u, 3, 1, null, "")
	assert_eq([u["sh"], u["hp"]], [5, 7], "shieldRule 0: the pool is ignored")


func _body(key: String) -> String:
	return (K.enemies[key] as BEnemyData).body


# --- STEALTH, SLOW, SWARM -----------------------------------------------------------------------------------

func test_stealth_hidden_until_revealed() -> void:
	var s: BRaidState = _state([0, 0, 1], [])
	var r: RaidRoundResolver = _resolver(s)
	var z: Dictionary = _unit("Z")
	r.U = [z]
	r.ost = {}
	var a: Dictionary = {"cell": z.get("pos"), "rng": 99, "label": "x", "syn": []}
	a["cell"] = r._uc(z)
	assert_true(r._hid(z), "a STEALTH unit starts hidden")
	assert_false(r._in_r(a, z), "no weapon or jam picks a hidden unit")
	r._hit(_act(null), z, 1, 1, null, "")
	assert_true(bool(z["rev"]), "any hit reveals it")
	assert_false(r._hid(z))
	assert_true(r._in_r(a, z))
	var s0: BRaidState = _state([0, 0, 0], [])
	var r0: RaidRoundResolver = _resolver(s0)
	assert_false(r0._hid(_unit("Z")), "behaviorRule 0: nothing is hidden")


func test_stealth_reveal_by_operative_beacon_and_spotter() -> void:
	var s: BRaidState = _state([0, 0, 1], [])
	var r: RaidRoundResolver = _resolver(s)
	var z: Dictionary = _unit("Z")
	var cu: int = r._uc(z)
	r.U = [z]
	var near: int = cu  # an operative on the unit's own cell
	r.F = [{"id": 1, "spot": near, "traits": []}]
	r._reveal_phase()
	assert_true(bool(z.get("rev", false)), "an operative within stealthR cells reveals it")
	# a far operative does not (stealthR 3, no SPOTTER)
	var far: int = -1
	for c in s.grid.cells.size():
		if s.grid.cheb(c, cu) > s.lv.stealth_r + s.lv.stealth_spot:
			far = c
			break
	assert_gt(far, -1, "the grid has a cell out of reach")
	var z2: Dictionary = _unit("Z")
	r.U = [z2]
	r.F = [{"id": 1, "spot": far, "traits": []}]
	r._reveal_phase()
	assert_false(bool(z2.get("rev", false)), "a far operative does not")
	# a live beacon within beaconReach reveals it
	var bk: String = ""
	for dk in K.devices:
		if K.device_has(String(dk), "r_dev_beacon"):
			bk = String(dk)
	r.F = []
	r.DV = [{"id": 9, "k": bk, "cell": cu, "hp": 3}]
	r._reveal_phase()
	assert_true(bool(z2.get("rev", false)), "a live BEACON device reveals it")
	var z3: Dictionary = _unit("Z")
	r.U = [z3]
	r.DV = [{"id": 9, "k": bk, "cell": cu, "hp": 0}]
	r._reveal_phase()
	assert_false(bool(z3.get("rev", false)), "a destroyed beacon does not")


func _run_round(levers: Array, key: String) -> RaidRoundResolver:
	var s: BRaidState = _state(levers, [{"k": key, "lane": 1}])
	var r := RaidRoundResolver.new()
	var ev: Variant = r.run(s, K)
	assert_not_null(ev, "the round runs")
	return r


func test_swarm_brings_a_pack_of_bodies() -> void:
	var on: RaidRoundResolver = _run_round([0, 0, 1], "N")
	var bodies: Array = on.U.filter(func(u: Dictionary) -> bool: return String(u["k"]) == "N")
	assert_eq(bodies.size(), on.lv.swarm_pack, "behaviorRule 1: swarmPack bodies for one wave entry")
	var ids: Array = bodies.map(func(u: Dictionary) -> int: return int(u["id"]))
	assert_eq(ids[1], ids[0] + 1, "own ids, in order")
	assert_eq(ids[2], ids[0] + 2)
	var off: RaidRoundResolver = _run_round([1, 1, 0], "N")
	assert_eq(off.U.filter(func(u: Dictionary) -> bool: return String(u["k"]) == "N").size(), 1, "behaviorRule 0: one body")


func test_slow_moves_every_second_step() -> void:
	var off: RaidRoundResolver = _run_round([0, 0, 0], "K")
	var on: RaidRoundResolver = _run_round([0, 0, 1], "K")
	var u0: Dictionary = off.U[0]
	var u1: Dictionary = on.U[0]
	var m0: int = int(u0["pos"]) - int(u0["start"])
	var m1: int = int(u1["pos"]) - int(u1["start"])
	assert_gt(m0, 1, "the crawler walks at lever 0")
	assert_eq(m1, m0 / on.lv.slow_every, "behaviorRule 1: it moves on every slowEvery-th step only")


func test_reveal_resets_each_round() -> void:
	var on: RaidRoundResolver = _run_round([0, 0, 1], "Z")
	for u in on.U:
		assert_true(u.has("rev") and u.has("sp"), "a round starts the behavior state: rev and sp")


# --- C5 mix sets and the carry ------------------------------------------------------------------------------

func test_c5_mix_sets_one_for_one() -> void:
	assert_eq(K.mix_sets_c5.size(), 3, "Heat tiers 50, 75 and 100 have C5 sets")
	var n: int = 0
	for tier in K.mix_sets_c5:
		for si in K.mix_sets_c5[tier]:
			n += 1
			var base: Array = K.mix_sets[tier][si]
			var c5: Array = K.mix_sets_c5[tier][si]
			assert_eq(c5.size(), base.size(), "same length: same wave size")
			var diff: int = 0
			for i in base.size():
				if base[i] != c5[i]:
					diff += 1
					assert_true(["A", "Z", "K", "N"].has(String(c5[i])), "the swap is a new unit")
			assert_eq(diff, 1, "exactly one unit is replaced (%s/%s)" % [tier, si])
	assert_eq(n, 8)


func test_mix_apply_reads_the_c5_set_behind_the_lever() -> void:
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres").duplicate()
	cc.mix_rule = 1
	var tier: int = 50
	var si: int = int(K.mix_sets_c5[tier].keys()[0])
	var n: int = K.mix_sets[tier].size()
	# a raid seed whose (seed >>> 4) % n is si
	var seed_v: int = si << 4
	var heat: int = cc.heat_raid2
	var s0: BRaidState = _state([0, 0, 0], [{"k": "T", "lane": 1}, {"k": "T", "lane": 1}, {"k": "T", "lane": 1}])
	s0.d["waves"] = [[{"k": "T", "lane": 1}, {"k": "T", "lane": 1}, {"k": "T", "lane": 1}]]
	cc.behavior_rule = 0
	RaidSiteBuilder.mix_apply(s0, K, seed_v, heat, cc)
	var base: Array = K.mix_sets[tier][si % n]
	assert_eq(s0.d["waves"][0][0]["k"], base[0], "behaviorRule 0: the base set")
	var s1: BRaidState = _state([0, 0, 0], [])
	s1.d["waves"] = [[{"k": "T", "lane": 1}, {"k": "T", "lane": 1}, {"k": "T", "lane": 1}]]
	cc.behavior_rule = 1
	RaidSiteBuilder.mix_apply(s1, K, seed_v, heat, cc)
	var c5: Array = K.mix_sets_c5[tier][si]
	assert_eq(s1.d["waves"][0][0]["k"], c5[0], "behaviorRule 1: the C5 set")
	assert_eq(s1.d["waves"][0][1]["k"], c5[1 % c5.size()])


func test_carry_refills_the_pool_at_the_next_stop() -> void:
	var s: BRaidState = _state([0, 1, 0], [])
	var carry: Dictionary = {"units": [{"k": "A", "hp": 4, "lane": 1}, {"k": "T", "hp": 4, "lane": 1}], "waves": [[]], "rounds": 3, "from": "x"}
	RaidRoute.apply_carry(s, carry, 100, 100, K)
	var a: Dictionary = (s.d["corp"] as Array)[0]
	assert_eq(int(a["sh"]), RaidRoundResolver.shield_of(s, K, "A"), "a unit with a pool enters the next stop with it full")
	assert_eq(int(a["shMax"]), int(a["sh"]))
	assert_false(((s.d["corp"] as Array)[1] as Dictionary).has("sh"), "a unit without one carries none")
	var s0: BRaidState = _state([0, 0, 0], [])
	RaidRoute.apply_carry(s0, carry, 100, 100, K)
	assert_false(((s0.d["corp"] as Array)[0] as Dictionary).has("sh"), "rShield 0: no pool")


func test_shield_value_scales_with_the_raid_hp() -> void:
	var s: BRaidState = _state([0, 1, 0], [])
	s.d["hpPct"] = 100
	assert_eq(RaidRoundResolver.shield_of(s, K, "A"), s.lv.sh_a)
	s.d["hpPct"] = 200
	assert_eq(RaidRoundResolver.shield_of(s, K, "A"), s.lv.sh_a * 2, "shA x hpPct")
	assert_eq(RaidRoundResolver.shield_of(s, K, "T"), 0, "a unit without a pool")


# --- preview == result with the new units ---------------------------------------------------------------------

func test_forecast_equals_the_round_with_new_units() -> void:
	var s: BRaidState = _state([1, 1, 1], [{"k": "A", "lane": 1}, {"k": "Z", "lane": 1}, {"k": "K", "lane": 1}, {"k": "N", "lane": 1}])
	var fc: Variant = RaidRoundResolver.forecast(s, K)
	var real: Variant = RaidRoundResolver.resolve(s, K)
	assert_not_null(fc)
	assert_eq(JSON.stringify(RaidDigest.of(s, K, real)), JSON.stringify(RaidDigest.of(s, K, fc)), "the forecast is the real round")
	var again: BRaidState = _state([1, 1, 1], [{"k": "A", "lane": 1}, {"k": "Z", "lane": 1}, {"k": "K", "lane": 1}, {"k": "N", "lane": 1}])
	RaidRoundResolver.resolve(again, K)
	assert_eq(JSON.stringify(RaidDigest.of(again, K, null)), JSON.stringify(RaidDigest.of(s, K, null)), "a seeded replay matches")
