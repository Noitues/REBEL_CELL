extends GutTest
## SY33 (prototype C6b, page v73-1, master lever weaponC6b -> raid lever rWeapon6b): the Micro-Missile Pod (SPLIT: one salvo, a different unit
## each, nearest first) and the Strike Marker (DELAYED: a charge on the cell the scout says holds the most corp hp, the strike lands
## beaconDelay ticks later, carried across a round end and a save). Ports the checks of c6b_fixture.js. The lever gates what is OFFERED;
## the effects ride on the weapon row. Nothing draws from a stream. Whole-round parity is test_pv1_golden_parity (goldens pin weaponC6b 0).

const FIX := "res://tests/fixtures/b_raid_v51/raids.json"
const SPOT_IDX: int = 3

var K: RaidContent = null
var _start: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	_start = (raids[0] as Dictionary)["start"]


func _state(w6b: int, wave: Array) -> BRaidState:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.r_weapon6b = w6b
	s.lv.r_dmg_type = 0
	s.lv.r_shield = 0
	s.lv.r_behavior = 0
	s.d["corp"] = []
	s.d["waves"][int(s.d["round"]) - 1] = wave
	s.d["wpns"] = []
	for o in s.d["ops"]:
		o["spot"] = null
	return s


func _arm(s: BRaidState, key: String, st: int = 1, idx: int = SPOT_IDX) -> void:
	var o: Dictionary = s.d["ops"][0]
	o["spot"] = s.grid.paths[0].cells[idx]
	s.d["wpns"] = [{"id": 100, "hold": o["id"], "k": key, "st": st, "mod": null, "own": o["id"]}]


func _wave(keys: Array) -> Array:
	var out: Array = []
	for k in keys:
		out.append({"k": k, "lane": 1})
	return out


func _round(w6b: int, key: String, units: Array) -> RaidRoundResolver:
	var s: BRaidState = _state(w6b, _wave(units))
	_arm(s, key)
	var r := RaidRoundResolver.new()
	assert_not_null(r.run(s, K), "the round runs")
	return r


func _resolver(s: BRaidState) -> RaidRoundResolver:
	var r := RaidRoundResolver.new()
	r.s = s
	r.k = K
	r.g = s.grid
	r.lv = s.lv
	r.A = RaidActs.make(s, K)
	r.CH = false
	r.ev = {"kills": [], "chains": {}, "procs": {}}
	r.F = []
	r.DV = []
	r.ost = {}
	return r


func _unit(key: String, id: int, pos: int, hp: int = 50) -> Dictionary:
	return {"id": id, "k": key, "hp": hp, "pos": pos, "lane": 1, "dead": false, "on": true, "hurt": false, "jam": false, "slow": 0, "bt": 0,
		"shred": 0, "exp": false, "hits": {}, "jt": 0, "enter": 1}


func _pod_act(s: BRaidState, cell: int) -> Dictionary:
	return {"label": "POD", "cell": cell, "shots": 1, "dmg": 4, "rng": 12, "split": s.lv.pod_missiles, "syn": [], "opId": null, "st": 1, "wid": 100}


func _orbit_act(s: BRaidState, cell: int) -> Dictionary:
	return {"label": "ORBIT", "cell": cell, "shots": 1, "dmg": 3, "rng": 12, "orbit": {"delay": s.lv.beacon_delay, "rad": s.lv.beacon_radius}, "syn": [],
		"opId": null, "st": 1, "wid": 100}


# --- rows, levers ----------------------------------------------------------------------------------------------------

func test_rows_and_shipped_numbers() -> void:
	var pod: BWeaponData = K.weapons["POD"]
	var orb: BWeaponData = K.weapons["ORBIT"]
	assert_true(pod.n6b and pod.split and not pod.orbit and not pod.n6, "POD: n6b + split only")
	assert_true(orb.n6b and orb.orbit and not orb.split and not orb.n6, "ORBIT: n6b + orbit only")
	assert_true(pod.damage_tags.has("SPLIT") and pod.damage_tags.has("EXPLOSIVE"), "POD EXPLOSIVE + SPLIT")
	assert_true(orb.damage_tags.has("DELAYED") and orb.damage_tags.has("EXPLOSIVE"), "ORBIT EXPLOSIVE + DELAYED")
	assert_eq(K.cfg.r_weapon6b, 0, "rWeapon6b is 0 in the base raid config")
	assert_eq(K.cfg.pod_missiles, 3)
	assert_eq(K.cfg.beacon_delay, 3)
	assert_eq(K.cfg.beacon_radius, 1)
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres") as BCampaignConfigData
	assert_eq(cc.weapon_c6b, 1, "weaponC6b ships on")


func test_each_weapon_sets_its_one_effect_on_the_act() -> void:
	for key in ["POD", "ORBIT"]:
		var s: BRaidState = _state(1, [])
		_arm(s, key)
		var A := RaidActs.make(s, K)
		var F: Array = A.fielded()
		var oc: Dictionary = A.op_calc(F[0], F, A.team_of(F))
		var a: Dictionary = (oc["list"] as Array)[0]
		if key == "POD":
			assert_eq(int(a.get("split", 0)), 3, "POD: a salvo of podMissiles")
			assert_eq(int(a.get("skeet_dmg", 0)), 2, "POD: the existing skeet bonus (strong vs FLYING / FAST)")
			assert_null(a.get("orbit"))
		else:
			assert_eq(a["orbit"], {"delay": 3, "rad": 1}, "ORBIT: beaconDelay and beaconRadius")
			assert_eq(int(a.get("split", 0)), 0)


func test_pool_and_orders_offer_the_two_only_with_the_lever() -> void:
	var off: Array = RaidRolls.weapon_pool(_state(0, []), K)
	var on: Array = RaidRolls.weapon_pool(_state(1, []), K)
	for key in ["POD", "ORBIT"]:
		assert_false(off.has(key), "%s is not offered at rWeapon6b 0" % key)
		assert_true(on.has(key), "%s is offered at rWeapon6b 1" % key)
	assert_eq(on.size() - off.size(), 2)
	for key in off:
		assert_true(on.has(key), "every old weapon stays")


# --- SPLIT -------------------------------------------------------------------------------------------------------------

func test_split_salvo_one_missile_each_nearest_first_spare_lost() -> void:
	var s: BRaidState = _state(1, [])
	var d: RaidRoundResolver = _resolver(s)
	var cell: int = s.grid.paths[0].cells[2]
	# distances from the weapon (path index 2): 3 -> 1, 1 -> 1 (tie, lower id wins), 4 -> 2, 5 -> 3, 6 -> 4
	var us: Array = [_unit("T", 5, 5), _unit("T", 4, 4), _unit("T", 3, 3), _unit("T", 2, 1), _unit("T", 6, 6)]
	d.U = us
	d._split_salvo(_pod_act(s, cell), 1)
	var hit: Array = []
	for u in us:
		if int(u["hp"]) < 50:
			hit.append(int(u["id"]))
			assert_eq(int(u["hp"]), 46, "one missile of 4, never two (unit %d)" % int(u["id"]))
	hit.sort()
	assert_eq(hit, [2, 3, 4], "the three nearest, ties by unit id")
	# fewer targets than missiles: the spare ones are lost
	var u1: Dictionary = _unit("T", 1, 3)
	var u2: Dictionary = _unit("T", 2, 4)
	d.U = [u1, u2]
	d._split_salvo(_pod_act(s, cell), 1)
	assert_eq(int(u1["hp"]), 46)
	assert_eq(int(u2["hp"]), 46, "two units, three missiles: one each, the spare one is lost")


func test_split_skeet_bonus_on_air_and_fast_only() -> void:
	var s: BRaidState = _state(1, [])
	var d: RaidRoundResolver = _resolver(s)
	var cell: int = s.grid.paths[0].cells[2]
	var a: Dictionary = _pod_act(s, cell)
	a["skeet_dmg"] = 2
	var drone: Dictionary = _unit("D", 1, 3)
	var inf: Dictionary = _unit("T", 2, 4)
	d.U = [drone, inf]
	d._split_salvo(a, 1)
	assert_eq(50 - int(drone["hp"]), 4 + 2, "a Drone takes the missile plus the skeet +2")
	assert_eq(50 - int(inf["hp"]), 4, "infantry takes the plain missile")


func test_suppressed_pod_loses_the_salvo() -> void:
	var s: BRaidState = _state(1, [])
	var d: RaidRoundResolver = _resolver(s)
	var u: Dictionary = _unit("T", 1, 3)
	d.U = [u]
	var a: Dictionary = _pod_act(s, s.grid.paths[0].cells[2])
	a["opId"] = 7
	d.ost = {7: {"sup": 1, "lost": 0}}
	d._split_salvo(a, 1)
	assert_eq(int(u["hp"]), 50, "no missile")
	assert_eq(int(d.ost[7]["lost"]), 1)
	assert_eq(int(d.ost[7]["sup"]), 0)


# --- DELAYED -----------------------------------------------------------------------------------------------------------

func test_mark_picks_the_most_hp_cell_ties_to_the_lowest_cell_id() -> void:
	var s: BRaidState = _state(1, [])
	var d: RaidRoundResolver = _resolver(s)
	var cell: int = s.grid.paths[0].cells[2]
	var idx: int = d.lv.ticks
	var fr: Array = []
	for i in idx:
		fr.append({"units": [{"cell": 9, "hp": 3}, {"cell": 4, "hp": 3}, {"cell": 7, "hp": 1}]})
	d.scout = fr
	d._orb_mark(_orbit_act(s, cell), 1)
	var pend: Array = s.d["orb"]
	assert_eq(pend.size(), 1)
	assert_eq(int(pend[0]["cell"]), 4, "tie on hp: the lowest cell id")
	assert_eq(int(pend[0]["left"]), s.lv.beacon_delay)
	d._orb_mark(_orbit_act(s, cell), 2)
	assert_eq((s.d["orb"] as Array).size(), 1, "one charge at a time per weapon")
	# no unit in reach: no mark
	var s2: BRaidState = _state(1, [])
	var d2: RaidRoundResolver = _resolver(s2)
	d2.scout = fr
	var act: Dictionary = _orbit_act(s2, cell)
	act["rng"] = 0
	d2._orb_mark(act, 1)
	assert_false(s2.d.has("orb"), "nothing in reach: no mark, no state")


func test_a_scout_never_marks() -> void:
	var s: BRaidState = _state(1, _wave(["T", "T", "T"]))
	_arm(s, "ORBIT")
	s.d["noOrb"] = true
	var r := RaidRoundResolver.new()
	r.run(s, K)
	assert_false(s.d.has("orb"), "noOrb: no new mark")
	assert_false(r.ev.has("strikes"))


func test_strike_hits_units_in_the_cell_and_neighbors_at_the_strike_tick() -> void:
	var s: BRaidState = _state(1, [])
	var d: RaidRoundResolver = _resolver(s)
	var c: int = s.grid.paths[0].cells[4]
	s.d["orb"] = [{"wid": 100, "cell": c, "left": 2, "rad": 1, "dmg": 3, "label": "ORBIT", "opId": null, "dt": null, "dtg": []}]
	var on_it: Dictionary = _unit("T", 1, 4)
	var near: Dictionary = _unit("T", 2, 5)
	var far: Dictionary = _unit("T", 3, s.grid.paths[0].cells.size() - 1)
	d.U = [on_it, near, far]
	d._orb_strikes(1)
	assert_eq(int(on_it["hp"]), 50, "one tick left: nothing yet")
	assert_eq(int((s.d["orb"] as Array)[0]["left"]), 1)
	d._orb_strikes(2)
	assert_eq(int(on_it["hp"]), 47)
	assert_eq(int(near["hp"]), 47, "a neighbor within the radius")
	assert_eq(int(far["hp"]), 50, "a unit that walked out is missed")
	assert_true((s.d["orb"] as Array).is_empty())
	assert_eq(d.ev["strikes"], [{"t": 2, "cell": c, "rad": 1}])
	# a unit that walked in is hit (the strike looks at the units now), with no carrier credit
	s.d["orb"] = [{"wid": 100, "cell": c, "left": 1, "rad": 0, "dmg": 3, "label": "ORBIT", "opId": 99, "dt": null, "dtg": []}]
	var late: Dictionary = _unit("T", 4, 4)
	d.U = [late]
	d._orb_strikes(5)
	assert_eq(int(late["hp"]), 47, "it lands though its carrier is gone")


func test_round_marks_then_lands_beacon_delay_ticks_later_one_charge_at_a_time() -> void:
	var r: RaidRoundResolver = _round(1, "ORBIT", ["T", "T", "T", "T"])
	var strikes: Array = r.ev.get("strikes", [])
	assert_gt(strikes.size(), 0, "a strike landed")
	var first_orb: int = -1
	var mark_cell: int = -1
	for f in r.ev["frames"]:
		var o: Array = f.get("orb", [])
		assert_lte(o.size(), 1, "one charge at a time")
		if first_orb < 0 and not o.is_empty():
			first_orb = int(f["t"])
			mark_cell = int(o[0]["cell"])
			assert_eq(int(o[0]["left"]), r.lv.beacon_delay, "the frame of the mark shows the full delay")
	assert_gt(first_orb, 0, "frames carry orb while a charge exists")
	assert_eq(int((strikes[0] as Dictionary)["t"]), first_orb + r.lv.beacon_delay, "lands exactly beaconDelay ticks after the mark")
	assert_eq(int((strikes[0] as Dictionary)["cell"]), mark_cell, "never retargets")


func test_no_charge_state_without_a_marker() -> void:
	for w6b in [0, 1]:
		var r: RaidRoundResolver = _round(w6b, "SMG", ["T", "T", "D"])
		assert_false(r.s.d.has("orb"), "no orb state at rWeapon6b %d with an old weapon" % w6b)
		assert_false(r.ev.has("strikes"))
		for f in r.ev["frames"]:
			assert_false(f.has("orb"))


func test_a_charge_survives_the_round_end_and_a_save() -> void:
	var s: BRaidState = _state(1, _wave(["T"]))
	_arm(s, "SMG")
	s.d["orb"] = [{"wid": 100, "cell": s.grid.paths[0].cells[3], "left": s.lv.ticks + 2, "rad": 1, "dmg": 3, "label": "ORBIT", "opId": null, "dt": null, "dtg": []}]
	var back: BRaidState = BRaidState.from_page(JSON.parse_string(JSON.stringify(s.to_page())) as Dictionary, K.cfg, K)
	assert_eq(JSON.stringify(back.d["orb"]), JSON.stringify(s.d["orb"]), "the pending charge is plain data: it survives a save")
	RaidRoundResolver.resolve(s, K)
	var pend: Array = s.d["orb"]
	assert_eq(pend.size(), 1, "carried across the round end")
	assert_eq(int(pend[0]["left"]), 2, "with its ticks left")


# --- preview == result, replay ---------------------------------------------------------------------------------------

func test_forecast_equals_the_round_and_replays_with_each_weapon() -> void:
	for key in ["POD", "ORBIT"]:
		var units: Array = ["T", "D", "S", "T", "T"]
		var s: BRaidState = _state(1, _wave(units))
		_arm(s, key)
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var real: Variant = RaidRoundResolver.resolve(s, K)
		assert_not_null(fc, key)
		assert_eq(JSON.stringify(RaidDigest.of(s, K, real)), JSON.stringify(RaidDigest.of(s, K, fc)), "%s: the forecast is the real round" % key)
		assert_eq(JSON.stringify((fc as Dictionary)["frames"]), JSON.stringify((real as Dictionary)["frames"]), "%s: same frames" % key)
		var again: BRaidState = _state(1, _wave(units))
		_arm(again, key)
		RaidRoundResolver.resolve(again, K)
		assert_eq(JSON.stringify(RaidDigest.of(again, K, null)), JSON.stringify(RaidDigest.of(s, K, null)), "%s: a seeded replay matches" % key)


func test_forecast_with_a_pending_charge_equals_the_round() -> void:
	var s: BRaidState = _state(1, _wave(["T", "T", "T"]))
	_arm(s, "ORBIT")
	s.d["orb"] = [{"wid": 55, "cell": s.grid.paths[0].cells[4], "left": 4, "rad": 1, "dmg": 3, "label": "ORBIT", "opId": null, "dt": null, "dtg": []}]
	var fc: Variant = RaidRoundResolver.forecast(s, K)
	assert_eq(JSON.stringify(s.d["orb"]).length() > 0, true)
	var real: Variant = RaidRoundResolver.resolve(s, K)
	assert_eq(JSON.stringify((fc as Dictionary)["frames"]), JSON.stringify((real as Dictionary)["frames"]), "the forecast shows the strike the round has")
	assert_gt((real as Dictionary).get("strikes", []).size(), 0)
