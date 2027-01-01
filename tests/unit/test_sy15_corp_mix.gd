extends GutTest
## SY15 (prototype V58d+e, ENGINE_ORDER section S): the per-Heat corp unit mix of a site raid. mixRule 1: the raid seed picks
## set (raidSeed >>> 4) % n of the Heat tier (no rng stream), unit i of every wave takes type set[i % size], every other unit
## field is kept; mixRule 0 leaves the waves as the wave cut made them; soloSplit moves unit i to lane 1 + i % lanes.
## The numbers come from content/b/raid_mix_set and the levers, never from this test.

const FIX := "res://tests/fixtures/b_raid/site_raids.json"
const MIX_FILE := "res://tools/proto_web/export/data/raid_mix.json"

var K: RaidContent = null
var cc: BCampaignConfigData = null
var fix: Array = []


func before_all() -> void:
	K = RaidContent.shared()
	fix = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(FIX)) as Dictionary)["raids"])


func before_each() -> void:
	cc = (load(BCampaignSession.CC_PATH) as BCampaignConfigData).duplicate() as BCampaignConfigData
	cc.behavior_rule = 0  # SY23 (C5): this file tests the base sets (test_sy23_raid_c5 reads the C5 sets)


func _state(r: Dictionary) -> BRaidState:
	var ns: Dictionary = r["expect"]["new_state"]
	var s: BRaidState = RaidSetup.new_state(int(ns["seed"]), ns["opt"], K)
	s.d["waves"] = RaidSiteBuilder.trim(s.d["waves"], 100)
	return s


func _heat_of(tier: int) -> int:
	return cc.heat_purge if tier == 100 else cc.heat_raid3 if tier == 75 else cc.heat_raid2 if tier == 50 else 0


func test_the_shipped_levers_are_v58d() -> void:
	assert_eq(cc.mix_rule, 1, "mixRule 1")
	assert_eq(cc.solo_split, 0, "soloSplit off")
	assert_eq(cc.hq_raid_cap_pct, 100, "hqRaidCapPct 100")
	assert_eq([cc.site_raid_hp50, cc.site_raid_hp75, cc.site_raid_hp100], [100, 170, 460], "siteRaidHp50 / 75 / 100")


func test_the_sets_are_the_export_in_order() -> void:
	var want: Array = (JSON.parse_string(FileAccess.get_file_as_string(MIX_FILE)) as Dictionary)["sets"]
	var n: int = 0
	for tier in [25, 50, 75, 100]:
		var rows: Array = want.filter(func(x: Dictionary) -> bool: return int(x["heat_tier"]) == tier)
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["set_index"]) < int(b["set_index"]))
		var got: Array = K.mix_sets[tier]
		assert_eq(got.size(), rows.size(), "tier %d set count" % tier)
		for i in rows.size():
			assert_eq(got[i], rows[i]["units"], "tier %d set %d" % [tier, i])
			n += 1
		assert_eq((got[0] as Array).size(), [25, 50, 75, 100].find(tier) + 1, "Heat %d deals %d type(s)" % [tier, [25, 50, 75, 100].find(tier) + 1])
	assert_eq(n, 15)
	assert_eq(K.counters.size(), 14, "the counter chart is imported (data only)")


func test_the_tier_follows_the_heat_marks() -> void:
	assert_eq(RaidSiteBuilder.mix_tier(0, cc), 25)
	assert_eq(RaidSiteBuilder.mix_tier(cc.heat_raid2 - 1, cc), 25)
	assert_eq(RaidSiteBuilder.mix_tier(cc.heat_raid2, cc), 50)
	assert_eq(RaidSiteBuilder.mix_tier(cc.heat_raid3, cc), 75)
	assert_eq(RaidSiteBuilder.mix_tier(cc.heat_purge, cc), 100)
	assert_eq(RaidSiteBuilder.mix_tier(cc.heat_purge + 40, cc), 100)


func test_mixrule_1_deals_the_picked_set_and_keeps_the_other_fields() -> void:
	assert_gt(fix.size(), 2)
	var seeds: Array = [0, 1, 16, 33, 12345, -7, 2147483647, -2147483648]
	var checked: int = 0
	for r in fix:
		for tier in [25, 50, 75, 100]:
			for sd in seeds:
				var s: BRaidState = _state(r)
				var before: Array = (s.d["waves"] as Array).duplicate(true)
				RaidSiteBuilder.mix_apply(s, K, int(sd), _heat_of(tier), cc)
				var sets: Array = K.mix_sets[tier]
				var set: Array = sets[(ProtoNum.to_uint32(int(sd)) >> 4) % sets.size()]
				for wi in before.size():
					for i in (before[wi] as Array).size():
						var u: Dictionary = s.d["waves"][wi][i]
						assert_eq(u["k"], set[i % set.size()], "%s tier %d seed %d wave %d unit %d type" % [r["label"], tier, sd, wi, i])
						assert_eq(u["cut"], before[wi][i]["cut"], "cut kept")
						assert_eq(u["lane"], before[wi][i]["lane"], "lane kept (soloSplit 0)")
						checked += 1
	assert_gt(checked, 1000)


func test_mixrule_0_leaves_the_waves() -> void:
	cc.mix_rule = 0
	var s: BRaidState = _state(fix[0])
	var before: Array = (s.d["waves"] as Array).duplicate(true)
	RaidSiteBuilder.mix_apply(s, K, 99, cc.heat_purge, cc)
	assert_eq(s.d["waves"], before, "mixRule 0: the doctrine waves as built")


func test_apply_orders_trim_then_mix_then_health() -> void:
	# the mix runs on the cut waves: same wave sizes as the trim alone, and hpPct is the page's number whatever the mix
	var r: Dictionary = fix[0]
	var snap: Dictionary = (r["input"] as Dictionary).duplicate(true)
	snap["raidSeed"] = 4242
	var s0: BRaidState = _state(r)
	var s1: BRaidState = _state(r)
	cc.mix_rule = 0
	RaidSiteBuilder.apply(s0, K, snap, cc)
	cc.mix_rule = 1
	RaidSiteBuilder.apply(s1, K, snap, cc)
	assert_eq(s1.d["hpPct"], s0.d["hpPct"], "the unit health does not depend on the mix")
	assert_eq((s1.d["waves"] as Array).map(func(w: Array) -> int: return w.size()), (s0.d["waves"] as Array).map(func(w: Array) -> int: return w.size()), "wave sizes")


func test_solosplit_moves_units_across_lanes_from_heat_50() -> void:
	cc.solo_split = 1
	var done: int = 0
	for r in fix:
		var s: BRaidState = _state(r)
		var lanes: int = int(s.d["lanes"])
		if lanes < 2:
			continue
		RaidSiteBuilder.mix_apply(s, K, 7, cc.heat_raid2, cc)
		for w in s.d["waves"]:
			for i in (w as Array).size():
				assert_eq(w[i]["lane"], 1 + (i % lanes), "unit %d on lane %d" % [i, 1 + (i % lanes)])
		var s25: BRaidState = _state(r)
		var before: Array = (s25.d["waves"] as Array).duplicate(true)
		RaidSiteBuilder.mix_apply(s25, K, 7, 0, cc)
		for wi in before.size():
			for i in (before[wi] as Array).size():
				assert_eq(s25.d["waves"][wi][i]["lane"], before[wi][i]["lane"], "Heat 25: no split")
		done += 1
	assert_gt(done, 0, "a fixture raid with two or more lanes")


func test_hq_cap_100_is_the_whole_hq() -> void:
	assert_eq(RaidSiteBuilder.hq_cap(40, cc), 40, "hqRaidCapPct 100: no per-raid cap")
	cc.hq_raid_cap_pct = 20
	assert_eq(RaidSiteBuilder.hq_cap(40, cc), 8, "hqRaidCapPct 20: the v58-2 cap")
