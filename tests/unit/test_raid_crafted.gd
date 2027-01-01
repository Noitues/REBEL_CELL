extends GutTest
## Slice S6b (raids PROVISIONAL): crafted raid states for the act fields and raid rules no golden raid exercises
## (tests/fixtures/b_raid/crafted.json, written by tools/proto_web/export/raid_crafted.js from the page). Each case: the
## port's opening state equals the page's (RaidSetup.new_state == raw); the page's bot placement is injected; for every
## round the case's act field has the page's value in the port's acts (page act key -> vocabulary field below), and the
## whole raid state after the round equals the page's. Expected values are the page's, never the port's own output.

const FIX := "res://tests/fixtures/b_raid/crafted.json"
## The page's act key of each vocabulary act field the cases are for.
const PAGE_KEY := {"tank_dmg": "tank", "head_pay": "head", "reson": "reson", "cross_splash": "xSplash", "unpin": "unpin",
	"chain_any": "chainAny", "crowd": "crowd", "jam_dmg": "jamDmg", "pierce_line": "pline", "reflect": "reflect", "splash_radius": "sR"}

var K: RaidContent = null
var cases: Array = []


func before_all() -> void:
	K = RaidContent.shared()
	cases = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["cases"])


## Page state fields left out of the comparison: `dt` = the page's device tallies for its campaign statistics (counted by
## matching English log lines; telemetry, not a rule; slice S7 stats if wanted).
const PAGE_ONLY := ["dt"]


func _no_lv(d: Dictionary) -> Dictionary:
	var c: Dictionary = d.duplicate(true)
	c.erase("lv")
	for key in PAGE_ONLY:
		c.erase(key)
	return c


func _case(c: Dictionary) -> String:
	var s0: BRaidState = RaidSetup.new_state(int(c["seed"]), c["opt"], K)
	var d0: String = RaidDigest.first_diff(_no_lv(s0.to_page()), _no_lv(c["raw"]), "raw")
	if d0 != "":
		return d0
	var s: BRaidState = BRaidState.from_page(c["start"], K.cfg, K)
	var field: String = String(c["field"])
	var live: int = 0
	for ri in (c["rounds"] as Array).size():
		var rd: Dictionary = c["rounds"][ri]
		var A := RaidActs.make(s, K)
		var F: Array = A.fielded()
		var T: Dictionary = A.team_of(F)
		if PAGE_KEY.has(field):
			for pa in rd["acts"]:
				var o: Variant = null
				for x in F:
					if int(x["id"]) == int(pa["id"]):
						o = x
				if o == null:
					return "round %d: operative %d not fielded in the port" % [ri + 1, pa["id"]]
				var list: Array = A.op_calc(o, F, T)["list"]
				if list.size() != (pa["list"] as Array).size():
					return "round %d op %d: %d acts, page %d" % [ri + 1, pa["id"], list.size(), (pa["list"] as Array).size()]
				for i in list.size():
					var want: Variant = pa["list"][i].get(PAGE_KEY[field])
					var got: Variant = list[i].get(field, 0)
					var on_page: bool = want != null and not (want is bool and not want) and not ((want is int or want is float) and float(want) == 0.0)
					var on_port: bool = got != null and not (got is bool and not got) and not ((got is int or got is float) and float(got) == 0.0)
					if on_page != on_port:
						return "round %d op %d act %d: %s port %s, page %s %s" % [ri + 1, pa["id"], i, field, got, PAGE_KEY[field], want]
					if on_page and (want is int or want is float) and not want is bool and float(got) != float(want):
						return "round %d op %d act %d: %s port %s, page %s" % [ri + 1, pa["id"], i, field, got, want]
					if on_page:
						live += 1
		var ev: Variant = RaidRoundResolver.resolve(s, K)
		if ev == null:
			return "round %d refused" % (ri + 1)
		var d: String = RaidDigest.first_diff(_no_lv(s.to_page()), _no_lv(rd["after"]), "round %d" % (ri + 1))
		if d != "":
			return d
	if PAGE_KEY.has(field) and live == 0:
		return "%s never live (the case does not exercise it)" % field
	return ""


func test_crafted_cases_equal_the_page() -> void:
	var bad: Array[String] = []
	for c in cases:
		var why: String = _case(c)
		if why != "":
			bad.append("%s: %s" % [c["name"], why])
	for b in bad:
		gut.p("  " + b)
	assert_eq(cases.size(), 17, "17 crafted cases")
	assert_eq(bad.size(), 0, "every crafted case equals the page (%d / %d)" % [cases.size() - bad.size(), cases.size()])


## r_xp_mul (LEARN) doubles its operative's round XP, r_xp_team (TRAINER) adds trainerXp to every fielded operative:
## the states above equal the page's; here the page's numbers show the rule moved XP.
func test_xp_rules_move_xp() -> void:
	for c in cases:
		if not String(c["field"]) in ["r_xp_mul", "r_xp_team"]:
			continue
		var s: BRaidState = BRaidState.from_page(c["start"], K.cfg, K)
		var A := RaidActs.make(s, K)
		var carrier: Dictionary = s.d["ops"][0]
		assert_true(A.has_rule(carrier, String(c["field"])), "%s carries %s" % [carrier["cs"], c["field"]])
		RaidRoundResolver.resolve(s, K)
		var want: Dictionary = c["rounds"][0]["after"]
		for i in (want["ops"] as Array).size():
			assert_eq(int(s.d["ops"][i]["xp"]), int(want["ops"][i]["xp"]), "%s xp after round 1 = the page's" % c["name"])


## r_shop_discount (HAGGLE): every weapon and device price of the shop equals the page's (costOf / devCostS).
func test_shop_prices_equal_the_page() -> void:
	var n: int = 0
	for c in cases:
		var s: BRaidState = BRaidState.from_page(c["start"], K.cfg, K)
		var costs: Dictionary = c["costs"]
		assert_eq(RaidRolls.haggle(s, K), int(costs["haggle"]), "%s: discount" % c["name"])
		for key in costs["weapons"]:
			assert_eq(RaidRolls.weapon_cost(s, K, String(key)), int(costs["weapons"][key]), "%s: %s price" % [c["name"], key])
		for key in costs["devices"]:
			assert_eq(RaidRolls.device_cost(s, K, String(key)), int(costs["devices"][key]), "%s: %s price" % [c["name"], key])
		n += 1 if int(costs["haggle"]) > 0 else 0
	assert_eq(n, 1, "one case carries the discount")
