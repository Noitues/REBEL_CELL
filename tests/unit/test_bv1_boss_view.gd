extends GutTest
## BV1: the AUTOCLAVE boss on the fight screen and its dev entry. A boss1 scenario is built into a campaign boss fight (BBoss1Builder),
## the fight view draws its panel and marks, END TURN seals a wedge, a dev toggle changes the abilities that are on (dev move
## `dev:b1held:<site>:<0|1>`), a sealed wedge's refusal is worded, and bossProto 0 shows nothing of it.

const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SCENARIO := "boss1-block-ok-h3"
const SIZE := Vector2(1280, 720)
const MAX_ENDS := 6

var _keep: int = 0


func before_each() -> void:
	_keep = TakeoverContent.shared().lv("bossProto")
	TakeoverContent.shared().levers["bossProto"] = 1
	BJumpDriver.enable()


func after_each() -> void:
	TakeoverContent.shared().levers["bossProto"] = _keep
	BView.free_buried()


func _boss_session() -> BCampaignSession:
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS, Callable(), FwSeamConfigData.FIGHT_TAKEOVER)
	if gs == null:
		return null
	return gs if BBoss1Builder.swap(gs, SCENARIO) else null


func test_the_scenario_builds_a_boss1_fight() -> void:
	var gs: BCampaignSession = _boss_session()
	assert_not_null(gs, "a campaign at its boss fight takes the scenario")
	var s: TakeoverState = gs.ss.fs.s
	assert_true(TakeoverBoss1.on(s), "an AUTOCLAVE fight")
	assert_eq((s.b1["held"] as Dictionary).keys().size(), 3, "the spec's three held sites")
	assert_eq(s.deck.hand.size() + s.deck.draw.size(), BBoss1Builder.deck_of(BBoss1Builder.scenario(SCENARIO)["spec"]["deck"], TakeoverContent.shared()).size(), "its deck")
	assert_eq(BBoss1Builder.deck_of(["RICOCHET++", "BREACH"], TakeoverContent.shared())[0].up, 2, "'++' = upgraded twice")
	assert_true(BBoss1Scenarios.list_any().size() > 0)


func test_every_scenario_card_exists() -> void:
	var C := TakeoverContent.shared()
	for sc in BBoss1Scenarios.list_any():
		for c in BBoss1Builder.deck_of(sc["spec"]["deck"], C):
			assert_not_null(C.card(c.k), "%s: card %s" % [sc["id"], c.k])


func test_view_draws_the_boss_end_turn_seals_a_wedge_and_a_toggle_changes_abilities() -> void:
	var gs: BCampaignSession = _boss_session()
	assert_not_null(gs)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = SIZE
	v.set("dev", true)  # BOSSUI1: the site toggles are dev only
	v.intent.connect(func(m: String) -> void:
		gs.move(m)
		v.call("refresh", gs))
	v.call("refresh", gs)
	v.call("flush_pencil")
	var panel := v.get_node_or_null("Boss1Panel") as Boss1Panel
	assert_not_null(panel, "the boss panel is on the fight screen")
	var pen := v.get_node("PencilLayer").get_node("Pencil") as PencilSet
	assert_not_null(pen.mark("b1_bar_%d" % int(TakeoverBoss1.barriers(gs.ss.fs.s, gs.K)[0])), "the barrier is drawn")
	var out: Array = gs.ss.fs.s.b1["out"]
	assert_false(out.is_empty(), "a quarantine outline is coming")
	assert_not_null(pen.mark("b1_out_%d" % int(out[0])), "the outline is drawn")
	assert_string_contains((panel.find_child("Rows", true, false) as Control).tooltip_text, "QUARANTINE COMING")  # VP1: the words are the hover
	# END TURN: a seal appears
	var sealed_before: int = gs.ss.fs.s.sealed.size()
	var ends: int = 0
	while gs.ss.fs.s.sealed.is_empty() and gs.ss.fs.s.outcome == "" and ends < MAX_ENDS:
		assert_true(bool(gs.move("end")["ok"]))
		ends += 1
	assert_gt(gs.ss.fs.s.sealed.size(), sealed_before, "END TURN seals the outlined wedge")
	v.call("refresh", gs)
	v.call("flush_pencil")
	var i: int = int(gs.ss.fs.s.sealed[0])
	assert_not_null(pen.word_of("b1_life_%d" % i), "the seal's life is written on it")
	# a dev toggle: a held site goes off, its ability comes on
	var on_before: Array = TakeoverBoss1.abilities_on(gs.ss.fs.s, gs.K)
	var tg := panel.find_child("Toggle_A3", true, false) as CheckBox
	assert_not_null(tg)
	tg.button_pressed = false
	assert_ne(TakeoverBoss1.abilities_on(gs.ss.fs.s, gs.K), on_before, "A3 let go: its ability is on")
	assert_true(TakeoverBoss1.abilities_on(gs.ss.fs.s, gs.K).has("AC_BARRIER2"))


func test_a_sealed_wedge_refusal_is_worded() -> void:
	var gs: BCampaignSession = _boss_session()
	assert_not_null(gs)
	var s: TakeoverState = gs.ss.fs.s
	var i: int = int((s.b1["out"] as Array)[0])
	s.sealed.append(i)
	(s.b1["life"] as Dictionary)[i] = 2
	var line: String = Boss1Panel.sealed_why(s, i)
	assert_string_contains(line, "sealed by the quarantine")
	assert_string_contains(line, "2 turns")
	var lines: Array[String] = Boss1Panel.lines(s, gs.K, null, line)
	assert_string_contains(lines[1], line)


func test_every_corp_wedge_sealed_names_end_turn_the_only_move() -> void:
	var gs: BCampaignSession = _boss_session()
	assert_not_null(gs)
	var s: TakeoverState = gs.ss.fs.s
	assert_false(Boss1Pen.all_corp_sealed(s))
	for k in s.segs.size():
		if s.segs[k].owner == TakeoverSegmentState.OWNER_CORP and not s.sealed.has(k):
			s.sealed.append(k)
	assert_true(Boss1Pen.all_corp_sealed(s))
	assert_string_contains(Boss1Panel.lines(s, gs.K, null, "")[1], "END TURN is your only move")


func test_no_boss_panel_on_a_plain_fight() -> void:
	var camp0: int = TakeoverContent.shared().lv("boss1Camp")
	TakeoverContent.shared().levers["boss1Camp"] = 0  # SY34: at boss1Camp 0 the campaign HQ fight is the stub
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS, Callable(), FwSeamConfigData.FIGHT_TAKEOVER)
	assert_not_null(gs)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = SIZE
	v.call("refresh", gs)
	v.call("flush_pencil")
	assert_null(v.get_node_or_null("Boss1Panel"), "the campaign's HQ fight stays the stub: no AUTOCLAVE panel")
	TakeoverContent.shared().levers["boss1Camp"] = camp0
