extends GutTest
## Horizontal pass 15 fixes (GAP_ANALYSIS H15): the pause menu's Options is never clipped,
## Repair shows its price, ICE achievement levels come from the config. v2 port S10: the wheel
## tests (Daemon landings, Intel layouts, Flip limits, random status picks) are gone.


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

func _end() -> void:
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _press(keycode: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = keycode
	down.physical_keycode = keycode
	down.pressed = true
	get_viewport().push_input(down)
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)

func test_pause_menu_options_grow_with_their_section() -> void:
	if TestScope.deferred():
		pending(TestScope.REASON)
		return
	Settings.set_text_scale(Settings.TEXT_SCALE_MAX)
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	menu.show_options()
	await _frames()
	for section in ["Accessibility", "Controls", "Language"]:
		menu.settings_panel.show_section(section)
		await _frames()
		var need := menu.settings_panel.window.body.get_combined_minimum_size()
		assert_true(menu.settings_panel.get_combined_minimum_size().y >= need.y, "%s: the panel is as tall as its content" % section)
		assert_true(need.x <= PauseMenu.MENU_SIZE.x, "%s: %d px fits the %d px menu" % [section, need.x, PauseMenu.MENU_SIZE.x])

func test_repair_shows_what_it_charges() -> void:
	var corp := ContentRegistry.get_content(&"solace") as CorporationData
	var lookup := GridFixture.lookup()
	var c := CampaignRules.new_campaign(corp, _cfg, lookup, 3, ContentRegistry.get_content(&"breaker") as ClassData, GridFixture.home_node())
	var site: StringName = &"t1_a"
	var s := c.grid.site(site)
	s["status"] = GridState.SiteStatus.CLAIMED
	s["node_type"] = "firewall_relay"
	s["condition"] = GridState.Condition.DOWN
	c.schematics = 500
	var price := CampaignRules.repair_cost(c, _cfg, lookup, site)
	assert_true(price > 0)
	CampaignRules.repair(c, _cfg, lookup, site)
	assert_eq(c.schematics, 500 - price)

func test_ice_achievement_levels_come_from_the_config() -> void:
	var cfg: CampaignConfigData = _cfg.duplicate()
	cfg.achievement_ice_low = 2
	var p := ProfileState.new()
	var c := CampaignState.new()
	c.outcome = CampaignState.Outcome.WON
	c.ice_level = 2
	assert_true(Achievements.check(p, c, [], 20, cfg).has(&"ice_5"))
	assert_false(Achievements.check(p, c, [], 20, _cfg).has(&"ice_5"))
