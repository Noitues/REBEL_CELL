extends GutTest
## BOT1 (designer 2026-11-01): the campaign bot (tools/bot/bot_runner.gd) plays v2 from the title through game moves only. One flow
## test: one seed, a bounded number of moves (the title, the new-campaign page, the HQ, a netrun's first fights with card plays and
## END TURNs, loot), asserting the bot met no dead end, no stuck wait, no loop, no refused move, and recorded what it played.

const SLOT := "gut_bot1_bot"
const MOVES := 90
const SEED := 3

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _bot: Node = null


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.focus_corp_override = &"solace"
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	if _bot != null and is_instance_valid(_bot):
		_bot.queue_free()
	_bot = null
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


func test_one_seed_for_a_bounded_number_of_moves_meets_no_dead_end() -> void:
	_bot = (load("res://tools/bot/bot_runner.gd") as Script).new()
	_bot.set("auto_run", false)
	_bot.set("wipe_user_data", false)
	_bot.set("max_moves", MOVES)
	_bot.set("policy_name", "greedy")
	add_child(_bot)
	_bot.call("setup")
	var rec: Dictionary = await _bot.call("play_seed", SEED)
	gut.p("moves %d, fights %d, screens %s, findings %s" % [rec["moves"], (rec["fights"] as Array).size(), str(rec["screens"]), str(rec["finding_counts"])])
	assert_eq(rec["end"]["result"], "cap", "the bounded walk ends on its move cap")
	assert_eq(rec["end"]["cause"], "moves", "it ran out of moves, not out of screens")
	assert_eq(rec["moves"], MOVES)
	for kind in ["dead_end", "stuck_waiting", "no_choice", "screen_loop", "act_refused"]:
		assert_eq(int(rec["finding_counts"].get(kind, 0)), 0, "no %s finding" % kind)
	assert_gt((rec["fights"] as Array).size() + (0 if rec["screens"].get("fight", 0) == 0 else 1), 0, "a fight was met")
	assert_gt(int(rec["screens"].get("hq", 0)), 0, "the HQ was met")
	assert_gt(int(rec["screens"].get("route", 0)), 0, "the route was met")
	var fights: Array = rec["fights"]
	for i in fights.size():
		var f: Dictionary = fights[i]
		# only the fight the move cap cut short may still be on
		assert_true(["won", "lost"].has(f["result"]) or i == fights.size() - 1, "a finished fight is won or lost")
