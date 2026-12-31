extends GutTest
## SY24 (prototype C6, page v66-1, master lever weaponC6 -> raid lever rWeapon6): the eight new raid weapons (EMP, WORMP, GAUSS, SONIC, CRYO,
## THERM, TESLA, PRISM), the six unit states (DISRUPTED 3, STUNNED 2, SLOWED 4, FROZEN 3, BURNING 4, CORRUPTED 4 ticks), the roles TRAP and
## RATE, CLASS_ROLES6 and the turret reveal. The effects ride on the weapon row (they work whenever a weapon is held, as on the page); the
## lever gates what is OFFERED (shop pool, orders, starters), the two roles in a crew and the turret reveal. 0 = SY23 exactly.
## Nothing draws from a stream. Whole-round parity is test_pv1_golden_parity (goldens pin weaponC6 0).

const FIX := "res://tests/fixtures/b_raid_v51/raids.json"
const KEYS: Array[String] = ["EMP", "WORMP", "GAUSS", "SONIC", "CRYO", "THERM", "TESLA", "PRISM"]
const SPOT_IDX: int = 3

var K: RaidContent = null
var _start: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	_start = (raids[0] as Dictionary)["start"]


## A raid state of the first golden raid with an empty field and the wave of the round replaced; `w6` is the raid lever rWeapon6.
func _state(w6: int, wave: Array) -> BRaidState:
	var s: BRaidState = BRaidState.from_page(_start, K.cfg, K)
	s.lv.r_weapon6 = w6
	s.lv.r_dmg_type = 0  # the re-recorded fixture start carries the C5 levers at 1: this file tests the C6 rules plain
	s.lv.r_shield = 0
	s.lv.r_behavior = 0
	s.d["corp"] = []
	s.d["waves"][int(s.d["round"]) - 1] = wave
	s.d["wpns"] = []
	for o in s.d["ops"]:
		o["spot"] = null
	return s


## Operative 1 stands beside the road (cell SPOT_IDX of path 1) and holds weapon `key` at star `st`.
func _arm(s: BRaidState, key: String, st: int = 1, idx: int = SPOT_IDX) -> void:
	var o: Dictionary = s.d["ops"][0]
	o["spot"] = s.grid.paths[0].cells[idx]
	s.d["wpns"] = [{"id": 100, "hold": o["id"], "k": key, "st": st, "mod": null, "own": o["id"]}]


func _wave(keys: Array) -> Array:
	var out: Array = []
	for k in keys:
		out.append({"k": k, "lane": 1})
	return out


func _round(w6: int, key: String, units: Array, st: int = 1, idx: int = SPOT_IDX) -> RaidRoundResolver:
	var s: BRaidState = _state(w6, _wave(units))
	_arm(s, key, st, idx)
	var r := RaidRoundResolver.new()
	assert_not_null(r.run(s, K), "the round runs")
	return r


## The letters shown by any unit on any frame of the round.
func _letters(r: RaidRoundResolver) -> String:
	var seen: Dictionary = {}
	for f in r.ev["frames"]:
		for u in f["units"]:
			for ch in String(u["st"]):
				seen[ch] = true
	var out: Array = seen.keys()
	out.sort()
	return "".join(out)


func _hits_with(r: RaidRoundResolver, word: String) -> int:
	var n: int = 0
	for u in r.U:
		for key in u["hits"]:
			if String(key).find(word) >= 0:
				n += int(u["hits"][key])
	return n


## A resolver ready for direct calls to its hit pipeline on state `s`.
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


func _unit(key: String, id: int = 1, hp: int = 50, pos: int = 0) -> Dictionary:
	return {"id": id, "k": key, "hp": hp, "pos": pos, "lane": 1, "dead": false, "on": true, "hurt": false, "jam": false, "slow": 0, "bt": 0,
		"shred": 0, "exp": false, "hits": {}, "jt": 0, "enter": 1}


func _act(extra: Dictionary = {}) -> Dictionary:
	var a: Dictionary = {"label": "T", "cell": null, "syn": [], "st": 1}
	a.merge(extra, true)
	return a


## An act field that carries an effect: not absent, false, 0 or null.
func _on(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int:
		return v != 0
	return true


# --- the weapon rows ride on the action -----------------------------------------------------------------------

func test_each_weapon_sets_its_one_effect_on_the_act() -> void:
	var want: Dictionary = {"EMP": "dis", "WORMP": "cor", "GAUSS": "pierce_line", "SONIC": "aura", "CRYO": "cryo", "THERM": "trap", "TESLA": "jump", "PRISM": "ramp"}
	var every: Array = ["dis", "cor", "aura", "cryo", "trap", "jump", "ramp"]
	for key in KEYS:
		var s: BRaidState = _state(1, [])
		_arm(s, key)
		var A := RaidActs.make(s, K)
		var F: Array = A.fielded()
		var oc: Dictionary = A.op_calc(F[0], F, A.team_of(F))
		var act: Dictionary = {}
		for c in oc["list"]:
			if String(c.get("k", "")) == key:
				act = c
		assert_false(act.is_empty(), "%s: an act" % key)
		assert_true(_on(act.get(want[key])), "%s sets %s" % [key, want[key]])
		for other in every:
			if other != want[key]:
				assert_false(_on(act.get(other)), "%s carries no %s" % [key, other])
	var s2: BRaidState = _state(1, [])
	_arm(s2, "THERM", 3)
	var A2 := RaidActs.make(s2, K)
	var F2: Array = A2.fielded()
	var tr: Dictionary = (A2.op_calc(F2[0], F2, A2.team_of(F2))["list"][0] as Dictionary)["trap"]
	assert_eq([tr["n"], tr["dot"], tr["ticks"]], [s2.lv.trap_uses, K.weapons["THERM"].tdmg * 3, s2.lv.burn_ticks], "THERM: uses, dot x star, ticks from the levers")


func test_shipped_numbers_are_the_page_numbers() -> void:
	var lv: BRaidConfigData = K.cfg
	assert_eq([lv.disrupt_ticks, lv.stun_ticks, lv.slow_ticks, lv.frz_ticks, lv.burn_ticks, lv.cor_ticks], [3, 2, 4, 3, 4, 4], "DISRUPTED 3, STUNNED 2, SLOWED 4, FROZEN 3, BURNING 4, CORRUPTED 4")
	assert_eq([lv.burn_dot, lv.cor_dot, lv.cor_spread_r, lv.tesla_jumps, lv.tesla_r, lv.ramp_step, lv.ramp_max, lv.trap_uses, lv.gauss_line], [2, 2, 2, 1, 2, 1, 4, 2, 1])
	assert_eq(lv.r_weapon6, 0, "a scenario starts with the lever at 0")


# --- the six states -----------------------------------------------------------------------------------------------

func test_state_lifetimes_count_the_tick_they_land() -> void:
	var s: BRaidState = _state(0, [])
	var r: RaidRoundResolver = _resolver(s)
	var want: Dictionary = {"dis": 3, "stn": 2, "cry": 4, "frz": 3, "brn": 4, "cor": 4}
	var u: Dictionary = _unit("T")
	r.U = [u]
	for st in want:
		u[st] = want[st]
	for tick in 4:
		r._age_states()
		for st in want:
			assert_eq(int(u.get(st, 0)), maxi(0, int(want[st]) - tick - 1), "%s after %d ticks" % [st, tick + 1])


func test_disrupted_hits_robots_and_vehicles_never_infantry() -> void:
	var r: RaidRoundResolver = _resolver(_state(0, []))
	var d: Dictionary = _unit("D")  # ROBOT
	var w: Dictionary = _unit("W")  # VEHICLE
	var t: Dictionary = _unit("T")  # INFANTRY
	r.U = [d, w, t]
	for u in r.U:
		r._hit(_act({"dis": 3}), u, 1, 1, null, "")
	assert_eq([d.get("dis", 0), w.get("dis", 0), t.get("dis", 0)], [3, 3, 0], "DISRUPTED 3 on a ROBOT and a VEHICLE, never INFANTRY")
	assert_false(bool(d["jam"]), "the old jam of the DISRUPT tag is skipped for an action that sets dis")
	assert_true(r._held(d), "a disrupted unit is HELD")


func test_stunned_frozen_are_held_and_do_not_move() -> void:
	var r: RaidRoundResolver = _resolver(_state(0, []))
	for st in ["stn", "frz", "dis"]:
		var u: Dictionary = _unit("T")
		u[st] = 2
		assert_true(r._held(u), "%s counts as held (PIN + SNIPE, HELD + BOMBARD)" % st)
	var base: RaidRoundResolver = _round(0, "EMP", ["D"])
	assert_string_contains(_letters(base), "D", "the robot shows DISRUPTED on a frame")
	var unarmed: BRaidState = _state(0, _wave(["D"]))
	var plain := RaidRoundResolver.new()
	plain.run(unarmed, K)
	var u0: Dictionary = plain.U[0]
	var u1: Dictionary = base.U[0]
	assert_lt(int(u1["pos"]), int(u0["pos"]), "a disrupted robot walks less far than an untouched one")


func test_slowed_then_frozen_by_cryo() -> void:
	var r: RaidRoundResolver = _resolver(_state(0, []))
	var u: Dictionary = _unit("T")
	r.U = [u]
	var a: Dictionary = _act({"cryo": true})
	r._hit(a, u, 1, 1, null, "")
	assert_eq([u.get("cry", 0), u.get("frz", 0)], [4, 0], "first hit: SLOWED 4")
	r._hit(a, u, 1, 1, null, "")
	assert_eq([u.get("cry", 0), u.get("frz", 0)], [0, 3], "second hit on a SLOWED unit: FROZEN 3, SLOWED cleared")
	r._hit(a, u, 1, 1, null, "")
	assert_eq([u.get("cry", 0), u.get("frz", 0)], [0, 3], "a frozen unit is not re-slowed")
	var rr: RaidRoundResolver = _round(0, "CRYO", ["T"])
	var letters: String = _letters(rr)
	assert_true(letters.find("L") >= 0 and letters.find("F") >= 0, "a round shows SLOWED (L) then FROZEN (F): %s" % letters)


func test_slowed_unit_moves_every_slow_every_th_step() -> void:
	var s: BRaidState = _state(0, _wave(["T"]))
	var plain := RaidRoundResolver.new()
	plain.run(s, K)
	var m0: int = int(plain.U[0]["pos"]) - int(plain.U[0]["start"])
	assert_gt(m0, 2, "an unarmed unit walks")
	var cr: RaidRoundResolver = _round(0, "CRYO", ["T"])
	var m1: int = int(cr.U[0]["pos"]) - int(cr.U[0]["start"])
	assert_lt(m1, m0, "a cryo-hit unit walks less far")


func test_burning_from_a_trap_ticks_damage_once_for_each_unit_that_steps_on_it() -> void:
	var r: RaidRoundResolver = _round(0, "THERM", ["T", "T", "T"], 1, 1)
	assert_string_contains(_letters(r), "B", "a unit steps on the trap and burns")
	assert_eq(int(r.ev["procs"].get("THERMITE", 0)), r.lv.trap_uses, "trapUses units burn, no more")
	assert_gt(_hits_with(r, "BURNING"), 0, "the burn dealt damage on later ticks")
	for u in r.U:
		assert_false(u.has("brn") or u.has("brnA"), "no state is carried out of the round")


func test_burning_damage_starts_the_tick_after_it_lands() -> void:
	var s: BRaidState = _state(0, [])
	var r: RaidRoundResolver = _resolver(s)
	var u: Dictionary = _unit("T", 1, 50, 0)
	r.U = [u]
	u["brn"] = 4
	u["brnA"] = _act({"trap": {"n": 2, "dot": 2, "ticks": 4}, "opId": null})
	r._dot_phase(1)
	assert_eq(int(u["hp"]), 48, "BURN dot 2, no armor step (rDmgType 0)")
	r.lv.r_dmg_type = 1
	r._dot_phase(2)
	assert_eq(int(u["hp"]), 48 - r._dt_adj("BURN", u, 2), "with dmgTypeRule the BURN type step applies (strong vs INFANTRY)")


func test_corrupted_dot_and_spread_on_death() -> void:
	var s: BRaidState = _state(0, [])
	var r: RaidRoundResolver = _resolver(s)
	var a: Dictionary = _act({"cor": 4, "st": 2, "label": "WORM"})
	var u1: Dictionary = _unit("T", 1, 20, 3)
	var u2: Dictionary = _unit("T", 2, 20, 4)
	var u3: Dictionary = _unit("T", 3, 20, s.grid.paths[0].n - 1)
	r.U = [u1, u2, u3]
	r._hit(a, u1, 1, 1, null, "")
	assert_eq(int(u1.get("cor", 0)), 4, "CORRUPTED 4")
	r._dot_phase(2)
	assert_eq(int(u1["hp"]), 20 - 1 - r.lv.cor_dot * 2, "the dot is corDot x star")
	r._kill(u1, 2, a, "x")
	assert_eq(int(u2.get("cor", 0)), 4, "the nearest unit within corSpreadR gets the corruption")
	assert_false(u3.has("cor"), "a far unit does not")
	assert_eq(int(r.ev["procs"].get("CORRUPTED SPREAD", 0)), 1)
	# a unit already corrupted is skipped; none left = no spread
	var r2: RaidRoundResolver = _resolver(_state(0, []))
	var v1: Dictionary = _unit("T", 1, 20, 3)
	var v2: Dictionary = _unit("T", 2, 20, 4)
	v1["cor"] = 2
	v1["corA"] = a
	v2["cor"] = 1
	r2.U = [v1, v2]
	r2._kill(v1, 1, a, "x")
	assert_eq(int(v2["cor"]), 1, "an already corrupted neighbor keeps its own count")


# --- the weapons in a round ---------------------------------------------------------------------------------------

func test_sonic_aura_hits_everything_in_reach_and_stuns_ranged() -> void:
	var r: RaidRoundResolver = _round(0, "SONIC", ["T", "T", "T"])
	assert_gt(_hits_with(r, "aura"), 2, "the aura hit several units, no aim")
	assert_eq(_letters(r).find("U"), -1, "infantry is never stunned")
	# a RANGED unit (the sniper) in reach is STUNNED 2 ticks; the action runs directly (a live sniper would suppress the weapon first)
	var s: BRaidState = _state(0, [])
	var d: RaidRoundResolver = _resolver(s)
	var sn: Dictionary = _unit("S", 1, 50, 3)
	var tt: Dictionary = _unit("T", 2, 50, 3)
	d.U = [sn, tt]
	d.acts = [{"label": "SONIC", "cell": s.grid.paths[0].cells[2], "shots": 1, "dmg": 1, "rng": 2, "aura": true, "syn": [], "opId": null, "st": 1}]
	d._acts_phase(1)
	assert_eq(int(sn.get("stn", 0)), s.lv.stun_ticks, "the sniper is STUNNED stunTicks")
	assert_false(tt.has("stn"), "infantry is hit but not stunned")
	assert_lt(int(tt["hp"]), 50, "the infantry unit took the aura hit")
	assert_true(d._held(sn), "a stunned unit is HELD")
	d.ost = {}
	d._ranged_phase(1)
	assert_eq(d.ev.get("snipes", []).size(), 0, "a stunned sniper does not fire")


func test_tesla_arcs_to_the_nearest_other_unit() -> void:
	var r: RaidRoundResolver = _round(0, "TESLA", ["T", "T", "T"])
	assert_gt(_hits_with(r, "arc"), 0, "a shot arced to another unit")
	var solo: RaidRoundResolver = _round(0, "TESLA", ["T"])
	assert_eq(_hits_with(solo, "arc"), 0, "one unit alone: nothing to arc to")


func test_gauss_hits_the_unit_behind_and_passes_shields() -> void:
	var r: RaidRoundResolver = _round(0, "GAUSS", ["T", "T", "T"])
	assert_gt(_hits_with(r, "pierce"), 0, "the slug also hit the unit behind its target")
	var row: BWeaponData = K.weapons["GAUSS"]
	assert_true(row.damage_tags.has("PIERCE") and row.damage_type == "ENERGY", "ENERGY with the PIERCE tag: a shield pool is passed whole")


func test_prism_ramps_on_the_same_unit() -> void:
	var r: RaidRoundResolver = _resolver(_state(0, []))
	var u: Dictionary = _unit("T", 7)
	var a: Dictionary = _act({"ramp": true, "rampU": null, "rampN": 0})
	assert_eq(r._dmg_of(a, u, 2, true, false, null, null), 2, "no earlier hit: base damage")
	a["rampU"] = 7
	a["rampN"] = 3
	assert_eq(r._dmg_of(a, u, 2, true, false, null, null), 2 + 3 * r.lv.ramp_step, "+1 per earlier hit on the same unit")
	a["rampN"] = 9
	assert_eq(r._dmg_of(a, u, 2, true, false, null, null), 2 + r.lv.ramp_max * r.lv.ramp_step, "capped at rampMax")
	a["rampU"] = 8
	assert_eq(r._dmg_of(a, u, 2, true, false, null, null), 2, "another unit: the count does not apply")
	var rr: RaidRoundResolver = _round(0, "PRISM", ["T"])
	var best: int = 0
	for p in rr.ev["frames"]:
		for pop in p["pops"]:
			best = maxi(best, int(pop["d"]))
	assert_gt(best, 2, "a round shows a ramped hit above the base 2")


func test_emp_wormp_run_at_both_lever_values() -> void:
	for w6 in [0, 1]:
		assert_string_contains(_letters(_round(w6, "EMP", ["D"])), "D", "EMP at rWeapon6 %d" % w6)
		assert_string_contains(_letters(_round(w6, "WORMP", ["T", "T"])), "C", "WORMP at rWeapon6 %d" % w6)


# --- the lever gates what is offered --------------------------------------------------------------------------------

func test_pool_offers_the_eight_only_with_the_lever() -> void:
	var off: Array = RaidRolls.weapon_pool(_state(0, []), K)
	var on: Array = RaidRolls.weapon_pool(_state(1, []), K)
	for key in KEYS:
		assert_false(off.has(key), "%s is not offered at rWeapon6 0" % key)
		assert_true(on.has(key), "%s is offered at rWeapon6 1" % key)
	assert_eq(on.size() - off.size(), 8)
	for key in off:
		assert_true(on.has(key), "every old weapon stays")


func test_campaign_lever_ships_on() -> void:
	var cc: BCampaignConfigData = load("res://content/config/b_campaign_config.tres") as BCampaignConfigData
	assert_eq(cc.weapon_c6, 1, "weaponC6 ships on")


func test_roles_trap_and_rate_count_in_a_crew_only_with_the_lever() -> void:
	for pair in [["WIRE", "TRAP"], ["BOUNTYG", "RATE"], ["THERM", "TRAP"], ["TESLA", "RATE"]]:
		var s0: BRaidState = _state(0, [])
		_arm(s0, String(pair[0]))
		var s1: BRaidState = _state(1, [])
		_arm(s1, String(pair[0]))
		assert_false(RaidDigest.crew_roles(s0, K).has(pair[1]), "%s: no %s at rWeapon6 0" % [pair[0], pair[1]])
		assert_true(RaidDigest.crew_roles(s1, K).has(pair[1]), "%s: %s at rWeapon6 1" % [pair[0], pair[1]])
	var wire0: BRaidState = _state(0, [])
	_arm(wire0, "WIRE")
	assert_true(RaidDigest.crew_roles(wire0, K).has("BLOCK"), "the old role stays at 0")


func test_class_roles_6() -> void:
	assert_eq(RaidDigest.class_roles_for("SAPPER", 0), ["BOMBARD", "BLOCK"], "lever 0: two roles")
	assert_eq(RaidDigest.class_roles_for("SAPPER", 1), ["BOMBARD", "BLOCK", "TRAP"])
	assert_eq(RaidDigest.class_roles_for("HACKER", 1), ["SLOW", "SHRED", "RATE"])
	assert_eq(RaidDigest.class_roles_for("GUNNER", 1), ["SNIPE", "SUPPORT"], "no C6 role for the gunner")


func test_turret_reveals_stealth_only_with_the_lever() -> void:
	for w6 in [0, 1]:
		var s: BRaidState = _state(w6, [])
		s.lv.r_behavior = 1
		var r: RaidRoundResolver = _resolver(s)
		var z: Dictionary = _unit("Z")
		r.U = [z]
		var cu: int = r._uc(z)
		s.d["turrets"] = [cu]
		r._reveal_phase()
		assert_eq(bool(z.get("rev", false)), w6 == 1, "turret on the unit's cell at rWeapon6 %d" % w6)
	var s2: BRaidState = _state(1, [])
	s2.lv.r_behavior = 1
	var r2: RaidRoundResolver = _resolver(s2)
	var z2: Dictionary = _unit("Z")
	r2.U = [z2]
	var far: int = -1
	for c in s2.grid.cells.size():
		if s2.grid.cheb(c, r2._uc(z2)) > s2.lv.stealth_r:
			far = c
			break
	s2.d["turrets"] = [far]
	r2._reveal_phase()
	assert_false(bool(z2.get("rev", false)), "a turret beyond stealthR does not reveal")


# --- preview == result, replay -------------------------------------------------------------------------------------

func test_forecast_equals_the_round_and_replays_with_every_new_weapon() -> void:
	for key in KEYS:
		var units: Array = ["T", "D", "S", "T"]
		var s: BRaidState = _state(1, _wave(units))
		_arm(s, key)
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var real: Variant = RaidRoundResolver.resolve(s, K)
		assert_not_null(fc, key)
		assert_eq(JSON.stringify(RaidDigest.of(s, K, real)), JSON.stringify(RaidDigest.of(s, K, fc)), "%s: the forecast is the real round" % key)
		var again: BRaidState = _state(1, _wave(units))
		_arm(again, key)
		RaidRoundResolver.resolve(again, K)
		assert_eq(JSON.stringify(RaidDigest.of(again, K, null)), JSON.stringify(RaidDigest.of(s, K, null)), "%s: a seeded replay matches" % key)
		for u in s.d["corp"]:
			for ck in RaidRoundResolver.C6_KEYS:
				assert_false(u.has(ck), "%s: no state key %s is carried out of the round" % [key, ck])
