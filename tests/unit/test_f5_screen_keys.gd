extends GutTest
## F5 (PB-V2-005 B8): every pressable control the tester named shows its key ("LABEL [K]") and the key works: JACK IN, the
## crew / hire cards, the pause menu's rows, the quit / abandon confirms (A holds the abandon, B backs out), the loot picks,
## SKIP and CONTINUE; the bridge lists them with the key; no two visible controls of a screen share a key.

const HQ := "res://scenes/hq/hq_scene.tscn"
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SEED := 7
const SLOT := "gut_f5_screen_keys"

var _pressed: int = 0


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	_pressed = 0


func after_each() -> void:
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.focus_corp_override = &""
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _key(keycode: Key, down_only: bool = false, up_only: bool = false) -> void:
	for down in [true, false]:
		if (down and up_only) or (not down and down_only):
			continue
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(2)


func _hq() -> Control:
	var hq: Control = load(HQ).instantiate()
	add_child_autofree(hq)
	await _frames(3)
	hq.new_campaign(SEED)
	await _frames(6)
	return hq


func _count(b: BaseButton) -> void:
	b.pressed.connect(func() -> void: _pressed += 1)


func _labels(root: Node) -> PackedStringArray:
	var bridge := PlaytestBridge.new()
	root.add_child(bridge)
	var out := PackedStringArray()
	for row in bridge.scan():
		out.append(String(row["label"]))
	bridge.queue_free()
	return out


func test_hq_jack_in_and_crew_cards_have_working_keys() -> void:
	var hq := await _hq()
	var jack: BaseButton = hq._jack_button
	assert_not_null(jack, "JACK IN is on the HQ")
	assert_eq(KeyBind.hint_of(jack), "[J]")
	assert_true(_labels(hq).has("JACK IN [J]"), "the bridge lists it as LABEL [K]: %s" % [_labels(hq)])
	if not jack.disabled:
		_count(jack)
		await _key(KEY_J)
		assert_eq(_pressed, 1, "J presses JACK IN")
	assert_eq(KeyBind.clashes(hq), [] as Array[String], "no key clash on the HQ")
	hq.open_hand(0)
	await _frames(4)
	var cards := hq.find_children("Crew_*", "CrewHandCard", true, false)
	assert_gt(cards.size(), 0, "the crew tab has cards")
	var alive: Array = cards.filter(func(c: Node) -> bool: return not (c as CrewHandCard).disabled)
	assert_gt(alive.size(), 0)
	assert_eq(KeyBind.hint_of(alive[0]), "[1]", "the runner pick is key 1")
	_count(alive[0])
	await _key(KEY_1)
	assert_gte(_pressed, 1, "1 picks that runner")
	assert_eq(KeyBind.clashes(hq), [] as Array[String], "no key clash on the crew tab")


func test_hq_market_hire_cards_have_keys() -> void:
	var hq := await _hq()
	hq.open_hand(1)
	await _frames(4)
	var cards := hq.find_children("Recruit_*", "CrewHandCard", true, false)
	assert_gt(cards.size(), 0, "recruits")
	for i in cards.size():
		assert_eq(KeyBind.hint_of(cards[i]), "[%d]" % (i + 1), "hire card %d" % (i + 1))
	assert_eq(KeyBind.clashes(hq), [] as Array[String])


func test_pause_menu_rows_quit_and_abandon_have_keys() -> void:
	var hq := await _hq()
	hq.open_settings()
	await _frames(4)
	var menu: PauseMenu = hq._settings_panel
	assert_not_null(menu)
	var quit := menu.find_child("Quit", true, false) as Control
	var abandon := menu.find_child("AbandonCampaign", true, false) as Control
	assert_eq(KeyBind.hint_of(quit), "[Q]")
	assert_eq(KeyBind.hint_of(abandon), "[A]")
	assert_eq(KeyBind.clashes(menu), [] as Array[String], "no key clash in the pause menu")
	await _key(KEY_Q)
	assert_not_null(menu.exit_dialog, "Q opens the quit confirm")
	var cancelled := [false]
	menu.exit_dialog.cancelled.connect(func() -> void: cancelled[0] = true)
	await _key(KEY_B)
	assert_true(cancelled[0], "B answers no in the confirm")
	await _frames(40)
	await _key(KEY_A)
	assert_true(menu.exit_dialog is AbandonDialog, "A opens the abandon confirm")
	var d := menu.exit_dialog as AbandonDialog
	await _key(KEY_A, true)
	assert_true(d.holding, "A held fills the ring")
	await _key(KEY_A, false, true)
	assert_false(d.holding, "letting go empties it")


func test_loot_picks_skip_and_continue_have_keys() -> void:
	RunManager.new_campaign(SEED, &"solace")
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.start_run(1)
	await _frames(3)
	var s := RunManager.netrun
	var node: Dictionary = s.run.map.nodes_in_layer(1)[0]
	s.run.current_node_id = node["id"]
	DemoSetup.offer_loot(s, ["twist", "jam", "cache"])
	scene._show_current()
	await _frames(40)
	var rows := scene.find_children("Reward*", "Button", true, false)
	if not rows.is_empty():
		assert_eq(KeyBind.hint_of(rows[0]), "[1]", "the rewards list row 1 has key 1")
		var has_p := false
		for l in _labels(scene):
			has_p = has_p or l.ends_with("[P]")
		assert_true(has_p, "PROCEED lists with its key")
		await _key(KEY_1)
		await _frames(60)
	var skip := scene.find_child("Skip", true, false) as Control
	var go := scene.find_child("Continue", true, false) as Control
	assert_not_null(skip, "SKIP is on the loot page")
	assert_eq(KeyBind.hint_of(skip), "[S]")
	assert_eq(KeyBind.hint_of(go), "[C]")
	var labels := _labels(scene)
	var has_c := false
	for l in labels:
		has_c = has_c or l.ends_with("[C]")
	assert_true(has_c, "the bridge lists CONTINUE with its key: %s" % [labels])
	var picks := 0
	for b in KeyBind.bound(scene):
		if KeyBind.hint_of(b["ctrl"]) in ["[1]", "[2]", "[3]"]:
			picks += 1
	assert_eq(picks, 3, "the three loot picks have number keys")
	assert_eq(KeyBind.clashes(scene), [] as Array[String], "no key clash on the loot page")
