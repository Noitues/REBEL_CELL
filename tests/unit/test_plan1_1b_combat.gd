extends GutTest
## Change plan 1, wave 1b, slice 1B-COMBAT (PT-002a F10, F12; docs/handoff/plan1/W1B.md).
## F12: SKIP on the loot page skips the current reward only; the others stay (the regression guard).
## v2 port S10: the F10 backdrop-hold tests went with the wheel combat scene.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SCREEN := Rect2(0, 0, 1280, 720)

var _reduce: bool
var _scale: float


func before_each() -> void:
	_reduce = Settings.reduce_effects
	_scale = Settings.text_scale
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = "gut_plan1_1b_combat"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	if Settings.reduce_effects != _reduce:
		Settings.set_reduce_effects(_reduce)
	if not is_equal_approx(Settings.text_scale, _scale):
		Settings.set_text_scale(_scale)
	Fx.apply_settings()
	Motion.force_live = false
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


# --- F12: SKIP skips the current reward only --------------------------------------------------------

func test_skip_skips_only_the_current_reward_and_the_others_stay() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.new_campaign(1)
	scene.start_run(1)
	var run := RunManager.netrun.run
	run.pending_rewards.append({"kind": "card", "options": ["twist", "jam", "cache"]})
	run.pending_rewards.append({"kind": "firmware", "options": ["leech", "overvolt"]})
	run.phase = RunState.Phase.REWARD
	scene._show_current()
	await _frames(4)
	var deck := run.operative.deck.size()
	assert_true(scene.rewards_list_on(), "W4: two picks list as rows; the card row opens its page")
	scene.open_reward(0)
	await _frames(4)
	var skip := scene.find_child("Skip", true, false) as BaseButton
	assert_not_null(skip, "the card page's SKIP")
	skip.pressed.emit()
	await _frames(4)
	assert_eq(run.phase, RunState.Phase.REWARD, "the Firmware offer is still to come")
	assert_eq(run.pending_rewards.size(), 1, "one reward skipped, one left")
	assert_eq(String(RunManager.netrun.current_reward()["kind"]), "firmware", "the Firmware offer stays")
	assert_eq(run.operative.deck.size(), deck, "no card taken")
	scene.open_reward(0)
	await _frames(4)
	skip = scene.find_child("Skip", true, false) as BaseButton
	assert_not_null(skip, "the Firmware page shows, with its own SKIP")
	skip.pressed.emit()
	await _frames(4)
	assert_true(run.pending_rewards.is_empty(), "the last reward skipped")
	assert_ne(run.phase, RunState.Phase.REWARD, "the run goes on once every reward is resolved")
