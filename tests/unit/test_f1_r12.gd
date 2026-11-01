extends GutTest
## F1 (critic round 12 bugs and names, tier fast): a lethal END TURN asks twice on the real Space key and on the PlaytestBridge; a played
## card leaves no stub in the hand row; the lineup count is waves not yet resolved; the SET dial's default chip is the printed step and
## agrees with the strip's labels every turn; one numbering (1-6) for sectors and slices; the Mainframe and gate words; a full-HP heal
## still shows on an event option; the loot pencil says OURS NOW only when the Site is taken.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)
const BRIDGE_DIR := "user://gut_f1_r12_bridge"
const TURN_CAP := 10

var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_f1_r12"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false
	for f in ["command.json", "result.json", "actions.json"]:
		DirAccess.remove_absolute(BRIDGE_DIR.path_join(f))


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	return scene


func _fight_page(seed_n: int) -> WavesScene:
	RunManager.new_campaign(seed_n, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


## Plays turns at 1 HP until the chosen END TURN loses the fight; true when it does.
func _to_lethal(f: WavesFight) -> bool:
	f.session.state.run_hp = 1
	for i in TURN_CAP:
		f.refresh()
		if f._end_loses(f.session.preview(f._chosen_end())):
			return true
		f.end_turn()
		if f.session.is_over():
			return false
		f.session.state.run_hp = 1
	return false


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await _frames(2)


# ------------------------------------------------------------------------------------------------ 1: the lethal END TURN ask
func test_a_lethal_end_turn_asks_on_the_space_key_and_on_the_bridge() -> void:
	var page := await _fight_page(6)
	var f := page.fight
	assert_true(_to_lethal(f), "a turn whose END TURN loses the fight was reached")
	var turn := f.session.state.turn
	await _key(KEY_SPACE)
	assert_false(f.session.is_over(), "the first Space only asks")
	assert_eq(f.session.state.turn, turn)
	assert_gt(f._lethal_label.text.find("again to confirm"), -1, "and the banner says so")
	await _key(KEY_SPACE)
	assert_true(f.session.is_over(), "the second Space takes the loss")


func test_the_bridge_end_turn_goes_through_the_same_ask() -> void:
	var page := await _fight_page(6)
	var f := page.fight
	var bridge: PlaytestBridge = add_child_autofree(PlaytestBridge.new())
	assert_true(_to_lethal(f), "a lethal END TURN was reached")
	await _frames(4)
	var end_id := ""
	for r in bridge.scan():
		if String(r["kind"]) == "button" and String(r["label"]).containsn("END TURN"):
			end_id = String(r["id"])
	assert_ne(end_id, "", "END TURN is listed")
	var res: Dictionary = await bridge.invoke(end_id)
	assert_true(res["ok"])
	assert_false(f.session.is_over(), "the bridge's first END TURN only asks, like a click")
	assert_true(f._lethal_label.visible)
	# F3 (C4): the asking button is re-labelled CONFIRM, so its id changes: a tester reads the list again, as after any press.
	for r in bridge.scan():
		if String(r["kind"]) == "button" and String(r["label"]).containsn("CONFIRM"):
			end_id = String(r["id"])
	var res2: Dictionary = await bridge.invoke(end_id)
	assert_true(res2["ok"])
	assert_true(f.session.is_over(), "its second takes the loss")


# ------------------------------------------------------------------------------------------------ 2: no stub for a played card
func test_a_played_card_leaves_no_stub_in_the_hand_row() -> void:
	var page := await _fight_page(8)
	var f := page.fight
	var before := f.hand.get_children().filter(func(c: Node) -> bool: return c is Button).size()
	assert_gt(before, 0, "the hand has cards")
	var played := false
	for a in f.session.legal_plays():
		if f.session.act(a):
			played = true
			break
	assert_true(played, "a card was played")
	f.refresh()
	var buttons := f.hand.get_children().filter(func(c: Node) -> bool: return c is Button)
	assert_eq(buttons.size(), before - 1, "one card button fewer")
	for b: Button in buttons:
		assert_false(b.text.ends_with("-"), "no stub button")
		assert_false(b.disabled and b.text.strip_edges().length() <= 4, "no empty disabled button")


# ------------------------------------------------------------------------------------------------ 3: the lineup count
func test_the_lineup_count_includes_a_wave_still_on_the_rings() -> void:
	var page := await _fight_page(8)
	var f := page.fight
	var s := f.session.state
	# Walk until every wave has entered while units are still on the rings.
	var seen := false
	for i in TURN_CAP * 2:
		if s.next_wave >= s.lineup.size() and WavesResolver.waves_left(s) > 0:
			seen = true
			break
		f.session.state.run_hp = 99
		if not f.session.act(WavesAction.end()):
			break
	f.refresh()
	assert_eq(f.lineup_strip.waves_left(), WavesResolver.waves_left(f.session.state), "the strip prints the rules' count")
	if seen:
		assert_gt(f.lineup_strip.waves_left(), 0, "a wave on the rings is not 'waves left 0'")


# ------------------------------------------------------------------------------------------------ 4: the SET dial
func test_the_default_set_chip_is_the_printed_step_and_the_labels_agree_every_turn() -> void:
	var page := await _fight_page(8)
	var f := page.fight
	var strip := f.step_strip
	var prev_chip := -99
	for i in TURN_CAP:
		var s := f.session.state
		if f.session.is_over():
			break
		f.end_set = -1
		f.refresh()
		assert_eq(strip.picked_value(), s.steps[s.turn], "turn %d: the highlighted chip is the printed step" % s.turn)
		if prev_chip != -99 and s.twist_ring <= 0:
			assert_eq(s.steps[s.turn - 1], prev_chip, "turn %d: THIS END is what the chip said last turn" % s.turn)
		prev_chip = s.steps[s.turn]
		# A chosen SET is what the chip shows, and then it sets exactly that step.
		var picks := WavesResolver.set_choices(s, f.rules)
		f.session.state.run_hp = 99
		if not picks.is_empty():
			f._on_set_picked(picks[0])
			assert_eq(strip.picked_value(), picks[0], "a chosen SET is highlighted")
			prev_chip = picks[0]
		f.end_turn()


# ------------------------------------------------------------------------------------------------ 5: names
func test_player_text_numbers_sectors_from_one() -> void:
	var page := await _fight_page(8)
	var f := page.fight
	var line := f._landing_line([{"sector": 0, "slice": &"repair"}] as Array[Dictionary], -1)
	assert_string_contains(line, "s1 ", "sector 0 reads s1")
	assert_eq(f.slice_name(5).split(" ")[1], "6", "slices read 1-6")


func test_the_route_says_mainframe_and_leads_the_gate_with_its_type() -> void:
	var n: Control = await _mount(NETRUN)
	assert_eq(RouteLegend.SHORT[CityMapOverlay.KIND_SHOP], "MAINFRAME")
	assert_string_contains(RouteLegend.MEANINGS[CityMapOverlay.KIND_SHOP], "Mainframe")
	assert_eq(n.NODE_WORDS[RC.InfilNodeType.MAINFRAME], "Mainframe")
	var gate := {"type": RC.InfilNodeType.ROUTER, "layer": 1, "elite": false}
	assert_eq(n.node_word(gate), "%s · %s" % [tr("Fight"), tr("Clinic Gate")], "type first, site name kept")


func test_the_loot_pencil_says_ours_now_only_on_the_last_node() -> void:
	var page := await _fight_page(8)
	assert_not_null(page)
	var s := RunManager.netrun
	var cur := s.run.current_node()
	assert_lt(int(cur["layer"]), s.run.map.layer_count(), "the first room is not the last")
	var n: Control = await _mount(NETRUN)
	n._show_site_backdrop("loot", s)
	assert_false(n.site_backdrop.ours_taken, "mid-run: CLEARED, not OURS NOW")
	s.run.current_node_id = s.run.map.final_node_id()
	n._show_site_backdrop("loot", s)
	assert_true(n.site_backdrop.ours_taken, "the last node: the Site is ours")


# ------------------------------------------------------------------------------------------------ 6: event option shows both sides
func test_a_full_hp_heal_still_shows_on_the_event_option() -> void:
	RunManager.new_campaign(5, &"solace")
	var n: Control = await _mount(NETRUN)
	n.start_run(1)
	await _frames(2)
	var s := RunManager.netrun
	s.run.operative.hp = s.run.operative.max_hp
	var kiosk := load("res://content/events/ev_wellness_kiosk.tres") as TerminalEventData
	var scan: EventChoiceData = kiosk.choices[0]
	var items := OutcomeRow.of_choice(s, scan)
	var shown := OutcomeRow.shown(items)
	var kinds := shown.map(func(it: Dictionary) -> StringName: return it["kind"])
	assert_true(kinds.has(StatIcon.HP), "the heal chip stays (grey, +0) when HP is full")
	assert_true(kinds.has(StatIcon.HEAT), "and the Heat cost is there")
	assert_string_contains(OutcomeRow.words(items), "HP", "the words name it too")
	s.run.operative.hp = maxi(1, s.run.operative.max_hp - 5)
	var hurt := OutcomeRow.shown(OutcomeRow.of_choice(s, scan))
	var heal := hurt.filter(func(it: Dictionary) -> bool: return it["kind"] == StatIcon.HP)
	assert_eq(int(heal[0]["amount"]), 5, "hurt by 5: the heal is capped to 5")
