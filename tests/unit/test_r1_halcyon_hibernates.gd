extends GutTest
## R1 (designer 2026-10-30): Halcyon hibernates. No Solace campaign path reaches the Eye rules (rule 16, the gaze, the Blade):
## a Solace netrun, the HQ ladder and the breach leave the Halcyon theme state untouched through a won fight.

const D := preload("res://tests/helpers/waves_netrun_driver.gd")


func _untouched(s: NetrunSession, label: String) -> void:
	var h := s.run.corp_theme.halcyon
	assert_eq([h.hq_alert, h.eye_step, h.entered_state, h.hq, h.spotted_level], [0, 0, 0, false, 0], "%s: the Eye state is idle" % label)
	assert_eq(s.eye_blade_level(), 0, "%s: no Blade" % label)
	assert_eq(s.campaign.corp_theme.halcyon.eye_step if "eye_step" in s.campaign.corp_theme.halcyon else 0, 0, "%s: the campaign Eye did not turn" % label)


func test_solace_is_not_halcyon_and_its_runs_never_touch_the_eye() -> void:
	var solace := ContentRegistry.get_content(&"solace") as CorporationData
	assert_false(EyeRules.applies(solace))
	var s := D.start(D.campaign(), 5)
	_untouched(s, "netrun, launch")
	s.enter_node(s.available_nodes()[0])
	assert_true(s.in_combat())
	s.waves.state.run_hp = 9999
	D.play_fight(s, WavesBot.Policy.GREEDY, 3)
	_untouched(s, "netrun, a won fight")
	var c := D.campaign()
	var l := NetrunSession.start_hq_ladder(CombatFixture.resolver(), c, c.roster[0].id, &"t1_a", 4, 5, solace)
	l.run.corp_theme.solace.front_milli = -90000
	l.enter_node(l.available_nodes()[0])
	l.waves.state.run_hp = 9999
	D.play_fight(l, WavesBot.Policy.GREEDY, 3)
	_untouched(l, "ladder, a won fight")
