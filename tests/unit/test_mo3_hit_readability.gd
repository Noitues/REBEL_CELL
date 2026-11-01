extends GutTest
## MO3 (PB-V2-004 M1-M3, PB-V2-005 M1-M4): the Waves fight's hit language, with Motion forced to animate. A card's target
## is marked before it lands; a hit's flash holds at full strength for waves_hit_hold; its number sits ON its target; a
## kill stays crossed out where it was; a Brace guards its slice; a Nudge / Spin shows the old tower as a ghost; the END
## TURN replay plays one focal hit per beat in the log's order, within its budget, with run HP's change last. View only:
## the end state equals the no-motion one (test_mo1_fight_motion covers that for every item).

const LAB := preload("res://tools/design_lab/waves_lab.tscn")
const SCREEN := Vector2(1280, 720)
const SEED_CAP := 30
const TURN_CAP := 10
## px a number may sit from its target's point (the number pops on it; its drift is the entry's amplitude).
const ON_TARGET_PX := 2.0

var _win_size: Vector2i
var _reduce_was: bool = false


func before_all() -> void:
	await StrayScene.clear(get_tree())
	await _frames(PlaytestBridge.SETTLE_FRAMES + PlaytestBridge.POLL_FRAMES)


func before_each() -> void:
	AudioDirector.muted = true
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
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
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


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


## A lab fight whose opening hand plays `effect`: [fight, action], or [] within SEED_CAP seeds.
func _fight_with(effect: WavesCardData.Effect) -> Array:
	for seed_value in range(1, SEED_CAP):
		for node_index in 3:
			var f: WavesFight = await _lab(node_index, seed_value)
			for a in f.session.legal_plays():
				if f.rules.card(a.card).effect == effect:
					return [f, a]
			f.get_parent().queue_free()
	return []


func _numbers(f: WavesFight) -> Array:
	var out: Array = []
	for s in f.motion.fx.sprites:
		if String(s["kind"]) == "number":
			out.append(s)
	return out


func test_a_strike_marks_its_target_holds_its_flash_and_puts_the_number_on_it() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.STRIKE)
	assert_false(found.is_empty(), "a fight whose hand holds a Strike")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	var target_at := f.spinner.unit_point(a.target)
	f.click_slot(f.slot_kinds().find(a.card))
	f.play(a)
	assert_true(f.spinner.unit_mark.has(a.target), "the target is marked while the card flies")
	assert_false(f.spinner.unit_flash.has(a.target), "and not yet hit")
	await BoundedWait.until(get_tree(), func() -> bool: return f.spinner.unit_flash.has(a.target) or not f.motion.playing(), 3.0)
	assert_true(f.spinner.unit_flash.has(a.target), "the hit flashes its target")
	var amp := Motion.amplitude(&"waves_hit_hold")
	assert_gte(Motion.seconds(&"waves_hit_hold"), 0.25, "a hit holds at least 0.25 s at full strength (the brief)")
	var on := false
	for s in _numbers(f):
		if (s["at"] as Vector2).distance_to(target_at) <= ON_TARGET_PX:
			on = true
	assert_true(on, "its number pops on the target")
	var held := -1.0
	for fd in f.motion._fades:
		if String(fd["key"]) == "uf:%d" % a.target:
			held = float(fd["hold"])
			assert_almost_eq(float(fd["amp"]), amp, 0.0001, "the flash's full strength is waves_hit_hold's")
	assert_almost_eq(held, Motion.seconds(&"waves_hit_hold"), 0.0001, "and it holds that long before it fades")
	f.motion.complete_motion()
	assert_eq(f.spinner.unit_flash, {}, "a press clears the hit at once")


func test_a_kill_stays_crossed_out_where_it_was() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.STRIKE)
	assert_false(found.is_empty(), "a fight whose hand holds a Strike")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	var u: WavesUnitState = f.session.state.adjuster if a.target == f.session.state.adjuster.id else null
	if u == null:
		for d in f.session.state.rings.size():
			if f.session.state.rings[d].find(a.target) != null:
				u = f.session.state.rings[d].find(a.target)
	assert_not_null(u, "the Strike's target")
	if u == null:
		return
	u.hp = 1  # test setup: a target the Strike kills
	u.barrier = 0
	f.refresh()
	f.play(a)
	await BoundedWait.until(get_tree(), func() -> bool: return f.spinner.dying.has(a.target) or not f.motion.playing(), 3.0)
	assert_true(f.spinner.dying.has(a.target), "the killed unit stays drawn where it stood")
	if f.spinner.dying.has(a.target):
		assert_true(bool(f.spinner.dying[a.target]["x"]), "crossed out")
	f.motion.complete_motion()
	assert_eq(f.spinner.dying, {}, "and is gone once the motion completes")


func test_a_brace_guards_the_slice_it_covers() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.BRACE)
	assert_false(found.is_empty(), "a fight whose hand holds a Brace")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	f.play(a)
	await BoundedWait.until(get_tree(), func() -> bool: return f.spinner.slice_guard.has(a.target) or not f.motion.playing(), 3.0)
	assert_true(f.spinner.slice_guard.has(a.target), "the braced slice shows its guard")
	assert_eq(f.spinner.slice_guard.size(), 1, "on that slice only")
	f.motion.complete_motion()


func test_a_turn_shows_the_old_tower_before_it_turns() -> void:
	var found: Array = await _fight_with(WavesCardData.Effect.TURN)
	assert_false(found.is_empty(), "a fight whose hand holds a Nudge or Spin")
	if found.is_empty():
		return
	var f: WavesFight = found[0]
	var a: WavesAction = found[1]
	f.play(a)
	await BoundedWait.until(get_tree(), func() -> bool: return f.spinner.ghost_alpha > 0.0 or not f.motion.playing(), 3.0)
	assert_gt(f.spinner.ghost_alpha, 0.0, "the old tower shows as a ghost")
	assert_eq(f.spinner.tower_ghost, -float(a.target), "where the tower stood")
	assert_eq(f.spinner.tower_turn, -float(a.target), "the tower waits there before it turns (waves_turn_lead)")
	await BoundedWait.until(get_tree(), func() -> bool: return not f.motion.playing(), 3.0)
	assert_eq(f.spinner.ghost_alpha, 0.0, "the ghost is gone once the turn has read")


func test_the_end_turn_replay_is_one_hit_per_beat_with_run_hp_last() -> void:
	var f: WavesFight = await _lab(1, 5)
	var floor_gap := minf(Motion.seconds(&"waves_fire_gap"), Motion.seconds(&"waves_land_gap"))
	var checked := false
	for i in TURN_CAP:
		if f.session.is_over():
			break
		var hp := f.session.state.run_hp
		f.end_turn()
		if not f.motion.playing():
			break
		assert_lte(f.motion.seconds_total, Motion.seconds(&"waves_replay_budget") + Motion.seconds(&"victory_stamp")
			+ Motion.delay_of(&"victory_stamp") + Motion.seconds(&"waves_result_hold") + 3.0 * Motion.seconds(&"waves_star_stagger") + 0.0001,
			"turn %d: within the replay budget (and the result's stamp)" % i)
		var beats: Array = []
		var hp_t := -1.0
		for b in f.motion.schedule:
			if String(b["kind"]) in ["hit", "land", "repair"]:
				beats.append(float(b["t"]))
			elif String(b["kind"]) == "hp":
				hp_t = float(b["t"])
		for k in range(1, beats.size()):
			assert_gte(beats[k] - beats[k - 1], floor_gap - 0.0001, "turn %d: hits land one beat apart, in order" % i)
		if hp != f.session.state.run_hp:
			assert_gt(hp_t, -1.0, "turn %d: run HP's change has its beat" % i)
			for t in beats:
				assert_gte(hp_t, float(t), "turn %d: after every hit" % i)
			assert_eq(int(f.hud.held.get("hp", -1)), hp, "turn %d: the HUD holds run HP until then" % i)
			checked = true
		f.motion.complete_motion()
		if checked and beats.size() > 1:
			return
	if not checked:
		pending("no END TURN changed run HP within the turn cap")
