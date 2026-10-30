extends GutTest
## Designer answers to M3 (2026-09-24): tier scaling hits mini-bosses and the boss, the
## final Rack holds a mini-boss, raids interrupt a run between map nodes, station bonuses
## scale with Rank. v2 port S10: the wheel-fight tests (tier-scaled enemy HP, the Mk2 core) are gone; fights are Waves.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")


var _cfg: CampaignConfigData
var _lookup: ContentLookup
var _corp: CorporationData
var _breaker: ClassData


func before_all() -> void:
	_cfg = CombatFixture.config()
	_lookup = GridFixture.lookup()
	_corp = ContentRegistry.get_content(&"solace") as CorporationData
	_breaker = ContentRegistry.get_content(&"breaker") as ClassData


func before_each() -> void:
	RaidModelFixture.use_resolver()  # Phase 2b: Solace is the resolver's carrier here (raid views of the tide are Phase 3)
	RunManager.save_slot = "gut_test"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RaidModelFixture.restore()
	RunManager.delete_save()
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true


func _path_to_final(s: NetrunSession) -> Array[StringName]:
	var prev := {}
	var queue: Array[StringName] = s.available_nodes().duplicate()
	for id in queue:
		prev[id] = &""
	while not queue.is_empty():
		var id: StringName = queue.pop_front()
		if id == s.run.map.final_node_id():
			var path: Array[StringName] = []
			var cur := id
			while cur != &"":
				path.push_front(cur)
				cur = prev[cur]
			return path
		for n in s.run.map.get_node(id)["next"]:
			if not prev.has(n):
				prev[n] = id
				queue.append(n)
	return []


func _settle(s: NetrunSession) -> void:
	var guard := 0
	while not s.run.is_over() and s.run.phase != RunState.Phase.MAP and guard < 200:
		guard += 1
		match s.run.phase:
			RunState.Phase.COMBAT:
				D.play_turn(s, WavesBot.Policy.GREEDY, 7)
			RunState.Phase.REWARD:
				s.skip_reward()
			RunState.Phase.EVENT:
				s.choose_event_option(s.current_event().choices.size() - 1)
			RunState.Phase.SHOP:
				s.leave_shop()
			RunState.Phase.REST:
				s.leave_rest()
			RunState.Phase.WORKSHOP:
				s.leave_workshop()
			RunState.Phase.RAID:
				s.raid_fight()

func test_a_threshold_raid_during_a_run_is_fought_as_an_interlude() -> void:
	RunManager.new_campaign(33)
	var c := RunManager.campaign
	c.heat = 25 - _cfg.elite_heat
	var s := RunManager.start_run()
	assert_eq(s.run.phase, RunState.Phase.MAP, "no raid pending at launch")
	# Find an elite Router (its entry Heat crosses 25 -> raid queued).
	var target: StringName = &""
	var path: Array[StringName] = []
	var prev := {}
	var queue: Array[StringName] = s.available_nodes().duplicate()
	for id in queue:
		prev[id] = &""
	while not queue.is_empty() and target == &"":
		var id: StringName = queue.pop_front()
		var node := s.run.map.get_node(id)
		if node["elite"] and node["type"] == RC.InfilNodeType.ROUTER:
			target = id
			var cur := id
			while cur != &"":
				path.push_front(cur)
				cur = prev[cur]
			break
		for n in node["next"]:
			if not prev.has(n):
				prev[n] = id
				queue.append(n)
	assert_ne(target, &"", "an elite Router exists")
	for id in path:
		s.enter_node(id)
		if id == target:
			break
		_settle(s)
	assert_eq(c.heat, 25)
	assert_eq(c.pending_raids.size(), 1, "the Heat 25 raid is queued")
	assert_true(s.in_combat(), "the node's fight comes first")
	# Finish the fight and its rewards: the raid interrupts before the map.
	var guard := 0
	while (s.in_combat() or s.run.phase == RunState.Phase.REWARD) and guard < 100:
		guard += 1
		if s.in_combat():
			D.play_turn(s, WavesBot.Policy.GREEDY, 7)
		else:
			s.skip_reward()
	assert_eq(s.run.phase, RunState.Phase.RAID, "raid interlude between map nodes")
	assert_true(s.in_raid())
	assert_eq(s.available_nodes().size(), 0, "no moving during the raid")
	s.run.unbanked_assets.append(&"turret")
	c.grid.sites[&"t1_a"]["status"] = GridState.SiteStatus.CLEARED
	c.schematics = 100
	CampaignRules.claim(c, _corp, _cfg, _lookup, &"t1_a", &"firewall_relay")
	assert_true(c.grid.is_claimed(&"t1_a"))
	assert_eq(c.pending_raids.size(), 2, "the claim provoked a second raid")
	var events := s.raid_deploy_run_asset(s.run_assets().find(&"turret"), &"t1_a")
	assert_eq(events[0]["type"], "deployed", "the run's own asset can be deployed mid-run")
	assert_eq(c.grid.assets_on(&"t1_a"), [&"turret"])
	assert_false(s.run_assets().has(&"turret"), "it left the run's inventory")
	var projection := s.raid_projection()
	assert_not_null(projection)
	# Save mid-interlude and resume identically.
	RunManager.after_step()
	var hash_before := s.state_hash()
	RunManager.reset()
	assert_true(RunManager.resume())
	s = RunManager.netrun
	c = RunManager.campaign
	assert_eq(s.state_hash(), hash_before)
	assert_true(s.in_raid())
	s.raid_fight()
	assert_eq(c.last_raid["home_after"], projection.home_after, "projection == playout mid-run")
	assert_eq(c.pending_raids.size(), 1, "the claim raid is still queued")
	assert_true(s.in_raid(), "back-to-back interludes")
	s.raid_fight()
	assert_eq(c.pending_raids.size(), 0)
	assert_eq(s.run.phase, RunState.Phase.MAP, "back to the map after the raids")
	RunManager.after_step()
	assert_eq(RunManager.profile.raids_won + RunManager.profile.raids_lost, 2, "profile counted both mid-run raids once")
	assert_eq(c.grid.assets_on(&"t1_a"), [&"turret"], "the deployed asset persists on the node")


func test_home_server_loss_during_an_interlude_aborts_the_run() -> void:
	RunManager.new_campaign(34)
	var c := RunManager.campaign
	var s := RunManager.start_run()
	c.grid.home_integrity = 1
	c.pending_raids.append({"raid_id": "raid_heat_25", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "heat": 25})
	s.enter_node(s.available_nodes()[0])
	_settle(s)
	assert_true(s.run.is_over())
	assert_eq(s.run.outcome, RunState.Outcome.ABORTED)
	assert_eq(c.outcome, CampaignState.Outcome.LOST)
	RunManager.after_step()
	assert_eq(RunManager.profile.campaigns_lost, 1)


func test_station_bonus_scales_asset_damage_with_rank() -> void:
	var grid := GridFixture.chain_grid([&"r1"])
	var c := GridFixture.campaign(grid, {&"r1": &"firewall_relay"})
	c.recruit(_breaker, "Vex")
	GridFixture.deploy(c, &"r1", &"turret")
	var raid := GridFixture.raid(&"sb", [&"enforcer"])
	var plain := RaidResolver.resolve(c, grid, raid, _lookup, _cfg, [&"entry"])
	c.grid.site(&"r1")["stationed"] = "op_1"
	assert_eq(RaidResolver.station_damage_multiplier(c, c.grid, grid, _lookup, &"r1"), 1.5, "Rank 0: +50%")
	c.roster[0].rank = 3
	assert_eq(RaidResolver.station_damage_multiplier(c, c.grid, grid, _lookup, &"r1"), 2.0, "Rank 3: bonus x2 -> +100%")
	var boosted := RaidResolver.resolve(c, grid, raid, _lookup, _cfg, [&"entry"])
	var first_shot := {}
	for e in boosted.events:
		if e.get("type", "") == "shot" and e["asset"] == &"turret":
			first_shot = e
			break
	assert_eq(first_shot["damage"], 8, "turret 4 x 2.0")
	assert_true(boosted.threats_destroyed >= plain.threats_destroyed)
	# Adjacent Firewall Relay shares a Safehouse operative's bonus; a plain Relay does not.
	var grid2 := GridFixture.chain_grid([&"f1", &"s1"])
	var c2 := GridFixture.campaign(grid2, {&"f1": &"firewall_relay", &"s1": &"safehouse"})
	c2.recruit(_breaker, "Vex")
	c2.grid.site(&"s1")["stationed"] = "op_1"
	assert_eq(RaidResolver.station_damage_multiplier(c2, c2.grid, grid2, _lookup, &"f1"), 1.5, "Firewall Relay next to the Safehouse")
	assert_eq(RaidResolver.station_damage_multiplier(c2, c2.grid, grid2, _lookup, &"home"), 1.0, "home is not a Firewall Relay")

func _demo_run(site_id: StringName) -> RunState:
	var r := RunState.new()
	r.site_id = site_id
	return r
