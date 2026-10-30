extends GutTest
## Change plan 1, wave 3b (PT-002 B9): a raid never plays without START DEFENSE. (v2 port S10: the B3 tutorial and B5
## mutual-zero wheel tests are removed.)


var _tutorial_done: bool


func before_each() -> void:
	RaidModelFixture.use_resolver()  # Phase 2b: Solace is the resolver's carrier here (raid views of the tide are Phase 3)
	_tutorial_done = Settings.tutorial_done
	AudioDirector.muted = true
	RunManager.save_slot = "gut_w3b_flow"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.pending_tutorial = false


func after_each() -> void:
	RaidModelFixture.restore()
	Settings.tutorial_done = _tutorial_done
	RunManager.pending_tutorial = false
	Motion.force_live = false
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## B9: a claimed Site brings a raid; the setup page waits for START DEFENSE (GDD 7.1 setup phase). Nothing resolves it
## on its own: not frames, not a stray Enter / Space, only the sticker.
func test_b9_raid_waits_for_start_defense() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var hq: Control = load("res://scenes/hq/hq_scene.tscn").instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(1)
	hq.new_campaign(1)
	var c := RunManager.campaign
	c.schematics = 100
	var first: StringName = RunManager.corporation.city_grid.get_site(c.grid.home_site_id).links[0]
	CampaignRules.on_run_completed(c, RunManager.corporation, RunManager.config(), hq._demo_run(first))
	CampaignRules.claim(c, RunManager.corporation, RunManager.config(), RunManager.lookup(), first, &"firewall_relay")
	var before := RunManager.campaign.pending_raids.size()
	assert_gt(before, 0, "the claim brings a raid")
	hq.show_raid()
	await _frames(30)
	assert_eq(hq.panel_name, "raid", "B9: the setup page is up")
	assert_not_null(hq._panel.find_child("RunRaid", true, false), "START DEFENSE is on the page first")
	for code in [KEY_ENTER, KEY_SPACE]:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code as Key
			e.physical_keycode = code as Key
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(2)
	await _frames(60)
	assert_eq(RunManager.campaign.pending_raids.size(), before, "B9: no raid resolved without START DEFENSE")
	hq.show_raid()  # a stray Enter may leave the page (focus on its back control); it never plays the raid
	await _frames(10)
	var start := hq._panel.find_child("RunRaid", true, false) as Control
	assert_not_null(start, "START DEFENSE is on the page")
	start.pressed.emit()
	await _frames(3)
	# Ruling 4 (2026-10-14): with 0 stationed, START DEFENSE asks first; its YES is still the sticker's path.
	if hq._defense_confirm != null and is_instance_valid(hq._defense_confirm):
		hq._defense_confirm.yes_button.pressed.emit()
		await _frames(3)
	assert_eq(RunManager.campaign.pending_raids.size(), before - 1, "only the sticker plays the raid")
