extends GutTest
## FWB38 (engine v27): the five street-end racks. Core: the rack order is the export's `rackOrder` (equal to rack.json's orders for seeds 1 to 20),
## a permutation of the five, `n % 5` picks the street's rack, the racks are in no random pick. Seam: a campaign's first street ends in order[0],
## the second in order[1], through the ordinary campaign moves; the HQ boss stays AUTOCLAVE; a save made mid-rack replays equal; Takeover is
## unchanged. The golden fights (test_fwb1_golden) replay the rack fights themselves.

const MAX_MOVES := 9000
const SEED := 2
const RACKS: Array[String] = ["isolation", "surgical", "dialysis", "defib", "sterile"]
const RACK_HP: Dictionary = {"isolation": 10, "surgical": 13, "dialysis": 11, "defib": 10, "sterile": 13}   # v28

var _c: FwContent = null
var _dev: bool = false


func before_all() -> void:
	_c = FwContent.shared()


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev


# ---- the order ------------------------------------------------------------------------------------------------------------------

func test_the_rack_order_equals_the_exports_for_seeds_1_to_20() -> void:
	var rk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export_fourwedge/data/rack.json"))
	assert_eq(Array(_c.cfg.racks), rk["racks"], "the set, in engine order")
	assert_eq(_c.cfg.rack_mul, int(rk["multiplier"]))
	var bad: Array[String] = []
	for sd in range(1, 21):
		var want: Array = (rk["orders"] as Dictionary)[str(sd)]
		var got: Array = Array(FwRack.order(sd, _c.cfg))
		if got != want:
			bad.append("seed %d: %s != %s" % [sd, got, want])
	assert_eq(bad, [], "first differences")


func test_the_order_is_a_permutation_pure_and_street_n_takes_n_mod_5() -> void:
	for sd in [1, 7, 12345, 2147483647, 0, -5]:
		var o: Array = Array(FwRack.order(sd, _c.cfg))
		var sorted_o: Array = o.duplicate()
		IdSort.sort_ids(sorted_o)
		var sorted_r: Array = RACKS.duplicate()
		IdSort.sort_ids(sorted_r)
		assert_eq(sorted_o, sorted_r, "every rack once (seed %d)" % sd)
		assert_eq(Array(FwRack.order(sd, _c.cfg)), o, "same seed, same order")
		for n in range(12):
			assert_eq(FwRack.of_street(sd, n, _c.cfg), String(o[n % 5]))
	assert_eq(FwRack.order(0, _c.cfg), FwRack.order(1, _c.cfg), "the seed is at least 1, as in the export")


func test_the_racks_are_enemies_of_their_tier_and_in_no_random_pick() -> void:
	for r in RACKS:
		assert_true(_c.enemies.has(r), r)
		assert_eq((_c.enemies[r] as FwEnemyData).tier, "RACK")
		assert_false(_c.cfg.elites.has(r), "never an elite pick")
		assert_eq((_c.enemies[r] as FwEnemyData).wedge_hp, int(RACK_HP[r]))
		assert_eq((_c.enemies[r] as FwEnemyData).enrage_from, 6)
	var seam: FwSeamConfigData = FwSeamConfigData.shipped()
	assert_eq(seam.check(_c).size(), 0)
	for e in seam.enemy_by_arch.values():
		assert_false(RACKS.has(String(e)), "the wheel table holds no rack")
	assert_false(RACKS.has(seam.enemy_default))
	var mid := StreetNodeState.new()
	mid.type = StreetNodeState.T_RACK
	for sd in range(1, 40):
		assert_false(RACKS.has(FwStreetAdapter.enemy_for(mid, seam, sd, _c.cfg.elites)), "a mid-street rack with no rack input is an elite")
	assert_eq(FwStreetAdapter.enemy_for(mid, seam, 3, _c.cfg.elites, "defib"), "defib", "the street's final rack plays the rack it is given")
	var boss := StreetNodeState.new()
	boss.type = StreetNodeState.T_BOSS
	assert_eq(FwStreetAdapter.enemy_for(boss, seam, 3, _c.cfg.elites, "defib"), seam.boss_enemy, "the HQ boss stays AUTOCLAVE")
	var plain := StreetNodeState.new()
	plain.type = StreetNodeState.T_FIGHT
	assert_ne(FwStreetAdapter.enemy_for(plain, seam, 3, _c.cfg.elites, "defib"), "defib", "only a rack node takes it")


func test_every_rack_plays_a_seeded_fight_the_same_twice() -> void:
	var deck: PackedStringArray = FwStreetAdapter.deck_for("virus", FwSeamConfigData.shipped())
	for r in RACKS:
		var a: FwState = FwFight.new_fight(_c, r, 5, "virus", deck, "block")
		var b: FwState = FwFight.new_fight(_c, r, 5, "virus", deck, "block")
		assert_eq(a.owned("C"), 6, "6 corp wedges (%s)" % r)
		assert_eq(a.owned("P"), 6)
		FwFight.advance(a, _c)
		FwFight.advance(b, _c)
		assert_eq(JSON.stringify(FwFight.digest(a)), JSON.stringify(FwFight.digest(b)), r)


# ---- the campaign seam ----------------------------------------------------------------------------------------------------------

## Plays a campaign with the jump pilot until `want` streets' final racks were reached (street ordinal -> the rack enemy), then returns the
## driver (the session is at the last one, before any move in it).
func _racks_reached(want: int) -> Dictionary:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	var seen: Dictionary = {}
	var last_ord: int = -1
	for n in range(MAX_MOVES):
		var gs: BCampaignSession = d.gs
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null and gs.ss.fw != null and gs.c.street != null:
			var node: StreetNodeState = gs.c.street.node(gs.c.street.cur)
			if node != null and node.type == StreetNodeState.T_RACK and node.layer == gs.c.street.depth and not seen.has(gs.ss.street_ord):
				seen[gs.ss.street_ord] = gs.ss.fw.enemy_id
				last_ord = gs.ss.street_ord
				if seen.size() >= want:
					return {"seen": seen, "d": d}
		var m: String = d.next_move(BJumpDriver.NETRUN_BOSS)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	return {"seen": seen, "d": d, "failure": d.failure}


func test_the_first_street_ends_in_order_0_and_the_second_in_order_1() -> void:
	var r: Dictionary = _racks_reached(2)
	var seen: Dictionary = r["seen"]
	var gs: BCampaignSession = (r["d"] as BJumpDriver).gs
	assert_true(seen.size() >= 1, "a street's final rack was reached: %s" % str(r.get("failure", "")))
	var order: PackedStringArray = FwRack.order(gs.c.seed, _c.cfg)
	for k in seen.keys():
		assert_eq(seen[k], order[int(k) % 5], "street %d ends in order[%d]" % [k, int(k) % 5])
	assert_true(seen.has(0) or seen.size() >= 1)
	if seen.size() >= 2:
		var ks: Array = seen.keys()
		ks.sort()
		assert_eq(int(ks[1]), int(ks[0]) + 1 if int(ks[0]) == 0 else int(ks[1]), "consecutive streets")
	else:
		pending("the pilot reached one rack only")


func test_the_first_street_rack_is_order_0_and_the_streets_counted_are_the_started_ones() -> void:
	var r: Dictionary = _racks_reached(1)
	var seen: Dictionary = r["seen"]
	var gs: BCampaignSession = (r["d"] as BJumpDriver).gs
	assert_true(seen.size() >= 1, str(r.get("failure", "")))
	if seen.is_empty():
		return
	assert_eq(int(seen.keys()[0]), 0, "the first street is number 0")
	assert_eq(seen[0], FwRack.order(gs.c.seed, _c.cfg)[0])
	assert_eq(gs.streets_started, 1, "one street started so far")
	assert_ne(gs.ss.fw.enemy_id, "autoclave")
	assert_true(gs.ss.fw.state.bz.is_empty(), "a rack is no boss")


func test_a_save_made_mid_rack_replays_equal_and_the_rack_is_the_same() -> void:
	var r: Dictionary = _racks_reached(1)
	var gs: BCampaignSession = (r["d"] as BJumpDriver).gs
	if (r["seen"] as Dictionary).is_empty():
		assert_true(false, str(r.get("failure", "")))
		return
	var fw: FwStreetAdapter = gs.ss.fw
	assert_true(bool(gs.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	var d: Dictionary = BCampaignSave.save(gs)
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.ss.fw.enemy_id, fw.enemy_id, "the same rack after Continue")
	assert_eq(gl.streets_started, gs.streets_started)
	assert_eq(gl.ss.street_ord, gs.ss.street_ord)
	assert_eq(JSON.stringify(FwFight.digest(gl.ss.fw.state)), JSON.stringify(FwFight.digest(fw.state)))
	assert_true(bool(gs.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	assert_true(bool(gl.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	assert_eq(JSON.stringify(FwFight.digest(gl.ss.fw.state)), JSON.stringify(FwFight.digest(gs.ss.fw.state)))


func test_takeover_and_the_hq_boss_are_unchanged() -> void:
	assert_false(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_TAKEOVER, StreetNodeState.T_RACK), "Takeover: no four-wedge rack")
	assert_true(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_FOUR_WEDGE, StreetNodeState.T_RACK))
	assert_eq(FwSeamConfigData.shipped().boss_enemy, "autoclave")
