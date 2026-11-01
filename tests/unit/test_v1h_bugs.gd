extends GutTest
## V1h (PB-V2-002 bugs). B1/B7: the Waves fight takes its keys even when another button holds focus (MENU opened the pause
## menu on Enter / Space, Tab moved focus away) and a click on a Trigger / Strike target plays it (the previewed state had
## the unit gone). B4: the END TURN a SET / soak sets up is the readout, and a card's readout names the turn after it.
## B6: one run HP on every screen.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const LAB := preload("res://tools/design_lab/waves_lab.tscn")
const SCREEN := Vector2(1280, 720)

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_v1h_bugs"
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
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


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
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


## Through the Input singleton, as the OS delivers it.
func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _key(keycode: Key, shift: bool = false) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.shift_pressed = shift
		e.pressed = down
		_send(e)
		await _frames(2)


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_send(m)
	await _frames(2)


func _click(at: Vector2, move_first: bool = true) -> void:
	if move_first:
		await _move(at)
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


## The first hand slot holding a card with a legal play on a unit.
func _unit_card_slot(f: WavesFight) -> int:
	var slots := f.slot_kinds()
	for i in slots.size():
		if slots[i] == &"":
			continue
		for a in f.session.legal_plays():
			if a.card == slots[i] and not a.is_end():
				var eff := f.rules.card(a.card).effect
				if eff in [WavesCardData.Effect.TRIGGER, WavesCardData.Effect.STRIKE, WavesCardData.Effect.PULL, WavesCardData.Effect.SHOVE]:
					return i
	return -1


## The page's global point at the middle of unit `uid` on the REAL state.
func _unit_point(f: WavesFight, uid: int) -> Vector2:
	var poly := f.spinner._unit_poly({"kind": WavesSpinner.KIND_UNIT, "id": uid})
	assert_gt(poly.size(), 2, "the unit is outlined")
	var steps := poly.size() / 2 - 1  # the polygon: the outer arc, then the inner arc back
	var c := (poly[steps / 2] + poly[steps + 1 + steps / 2]) / 2.0
	return f.spinner.get_global_transform() * c


# ---- B1 / B7: fight input ------------------------------------------------------------------------------------------

func test_a_click_on_a_trigger_target_plays_it_though_the_preview_removes_the_unit() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.session.state.hand.append(&"trigger")
	f.session.state.ram = 9
	f.refresh()
	await _frames(2)
	var slot := -1
	for i in f.slot_kinds().size():
		if f.slot_kinds()[i] == &"trigger":
			slot = i
	assert_gte(slot, 0, "a Trigger in the hand")
	var card := f.hand.get_child(slot) as Button
	await _click(card.get_global_rect().get_center())
	assert_eq(f.armed, slot, "the click arms it")
	assert_gt(f.armed_actions.size(), 0, "with targets")
	var a: WavesAction = f.armed_actions[f.armed_actions.size() - 1]  # not the highlighted one: the pointer previews it
	var at := _unit_point(f, a.target)
	await _move(at)
	var shown: WavesState = f.session.preview(a)["state"]
	assert_true(WavesResolver.find_unit(shown, a.target, f.rules).is_empty(), "the previewed board has no such unit (a Trigger consumes it)")
	var hand0 := f.session.state.hand.size()
	await _click(at, false)  # no jiggle: the pointer is already there (a motion event re-ran the hover and masked the bug)
	assert_lt(f.session.state.hand.size(), hand0, "the click on the unit under the pointer played the Trigger")


func test_menu_click_then_esc_leaves_the_keys_with_the_fight() -> void:
	var page := await _fight_page()
	var f := page.fight
	var gear := page.find_child("Menu", true, false) as Button
	await _click(gear.get_global_rect().get_center())
	assert_not_null(page._settings_panel, "the MENU click opens the menu")
	await _key(KEY_ESCAPE)
	assert_null(page._settings_panel, "Esc closes it")
	var turn0 := f.session.state.turn
	await _key(KEY_SPACE)
	assert_null(page._settings_panel, "Space does not press MENU again")
	assert_eq(f.session.state.turn, turn0 + 1, "Space ended the turn")
	await _key(KEY_ENTER)
	assert_null(page._settings_panel, "Enter does not press MENU either")


func test_tab_cycles_the_targets_and_enter_plays_with_a_button_clicked_before() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.session.state.hand.append(&"strike")
	f.session.state.ram = 9
	f.refresh()
	var gear := page.find_child("Menu", true, false) as Button
	await _click(gear.get_global_rect().get_center())
	await _key(KEY_ESCAPE)
	var slot := _unit_card_slot(f)
	assert_gte(slot, 0, "a card that aims at a unit")
	await _key(KEY_1 + slot)
	assert_eq(f.armed, slot, "the number key arms")
	if f.armed_actions.size() > 1:
		var before := f.focus
		await _key(KEY_TAB)
		assert_ne(f.focus, before, "Tab moves to the next target (not the GUI focus)")
	var hand0 := f.session.state.hand.size()
	await _key(KEY_ENTER)
	assert_null(page._settings_panel, "Enter does not open the pause menu")
	assert_lt(f.session.state.hand.size(), hand0, "Enter plays the highlighted target")


func test_esc_returns_a_picked_card_and_only_then_opens_the_pause_menu() -> void:
	var page := await _fight_page()
	var f := page.fight
	var slot := _unit_card_slot(f)
	if slot < 0:
		slot = f.slot_kinds().find_custom(func(k: StringName) -> bool: return k != &"" and not f._plays_of(k).is_empty())
	assert_gte(slot, 0, "a playable card")
	var card := f.hand.get_child(slot) as Button
	await _click(card.get_global_rect().get_center())
	assert_eq(f.armed, slot, "picked by a click")
	await _key(KEY_ESCAPE)
	assert_eq(f.armed, -1, "Esc returns the card")
	assert_null(page._settings_panel, "and opens no pause menu")
	await _key(KEY_1 + slot)
	assert_eq(f.armed, slot, "picked by a key")
	await _key(KEY_ESCAPE)
	assert_eq(f.armed, -1)
	assert_null(page._settings_panel)
	await _key(KEY_ESCAPE)
	assert_not_null(page._settings_panel, "Esc with nothing picked opens the menu")


# ---- B4: the END TURN preview ----------------------------------------------------------------------------------------

func _lab_fight(node_index: int, seed_value: int) -> WavesFight:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	lab._node_pick.select(node_index)
	lab._seed_box.value = seed_value
	lab.restart_fight()
	return lab.fight


## The turn after an END TURN really resolved (`real` forked, the end taken, nothing played next turn): its run HP loss.
func _real_next_hp(f: WavesFight, plays: Array, end: WavesAction) -> int:
	var real := f.session.fork()
	for p in plays:
		real.apply_planned(p)
	real.apply_planned(end)
	if real.is_over():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	assert_true(real.draw_next(rng))
	var hp := real.state.run_hp
	real.apply_planned(WavesAction.end())
	return hp - real.state.run_hp


func test_the_set_a_player_picks_is_the_readout_and_its_next_turn_price_is_the_real_one() -> void:
	var texts := {}
	var checked := 0
	for seed_value in [1, 2, 3]:
		var f: WavesFight = await _lab_fight(seed_value % 3, seed_value)
		var turns := 0
		while not f.session.is_over() and turns < 5:
			turns += 1
			for i in WavesFight.SET_KEYS.size():
				f.end_set = -1
				f.end_soak = PackedInt32Array()
				f.refresh()
				var plain := f.info_text
				f.key_set(i)
				if f.end_set < 0:
					continue
				var o := f._chosen_end()
				assert_eq(o.set_step, f.end_set)
				assert_string_contains(f.info_text, "END TURN preview", "the SET %d is the readout" % f.end_set)
				assert_ne(f.info_text, plain, "picking SET %d changes the readout" % f.end_set)
				var want := _real_next_hp(f, [], o)
				if want >= 0:
					var here := WavesFight.hp_after(f.session.state.run_hp, int(f.session.preview(o)["run_hp_lost"]))
					assert_string_contains(f.info_text, "next turn: %s" % WavesFight.hp_step(here, want), "seed %d turn %d SET %d: the result" % [seed_value, turns, f.end_set])
					checked += 1
				texts[f.info_text] = true
			f.end_set = -1
			f.end_soak = PackedInt32Array()
			f.end_turn()
	assert_gt(checked, 8, "SETs were compared with the real next turn")
	assert_gt(texts.size(), 8, "the readouts differ by SET")


func test_a_cards_readout_names_the_turn_after_it_and_equals_the_result() -> void:
	var checked := 0
	for seed_value in [1, 2, 3]:
		var f: WavesFight = await _lab_fight(seed_value % 3, seed_value)
		var turns := 0
		while not f.session.is_over() and turns < 4:
			turns += 1
			for set_i in [-1, 0, 2]:
				f.end_set = -1
				f.end_soak = PackedInt32Array()
				if set_i >= 0:
					f.key_set(set_i)
				for a in f.session.legal_plays():
					var chain := f.end_after(a)
					var pv := f.session.preview(a)
					var text := f._play_text(a, pv, chain)
					var want := _real_next_hp(f, [a], chain["end_action"])
					if want < 0:
						assert_false(text.contains("next turn:"), "an ending END TURN names no next turn")
						continue
					var here := WavesFight.hp_after(WavesFight.hp_after(f.session.state.run_hp, int(pv["run_hp_lost"])), int(chain["end"]["run_hp_lost"]))
					assert_string_contains(text, "next turn: %s" % WavesFight.hp_step(here, want), "%s seed %d turn %d" % [a.key(), seed_value, turns])
					checked += 1
			f.end_set = -1
			f.end_turn()
	assert_gt(checked, 30, "plays were compared with the real next turn")


# ---- B6: one run HP ------------------------------------------------------------------------------------------------

func test_the_fight_hud_the_bar_and_the_run_show_one_hp_when_the_fight_settles() -> void:
	var page := await _fight_page()
	var f := page.fight
	var s := RunManager.netrun
	var st := RandomNumberGenerator.new()
	st.seed = 7
	WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, st).play_fight(s.waves)
	assert_true(s.waves.is_over(), "the bot finished the fight")
	f.acted.emit()  # the fight changed: the page settles it through the run
	await _frames(2)
	assert_null(s.waves, "the run settled the fight")
	var hp := s.run.operative.hp
	assert_string_contains(f.hud._bar.text, "RUN HP %d " % hp, "the fight HUD shows the run's HP")
	assert_string_contains(page._title.text, "%d / %d run HP" % [hp, s.run.operative.max_hp], "and so does the bar")
	# A MEND (or any change the run makes after the session's last frame) reaches the HUD with the next sync.
	s.run.operative.hp = hp + 2
	f.acted.emit()
	await _frames(2)
	assert_string_contains(f.hud._bar.text, "RUN HP %d " % (hp + 2), "the HUD follows the run, not the session's last frame")
	assert_string_contains(page._title.text, "%d / %d run HP" % [hp + 2, s.run.operative.max_hp])


# ---- B2: the route room picker ---------------------------------------------------------------------------------------

func test_every_room_the_route_offers_is_picked_by_a_real_click_on_its_sticker() -> void:
	RunManager.new_campaign(1)
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.start_run(1)
	await _frames(6)
	var s := RunManager.netrun
	var failures: Array[String] = []
	var checked := 0
	var from_ids: Array[StringName] = [&""]
	for n in s.run.map.all_nodes():
		from_ids.append(StringName(n["id"]))
	for from in from_ids:
		s.run.current_node_id = from
		s.run.phase = RunState.Phase.MAP
		scene._show_current()
		await _frames(5)
		if scene.street_view != null and is_instance_valid(scene.street_view):
			scene.street_view.rig.complete_move()  # the camera glide ends: the stickers stand where the click will look
			await _frames(2)
		var sv: StreetRouteView = scene.street_view
		if sv == null or not is_instance_valid(sv):
			continue
		var options := s.available_nodes()
		if options.is_empty():
			continue
		var confirm := scene._panel.find_child("RouteConfirm", true, false) as Button
		for id in options:
			var at: Vector2 = sv.overlay.get_global_transform() * sv.overlay.sticker_pos(String(id))
			var tag := "from %s pick %s at %s" % [from, id, at]
			if sv.overlay.node_at(sv.overlay.get_global_transform().affine_inverse() * at) != String(id):
				failures.append(tag + ": node_at gives " + sv.overlay.node_at(sv.overlay.get_global_transform().affine_inverse() * at))
				continue
			await _click(at)
			if scene.route_selected() != id:
				var over := scene.get_viewport().gui_get_hovered_control()
				failures.append(tag + ": the click selected '%s'; the pointer is over %s (%s) rect %s" % [scene.route_selected(), over, over.get_path() if over != null else "", over.get_global_rect() if over != null else Rect2()])
			elif confirm == null or confirm.disabled:
				failures.append(tag + ": CONFIRM stays grey")
			checked += 1
	print("V1H B2 failures: ", failures)
	assert_eq(failures, [] as Array[String], "every offered room takes a click")
	assert_gt(checked, 6, "rooms were clicked")


func test_a_rebuilt_route_page_keeps_confirm_and_the_view_on_the_same_room() -> void:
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
	var options := s.available_nodes()
	assert_gt(options.size(), 1, "a choice")
	sv.select(String(options[options.size() - 1]))
	assert_eq(scene.route_selected(), options[options.size() - 1])
	scene._show_current()  # the page is rebuilt (a modal closed, the screen came back)
	await _frames(4)
	sv = scene.street_view
	var confirm := scene._panel.find_child("RouteConfirm", true, false) as Button
	assert_eq(StringName(sv.selected_id), scene.route_selected(), "the page and the view name one room")
	assert_false(confirm.disabled, "CONFIRM is live for the room the view shows selected")
	assert_string_contains(confirm.text, scene.node_word(s.run.map.get_node(options[options.size() - 1])), "and names it")
