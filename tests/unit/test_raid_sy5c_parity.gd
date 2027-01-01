extends GutTest
## SY5c (v45 campaign goldens, seeds 2 and 3): two raid-side parity rules, one test each (rule 6).
## 1. A SENTRY that hit something in a round counts as acted in the raid's device tally `dt` (page round end L2660:
##    "fired: N hits", matched by the tally regex L2673); one that hit nothing does not.
## 2. The build-aware doctrine pick scores each build row on the crew as it is (page AM.buildOf): the kept weapons
##    are counted once per row, and scoring never changes the crew records.

const ROUNDS := "res://tests/fixtures/b_raid/campaign_rounds.json"

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _round(file: String, at: int) -> Dictionary:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUNDS))
	for r in j["rounds"]:
		if String(r["file"]) == file and int(r["at"]) == at:
			return r
	return {}


func _sentry_pair() -> Array:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUNDS))
	var rs: Array = j["rounds"]
	for i in range(rs.size() - 1):
		var a: Dictionary = rs[i]
		var b: Dictionary = rs[i + 1]
		if String(a["file"]) != String(b["file"]):
			continue
		var d1: Variant = (b["pre"].get("dt", {}) as Dictionary).get("SENTRY")
		var d0: Variant = (a["pre"].get("dt", {}) as Dictionary).get("SENTRY")
		if d1 is Dictionary and int(d1["act"]) > (int(d0["act"]) if d0 is Dictionary else 0):
			return [a, b]
	return []


func test_a_sentry_that_hit_counts_as_acted() -> void:
	# SY5c found it on seed 3 move 1096 (v45 goldens): a SENTRY that kills counts as acted in the next round's tally.
	# SY6b (v47 goldens re-recorded): the first campaign round with a SENTRY whose next round shows it acted.
	var pair: Array = _sentry_pair()
	if pair.is_empty():
		pending("no v47 campaign golden round has a SENTRY that acted (the raid goldens still replay SENTRY rounds: test_raid_golden)")
		return
	var r: Dictionary = pair[0]
	var nxt: Dictionary = pair[1]
	var s: BRaidState = BRaidState.from_page(r["pre"], K.cfg, K)
	var ev: Variant = RaidRoundResolver.resolve(s, K)
	assert_not_null(ev, "the round resolves")
	if ev == null:
		return
	var want: Dictionary = BRaidState.normalize(nxt["pre"]["dt"])
	assert_eq(BRaidState.normalize(s.d["dt"]), want, "device tally equals the page's (SENTRY acted)")
	assert_eq(int(s.d["dt"]["SENTRY"]["act"]), 1, "the SENTRY that hit counts as acted")
	var fired: bool = false
	for x in (ev as Dictionary)["devs"]:
		if String(x["k"]) == "SENTRY":
			fired = (x["fx"] as Array).has(RaidRoundResolver.FX_SENTRY_FIRED)
	assert_true(fired, "the SENTRY's round record says it fired")
	assert_false(RaidRoundResolver._acted(RaidRoundResolver.FX_SENTRY_HELD), "a SENTRY that held fire did not act")


func test_build_of_counts_kept_weapons_once_per_row() -> void:
	# seed 2 raid 3 crew: SAPPER (CHARGE, kept MARKS + BLADE, BRAWLER) and GUNNER (RAIL, MASTER + OPPORTUNIST):
	# BRAWLER and TALL tie at 7, the first row in the table wins (page: BRAWLER, counter SIEGE)
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	var ops: Array = [
		{"cls": "SAPPER", "starters": ["CHARGE"], "keep": [{"k": "MARKS"}, {"k": "BLADE"}], "traits": ["BRAWLER"], "tal": []},
		{"cls": "GUNNER", "starters": ["RAIL"], "keep": [], "traits": ["MASTER", "OPPORTUNIST"], "tal": []}]
	var b: BRBuildData = gs.raid.build_of(ops)
	assert_not_null(b, "a build")
	if b == null:
		return
	assert_eq(b.class_id, "SAPPER", "the BRAWLER row (first of the tied rows)")
	assert_eq(b.counter, "SIEGE", "its counter is the doctrine")
	assert_eq(ops[0]["starters"], ["CHARGE"], "scoring leaves the crew record's starters as they were")
