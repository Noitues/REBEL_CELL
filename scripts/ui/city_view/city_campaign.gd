class_name CityCampaign
extends RefCounted
## The campaign as it is played today, told to the city view: the one place that knows both the rules and the city's places. It reads and works out
## nothing the rules do not say (`CampaignRules`), and changes nothing. New campaign rules need another of these, not another view.
##
## The city has fewer places than the campaign has sites (`RunWorld.place_of`): a place stands for the site that can be run there now, a lost one first,
## then by id; when that is done the next one of the same place comes up. The corporation's own server is their HQ, our home our HQ.

## The words under the sign of a picked place.
const GROUND := "GROUND"
const LESS_HEAT := "LESS HEAT"
const HEALTH_STEPS := 10

var model := CityViewModel.new()
## Which campaign site a run at a place goes to: place -> site id. Only places that can be taken.
var runs: Dictionary[int, StringName] = {}
## All the campaign sites that lie at a place, by id: place -> Array[StringName].
var lies: Dictionary[int, Array] = {}
## The operatives in the order of `model.crew`.
var people: Array[StringName] = []


## `places`: id -> {name, kind, at} of the city's places (`TitleCity.places`). `way`: how a raid would come, `func(from: Vector2, to: Vector2) ->
## PackedVector2Array` (none: straight).
static func of(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, places: Dictionary, way: Callable = Callable()) -> CityCampaign:
	var out := CityCampaign.new()
	out._read(campaign, corp, config, lookup, places, way)
	return out


## The city's place of campaign site `id` (CityViewModel.NOWHERE: no such site).
static func place_of(corp: CorporationData, id: StringName) -> int:
	var site := corp.city_grid.get_site(id)
	if site == null:
		return CityViewModel.NOWHERE
	if id == corp.city_grid.home_site_id:
		return CityViewModel.HOME
	return CityViewModel.THEIRS if site.objective == RC.SiteObjective.CENTRAL_SERVER else RunWorld.place_of(corp, id).x


## Which of the boss's five powers Exploit `type` takes (-1: none).
static func power_of(type: int) -> int:
	return type - 1 if type > RC.ExploitType.NONE else -1


func _read(c: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, places: Dictionary, way: Callable) -> void:
	model.sites = places.duplicate(true)
	model.heat = c.heat
	model.money = c.schematics
	model.health = ceili(c.grid.home_integrity * float(HEALTH_STEPS) / maxi(1, c.grid.home_max_integrity))
	model.boss = TextDb.t(corp.final_boss, "display_name") if corp.final_boss != null else ""
	for type in c.exploits:
		var power := power_of(type)
		if power >= 0 and power < model.powers.size():
			model.powers[power] = false
	for t in config.heat_thresholds:
		if t != null and t.event_raid != null:
			model.lines.append(HeatRules.effective_heat(t, c, config))
	model.lines.sort()
	_ground(c, corp, config)
	var line := {"to": CityViewModel.HOME, "way": _way(way)}
	if not c.pending_raids.is_empty():
		model.raid = line
	_free(c, corp, config, lookup, line)
	_crew(c, corp)
	_goods(c, config)


func _ground(c: CampaignState, corp: CorporationData, config: CampaignConfigData) -> void:
	model.ours.append(CityViewModel.HOME)
	for s in corp.city_grid.sites:
		if s == null:
			continue
		var place := place_of(corp, s.id)
		if not lies.has(place):
			lies[place] = []
		lies[place].append(s.id)
		if c.grid.is_taken(s.id) and not place in model.gone:
			model.gone.append(place)
		if (c.grid.is_cleared(s.id) or c.grid.is_claimed(s.id)) and not place in model.ours:
			model.ours.append(place)
		if place != CityViewModel.THEIRS and not place in model.near:
			model.near.append(place)
	for place in lies:
		IdSort.sort_ids(lies[place])
	for place in model.gone:  # one of its sites is lost: the place is
		model.ours.erase(place)
	IdSort.sort_ids(model.ours)
	IdSort.sort_ids(model.gone)
	IdSort.sort_ids(model.near)


func _free(c: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, raid: Dictionary) -> void:
	var can := CampaignRules.launchable_sites(c, corp, config)
	var lost := can.filter(func(s: SiteData) -> bool: return c.grid.is_taken(s.id))
	for s: SiteData in lost + can:
		var place := place_of(corp, s.id)
		if runs.has(place):
			continue
		runs[place] = s.id
		var brings := CampaignRules.clear_preview(c, corp, config, s, lookup)
		var gives: Array[String] = []
		if place == CityViewModel.THEIRS:
			model.open = true
		else:
			gives.append("place")
			model.sites[place]["gives"] = LESS_HEAT if s.objective == RC.SiteObjective.HEAT_REDUCTION else GROUND
		var facts := {"tier": s.tier, "heat": int(brings["heat"]), "gives": gives, "raid": raid if brings["raid"] else {}}
		if power_of(int(brings["exploit"])) >= 0:
			gives.append("boss")
			facts["power"] = power_of(int(brings["exploit"]))
		model.free[place] = facts


func _crew(c: CampaignState, corp: CorporationData) -> void:
	for op in c.living_operatives():
		people.append(op.id)
		var post := CampaignRules.stationed_site(c, op.id)
		model.crew.append({"sign": op.name.to_upper(), "cls": String(op.class_id), "site": place_of(corp, post) if post != &"" else CityViewModel.NOWHERE,
			"lost": false, "level": false, "pull_out": 0})


func _goods(c: CampaignState, config: CampaignConfigData) -> void:
	var hurt := c.grid.home_integrity < c.grid.home_max_integrity
	var points := maxi(1, floori(c.schematics / maxf(0.0001, CampaignRules.home_repair_point_cost(c, config))))  # with too little it mends what that buys
	model.goods = [{"do": "repair", "price": CampaignRules.home_repair_price(c, config, points), "can": hurt},
		{"do": "recruit", "price": CampaignRules.rookie_price(c, config), "can": true}]


func _way(way: Callable) -> PackedVector2Array:
	var home: Vector2 = model.sites[CityViewModel.HOME]["at"]
	return way.call(GenomeCore.SITE, home) if way.is_valid() else PackedVector2Array([GenomeCore.SITE, home])
