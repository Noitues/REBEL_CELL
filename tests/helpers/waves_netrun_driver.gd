class_name WavesNetrunDriver
extends RefCounted
## v2 port S5 test helper: builds a Solace campaign and a Waves netrun, and plays a netrun to its end with a fixed policy
## (the first open node, a WavesBot for every fight, the first reward option, PATCH at a REST, the first legal event
## choice, leave every shop). The bot's own stream is seeded from `bot_seed`, so a replay is exact.

const SITE_TIER := 1
## Steps before the driver gives up (a netrun is about 7 nodes; a fight is a few dozen actions).
const STEP_CAP := 1000


static func campaign(seed_value: int = 1) -> CampaignState:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	return CampaignRules.new_campaign(corp, CombatFixture.config(), GridFixture.lookup(), seed_value,
		ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())


static func site_id(c: CampaignState) -> StringName:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	for s in CampaignRules.launchable_sites(c, corp, CombatFixture.config()):
		if s.tier == SITE_TIER:
			return s.id
	return CampaignRules.launchable_sites(c, corp, CombatFixture.config())[0].id


static func start(c: CampaignState, run_seed: int) -> NetrunSession:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	return NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, SITE_TIER, site_id(c), run_seed, corp)


## A netrun at an explicit `tier` (the site stays the Tier 1 one: the tier is what the run rules read).
static func start_at_tier(c: CampaignState, run_seed: int, tier: int) -> NetrunSession:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	return NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, tier, site_id(c), run_seed, corp)


## Plays one turn of the live fight with `policy` (the bot seeded from the run's progress, so a resumed run plays the
## same turn) and lets the netrun settle it.
static func play_turn(s: NetrunSession, policy: WavesBot.Policy, bot_seed: int) -> void:
	var bot := WavesBot.make(s.waves_rules, policy, NetrunWaves.fight_stream(bot_seed + 100 * s.run.combats_won + s.waves.record.size()))
	bot.play_turn(s.waves)
	s.waves_after_change()


## Plays the live fight to its end with `policy` and settles it (the netrun's own seam).
static func play_fight(s: NetrunSession, policy: WavesBot.Policy, bot_seed: int) -> void:
	var guard := 0
	while s.waves != null and guard < STEP_CAP:
		guard += 1
		play_turn(s, policy, bot_seed)


## One step of the policy (a node entered, a fight turn, a reward, a page left). False when it cannot go on.
static func play_step(s: NetrunSession, policy: WavesBot.Policy, bot_seed: int) -> bool:
	match s.run.phase:
		RunState.Phase.MAP:
			var nodes := s.available_nodes()
			if nodes.is_empty():
				return false
			s.enter_node(nodes[0])
		RunState.Phase.COMBAT:
			play_turn(s, policy, bot_seed)
		RunState.Phase.REWARD:
			var got := s.choose_reward(0)
			if got.is_empty() or got[-1].get("type", "") == "refused":
				s.skip_reward(0)
		RunState.Phase.SHOP:
			s.leave_shop()
		RunState.Phase.REST:
			if s.rest_error() == "":
				s.rest_patch()
			s.leave_rest()
		RunState.Phase.WORKSHOP:
			s.leave_workshop()
		RunState.Phase.EVENT:
			_play_event(s)
		_:
			return false
	return true


## Plays the whole netrun; returns the steps taken (STEP_CAP when it did not finish).
static func play_run(s: NetrunSession, policy: WavesBot.Policy, bot_seed: int) -> int:
	var steps := 0
	while not s.run.is_over() and steps < STEP_CAP:
		steps += 1
		if not play_step(s, policy, bot_seed):
			break
	return steps


static func _play_event(s: NetrunSession) -> void:
	if not s.run.event_wheel.is_empty():
		s.event_wheel_commit()
		return
	var ev := s.current_event()
	if ev == null:
		return
	for i in ev.choices.size():
		if s.choice_error(ev.choices[i]) == "":
			s.choose_event_option(i)
			return
	s.choose_event_option(0)
