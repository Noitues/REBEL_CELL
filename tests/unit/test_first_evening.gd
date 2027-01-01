extends GutTest
## A new campaign's first street has weaker elites, and its netrun fights are played with FwCardChangesData over the export; one begun before keeps both as they were.

const SEED := 5
const QUICK := "INCUBATE"


func _elite_node() -> StreetNodeState:
	var n := StreetNodeState.new()
	n.id = 7
	n.type = StreetNodeState.T_ELITE
	return n


func _fight(c: FwContent, hand: Array[String]) -> FwState:
	var s := FwFight.new_fight(c, "intake", 3, "virus", FwSeamConfigData.shipped().starter_deck, FwState.MODE_BLOCK)
	s.hand = hand
	return s


func _on_street(gs: BCampaignSession) -> BCampaignSession:
	gs.move("op:GUNNER")
	gs.move("start")
	var o: BOperativeState = gs.c.crew[0]
	for s: Dictionary in gs.c.sites:
		if gs.site_why(String(s["id"]), o.id).is_empty():
			gs.move("site:%s@%d" % [s["id"], o.id])
			break
	assert_not_null(gs.ss)
	return gs


func test_the_changes_hold_against_the_export() -> void:
	assert_eq(FwCardChangesData.shipped().check(FwContent.shared()), PackedStringArray())


func test_the_export_itself_is_left_alone() -> void:
	var was := FwContent.shared()
	var now := FwContent.changed()
	for k in FwCardChangesData.shipped().quick_powers:
		assert_eq((was.cards[k] as FwCardData).cost, 1, k)
		assert_eq((now.cards[k] as FwCardData).cost, 0, k)
		assert_false(FwCardView.is_changed(was.cards[k]), k)
	assert_eq(was.cfg.side_effect, 1)
	assert_eq(now.cfg.side_effect, 2)
	assert_true(was.draws.is_empty())
	assert_same(now.cards["SPIKE"], was.cards["SPIKE"])


func test_a_quick_power_costs_nothing_and_draws() -> void:
	var hand: Array[String] = [QUICK]
	var now := FwContent.changed()
	var s := _fight(now, hand.duplicate())
	var en := s.energy
	assert_true(FwPlay.play(s, now, 0, -1))
	assert_eq(s.energy, en)
	assert_eq(s.hand.size(), 1)
	var was := FwContent.shared()
	s = _fight(was, hand.duplicate())
	assert_true(FwPlay.play(s, was, 0, -1))
	assert_eq(s.energy, en - 1)
	assert_eq(s.hand.size(), 0)


func test_capacitor_and_deep_scan_give_each_turn() -> void:
	for c: FwContent in [FwContent.shared(), FwContent.changed()]:
		var more := 1 if c == FwContent.changed() else 0
		var s := FwFight.new_fight(c, "intake", 3, "virus", FwSeamConfigData.shipped().starter_deck, FwState.MODE_BLOCK)  # its hand goes back into the deck
		s.energy = 2
		s.powers = {FwFight.POWER_CAPACITOR: 1, FwFight.POWER_DEEP_SCAN: 1}
		FwFight.advance(s, c)
		assert_eq(s.energy, c.cfg.energy + 2 + more)
		assert_eq(s.hand.size(), FwPerks.hand_n(s, c) + more)


func test_side_effect_deals_two() -> void:
	for c: FwContent in [FwContent.shared(), FwContent.changed()]:
		var s := _fight(c, [])
		s.powers = {"SIDEEFFECT": 1}
		var w: FwWedge = s.wedges.filter(func(x: FwWedge) -> bool: return x.o == FwFight.OWNER_CORP)[0]
		var hp := w.hp
		FwResolver.side_fx(s, c, w, FwFight.JAM)
		assert_eq(w.hp, hp - c.cfg.side_effect)


func test_the_face_says_what_it_costs_and_does() -> void:
	var v := FwCardView.new()
	assert_true(v.build("SIDEEFFECT", FwContent.changed().cards["SIDEEFFECT"]))
	var made := FwKit.kit_text("vector/SIDEEFFECT@0/numbers.svg")
	var kit := FwKit.kit_text("vector/SIDEEFFECT/numbers.svg")
	assert_true(made.contains(">2</text>"))
	assert_false(made.contains(">1</text>"))
	assert_true(kit.contains(">1</text>"))
	assert_ne(FwCardView._cost_group(made), "")
	assert_ne(FwCardView._cost_group(made), FwCardView._cost_group(kit))
	assert_eq(FwCardView.face_key("SPIKE", FwContent.changed().cards["SPIKE"]), "SPIKE")
	v.free()


func test_elites_of_the_first_street_only_are_weaker() -> void:
	var gs := _on_street(BCampaignSession.new_campaign(SEED))
	var less := FwSeamConfigData.shipped().first_street_elite_hp
	assert_lt(less, 0)
	assert_eq(gs.ss._edge(_elite_node()), {"corp_hp_bonus": less})
	var plain := StreetNodeState.new()
	plain.type = "fight"
	assert_eq(gs.ss._edge(plain), {})
	assert_eq(gs.streets_started, 1)
	var later := BCampaignSession.new_campaign(SEED)
	later.streets_started = 1
	_on_street(later)
	assert_eq(later.ss._edge(_elite_node())["corp_hp_bonus"], 0)


func test_the_save_keeps_them_and_an_older_one_has_none() -> void:
	var gs := _on_street(BCampaignSession.new_campaign(SEED))
	var d := BCampaignSave.save(gs)
	var back: BCampaignSession = BCampaignSave.load_save(d)
	assert_true(back.c.fw_changes)
	assert_eq(back.first_elite_hp, gs.first_elite_hp)
	assert_eq(back.ss.elite_hp, gs.ss.elite_hp)
	d.erase("firstEliteHp")
	d.erase("cardChanges")
	var old: BCampaignSession = BCampaignSave.load_save(d)
	assert_false(old.c.fw_changes)
	assert_eq(old.ss.elite_hp, 0)
	assert_same(old.ss.four_wedge(), FwContent.shared())


## Recorded by the code from before (tools/fw_lab/before_changes_save.gd): an elite fought on the first street, CAPACITOR in play.
func test_a_save_from_before_plays_again_as_it_was() -> void:
	var d: Dictionary = BCampaignSave.from_text(FileAccess.get_file_as_string("res://tests/fixtures/saves/before_card_changes.json"))
	var gs: BCampaignSession = BCampaignSave.load_save(d)
	assert_not_null(gs)
	assert_same(gs.ss.fw.content, FwContent.shared())
	assert_true(gs.ss.fw.state.powers.has(FwFight.POWER_CAPACITOR))
	assert_eq(gs.first_elite_hp, 0)
	d["cardChanges"] = 1
	assert_false(BCampaignSave.load_save(d) is BCampaignSession, "with the changes it would be another campaign")
