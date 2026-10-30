extends GutTest
## v2 port S7 (UI half), HQ flow on a v2 campaign: a Rank 2 operative owes a rank-up pick, the HQ shows its page first,
## REFIT turns the operative's SHIELD into BULWARK and the HQ returns; an on-post operative's JACK IN is refused with the
## rules' text and no run starts.

const HQ := "res://scenes/hq/hq_scene.tscn"
const SCREEN := Vector2(1280, 720)

var _reduce: bool
var _model: StringName


func before_each() -> void:
	RaidModelFixture.use_resolver()
	_reduce = Settings.reduce_effects
	_model = RunManager.combat_model
	AudioDirector.muted = true
	RunManager.save_slot = "gut_s7_hq"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RaidModelFixture.restore()
	RunManager.combat_model = _model
	if Settings.reduce_effects != _reduce:
		Settings.set_reduce_effects(_reduce)
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _hq() -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(HQ).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return scene


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func test_rank_pick_page_then_refit_changes_the_tower() -> void:
	RunManager.next_campaign_model = &"waves"
	var hq := _hq()
	hq.new_campaign(1)
	var c := RunManager.campaign
	assert_true(c.is_v2(), "a v2 campaign")
	var op := c.living_operatives()[0]
	op.rank = 2
	hq.show_hq()
	await _frames()
	assert_eq(hq.panel_name, "rank_pick", "the HQ opens on the rank-up pick page")
	var refit := hq._panel.find_child("RankPick_refit", true, false) as BaseButton
	assert_not_null(refit, "REFIT is offered")
	assert_not_null(hq._panel.find_child("RankPick_socket", true, false), "SOCKET is offered")
	refit.pressed.emit()
	await _frames()
	assert_eq(hq.panel_name, "hq", "back on the HQ")
	assert_true(op.waves_tower.has(RunManager.config().rank_refit_to), "the tower holds the refit slice")
	assert_eq(op.rank_picks.size(), 1, "one pick taken")


func test_an_on_post_operative_cannot_jack_in() -> void:
	RunManager.next_campaign_model = &"waves"
	var hq := _hq()
	hq.new_campaign(1)
	var c := RunManager.campaign
	var op := c.living_operatives()[0]
	op.on_post = true
	var sites := RunManager.launchable_sites()
	assert_false(sites.is_empty(), "a Site to run")
	var launched: bool = hq.launch(sites[0].id, op.id)
	assert_false(launched, "the launch is refused")
	assert_null(RunManager.netrun, "no run started")
	assert_eq(CampaignRules.busy_error(c, op), "%s is on post until the next raid closes." % op.name, "the rules say why")
