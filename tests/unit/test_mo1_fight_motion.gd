extends GutTest
## MO1 (PB-V2-002 M1, M2, M6): the Waves fight's motion, with Motion forced to animate. For each item: (a) once the motion
## ends the board, HUD and session equal a fight played with no motion; (b) a real click mid-motion completes it (the END
## TURN replay consumes it; a card's short motion lets it go on to what it clicks, STYLE_GUIDE 5.5); (c) a click after it
## acts. View only: the motion never changes the session.

const LAB := preload("res://tools/design_lab/waves_lab.tscn")
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)
const SEED_CAP := 30
const TURN_CAP := 12
## Seconds a busy END TURN replay may take at 1x (the brief's budget).
const REPLAY_BUDGET := 2.5

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _reduce_was: bool = false


func before_all() -> void:
	await StrayScene.clear(get_tree())
	# A script before this one can leave a coroutine waiting on frames (the PlaytestBridge's invoke settles 8): let it end
	# before the first test, so its error is not charged to this script.
	await _frames(PlaytestBridge.SETTLE_FRAMES + PlaytestBridge.POLL_FRAMES)


func before_each() -> void:
	AudioDirector.muted = true
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false
	_reduce_was = Settings.reduce_effects
	if Settings.reduce_effects:
		Settings.set_reduce_effects(false)
	Motion.set_speed(1.0)
	Motion.force_live = true


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	if Settings.reduce_effects != _reduce_was:
		Settings.set_reduce_effects(_reduce_was)
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## A real pointer click at `at` (global): the move first (the GUI hovers), then press and release.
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
		await _frames(1)
	await _frames(1)


func _lab(node_index: int, seed_value: int, hp: int = -1) -> WavesFight:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	lab._node_pick.select(node_index)
	lab._seed_box.value = seed_value
	if hp > 0:
		lab._hp_box.value = hp
	lab.restart_fight()
	return lab.fight


## The first legal play whose card has `effect` (null when none).
func _play_of(f: WavesFight, effect: WavesCardData.Effect) -> WavesAction:
	for a in f.session.legal_plays():
		if f.rules.card(a.card).effect == effect:
			return a
	return null


## A lab fight (node, seed) whose opening hand plays `effect`; [fight, action] or [] within SEED_CAP seeds.
func _fight_with(effect: WavesCardData.Effect) -> Array:
	for seed_value in range(1, SEED_CAP):
		for node_index in 3:
			var f: WavesFight = await _lab(node_index, seed_value)
			var a := _play_of(f, effect)
			if a != null:
				return [f, a, node_index, seed_value]
			f.get_parent().queue_free()
	return []


## The same fight played with no motion (headless: the end state at once), for (a).
func _still(node_index: int, seed_value: int, keys: Array[String], ends: int = 0, hp: int = -1) -> WavesFight:
	Motion.force_live = false
	var f: WavesFight = await _lab(node_index, seed_value, hp)
	for k in keys:
		for a in f.session.legal_plays():
			if a.key() == k:
				f.play(a)
				break
	for i in ends:
		f.end_turn()
	Motion.force_live = true
	return f


func _same_end(f: WavesFight, g: WavesFight) -> void:
	assert_false(f.motion.playing(), "the motion has ended")
	assert_null(f.spinner.motion_state, "the board draws the session's state again")
	assert_eq(f.hud.held, {}, "the HUD shows the session's own numbers")
	assert_eq(f.session.state.state_hash(), g.session.state.state_hash(), "the session is the no-motion fight's (motion is view only)")
	assert_eq(f.hud.bar_label().text, g.hud.bar_label().text, "the HUD bar reads as with no motion")
	assert_eq(f.preview_mismatches, 0, "preview equals result")
	g.get_parent().queue_free()  # the no-motion lab sits over the live one: it must not take the next click


func _slot_of(f: WavesFight, kind: StringName) -> int:
	return f.slot_kinds().find(kind)


func _hand_button(f: WavesFight, i: int) -> Button:
	return f.hand.get_child(i) as Button


func test_item1_a_card_play_flies_slaps_and_reads_at_its_target() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.STRIKE)
	assert_false(found.is_empty(), "a fight whose hand holds a Strike")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	var slot := _slot_of(f, a.card)
	f.click_slot(slot)
	var ram_before := f.session.state.ram
	assert_true(f.play(a), "the Strike plays")
	assert_true(f.motion.playing(), "and its motion plays")
	assert_false(f.motion.replaying, "a card's motion is short (it takes no press of its own)")
	var copies := 0
	for c in f.motion.get_children():
		if c is Button:
			copies += 1
	assert_eq(copies, 1, "a copy of the card leaves the hand")
	assert_eq(f.slot_kinds()[slot], &"", "its slot is empty")
	assert_eq(int(f.hud.held.get("ram", -1)), ram_before, "RAM holds until the card lands")
	await BoundedWait.until(get_tree(), func() -> bool: return int(f.hud.held.get("ram", ram_before)) != ram_before or not f.motion.playing(), 3.0)
	assert_true(f.motion.playing(), "the effect still reads after the slap")
	assert_true(f.hud.held.get("ram", -1) == f.session.state.ram, "RAM ticks down as the card slaps")
	assert_true(f.motion.fx.busy(), "the number and flash play on the FX layer")
	# (b) a real click on another hand card mid-motion completes it and goes on to arm that card
	var other := -1
	for i in f.slot_kinds().size():
		if f.slot_kinds()[i] != &"" and not _hand_button(f, i).disabled:
			other = i
			break
	if other >= 0:
		await _click(_hand_button(f, other).get_global_rect().get_center())
		assert_false(f.motion.playing(), "the click completed the card's motion")
		assert_eq(f.armed, other, "and armed the clicked card (a short motion eats no click)")
		# (c) the next click acts: it puts the card back
		await _click(_hand_button(f, other).get_global_rect().get_center())
		assert_eq(f.armed, -1, "the next click works normally")
	else:
		f.motion.complete_motion()
	var g: WavesFight = await _still(found[2], found[3], [a.key()])
	_same_end(f, g)


func test_item2_movement_plays_turn_the_tower_and_slide_the_unit() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.TURN)
	assert_false(found.is_empty(), "a fight whose hand holds a Nudge or Spin")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	f.play(a)
	await BoundedWait.until(get_tree(), func() -> bool: return f.spinner.tower_turn != 0.0 or not f.motion.playing(), 3.0)
	assert_ne(f.spinner.tower_turn, 0.0, "the tower turns from its old angle (drawn, the state turned at once)")
	await BoundedWait.until(get_tree(), func() -> bool: return not f.motion.playing(), 3.0)
	assert_eq(f.spinner.tower_turn, 0.0, "and ends on its new one")
	var g: WavesFight = await _still(found[2], found[3], [a.key()])
	_same_end(f, g)
	# Shove / Pull: the unit slides
	for effect in [WavesCardData.Effect.PULL, WavesCardData.Effect.SHOVE]:
		var mv: Array = await _fight_with(effect)
		if mv.is_empty():
			continue
		var h: WavesFight = mv[0]
		var b: WavesAction = mv[1]
		h.play(b)
		await BoundedWait.until(get_tree(), func() -> bool: return not h.spinner.slides.is_empty() or h.motion.fx.busy() or not h.motion.playing(), 3.0)
		assert_true(not h.spinner.slides.is_empty() or h.motion.fx.busy(), "%s: the unit slides (or its bump reads)" % b.card)
		# (b) a real click on the wheel mid-motion completes it and goes on to the wheel
		await _click(h.spinner.get_global_rect().get_center())
		assert_false(h.motion.playing(), "%s: a click completed it" % b.card)
		var k: WavesFight = await _still(mv[2], mv[3], [b.key()])
		_same_end(h, k)


func test_item3_the_end_turn_replay_plays_the_log_and_a_click_completes_it_once() -> void:
	var f: WavesFight = await _lab(1, 5, 99)
	var turn := f.session.state.turn
	var hp := f.session.state.run_hp
	assert_true(f.end_turn(), "END TURN")
	assert_true(f.motion.playing() and f.motion.replaying, "the replay plays")
	assert_lt(f.motion.seconds_total, maxf(REPLAY_BUDGET, Motion.seconds(&"waves_replay_budget")) + 0.0001, "within the replay budget at 1x")
	assert_eq(int(f.hud.held.get("turn", -1)), turn, "the HUD still shows the turn the board shows")
	assert_eq(int(f.hud.held.get("hp", -1)), hp, "and run HP until a landing hits")
	assert_not_null(f.motion.strip_state(), "the strips show the board's turn")
	await _frames(4)
	# (b) a real click on END TURN mid-replay completes it and is consumed (no second END TURN)
	await _click(f._end_btn.get_global_rect().get_center())
	assert_false(f.motion.playing(), "the click completed the replay")
	assert_eq(f.session.state.turn, turn + 1, "and was consumed: the turn ended once")
	var g: WavesFight = await _still(1, 5, [], 1, 99)
	_same_end(f, g)
	# a key mid-replay is consumed too
	f.end_turn()
	assert_true(f.motion.replaying, "the next replay")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	_send(space)
	await _frames(2)
	assert_false(f.motion.playing(), "Space completed it")
	assert_eq(f.session.state.turn, turn + 2, "and did not end another turn")
	# (c) a click after it acts
	await _click(f._end_btn.get_global_rect().get_center())
	assert_eq(f.session.state.turn, turn + 3, "the next click on END TURN works")
	f.motion.complete_motion()


func test_item3_a_busy_replay_holds_numbers_until_their_hits_land() -> void:
	var f: WavesFight = await _lab(1, 5)
	for i in TURN_CAP:
		if f.session.is_over():
			break
		var hp := f.session.state.run_hp
		f.end_turn()
		if f.session.state.run_hp < hp and f.motion.playing():
			assert_eq(int(f.hud.held.get("hp", -1)), hp, "run HP holds at the start of the replay")
			await BoundedWait.until(get_tree(), func() -> bool: return int(f.hud.held.get("hp", hp)) != hp or not f.motion.playing(), 3.0)
			assert_true(not f.motion.playing() or f.spinner.slice_flash.size() > 0 or f.motion.fx.busy(), "it drops as a landing hits its slice")
			f.motion.complete_motion()
			return
		f.motion.complete_motion()
	pending("no landing hit run HP within the turn cap")


func test_item4_the_result_stamps_before_continue() -> void:
	RunManager.save_slot = "gut_mo1_motion"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var netrun_page: Control = load(NETRUN).instantiate()
	holder.add_child(netrun_page)
	await _frames(2)
	netrun_page.start_run(1)
	await _frames(1)
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			s.enter_node(id)  # G5a: the page shows the fight at once now (the street travel delayed it); the session alone is enough here
			RunManager.after_step()
			break
	netrun_page.queue_free()
	await _frames(1)
	var page: WavesScene = load(WAVES).instantiate()
	holder.add_child(page)
	await _frames(3)
	var f := page.fight
	f.session.state.run_hp = 1
	Motion.force_live = false
	var guard := 0
	while not f.session.is_over() and guard < TURN_CAP * 2:
		guard += 1
		if f.lethal_banner_text() != "":
			f.end_turn()  # the first press asks
			Motion.force_live = true
			f.end_turn()
			break
		f.end_turn()
	assert_true(f.session.is_over(), "the fight ended")
	var continue_btn := page.get_node("FightBar/Continue") as Button
	assert_true(f.motion.playing(), "the last END TURN replays")
	assert_false(continue_btn.visible, "CONTINUE waits for the result to land")
	await _click(f.spinner.get_global_rect().get_center())
	assert_false(f.motion.playing(), "a click completes the replay")
	assert_true(continue_btn.visible, "then CONTINUE shows")
	var won := f.session.status() == WavesResolver.Status.WIN
	assert_eq(String(f.motion.fx.held_word.get("text", "")), tr("VICTORY") if won else tr("DEFEAT"), "the stamp stays on the wheel")
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func test_reduce_effects_shows_the_end_state_at_once() -> void:
	Settings.set_reduce_effects(true)
	var f: WavesFight = await _lab(1, 5)
	f.end_turn()
	assert_false(f.motion.playing(), "no replay under reduce effects")
	assert_null(f.spinner.motion_state)
	Settings.set_reduce_effects(false)
