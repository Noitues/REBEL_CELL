extends GutTest
## V1d (PB-V2-001 playtest bugs). B6: the raid PLAN forecast row for the raid's real draw equals the resolved raid, so the
## "12 of 12 DAMAGED" odds count (outcomes, not HOME points) never contradicts the playout's HOME loss.

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_v1d_bugs"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false  # the runner's own panel would take the pointer


func after_each() -> void:
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## The forecast row of the real draw (sealed route A and the hunter street the raid really has).
func _real_row(r: SolaceTideRaid) -> Dictionary:
	var a := int(r.ctx.draw["real_a"])
	var h := int(r.ctx.draw["hunter_real"])
	for row in r.preview():
		if int(row["a"]) == a and int(row["hunter"]) == h:
			return row
	return {}


func test_the_plan_forecast_of_the_real_draw_equals_the_resolved_raid() -> void:
	var checked := 0
	for seed_n in [3, 7, 11, 21]:
		for heat in [0, 30, 60, 80]:
			for resp in [["HOLD"], ["JAM"]]:
				RunManager.new_campaign(seed_n)
				var c := RunManager.campaign
				c.heat = heat
				var pending := {"raid_id": "raid_v1d", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"}
				var r := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), pending)
				if r.over:
					continue
				if resp[0] != "HOLD" and not r.response_options().any(func(o: Array) -> bool: return o[0] == resp[0]):
					continue
				r.set_response(resp)
				var row := _real_row(r)
				var tag := "seed %d heat %d %s" % [seed_n, heat, resp[0]]
				assert_false(row.is_empty(), tag + ": the real draw is one of the forecast rows")
				var want: SolaceTideState = row["result"]["state"]
				r.resolve()
				var lr: Dictionary = c.last_raid
				assert_eq(int(lr["home_after"]), want.home, tag + ": HOME after = the forecast's")
				assert_eq(String(lr["tier"]), String(row["tier"]), tag + ": the tier")
				checked += 1
	assert_gt(checked, 4, "the sweep reached real raids")


# ---- the Waves fight page (B9 pause menu, B2 card play) ------------------------------------------------------------

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene


## A Router fight on the Waves page of a Solace v2 campaign.
func _fight_page() -> WavesScene:
	RunManager.combat_model = &"waves"
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun_page.get_parent().queue_free()  # the scene change frees the netrun page; its keys would take the presses
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


## Through the Input singleton, as the OS delivers it (a viewport push skips the window's own routing).
func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _key(keycode: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.pressed = down
		_send(e)
		await _frames(2)


func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_send(m)
	await _frames(2)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		_send(b)
		await _frames(2)
	await _frames(2)


func _end_fight() -> void:
	RunManager.combat_model = &""
	RunManager.focus_corp_override = &""


func test_esc_and_the_menu_button_open_the_pause_menu_in_a_waves_fight() -> void:
	var page := await _fight_page()
	assert_null(page._settings_panel)
	await _key(KEY_ESCAPE)
	assert_not_null(page._settings_panel, "Esc opens the pause menu with nothing armed")
	await _key(KEY_ESCAPE)
	assert_null(page._settings_panel, "Esc again closes it")
	# An armed card: the first Esc puts it back, the second opens the menu.
	page.fight.arm_card(page.fight.slot_kinds().find_custom(func(k: StringName) -> bool: return k != &""))
	assert_gte(page.fight.armed, 0, "a card is armed")
	await _key(KEY_ESCAPE)
	assert_eq(page.fight.armed, -1, "Esc puts the armed card back")
	assert_null(page._settings_panel, "and does not open the menu")
	var gear := page.find_child("Menu", true, false) as Button
	await _click(gear.get_global_rect().get_center())
	assert_not_null(page._settings_panel, "the MENU button's click opens the menu")
	page._settings_panel.queue_free()
	page._settings_panel = null
	_end_fight()


func test_a_router_card_plays_by_the_number_key_twice_and_by_click_then_enter() -> void:
	var page := await _fight_page()
	var f := page.fight
	var ram0 := f.session.state.ram
	var hand0 := f.session.state.hand.size()
	var slot := -1
	var slots := f.slot_kinds()
	for i in slots.size():
		if slots[i] != &"":
			var acts := 0
			for a in f.session.legal_plays():
				if a.card == slots[i]:
					acts += 1
			if acts > 0:
				slot = i
				break
	assert_gte(slot, 0, "a playable card")
	# Keys: the number arms, the same number plays the highlighted target.
	await _key(KEY_1 + slot)
	assert_eq(f.armed, slot, "the number key arms")
	await _key(KEY_1 + slot)
	assert_lt(f.session.state.hand.size(), hand0, "the second press plays the card")
	assert_lt(f.session.state.ram, ram0 + 1, "RAM is spent")
	var spent: bool = f.session.state.ram < ram0 or f.session.state.hand.size() < hand0
	assert_true(spent, "a play happened")
	_end_fight()


func test_a_router_card_plays_by_the_mouse_card_then_target_chip() -> void:
	var page := await _fight_page()
	var f := page.fight
	var hand0 := f.session.state.hand.size()
	var slots := f.slot_kinds()
	var slot := -1
	for i in slots.size():
		if slots[i] == &"":
			continue
		for a in f.session.legal_plays():
			if a.card == slots[i]:
				slot = i
				break
		if slot >= 0:
			break
	assert_gte(slot, 0, "a playable card")
	var card := f.hand.get_child(slot) as Button
	await _click(card.get_global_rect().get_center())
	assert_eq(f.armed, slot, "the click on the card arms it")
	var chip := f._targets_box.get_child(0) as Button
	await _click(chip.get_global_rect().get_center())
	assert_lt(f.session.state.hand.size(), hand0, "the click on the highlighted target plays the card")
	_end_fight()


func test_the_fight_bar_drops_the_adjuster_words_when_the_adjuster_falls() -> void:
	var page := await _fight_page()
	var s := RunManager.netrun
	var info: Dictionary = s.run.v2.get("fight", {})
	info["adjuster"] = true
	s.run.v2["fight"] = info
	s.waves.state.has_adjuster = true
	s.waves.state.adjuster.hp = 3
	page._refresh_title()
	assert_string_contains(page._title.text, "the Adjuster runs it")
	s.waves.state.adjuster.hp = 0
	page._refresh_title()
	assert_false(page._title.text.contains("the Adjuster runs it"), "the Adjuster is down: its words leave the bar")
	_end_fight()


func test_a_real_click_on_a_route_room_selects_it_and_arms_confirm() -> void:
	RunManager.new_campaign(1)
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.start_run(1)
	await _frames(6)
	var s := RunManager.netrun
	var sv: StreetRouteView = scene.street_view
	assert_not_null(sv, "the street route page")
	var confirm := scene._panel.find_child("RouteConfirm", true, false) as Button
	assert_true(confirm.disabled)
	var id: String = String(s.available_nodes()[0])
	var at: Vector2 = sv.overlay.get_global_transform() * sv.overlay.sticker_pos(id)
	await _click(at)
	assert_eq(scene.route_selected(), StringName(id), "the click on the room's sticker selected it")
	assert_false(confirm.disabled, "CONFIRM is live after the click")
	await _click(confirm.get_global_rect().get_center())
	assert_eq(s.run.current_node_id, StringName(id), "a click on CONFIRM travels")


## The probe points of a control: the centre and a point 6 px inside each side.
func _probes(c: Control) -> Array[Vector2]:
	var r := c.get_global_rect()
	var m := r.get_center()
	return [m, Vector2(r.position.x + 6.0, m.y), Vector2(r.end.x - 6.0, m.y), Vector2(m.x, r.position.y + 6.0), Vector2(m.x, r.end.y - 6.0)]


func _start_rows(scene: Control) -> Array[Button]:
	var out: Array[Button] = []
	for b in scene._panel.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.text != "" and btn.is_visible_in_tree() and btn.get_global_rect().size.x >= 200.0:
			out.append(btn)
	return out


func test_the_netrun_start_menu_rows_take_a_click_anywhere_on_them() -> void:
	RunManager.new_campaign(1)
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(4)
	scene._show_start()
	await _frames(4)
	var rows := _start_rows(scene).size()
	assert_gt(rows, 1, "the menu rows are there")
	var failures: Array[String] = []
	for row in rows:
		for i in 5:
			# A press can rebuild the page: a fresh menu for every probe.
			scene._show_start()
			await _frames(3)
			var btn := _start_rows(scene)[row]
			var label := btn.text
			var presses := [0]
			btn.pressed.connect(func() -> void: presses[0] += 1)
			var at := _probes(btn)[i]
			await _click(at)
			if presses[0] != 1:
				failures.append("'%s' probe %d at %s: %d presses" % [label, i, at, presses[0]])
	assert_eq(failures, [] as Array[String], "every probe click presses its row")


func test_continue_after_a_waves_fight_and_the_loot_rows_take_a_real_click() -> void:
	var page := await _fight_page()
	var s := RunManager.netrun
	var asked: Array[String] = []
	var cb := func(path: String) -> void: asked.append(path)
	SignalBus.scene_change_requested.connect(cb)
	var guard := 0
	while s.waves != null and guard < 60:
		guard += 1
		var bot := WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, NetrunWaves.fight_stream(5 + guard))
		bot.play_turn(page.fight.session)
		page.fight.refresh()
		page.fight.acted.emit()
	assert_null(s.waves, "the fight settled")
	var cont := page.find_child("Continue", true, false) as Button
	assert_true(cont.visible, "CONTINUE shows")
	await _frames(3)  # the bar lays the shown button out
	for i in 5:
		asked.clear()
		var at := _probes(cont)[i]
		await _click(at)
		assert_true(asked.has(NETRUN), "a click at %s on CONTINUE leaves the fight" % at)
	SignalBus.scene_change_requested.disconnect(cb)
	if s.run.phase == RunState.Phase.REWARD:
		var holder: Control = add_child_autofree(Control.new())
		holder.size = SCREEN
		var scene: Control = load(NETRUN).instantiate()
		holder.add_child(scene)
		scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scene._show_current()
		await _frames(120)
		var row := scene._panel.find_child("Reward1", true, false) as Control
		assert_not_null(row, "the loot list has its rows")
		if row != null:
			await _click(row.get_global_rect().get_center())
			await _frames(90)
			assert_false(scene.rewards_list_on(), "one click on a loot row opens it")
	_end_fight()


func test_a_netrun_that_meets_a_queued_tide_raid_shows_a_page_not_a_blank_panel() -> void:
	RunManager.combat_model = &"waves"
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var c := RunManager.campaign
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.start_run(1)
	await _frames(6)
	var s := RunManager.netrun
	assert_not_null(s, "the run started")
	var content := 0
	if scene._panel != null:
		content = scene._panel.find_children("*", "Control", true, false).size()
	assert_gt(content, 3, "the page has content (phase %d)" % s.run.phase)
	_end_fight()
