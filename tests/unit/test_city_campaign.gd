extends GutTest
## Today's campaign as the city view sees it (`CityCampaign`): every fact is the rules' own, every site that can be run has its place, nothing is changed.

const PLACES := "res://content/city/districts.json"

var _lookup: ContentLookup
var _config: CampaignConfigData
var _corp: CorporationData
var _campaign: CampaignState


func before_each() -> void:
	RunManager.reset()
	RunManager.save_slot = "gut_city_campaign"
	_lookup = RunManager.lookup()
	_config = RunManager.config()
	_start(&"solace")


func after_each() -> void:
	RunManager.delete_save()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()


func _start(corp: StringName) -> void:
	_corp = _lookup.get_content(corp) as CorporationData
	var home := _lookup.get_content(RunManager.DEFAULT_HOME) as HomeServerVariantData
	_campaign = CampaignRules.new_campaign(_corp, _config, _lookup, 1, _lookup.get_content(RunManager.DEFAULT_CLASS) as ClassData, home.core, 0, home)


func _seen() -> CityCampaign:
	return CityCampaign.of(_campaign, _corp, _config, _lookup, TitleCity.places(PLACES))


func _win(site: StringName) -> void:
	var run := RunState.new()
	run.site_id = site
	run.kind = CampaignRules.run_kind_for(_campaign, CampaignRules.site_data(_corp, site))
	CampaignRules.on_run_completed(_campaign, _corp, _config, run, _lookup)


func test_a_new_campaign_stands_in_the_city_as_the_rules_have_it() -> void:
	var before := JSON.stringify(_campaign.to_dict())
	var c := _seen()
	assert_eq(JSON.stringify(_campaign.to_dict()), before, "nothing is changed")
	assert_eq(c.model.ours, [CityViewModel.HOME] as Array[int])
	assert_false(c.model.open)
	assert_eq(c.model.health, 10)
	assert_eq(c.model.crew.size(), _campaign.roster.size())
	assert_eq(c.model.crew[0]["cls"], "breaker")
	assert_true(c.model.raid.is_empty())
	assert_false(c.model.free.is_empty())
	for place: int in c.model.free:
		var site := CampaignRules.site_data(_corp, c.runs[place])
		var brings := CampaignRules.clear_preview(_campaign, _corp, _config, site, _lookup)
		assert_eq(c.model.free[place]["tier"], site.tier)
		assert_eq(c.model.free[place]["heat"], brings["heat"])
		assert_eq(not (c.model.free[place]["raid"] as Dictionary).is_empty(), brings["raid"])
		assert_eq(CityCampaign.place_of(_corp, site.id), place)
		if place != CityViewModel.THEIRS:
			assert_eq(c.model.sites[place]["gives"] == CityCampaign.EXPLOIT, int(brings["exploit"]) >= 0)


func test_every_site_that_can_be_run_is_reached_through_its_place() -> void:
	for corp: StringName in [&"solace", &"halcyon"]:
		_start(corp)
		for turn in 60:
			var can := CampaignRules.launchable_sites(_campaign, _corp, _config)
			if can.is_empty() or _campaign.is_over():
				break
			var c := _seen()
			for s in can:
				assert_true(c.runs.has(CityCampaign.place_of(_corp, s.id)), "%s has a place to be taken" % s.id)
			var places := c.runs.keys()
			places.sort()
			_win(c.runs[places[0]])
			_campaign.pending_raids.clear()
		assert_true(CampaignRules.launchable_sites(_campaign, _corp, _config).is_empty() or _campaign.is_over(), "%s can be played to its end" % corp)


func test_a_run_that_is_won_makes_the_place_ours_and_a_lost_site_comes_first() -> void:
	var place: int = _seen().runs.keys()[0]
	var site: StringName = _seen().runs[place]
	_win(site)
	var c := _seen()
	assert_has(c.model.ours, place)
	assert_eq(c.model.heat, _campaign.heat)
	_campaign.grid.site(site)["status"] = GridState.SiteStatus.TAKEN
	c = _seen()
	assert_has(c.model.gone, place)
	assert_does_not_have(c.model.ours, place)
	assert_eq(c.runs[place], site)


func test_a_raid_and_the_market_are_told() -> void:
	_campaign.pending_raids.append({"raid_id": "x", "site_id": ""})
	_campaign.grid.home_integrity -= 10
	_campaign.schematics = 0
	var c := _seen()
	assert_eq(c.model.powers, [true, true, true, true, true] as Array[bool], "today's rules know no powers")
	assert_eq(c.model.raid["to"], CityViewModel.HOME)
	assert_true(c.model.places().is_empty(), "a raid at hand: nobody is sent")
	assert_true(c.model.goods[0]["can"])
	assert_gt(int(c.model.goods[0]["price"]), 0)
	assert_eq(c.model.goods[1]["price"], CampaignRules.rookie_price(_campaign, _config))
	_campaign.schematics = 1000
	assert_eq(_seen().model.goods[0]["price"], CampaignRules.home_repair_price(_campaign, _config))


func test_their_server_is_their_hq() -> void:
	for s in _corp.city_grid.sites:
		if s.objective == RC.SiteObjective.CENTRAL_SERVER:
			assert_eq(CityCampaign.place_of(_corp, s.id), CityViewModel.THEIRS)
	assert_eq(CityCampaign.place_of(_corp, _corp.city_grid.home_site_id), CityViewModel.HOME)
	assert_eq(CityCampaign.place_of(_corp, &"nowhere"), CityViewModel.NOWHERE)
