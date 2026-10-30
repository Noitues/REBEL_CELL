extends GutTest
## v2 port S5 (rules tier fast): a seeded full T1 netrun on Shifting Waves, played by the greedy bot from launch to its
## end, reproduces exactly (the run and the campaign), and the same netrun saved and resumed before every step (mid-fight
## included) ends the same.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const CAMPAIGN_SEED := 9
const RUN_SEED := 109
const BOT_SEED := 3

var _plain: Array = []


func before_all() -> void:
	_plain = _played(false)


func _played(resume_each_step: bool) -> Array:
	var c := D.campaign(CAMPAIGN_SEED)
	var s := D.start(c, RUN_SEED)
	var steps := 0
	while not s.run.is_over() and steps < D.STEP_CAP:
		if resume_each_step:  # a quit and resume before every step, mid-fight included
			s = NetrunSession.from_dict(CombatFixture.resolver(), c, s.to_dict(), s.corporation)
		steps += 1
		if not D.play_step(s, WavesBot.Policy.GREEDY, BOT_SEED):
			break
	return [s, c, steps]


func test_a_seeded_t1_netrun_played_by_the_greedy_bot_reproduces_exactly() -> void:
	var b: Array = _played(false)
	var sa: NetrunSession = _plain[0]
	assert_eq(sa.run.outcome, RunState.Outcome.COMPLETED, "this seed clears the final Rack")
	assert_lt(int(_plain[2]), D.STEP_CAP)
	assert_gt(sa.run.combats_won, 4, "a full run of fights")
	assert_eq(sa.run.state_hash(), (b[0] as NetrunSession).run.state_hash(), "the run replays exactly")
	assert_eq((_plain[1] as CampaignState).state_hash(), (b[1] as CampaignState).state_hash(), "so does the campaign")
	gut.p("T1 netrun: outcome %d, fights won %d, HP %d, steps %d" % [sa.run.outcome, sa.run.combats_won, sa.run.operative.hp, _plain[2]])


func test_a_netrun_saved_and_resumed_before_every_step_ends_the_same() -> void:
	var b: Array = _played(true)
	assert_true((b[0] as NetrunSession).run.is_over())
	assert_eq((_plain[0] as NetrunSession).run.state_hash(), (b[0] as NetrunSession).run.state_hash(), "resume anywhere, same run")
	assert_eq((_plain[1] as CampaignState).state_hash(), (b[1] as CampaignState).state_hash())
