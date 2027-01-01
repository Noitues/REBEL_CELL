extends GutTest
## Slice S6b (raids PROVISIONAL): the raid side of a site raid from a plain campaign-state snapshot. Fixtures:
## tests/fixtures/b_raid/site_raids.json (tools/proto_web/export/raid_fixture.js): the 3 site-raid golden scenarios and
## the 9 site raids of the campaign goldens, each with the snapshot right before `deploy` and what the page built from it
## (route + layout, roster, newState option record and raw state, the state after deploy, the evacuated end).

const FIX := "res://tests/fixtures/b_raid/site_raids.json"
const CCFG := "res://content/config/b_campaign_config.tres"

var K: RaidContent = null
var cc: BCampaignConfigData = null
var fix: Array = []


func before_all() -> void:
	K = RaidContent.shared()
	cc = (load(CCFG) as BCampaignConfigData).duplicate() as BCampaignConfigData
	# these fixtures are the legacy v56 raids of golden_port (proto_replay): the v56 campaign levers, doctrine waves (mixRule 0), no raidSeed in the snapshot;
	# the mix is tested in test_sy15_corp_mix
	for page_id in TakeoverContent.LEGACY_V56:
		for fname in BCampaignConfigData.PROTO_IDS:
			if String(BCampaignConfigData.PROTO_IDS[fname]) == String(page_id):
				cc.set(String(fname), TakeoverContent.LEGACY_V56[page_id])
	fix = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"])


func _each(check: Callable) -> Array[String]:
	var bad: Array[String] = []
	for r in fix:
		var why: String = check.call(r)
		if why != "":
			bad.append("%s: %s" % [r["label"], why])
	for b in bad:
		gut.p("  " + b)
	return bad


func test_fixtures() -> void:
	assert_eq(fix.size(), 15, "3 golden site raids + 12 campaign site raids (v47: stop 1 of each route; later stops in test_raid_route)")


func test_route_and_layout_equal_the_page() -> void:
	var bad := _each(func(r: Dictionary) -> String:
		var got: Dictionary = RaidSiteBuilder.route(r["input"], cc)
		var want: Dictionary = r["expect"]["route"]
		for key in ["layout", "sr", "lanes", "names", "sites"]:
			var d: String = RaidDigest.first_diff(got[key], want[key], String(key))
			if d != "":
				return d
		if not RaidLayoutValidator.is_legal(got["layout"], K.cfg):
			return "the site-raid layout fails the validator: %s" % str(RaidLayoutValidator.errors(got["layout"], K.cfg))
		var opt: Dictionary = r["expect"]["new_state"]["opt"]
		var d2: String = RaidDigest.first_diff(got["layout"], opt["gspec"]["layout"], "opt.gspec.layout")
		if d2 != "":
			return d2
		return "")
	assert_eq(bad.size(), 0, "the route, lanes and layout of every site raid equal the page's")


func test_roster_equals_the_page() -> void:
	var bad := _each(func(r: Dictionary) -> String:
		var tid: String = String(RaidSiteBuilder.target(r["input"])["id"])
		return RaidDigest.first_diff(RaidSiteBuilder.roster(r["input"], tid, cc), r["expect"]["roster"], "roster"))
	assert_eq(bad.size(), 0, "who fights and from where equals the page")


func test_levers_equal_the_page() -> void:
	var bad := _each(func(r: Dictionary) -> String:
		var lv: Dictionary = r["expect"]["new_state"]["opt"]["lv"]
		var got: Dictionary = RaidSiteBuilder.levers(cc, K.cfg)
		for key in got:
			if int(got[key]) != int(lv[key]):
				return "lever %s: port %d, page %d" % [key, got[key], lv[key]]
		return "")
	assert_eq(bad.size(), 0, "rounds, core and income of a site raid equal the page")


## newState from the page's option record, then the raid side (auto-place, wave cut, unit health): the state after
## deploy equals the page's on waves, unit health and every operative's cell.
func test_built_raid_equals_the_page() -> void:
	var bad := _each(func(r: Dictionary) -> String:
		var ns: Dictionary = r["expect"]["new_state"]
		var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
		var raw: Dictionary = (ns["raw"] as Dictionary).duplicate(true)
		var got: Dictionary = s.to_page()
		got.erase("lv")
		raw.erase("lv")
		var d0: String = RaidDigest.first_diff(got, raw, "raw")
		if d0 != "":
			return d0
		RaidSiteBuilder.apply(s, K, r["input"], cc)
		var st: Dictionary = r["expect"]["start"]
		for key in ["waves", "hpPct"]:
			var d: String = RaidDigest.first_diff(s.d[key], st[key], String(key))
			if d != "":
				return d
		for i in (st["ops"] as Array).size():
			for key in ["spot", "last", "stn"]:
				var d: String = RaidDigest.first_diff(s.d["ops"][i].get(key), st["ops"][i].get(key), "ops[%d].%s" % [i, key])
				if d != "":
					return d
		return "")
	assert_eq(bad.size(), 0, "the built site raid equals the page's after deploy")


func test_evacuated_end_equals_the_page() -> void:
	var n: Array = [0]
	var bad := _each(func(r: Dictionary) -> String:
		var ev: Variant = r["expect"].get("evac")
		if ev == null:
			return ""
		n[0] += 1
		var ns: Dictionary = r["expect"]["new_state"]
		var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
		RaidSiteBuilder.apply(s, K, r["input"], cc)
		# the evacuated raid is built on the campaign after the evacuation (its slots and roster change, campaign side,
		# S7): its waves are the page's
		s.d["waves"] = ev["waves"]
		var res: Dictionary = RaidSiteBuilder.evac_end(s)
		var d: String = RaidDigest.first_diff(res, ev["result"], "result")
		if d == "" and int(s.d["credits"]) != 0:
			d = "credits stay"
		if d == "" and not bool(RaidSiteBuilder.outcome(s, r["expect"]["route"]["sr"])["site_lost"]):
			d = "an evacuated site is lost"
		return d)
	assert_gt(int(n[0]), 0, "the fixtures carry evacuations")
	assert_eq(bad.size(), 0, "the evacuated end equals the page's result")


## The outcome is facts: the site lost or held; the operative never at stake, our HQ only in the raid on our HQ.
func test_outcome_facts() -> void:
	var r: Dictionary = fix[0]
	var ns: Dictionary = r["expect"]["new_state"]
	var sr: Dictionary = r["expect"]["route"]["sr"]
	var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
	assert_false(bool(RaidSiteBuilder.outcome(s, sr)["over"]), "no result yet")
	s.d["result"] = {"outcome": "held"}
	var held: Dictionary = RaidSiteBuilder.outcome(s, sr)
	assert_false(bool(held["site_lost"]), "held: the site stays")
	s.d["contested"] = {String(sr["target"]): true}
	assert_true(bool(RaidSiteBuilder.outcome(s, sr)["site_lost"]), "the front reached the unguarded site: lost")
	s.d["contested"] = {}
	s.d["result"] = {"outcome": "lost"}
	var lost: Dictionary = RaidSiteBuilder.outcome(s, sr)
	assert_true(bool(lost["site_lost"]), "the core fell: lost")
	assert_false(bool(lost["operative_at_stake"]), "never the operative")
	assert_false(bool(lost["hq_at_stake"]), "never our HQ in a site raid")
	for kk in ["grade", "score", "stars"]:
		assert_false(lost.has(kk), "no %s" % kk)


## No claimed site: the raid hits our HQ with siteRaidHqLanes lanes, HQ operatives defend, the rest sit out.
func test_hq_raid_when_nothing_is_claimed() -> void:
	var snap: Dictionary = (fix[0]["input"] as Dictionary).duplicate(true)
	for s in snap["city"]["sites"]:
		s["state"] = "open"
	snap["launches"] = {}
	snap["at"] = {"1": "HQ"}
	var rt: Dictionary = RaidSiteBuilder.route(snap, cc)
	assert_eq(String(rt["sr"]["kind"]), "hq", "the raid on our HQ")
	assert_eq(int(rt["lanes"]), clampi(cc.site_raid_hq_lanes, 1, 3), "siteRaidHqLanes lanes")
	assert_true(RaidLayoutValidator.is_legal(rt["layout"], K.cfg), "a legal layout")
	var ro: Dictionary = RaidSiteBuilder.roster(snap, "HQ", cc)
	assert_eq(ro["fight"], [1], "the HQ operative defends")
	assert_eq(String(ro["where"]["1"]["kind"]), "hq", "at HQ")


## The wave cut keeps round(n * pct / 100) units, evenly spread, never fewer than one.
func test_trim() -> void:
	var w: Array = [["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"], ["x"]]
	var t: Array = RaidSiteBuilder.trim(w, 70)
	assert_eq(t[0], ["a", "b", "c", "e", "f", "h", "i"], "7 of 10")
	assert_eq(t[1], ["x"], "never fewer than one")
	assert_eq(RaidSiteBuilder.trim(w, 100), w, "100 percent keeps the wave")
