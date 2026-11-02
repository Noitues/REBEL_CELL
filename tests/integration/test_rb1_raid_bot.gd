extends GutTest
## RB1 raid bots (designer 2026-11-01, tools/bot, BOT_CONTRACT.md): the raid layer's one flow test. One seed, the search profile:
## the story raid queued after the first netrun (the RA1 path, one claimed district) is played from the HQ through game moves only
## (RaidManager asking the profile's raid workers), completes, meets no dead end, refused move, loop or worker hand-back, and its
## committed forecast row equals what the raid played (preview == result). Same seed + profile = same move log.

const SEED := 3
const PROFILE := "search"
const SLOT := "gut_rb1_raid"

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _mgr: RaidManager = null


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = RaidManager.SCREEN
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false
	_mgr = RaidManager.new()
	add_child(_mgr)


func after_each() -> void:
	if _mgr != null and is_instance_valid(_mgr):
		_mgr.queue_free()
	_mgr = null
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


func _kinds(rec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for f: Dictionary in rec["findings"]:
		out.append(String(f["kind"]))
	return out


func _beats(rec: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for d: Dictionary in rec["decisions"]:
		out.append(String(d["data"]["beat"]))
	return out


func test_the_search_bot_plays_the_story_raid_through_moves_to_its_end() -> void:
	var info := _mgr.setup(SEED, 1, "low")
	assert_eq(int(info["pending"]), 1, "the story raid is queued")
	var rec: Dictionary = await _mgr.play(SEED, PROFILE, info)
	assert_eq(String(rec["ended"]), "done", "the raid was played to its end through moves")
	assert_eq(_kinds(rec), PackedStringArray(), "no dead end, refused move, loop, deferral or preview mismatch")
	assert_true(RunManager.campaign.pending_raids.is_empty() or RunManager.campaign.is_over(), "the raid was fought")
	var beats := _beats(rec)
	assert_true(beats.has("plan") and beats.has("response"), "the PLAN and RESPONSE were the workers' decisions: %s" % str(beats))
	assert_ne(String(rec["outcome"].get("tier", "")), "", "the raid's outcome is recorded")
	# Same seed + profile = same move log.
	var again_info := _mgr.setup(SEED, 1, "low")
	var again: Dictionary = await _mgr.play(SEED, PROFILE, again_info)
	assert_eq(again["move_ids"], rec["move_ids"], "a seeded replay takes the same moves")
