extends GutTest
## BOT2 (designer 2026-11-01): one flow test per bot layer entry point (tools/bot/run_fight.gd, run_netrun.gd, run_campaign.gd), each with a
## bounded move count. The layers run through the same managers, registry and host the entry points load: fight (standalone
## sessions, the registry's fight worker), netrun (the campaign manager stopping at the run's end) and campaign (title, new campaign,
## HQ, a netrun's first fights). Asserted: no dead end, no stuck wait, no loop, no refused move; the records say what was played; one
## seed + profile is one move digest (determinism); the registry answers every screen kind the layers meet.

const SLOT := "gut_bot2_bot"
const CAMPAIGN_MOVES := 80
const NETRUN_MOVES := 40
const SEED := 3

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _host: BotHost = null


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
	if _host != null and is_instance_valid(_host):
		_host.teardown()
		_host.queue_free()
	_host = null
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


func _walk(profile: String, manager: BotManager, moves: int) -> Dictionary:
	_host = BotHost.new()
	_host.profile = profile
	_host.manager = manager
	_host.max_moves = moves
	_host.save_slot = ""  # GUT's own save folder
	_host.wipe_user_data = false
	add_child(_host)
	_host.setup()
	return await _host.play_seed(SEED)


func _assert_clean(rec: Dictionary) -> void:
	for kind in ["dead_end", "stuck_waiting", "no_choice", "screen_loop", "act_refused", "worker_deferred", "worker_illegal"]:
		assert_eq(int(rec["finding_counts"].get(kind, 0)), 0, "no %s finding" % kind)


func test_fight_layer_plays_standalone_fights_with_the_profiles_worker() -> void:
	var fm := FightManager.new()
	fm.fights_to_play = [["router", &"t1"], ["elite", &"t1"]]
	var a := fm.play_seed(SEED, "greedy")
	var b := fm.play_seed(SEED, "greedy")
	assert_eq((a["fights"] as Array).size(), 2)
	for f: Dictionary in a["fights"]:
		assert_true(["won", "lost"].has(f["result"]), "the fight was played to its end")
	assert_eq(a["fights"], b["fights"], "one seed + profile = one set of fights")
	assert_eq(int(a["finding_counts"].size()), 0, "no finding")
	var n := fm.play_seed(SEED, "novice")
	assert_gt(int(n["moves"]), 0, "the novice worker plays too")


func test_registry_answers_every_screen_the_layers_meet() -> void:
	var cache: Dictionary = {}
	for profile in BotRegistry.profiles():
		for screen in ["title", "start", "hq", "route", "fight", "rewards", "loot", "event", "rest", "workshop", "mainframe", "gate", "run_end",
				"raid", "raid_tide", "campaign_end"]:
			assert_gt(BotRegistry.workers_for(profile, screen, cache).size(), 0, "%s has a worker for %s" % [profile, screen])


func test_netrun_layer_walks_from_the_title_into_a_netrun() -> void:
	var cm := CampaignManager.new()
	cm.max_netruns = 1
	cm.netrun_layer.stop_at_run_end = true
	var rec := await _walk("greedy", cm, NETRUN_MOVES)
	_assert_clean(rec)
	assert_true(["moves", "layer_done"].has(String(rec["end"]["cause"]).split(" (")[0]) or rec["end"]["result"] == "layer_done", "stopped on the cap or the netrun's end")
	assert_gt(int(rec["screens"].get("route", 0)), 0, "the route was met")


func test_campaign_layer_is_a_bounded_deterministic_walk() -> void:
	var cm := CampaignManager.new()
	var rec := await _walk("greedy", cm, CAMPAIGN_MOVES)
	gut.p("moves %d, fights %d, screens %s, findings %s" % [rec["moves"], (rec["fights"] as Array).size(), str(rec["screens"]), str(rec["finding_counts"])])
	assert_eq(rec["end"]["result"], "cap", "the bounded walk ends on its move cap")
	assert_eq(rec["end"]["cause"], "moves", "it ran out of moves, not out of screens")
	assert_eq(rec["moves"], CAMPAIGN_MOVES)
	_assert_clean(rec)
	assert_gt(int(rec["screens"].get("hq", 0)), 0, "the HQ was met")
	assert_gt(int(rec["screens"].get("route", 0)), 0, "the route was met")
	assert_gt(int(rec["screens"].get("fight", 0)), 0, "a fight was met")
	var fights: Array = rec["fights"]
	for i in fights.size():
		var f: Dictionary = fights[i]
		# only the fight the move cap cut short may still be on
		assert_true(["won", "lost"].has(f["result"]) or i == fights.size() - 1, "a finished fight is won or lost")
	var digest: int = rec["digest"]
	_host.teardown()
	_host.queue_free()
	_host = null
	await get_tree().process_frame
	for slot in ["1", "2", "3"]:
		RunManager.delete_slot(slot)
	RunManager.reset()
	var again := await _walk("greedy", CampaignManager.new(), CAMPAIGN_MOVES)
	assert_eq(again["digest"], digest, "one seed + profile = one move digest")
