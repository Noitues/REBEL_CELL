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


func test_a_sentry_that_hit_counts_as_acted() -> void:
	# seed 3 move 1096: site raid A1 round 2; the SENTRY at D1 kills unit 1; the page's next round opens with
	# dt.SENTRY = {n 1, act 1} (campaign_rounds round at move 1098)
	var r: Dictionary = _round("02_seed3_won.json", 1096)
	var nxt: Dictionary = _round("02_seed3_won.json", 1098)
	assert_false(r.is_empty() or nxt.is_empty(), "the seed-3 sentry rounds are in the fixture")
	if r.is_empty() or nxt.is_empty():
		return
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
