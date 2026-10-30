extends GutTest
## Horizontal pass 3 fixes (GAP_ANALYSIS H3): lost-raid Heat names the next raid for the
## corporation, a built REBEL_CELL's elite pool is its own Mirrors only, Mirror and final
## final numbers come from the config, the boss launch message (v2 port S10: the pad and combat-scene tests are gone).

var _resolver: GameContext
var _cfg: CampaignConfigData
var _lookup: ContentLookup


func before_all() -> void:
	_resolver = CombatFixture.resolver()
	_cfg = CombatFixture.config()
	_lookup = GridFixture.lookup()


func test_a_clean_defenses_heat_names_the_next_raid_for_the_corporation() -> void:
	var corp := ContentRegistry.get_content(&"meridian") as CorporationData
	var c := CampaignRules.new_campaign(corp, _cfg, _lookup, 3, ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())
	HeatRules.add_heat(c, 26, _cfg, "test")
	c.heat = 50 - _cfg.clean_defense_heat
	# D27: only a clean defense gains Heat; the Heat it adds can queue the next raid, which is named.
	var events := HeatRules.add_heat(c, _cfg.clean_defense_heat, _cfg, "clean defense")
	CampaignRules.name_pending_raids(c, _lookup, events)
	var names := []
	for e in events:
		if e.get("type", "") == "raid_pending":
			names.append(e["text"])
	assert_true(names.has("Raid incoming: Route Audit."), "%s" % [names])


func test_a_built_rebel_cells_elites_are_its_own_mirrors_only() -> void:
	var template := ContentRegistry.get_content(&"rebel_cell") as CorporationData
	var lookup := GridFixture.lookup()
	var first := RebelCellBuilder.build(template, {"classes": ["breaker"], "daemons": [], "nodes": ["relay"], "assets": ["turret"]}, lookup)
	lookup.add(first)
	var second := RebelCellBuilder.build(template, {"classes": ["ghost"], "daemons": [], "nodes": ["relay"], "assets": ["turret"]}, lookup)
	lookup.add(second)
	var resolver := GameContext.new(_cfg, lookup)
	var c := CampaignRules.new_campaign(second, _cfg, lookup, 3, ContentRegistry.get_content(&"ghost") as ClassData, GridFixture.home_node())
	var s := NetrunSession.start(resolver, c, c.roster[0].id, 1, &"r1_a", 5, second)
	assert_eq(s.pools()["elites"], [&"rc_mirror_ghost"], "the earlier Mirror Breaker does not leak in")


func test_final_final_comes_from_the_config() -> void:
	var p := ProfileState.new()
	var corps := [&"solace", &"meridian"]
	for id in corps + [&"rebel_cell"]:
		p.best_ice_by_corp[String(id)] = 5
	assert_true(Achievements.check(p, null, corps, 5).has(&"final_final"))
	assert_false(Achievements.check(p, null, corps, 6).has(&"final_final"))


func test_the_boss_needs_a_path_once_the_exploits_are_in() -> void:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var cls := ContentRegistry.get_content(&"breaker") as ClassData
	var c := CampaignRules.new_campaign(corp, _cfg, _lookup, 3, cls, GridFixture.home_node())
	c.roster[0].rank = 3
	var boss := CampaignRules.site_data(corp, corp.city_grid.boss_site_id)
	assert_true(CampaignRules.launch_error(c, corp, _cfg, c.roster[0], cls, boss).contains("Exploits"))
	c.exploits = [RC.ExploitType.INTEL, RC.ExploitType.BREACH, RC.ExploitType.VIRUS]
	assert_true(CampaignRules.launch_error(c, corp, _cfg, c.roster[0], cls, boss).contains("cleared or claimed Site next to it"))
