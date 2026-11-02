extends GutTest
## RA1 (designer 2026-11-01, "Fire a raid any netrun"): the story raid of a v2 campaign is queued at the close of the first netrun
## whatever its outcome (completed, flatlined, abandoned) and whether or not a Site is claimed, and plays when the player is back at
## the HQ, through game moves only. The HQ chip "STORY RAID after this netrun" is what the close then does (preview == result).
## Before RA1 the V1j site gate held the raid back while no claimed Site stood OK, so a first netrun that claimed nothing queued none.

const SLOT := "gut_ra1_raid"
const MAX_STEPS := 900
const OUTCOMES: Array[String] = ["completed", "died", "abandoned"]

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _walk: MovesWalk = null


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(MovesWalk.SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	if _walk != null and is_instance_valid(_walk):
		_walk.finish()
		_walk.queue_free()
	_walk = null
	await get_tree().process_frame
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


## The first netrun of a fresh campaign (no Site claimed), closed by `outcome`.
func _first_netrun(seed_n: int, outcome: String) -> void:
	RunManager.new_campaign(seed_n, &"solace")
	RunManager.start_run()
	var s := RunManager.netrun
	match outcome:
		"completed":
			s._complete_run()
		"died":
			s._die()
		"abandoned":
			s.abandon()


func test_the_chip_says_after_this_netrun_and_the_close_queues_the_story_raid_for_every_outcome() -> void:
	for outcome in OUTCOMES:
		RunManager.reset()
		RunManager.new_campaign(7, &"solace")
		var c := RunManager.campaign
		var d := RaidCountdown.describe(c, RunManager.config())
		assert_eq(d["words"], "STORY RAID after this netrun", "%s: the chip before the netrun" % outcome)
		assert_true(c.pending_raids.is_empty(), "%s: nothing queued yet" % outcome)
		_first_netrun(7, outcome)
		c = RunManager.campaign
		assert_eq(c.pending_raids.size(), 1, "%s: the raid is pending after the close, with no Site claimed" % outcome)
		assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.STORY, "%s: it is the story raid" % outcome)
		assert_eq(String(c.pending_raids[0]["cadence"]), SolaceTideCampaign.REASON_STORY)
		assert_true(RaidCountdown.describe(c, RunManager.config()).is_empty(), "%s: the chip hands over to the queued raid" % outcome)


func test_the_site_less_story_raid_opens_with_the_hq_as_its_target() -> void:
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	c.runs_completed += 1
	SolaceTideCampaign.netrun_closed(c, RunManager.corporation, RunManager.config(), false)
	assert_eq(c.pending_raids.size(), 1, "queued with no Site")
	var r := SolaceTideRaid.open(c, RunManager.corporation, RunManager.config(), c.pending_raids[0])
	assert_not_null(r, "the raid opens")
	assert_eq(r.st.min_band, RunManager.config().solace_tide_story_band, "it hits at the story band")


func _plays_at_hq(outcome: String) -> void:
	_first_netrun(7, outcome)
	var c := RunManager.campaign
	assert_eq(c.pending_raids.size(), 1, "%s: the raid is pending" % outcome)
	_walk = MovesWalk.new()
	_walk.goal = "raid"
	add_child(_walk)
	_walk.mount("res://scenes/hq/hq_scene.tscn")
	for i in 4:
		await get_tree().process_frame
	await _walk.walk(MAX_STEPS)
	assert_eq(_walk.failures, PackedStringArray(), "%s: the raid met no dead end" % outcome)
	assert_gt(int(_walk.did["raid"]), 3, "%s: the raid's beats were played through moves" % outcome)
	assert_true(RunManager.campaign.pending_raids.is_empty() or RunManager.campaign.is_over(), "%s: the raid was fought" % outcome)


func test_the_raid_plays_at_the_hq_after_a_completed_netrun() -> void:
	await _plays_at_hq("completed")


func test_the_raid_plays_at_the_hq_after_a_flatlined_netrun() -> void:
	await _plays_at_hq("died")


func test_the_raid_plays_at_the_hq_after_an_abandoned_netrun() -> void:
	await _plays_at_hq("abandoned")
