extends GutTest
## v2 port S7 (rules tier full, about 2 bot netruns twice): a seeded v2 Solace campaign played HQ -> netrun -> story raid
## -> HQ -> netrun -> raid -> HQ, every fight by the greedy bot, the raids by the automatic defense, a fixed HQ policy
## (install a Safehouse and station the second operative, repair DOWN Sites, patch home, CLEAN, recruit when nobody can
## run). The same seed reproduces the campaign hash at every step. The test config sets the raid backstop to 1 netrun so
## the second raid follows the second netrun (a copy; the shipped config is never changed).

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const CAMPAIGN_SEED := 9
const BOT_SEED := 3

var _cfg: CampaignConfigData
var _corp: CorporationData
var _resolver: CombatResolver


func before_all() -> void:
	_cfg = CombatFixture.config().duplicate() as CampaignConfigData
	_cfg.tide_raid_backstop_netruns = 1
	_corp = ContentRegistry.get_content(&"solace") as CorporationData
	_resolver = CombatResolver.new(_cfg, GridFixture.lookup())


func _netrun(c: CampaignState, n: int) -> NetrunSession:
	var ready := CampaignRules.ready_operatives(c)
	if ready.is_empty():
		CampaignRules.recruit(c, _cfg, ContentRegistry.get_content(&"breaker") as ClassData)
		ready = CampaignRules.ready_operatives(c)
	var site := D.site_id(c)
	var s := NetrunSession.start(_resolver, c, ready[0].id, 1, site, 1000 + n, _corp, &"", NetrunWaves.MODEL_WAVES)
	D.play_run(s, WavesBot.Policy.GREEDY, BOT_SEED + n)
	return s


func _hq_step(c: CampaignState, log: Array) -> void:
	var lookup := _resolver.lookup
	var down: Array = []
	for id in c.grid.sites:
		if c.grid.is_claimed(id) and int(c.grid.site(id).get("condition", 0)) == GridState.Condition.DOWN:
			down.append(id)
	IdSort.sort_ids(down)
	for id in down:
		CampaignRules.repair(c, _cfg, lookup, id)
	CampaignRules.repair_home(c, _cfg)
	if SolaceTideCampaign.clean_error(c, _cfg) == "":
		SolaceTideCampaign.clean(c, _cfg)
	var cleared: Array = []
	for id in c.grid.sites:
		if c.grid.is_cleared(id):
			cleared.append(id)
	IdSort.sort_ids(cleared)
	for id in cleared:
		if CampaignRules.claim_error(c, _corp, _cfg, lookup, id, &"safehouse") == "":
			CampaignRules.claim(c, _corp, _cfg, lookup, id, &"safehouse")
			var ready := CampaignRules.ready_operatives(c)
			if ready.size() > 1:
				CampaignRules.station(c, lookup, ready[ready.size() - 1].id, id)
			break
	log.append(c.state_hash())


func _raid(c: CampaignState, log: Array) -> Dictionary:
	var pending: Dictionary = c.pending_raids[0]
	var raid := SolaceTideRaid.open(c, _corp, _cfg, pending)
	c.pending_raids.erase(pending)
	var events: Array[Dictionary] = []
	if not raid.over:
		raid.plan_auto()
		var forecast := raid.preview()
		events = raid.resolve()
		log.append(forecast.size())
	log.append(c.state_hash())
	return {"pending": pending, "events": events}


## The loop; returns [campaign, the hash log, the two raids' pending entries].
func _play() -> Array:
	var c := CampaignRules.new_campaign(_corp, _cfg, _resolver.lookup, CAMPAIGN_SEED,
		ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())
	c.combat_model = NetrunWaves.MODEL_WAVES
	var log: Array = [c.state_hash()]
	var raids: Array = []
	for n in 2:
		var s := _netrun(c, n)
		log.append(s.run.state_hash())
		log.append(c.state_hash())
		if c.pending_raids.is_empty() or c.is_over():
			break
		_hq_step(c, log)
		raids.append(_raid(c, log)["pending"])
		if c.is_over():
			break
		_hq_step(c, log)
	return [c, log, raids]


func test_a_seeded_v2_hq_loop_with_two_raids_reproduces() -> void:
	var a := _play()
	var b := _play()
	var c: CampaignState = a[0]
	var raids: Array = a[2]
	assert_eq(raids.size(), 2, "a story raid after netrun 1, a cadence raid after netrun 2")
	if raids.size() == 2:
		assert_eq(int(raids[0]["source"]), RC.RaidTriggerSource.STORY)
		assert_ne(String(raids[1]["cadence"]), SolaceTideCampaign.REASON_STORY)
	assert_eq(c.raids_won + c.raids_lost, raids.size())
	assert_eq(a[1], b[1], "every step's hash reproduces")
	assert_eq(c.state_hash(), (b[0] as CampaignState).state_hash())
	assert_true(c.is_v2())
	gut.p("S7 loop: runs %d done %d deaths %d raids won %d lost %d heat %d schematics %d" % [c.runs_started, c.runs_completed,
		c.deaths, c.raids_won, c.raids_lost, c.heat, c.schematics])
