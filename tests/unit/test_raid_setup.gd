extends GutTest
## Slice S6b (raids PROVISIONAL): the raid's opening state and the layout generator, bit-exact with the page.
## - newState: for every golden raid the port builds the state from the page's seed and option record
##   (tests/fixtures/b_raid/raids.json `new_state`, written by tools/proto_web/export/raid_fixture.js) and it equals
##   the page's raw state field for field (waves via the doctrine, the lane plan, SPAWNER strikes, turrets, signature
##   devices, FIREWALL barricades, the roster's weapons, the shops and the stream state after them).
## - genLayout: every generated layout in the fixtures (the raids' and the campaign rounds' `gspec.generated`) and
##   every generator sample of the content (`layout_sample`) comes out of RaidLayoutGen exactly, and passes the
##   layout validator.

const FIX := "res://tests/fixtures/b_raid/raids.json"
const CAMP := "res://tests/fixtures/b_raid/campaign_rounds.json"
const SAMPLES := "res://content/b/layout_sample/"

var K: RaidContent = null
var fix: Array = []


func before_all() -> void:
	K = RaidContent.shared()
	fix = (JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"]


## The first difference between the port's built state and the page's raw state ("" when equal). Levers compare on
## the ids both carry.
func _state_diff(s: BRaidState, raw_in: Dictionary) -> String:
	var raw: Dictionary = BRaidState.normalize(raw_in.duplicate(true))
	var got: Dictionary = s.to_page()
	var glv: Dictionary = got["lv"]
	var rlv: Dictionary = raw["lv"]
	got.erase("lv")
	raw.erase("lv")
	var d: String = RaidDigest.first_diff(got, raw, "")
	if d != "":
		return d
	for key in rlv:
		if glv.has(key):
			var ld: String = RaidDigest.first_diff(glv[key], rlv[key], "lv." + String(key))
			if ld != "":
				return ld
	return ""


func test_new_state_equals_the_page_raw_state() -> void:
	var bad: Array[String] = []
	for r in fix:
		var ns: Dictionary = r["new_state"]
		var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
		var why: String = _state_diff(s, ns["raw"])
		if why != "":
			bad.append("%s: %s" % [r["file"], why])
	for b in bad:
		gut.p("  " + b)
	assert_eq(fix.size(), 41, "41 golden raids (v50: + dock-sup-override-50; v40 selection; v43: + raid50-locker; v44: + raid50-armory; v47: + 4 route goldens)")
	assert_eq(bad.size(), 0, "newState equals the page for every golden raid (%d / %d)" % [fix.size() - bad.size(), fix.size()])


## Same seed, same option record: the same state (seeded replay of the setup).
func test_new_state_is_deterministic() -> void:
	var ns: Dictionary = fix[1]["new_state"]
	var a: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
	var b: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
	assert_eq(RaidDigest.first_diff(a.to_page(), b.to_page(), ""), "", "two builds are equal")


## The asset rules of the opening (r_asset_*): CACHE credits, RELAY free rerolls, SPAWNER strikes, FIREWALL
## barricades, TURRET cells, NODE peek. One seed, assets off and on; the amounts are the page's (raw states above);
## here each rule moves its own field only.
func test_asset_rules() -> void:
	var ns: Dictionary = fix[0]["new_state"]
	var opt: Dictionary = (ns["opt"] as Dictionary).duplicate(true)
	opt["assets"] = {}
	opt["turretSites"] = []
	var s0: BRaidState = RaidSetup.new_state(int(ns["seed"]), opt, K)
	opt["assets"] = {"CACHE": 2, "RELAY": 3, "SPAWNER": 2, "FIREWALL": 2, "TURRET": 9, "NODE": 1}
	var s1: BRaidState = RaidSetup.new_state(int(ns["seed"]), opt, K)
	assert_eq(int(s1.d["credits"]) - int(s0.d["credits"]), 4, "r_asset_credits: CACHE pays 2 credits each in round 1")
	assert_eq(int(s1.d["freeRR"]), 3, "r_asset_reroll: one free reroll per RELAY")
	var cut: int = 0
	for w in s1.d["waves"]:
		for x in w:
			cut += 1 if bool(x["cut"]) else 0
	assert_eq(cut, 2, "r_asset_strike: one unit struck per SPAWNER")
	var bars: int = 0
	for dv in s1.d["dinv"]:
		bars += 1 if String(dv["src"]) == RaidSetup.SRC_FIREWALL else 0
	assert_eq(bars, 2, "r_asset_barricade: one barricade per FIREWALL")
	assert_eq((s0.d["turrets"] as Array).size(), 0, "no TURRET, no turret")
	assert_eq((s1.d["turrets"] as Array).size(), RaidSetup.TURRET_MAX, "r_asset_turret: turrets capped at the raid's maximum")
	assert_eq(RaidSetup.peek_last_round(s0, K), 2, "the plan shows the next round")
	assert_eq(RaidSetup.peek_last_round(s1, K), 3, "r_asset_peek: one more round per NODE")


## SPAWNER strike rank: the biggest wave (later one on a tie) loses its toughest unit (first of the rank).
func test_strike_picks_the_toughest_of_the_biggest_wave() -> void:
	var w: Array = [[{"k": "T", "cut": false}, {"k": "H", "cut": false}], [{"k": "T", "cut": false}, {"k": "B", "cut": false}]]
	RaidSetup.strike(w, 1, K.raid_rules().strike_rank)
	assert_true(bool(w[1][1]["cut"]), "tie on size: the later wave; its Bike outranks the Trooper")
	RaidSetup.strike(w, 1, K.raid_rules().strike_rank)
	assert_true(bool(w[0][1]["cut"]), "then the first wave's Heavy")


func test_doctrine_rewrites_waves() -> void:
	assert_eq(RaidSetup.doctrine_wave("TTTB", K.doctrines["ARMORED"]), "TRTT", "Armored: every third Trooper from 1 a Riot, Bikes Troopers")
	assert_eq(RaidSetup.doctrine_wave("TTH", K.doctrines["SWARM"]), "TDBDD", "Swarm: Heavies split into a Bike and two Drones")
	assert_eq(RaidSetup.doctrine_wave("TT", K.doctrines["BLITZ"]), "BTB", "Blitz appends a Bike")
	assert_eq(RaidSetup.doctrine_wave("TTB", K.doctrines["STANDARD"]), "TTB", "Standard leaves the wave")


func test_lane_plan_is_stateless_and_in_range() -> void:
	var ks: Array = ["T", "T", "B", "F", "T", "H"]
	var a: Array = RaidSetup.lane_plan(77, 2, 3, ks)
	assert_eq(a, RaidSetup.lane_plan(77, 2, 3, ks), "same seed and round, same plan")
	for x in a:
		assert_between(int(x), 1, 3, "lanes are 1..3")
	assert_eq(RaidSetup.lane_plan(77, 2, 1, ks), [1, 1, 1, 1, 1, 1], "one lane: all on lane 1")


func _layout_diff(got: Dictionary, want: Dictionary) -> String:
	var keys: Array = ["W", "H", "hq", "paths", "sites"]
	if want.has("used"):
		keys.append("used")
	for key in keys:
		var d: String = RaidDigest.first_diff(got.get(key), want.get(key), String(key))
		if d != "":
			return d
	return ""


## Prototype bug (S6b, DECISIONS): the page's generator can put one path's entry on another path's road, which the
## page's own validator refuses (`entry_on_other_path`); the page never validates a generated layout, so such raids
## run. The port keeps the generator bit-exact and the validator's verdict the page's: the only rule a generated layout
## may break is that one ("" = fine, else the unexpected violation).
const GEN_KNOWN_RULE := &"entry_on_other_path"
## The page's verdicts (tools/proto_web/export probe, S6b; re-probed at SY3 on the v40 selection and the re-recorded campaigns): the golden raids and campaign rounds whose generated layout
## the page's validator refuses, and the sweep count below.
const GEN_REFUSED := ["04_raid50_fortress.json", "17_raid50_w_bulwark.json", "31_dock_purge_4.json", "b_layout_sample_seed2_np3.tres"]
const GEN_SWEEP_REFUSED: int = 40

var refused: Array = []


func _known_verdict(L: Dictionary) -> String:
	for v in RaidLayoutValidator.errors(L, K.cfg):
		if StringName(v["rule"]) != GEN_KNOWN_RULE:
			return "unexpected violation %s: %s" % [v["rule"], v["text"]]
	return ""


func _check_generated(gs: Dictionary, label: String, bad: Array[String]) -> void:
	var want: Dictionary = gs["generated"]
	var spec: Dictionary = gs.duplicate(true)
	spec.erase("generated")
	var got: Dictionary = RaidLayoutGen.gen_layout(BRaidState.normalize(spec), K.cfg)
	var why: String = _layout_diff(got, want)
	if why == "":
		why = _known_verdict(got)
	if why == "" and not RaidLayoutValidator.is_legal(got, K.cfg):
		refused.append(label)
	if why != "":
		bad.append("%s: %s" % [label, why])


func test_generator_matches_every_generated_layout() -> void:
	var bad: Array[String] = []
	var n: int = 0
	for r in fix:
		var gs: Dictionary = r["start"]["gspec"]
		if gs.has("generated"):
			n += 1
			_check_generated(gs, String(r["file"]), bad)
	var camp: Array = (JSON.parse_string(FileAccess.get_file_as_string(CAMP)) as Dictionary)["rounds"]
	for r in camp:
		var gs: Dictionary = r["pre"]["gspec"]
		if gs.has("generated"):
			n += 1
			_check_generated(gs, "%s move %d" % [r["file"], int(r["at"])], bad)
	for f in DirAccess.get_files_at(SAMPLES):
		var fn: String = String(f).trim_suffix(".remap")
		if not fn.ends_with(".tres"):
			continue
		var smp: BLayoutSampleData = load(SAMPLES + fn)
		var spec: Dictionary = {"seed": smp.seed_value, "np": smp.np, "sites": smp.sites}
		var got: Dictionary = RaidLayoutGen.gen_layout(BRaidState.normalize(spec.duplicate(true)), K.cfg)
		var why: String = _layout_diff(got, BRaidState.normalize(smp.layout.duplicate(true)))
		if why == "":
			why = _known_verdict(got)
		if why == "" and not RaidLayoutValidator.is_legal(got, K.cfg):
			refused.append(fn)
		if why != "":
			bad.append("%s: %s" % [fn, why])
		n += 1
	gut.p("generated layouts compared: %d" % n)
	for b in bad:
		gut.p("  " + b)
	# v47: 26 (was > 30): the re-recorded campaigns reach fewer generated-layout raids (later route stops reuse the first
	# stop's layout, the route goldens carry none); the floor guards that the fixtures still carry them.
	assert_gt(n, 20, "the fixtures carry generated layouts")
	assert_eq(bad.size(), 0, "the generator matches the page on every sample")
	refused.sort()
	var want: Array = GEN_REFUSED.duplicate()
	want.sort()
	assert_eq(refused, want, "the validator refuses exactly the generated layouts the page's validator refuses")


## Many seeds and path counts: a generated layout breaks no validator rule but the known one, and as often as on the
## page (the page's own validator refuses 40 of these 180; probe in the S6b DECISIONS entry).
func test_generated_layouts_are_legal_but_the_known_bug() -> void:
	var bad: Array[String] = []
	var n_refused: int = 0
	for sd in range(1, 61):
		for np in [1, 2, 3]:
			var L: Dictionary = RaidLayoutGen.gen_layout({"seed": sd * 7919, "np": np, "sites": [{"f": 0.3}, {"f": 0.6}]}, K.cfg)
			var why: String = _known_verdict(L)
			if why != "":
				bad.append("seed %d np %d: %s" % [sd * 7919, np, why])
			if not RaidLayoutValidator.is_legal(L, K.cfg):
				n_refused += 1
	assert_eq(bad, [] as Array[String], "no other rule broken")
	assert_eq(n_refused, GEN_SWEEP_REFUSED, "refused as often as the page refuses them")
