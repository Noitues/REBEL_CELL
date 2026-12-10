extends GutTest
## BOSSUI1: the HQ boss screen shows the dev site toggles only on the dev strip, names each ability's site and OFF when the campaign holds
## it; the map's site -> ability tapes equal the rules' table and the held state matches the campaign.

const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SIZE := Vector2(1280, 720)

var _keep_camp: int = 0
var _keep_proto: int = 0


func before_each() -> void:
	var K := TakeoverContent.shared()
	_keep_camp = K.lv("boss1Camp")
	_keep_proto = K.lv("bossProto")
	BJumpDriver.enable()


func after_each() -> void:
	TakeoverContent.shared().levers["boss1Camp"] = _keep_camp
	TakeoverContent.shared().levers["bossProto"] = _keep_proto
	BView.free_buried()


func _boss_fight() -> BCampaignSession:
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS, Callable(), FwSeamConfigData.FIGHT_TAKEOVER)
	assert_not_null(gs, "the pilot reaches the HQ fight")
	return gs


func test_player_path_never_builds_the_dev_panel() -> void:
	var gs: BCampaignSession = _boss_fight()
	if gs == null or not TakeoverBoss1.on(gs.c.fight):
		pending("the HQ fight is not the AUTOCLAVE for this seed")
		return
	var v: Control = add_child_autofree(VIEW.new())
	v.size = SIZE
	v.call("refresh", gs)
	v.call("flush_pencil")
	var panel := v.get_node_or_null("Boss1Panel") as Boss1Panel
	assert_not_null(panel)
	assert_null(panel.find_child("DevHead", true, false), "no DEV head on the player path")
	assert_null(panel.find_child("Toggle_A3", true, false), "no toggles on the player path")
	v.set("dev", true)
	v.call("refresh", gs)
	v.call("flush_pencil")
	assert_not_null(panel.find_child("Toggle_A3", true, false), "the dev strip builds them")


func test_boss_screen_lines_name_the_site_and_show_off_when_held() -> void:
	var gs: BCampaignSession = _boss_fight()
	if gs == null or not TakeoverBoss1.on(gs.c.fight):
		pending("the HQ fight is not the AUTOCLAVE for this seed")
		return
	var s: TakeoverState = gs.c.fight
	var held: Dictionary = s.b1["held"]
	var rows: Array[Dictionary] = Boss1Panel.ability_rows(s, gs.K)
	assert_eq(rows.size(), gs.K.boss1_abilities.size(), "one line per ability")
	for r in rows:
		assert_string_contains(String(r["line"]), String(r["site"]), "the line names its site")
		assert_eq(bool(r["off"]), held.has(String(r["site"])), "OFF = the site is held (%s)" % r["site"])
		assert_eq(String(r["line"]).ends_with("OFF"), bool(r["off"]))


func test_map_pairs_equal_the_rules_table_and_held_matches_the_campaign() -> void:
	var gs: BCampaignSession = _boss_fight()
	if gs == null:
		return
	var K: TakeoverContent = gs.K
	K.levers["boss1Camp"] = 1
	var pairs: Array[Dictionary] = BBossTape.pairs(K)
	assert_eq(pairs.size(), K.boss1_abilities.size())
	for k in pairs.size():
		assert_eq(String(pairs[k]["site"]), String(K.boss1_abilities[k]["site"]))
		assert_eq(String(pairs[k]["id"]), String(K.boss1_abilities[k]["id"]))
	var tapes: Array[Dictionary] = BBossTape.tapes(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)
	if TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS).is_empty():
		assert_true(tapes.is_empty(), "no tapes when the HQ boss is not the AUTOCLAVE")
		return
	assert_eq(tapes.size(), pairs.size())
	for t in tapes:
		var claimed: bool = false
		for s in gs.c.sites:
			if String(s["id"]) == String(t["site"]):
				claimed = String(s["state"]) == "claimed"
		assert_eq(bool(t["off"]), claimed, "tape %s struck = the site is claimed" % t["site"])
