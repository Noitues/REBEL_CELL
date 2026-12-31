extends GutTest
## Slice S6: every raid operation and role is exercised. The golden raids and the campaign raid rounds are run
## again with the acts kept: every act field of the vocabulary's `raid_fields`, every raid rule (`r_*`), every role
## and chain must show up live in some round (an act field non-zero, a device / unit / chain rule firing), or be
## listed in UNIT_TESTED with a test of its own in this file.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const CAMP := "res://tests/fixtures/b_raid/campaign_rounds.json"

## Not live in any golden or crafted round (S6b hand-back). The list may only shrink: a field or rule that drops out
## fails. r_keep_extra (PACK RAT) is the aftermath's weapon keep (slice S7, campaign side).
## SY3: the v40 re-recorded bot campaigns never field CHAIN RUNNER (COMBO), the only source of `vs_hurt_dmg` in the
## goldens (2 rounds of the v39 campaigns): no golden or crafted round exercises it now. Left for a crafted case.
## SY4a: the v41 re-recorded bot campaigns (BOT_RETRY, new site-raid sizes) no longer reach a round with the SKEET
## talent's `skeet_dmg` (it came only from the v40 campaigns). Left for a crafted case, like vs_hurt_dmg.
## SY4b: the v42 re-recorded bot campaigns (route slots, new site-raid sizes) no longer reach a round with
## `pierce_behind` (the star-4 Marksman pierce; it came only from the v41 campaigns). Left for a crafted case.
## SY24 (C6): the eight new weapons carry their effect as ops rows the census reads, but the port evaluates the effect from the weapon flags in RaidActs.w_calc / the resolver (as the page does); the goldens hold weaponC6 0 and no new weapon, so these fields are never read from a row here (test_sy24_raid_c6 runs each effect).
const NOT_YET_LIVE_FIELDS := ["vs_hurt_dmg", "skeet_dmg", "pierce_behind", "arc_jumps", "arc_range", "aura", "burn_ticks", "corrupt_dot", "corrupt_spread", "corrupt_spread_r", "corrupt_ticks", "disrupt_ticks", "freeze_ticks", "held", "pierce_shield", "ramp_max", "ramp_step", "slow_ticks", "stun_ticks", "trap_burn_dot", "trap_uses", "orbit_delay", "orbit_radius", "split_missiles"]  # SY33: the Pod / Strike Marker fields are live only behind rWeapon6b (goldens run at 0)
## SY3: r_extra_trait (the extra-trait talent) likewise came only from the v39 bot campaigns.
## SY23 (C5): the four new unit rules fire only at the levers 1, in the re-recorded V51 goldens (test_pv1_golden_parity) and test_sy23_raid_c5; this
## test replays the legacy set (levers 0, no new unit).
const NOT_YET_LIVE_RULES := ["r_keep_extra", "r_extra_trait", "r_unit_shield", "r_unit_slow", "r_unit_stealth", "r_unit_swarm"]
## SY24 (C6): TRAP and RATE count in a crew only with the raid lever rWeapon6 (the goldens hold weaponC6 0); test_sy24_raid_c6 reads them.
const NOT_YET_LIVE_ROLES := ["RATE", "TRAP"]
const CRAFTED := "res://tests/fixtures/b_raid/crafted.json"

var K: RaidContent = null
var vocab: BOpVocabularyData = null
var seen: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	vocab = load("res://content/b/op_vocabulary/b_op_vocabulary.tres")
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	for r in raids:
		var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
		for mv in r["moves"]:
			var m: String = mv
			if m == "round":
				_round(s)
			elif m.begins_with("place:") or m.begins_with("dplace:"):
				var parts: PackedStringArray = m.split(":")[1].split("@")
				var c: int = RaidLayout.cell_ref(parts[1], s.grid.w) if not parts[1].is_valid_int() else int(parts[1])
				if m.begins_with("place:"):
					RaidPlacement.place(s, K, int(parts[0]), c)
				else:
					RaidPlacement.place_dev(s, K, int(parts[0]), c)
	var camp: Array = (JSON.parse_string(FileAccess.get_file_as_string(CAMP)) as Dictionary)["rounds"]
	for r in camp:
		_round(BRaidState.from_page(r["pre"], K.cfg, K))
	# S6b: the opening's asset rules (RaidSetup.new_state, test_raid_setup: equal to the page on every golden raid)
	for r in raids:
		var assets: Dictionary = r["new_state"]["opt"].get("assets", {})
		for a in assets:
			if int(assets[a]) <= 0:
				continue
			for op in (K.raid_rules().emplacement_ops.get(a, {}) as Dictionary).get("asset", []):
				_mark("rule:" + String(op["rule"]))
	# S6b: the crafted rounds (test_raid_crafted: equal to the page, state after every round)
	var crafted: Array = (JSON.parse_string(FileAccess.get_file_as_string(CRAFTED)) as Dictionary)["cases"]
	for c in crafted:
		var s: BRaidState = BRaidState.from_page(c["start"], K.cfg, K)
		if RaidRolls.haggle(s, K) > 0:
			_mark("rule:" + RaidRolls.RULE_SHOP_DISCOUNT)
		for _i in (c["rounds"] as Array).size():
			_round(s)


func _mark(key: String) -> void:
	seen[key] = int(seen.get(key, 0)) + 1


func _round(s: BRaidState) -> void:
	for d in s.d["dev"]:
		for rule in (K.device_rules.get(String(d["k"]), {}) as Dictionary):
			_mark("rule:" + String(rule))
		_mark("role_dev:" + String(d["k"]))
	for r in RaidDigest.crew_roles(s, K):
		_mark("role:" + String(r))
	for d in s.d["dev"]:
		for op in RaidContent.ops_of(K.devices[String(d["k"])], "base"):
			if String(op.get("op", "")) == "r_aura":
				_mark("field:" + String(op["field"]))
				if String(op["field"]) == "wall_mend":
					_mark("rule:r_dev_drone")
				elif not K.device_has(String(d["k"]), "r_dev_beacon"):
					_mark("rule:r_dev_mast")
	if not (s.d["turrets"] as Array).is_empty():
		_mark("rule:r_asset_turret")
	var A := RaidActs.make(s, K)
	for o in A.fielded():
		var srcs: Array = []
		for t in A.live_traits(o):
			srcs.append_array(RaidContent.ops_of(K.traits.get(t), "base"))
		for t in o.get("tal", []):
			srcs.append_array(RaidContent.ops_of(K.talents.get(String(t)), "base"))
		for w in A.in_hand(o):
			for y in A.synergies_of(o, w["k"]):
				srcs.append_array(RaidContent.ops_of(y, "base"))
			if w.get("mod") != null:
				srcs.append_array(RaidContent.ops_of(K.mods.get(String(w["mod"])), "base"))
			var row: BWeaponData = K.weapons[String(w["k"])]
			srcs.append_array(RaidContent.ops_of(row, "base"))
			if int(w["st"]) >= 3:
				srcs.append_array(RaidContent.ops_of(row, "star3"))
			if int(w["st"]) >= 4:
				srcs.append_array(RaidContent.ops_of(row, "star4"))
		for op in srcs:
			if String(op.get("op", "")) in ["r_act", "r_aura"]:
				_mark("field:" + String(op["field"]))
	var res := RaidRoundResolver.new()
	var ev: Variant = res.run(s, K)
	if ev == null:
		return
	for a in res.acts:
		for f in a:
			var v: Variant = a[f]
			if (v is int and v != 0) or (v is bool and v) or (v is float and v != 0.0) or (v is String and v != ""):
				_mark("field:" + String(f))
		for rl in a.get("roles", []):
			_mark("role:" + String(rl))
	for nm in ev["chains"]:
		_mark("chain:" + String(nm))
		for rule in K.chain_by_rule:
			if String(K.chain_by_rule[rule]) == String(nm):
				_mark("rule:" + String(rule))
	for u in res.U:
		var row: BUnitData = K.units[String(u["k"])]
		for op in RaidContent.ops_of(row, "base"):
			if String(op.get("op", "")) == "rule_mod":
				_mark("rule:" + String(op["rule"]))
	for o in res.F:
		for t in o.get("tal", []):
			for op in RaidContent.ops_of(K.talents.get(String(t)), "base"):
				if String(op.get("op", "")) == "rule_mod":
					_mark("rule:" + String(op["rule"]))
				elif String(op.get("op", "")) == "r_aura":
					_mark("aura:" + String(op["field"]))
		for t in res.A.live_traits(o):
			for op in RaidContent.ops_of(K.traits.get(t), "base"):
				if String(op.get("op", "")) == "rule_mod":
					_mark("rule:" + String(op["rule"]))
				elif String(op.get("op", "")) == "r_aura":
					_mark("aura:" + String(op["field"]))
	if not (res.LNK as Array).is_empty():
		_mark("rule:r_link")


func _uncovered(prefix: String, keys: Array) -> Array[String]:
	var out: Array[String] = []
	for kk in keys:
		if not seen.has(prefix + String(kk)):
			out.append(String(kk))
	out.sort()
	return out


func test_coverage_report() -> void:
	var fields: Array = vocab.raid_fields.keys()
	var rules: Array = []
	for r in vocab.rules:
		if String(r).begins_with("r_") and not String(r).begins_with("r_dev_") or String(r).begins_with("r_dev_"):
			if String(r).begins_with("r_"):
				rules.append(r)
	gut.p("act fields live: %d / %d; uncovered: %s" % [fields.size() - _uncovered("field:", fields).size(), fields.size(), ", ".join(_uncovered("field:", fields))])
	gut.p("raid rules live: uncovered: %s" % ", ".join(_uncovered("rule:", rules)))
	gut.p("roles live: uncovered: %s" % ", ".join(_uncovered("role:", K.roles.keys())))
	gut.p("chains live: uncovered: %s" % ", ".join(_uncovered("chain:", K.chains.keys())))
	assert_eq(_uncovered("role:", K.roles.keys()).filter(func(r: String) -> bool: return not NOT_YET_LIVE_ROLES.has(r)).size(), 0, "every role is live in some golden round (TRAP and RATE: SY24, behind rWeapon6)")
	assert_eq(_uncovered("chain:", K.chains.keys()).size(), 0, "every chain is live in some golden round")
	for f in _uncovered("field:", fields):
		assert_true(NOT_YET_LIVE_FIELDS.has(f), "act field %s went unexercised (it was live before)" % f)
	for r in _uncovered("rule:", rules):
		assert_true(NOT_YET_LIVE_RULES.has(r), "raid rule %s went unexercised (it was live before)" % r)


## The raid result is facts (counts, front, HQ integrity, rounds), never a grade or a score.
func test_result_is_facts() -> void:
	var r: Dictionary = ((JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"] as Array)[0]
	var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
	var res: Dictionary = RaidRoundResolver.make_result(s, "held")
	for kk in ["grade", "score", "stars", "rank"]:
		assert_false(res.has(kk), "no %s in the result" % kk)
	for kk in ["units", "killed", "leaked", "front", "core", "coreMax", "rounds"]:
		assert_true(res.has(kk), "result fact %s" % kk)


## HQ integrity only drops in a round where the raid reached the HQ (a breach), by a flat amount per breach.
func test_hq_damage_only_on_breach() -> void:
	var raids: Array = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]
	var drops: int = 0
	for r in raids:
		var s: BRaidState = BRaidState.from_page(r["start"], K.cfg, K)
		for mv in r["moves"]:
			if String(mv) != "round" or s.d.get("result") != null:
				continue
			var ev: Variant = RaidRoundResolver.resolve(s, K)
			if ev == null:
				break
			var lost: int = int(ev["coreFrom"]) - int(ev["coreTo"])
			if (ev["breaches"] as Array).is_empty():
				assert_eq(lost, 0, "%s round %s: no breach, no HQ damage" % [r["file"], ev["round"]])
			else:
				drops += 1
				assert_gt(lost, 0, "%s round %s: a breach damages the HQ" % [r["file"], ev["round"]])
	gut.p("rounds with HQ damage: %d" % drops)
