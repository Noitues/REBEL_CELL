extends GutTest
## Horizontal pass 14 fixes (GAP_ANALYSIS H14; v2 port S10: the wheel fight tests are gone): Terminal Firmware
## that fits nothing is refused; achievements read the config; modals trap focus;
## netrun screens fit at text scale 1.6; closing the window saves; resumed runs record.

var _cfg: CampaignConfigData
var _text_scale_before: float = 1.0


func before_all() -> void:
	_cfg = CombatFixture.config()
	_text_scale_before = Settings.text_scale


func after_each() -> void:
	if not is_equal_approx(Settings.text_scale, _text_scale_before):
		Settings.set_text_scale(_text_scale_before)


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _netrun() -> NetrunSession:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var c := CampaignRules.new_campaign(corp, _cfg, GridFixture.lookup(), 3, ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())
	return NetrunSession.start(CombatFixture.resolver(), c, c.roster[0].id, 1, &"t1_a", 5, corp)


func test_terminal_choices_refuse_unfit_firmware_and_missing_cycles() -> void:
	var s := _netrun()
	var fw := EventChoiceData.new()
	fw.reward = ContentRegistry.get_content(&"nanite_mesh")
	assert_string_contains(s.choice_error(fw), "fits no slice", "a Breaker has no HOTFIX slice")
	var pricey := EventChoiceData.new()
	pricey.cycle_cost = s.run.cycles + 1
	assert_string_contains(s.choice_error(pricey), "Not enough Cycles")


func test_achievement_thresholds_come_from_the_config() -> void:
	var cfg: CampaignConfigData = _cfg.duplicate()
	cfg.achievement_racks = 2
	var p := ProfileState.new()
	p.stats["racks"] = 2
	assert_true(Achievements.check(p, null, [], 20, cfg).has(&"banked"))
	assert_false(Achievements.check(p, null, [], 20, _cfg).has(&"banked"))
	assert_eq(Achievements._top_threshold(_cfg), _cfg.heat_max, "Purge Survivor tracks the top threshold")


func test_an_old_per_slot_profile_is_read_when_the_shared_one_is_missing() -> void:
	var legacy := "user://gut_test_legacy_profile_%d.json" % OS.get_process_id()
	var p := ProfileState.new()
	p.add_unlock(&"gut_legacy_unlock")
	SaveService.save_dict(legacy, {"profile": p.to_dict()})
	RunManager.load_profile_from("user://gut_test_missing_profile_%d.json" % OS.get_process_id(), legacy)
	assert_true(RunManager.profile.unlocks.has(&"gut_legacy_unlock"))
	DirAccess.remove_absolute(legacy)
	RunManager.reset()


func _neighbours_inside(root: Control, c: Control) -> bool:
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		var n := c.find_valid_focus_neighbor(side)
		if n != null and not root.is_ancestor_of(n):
			return false
	return true


func test_confirm_dialogs_and_the_pause_menu_trap_focus() -> void:
	pending(TestScope.NO_FOCUS_REASON)  # FOCUS1: pins UI focus
	return
	var behind := Button.new()
	behind.text = "behind"
	add_child_autofree(behind)
	var d := ConfirmDialog.new("Really?")
	add_child(d)
	await _frames()
	assert_true(_neighbours_inside(d, d.no_button) and _neighbours_inside(d, d.yes_button), "the dialog keeps focus")
	assert_eq(d.no_button.find_valid_focus_neighbor(SIDE_RIGHT), d.yes_button, "Yes is reachable by D-pad (ART-2 2D: CANCEL left, the verb right)")
	d.queue_free()
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	await _frames()
	for b in menu.find_children("*", "Button", true, false):
		if (b as Control).is_visible_in_tree():
			assert_true(_neighbours_inside(menu, b), "%s stays in the menu" % b.text)


func test_netrun_screens_fit_at_the_largest_text_scale() -> void:
	if TestScope.deferred():
		pending(TestScope.REASON)
		return
	RunManager.save_slot = "gut_test_netrun_root_h14"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)
	var scene: Control = add_child_autofree(load("res://scenes/netrun_map/netrun_scene.tscn").instantiate())
	scene.start_run(1)
	Settings.set_text_scale(Settings.TEXT_SCALE_MAX)
	scene._show_current()
	await _frames()
	var root: Control = scene._status.get_parent()
	assert_true(root.get_combined_minimum_size().x <= 1280.0, "netrun root %d px" % root.get_combined_minimum_size().x)
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func test_closing_the_window_saves_and_a_resumed_run_records() -> void:
	RunManager.save_slot = "gut_test_close_h14"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)
	RunManager.start_run()
	RunManager.delete_save()
	RunManager._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert_true(RunManager.has_save(), "closing the window saved the run")
	RunManager._history_recorded = true
	assert_true(RunManager.resume())
	assert_false(RunManager._history_recorded, "the resumed run will be recorded")
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
