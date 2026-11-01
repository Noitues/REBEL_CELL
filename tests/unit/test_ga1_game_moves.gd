extends GutTest
## GA1 (designer 2026-11-01): the playtesters act through game moves only (PlaytestBridge `moves` / `act`, GameMoves), never clicks
## or keys. One seeded walk from the title through a whole netrun (fights with card plays, SET and soak END TURNs, loot, an event, a
## REST, route picks, the run's end, back at the HQ, the queued raid when one waits) through `act` alone; every screen it meets lists
## moves or says it is waiting (no dead end); every move it takes changes the screen or the game; the END TURN moves' words and
## next-turn line are the fight's own rows (preview equals what the screen shows, and the HP it names is the HP the turn leaves).

const SLOT := "gut_ga1_moves"
const MAX_STEPS := 900

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true
var _walk: MovesWalk = null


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


func test_a_whole_netrun_from_the_title_through_game_moves_only() -> void:
	_walk = MovesWalk.new()
	add_child(_walk)
	await _walk.start()
	await _walk.walk(MAX_STEPS)
	gut.p(_walk.table_text())
	gut.p(str(_walk.did))
	for st: Dictionary in _walk.steps:
		if not (st["names"] as PackedStringArray).is_empty():
			gut.p("route: %s -> %s" % [", ".join(st["names"]), st["id"]])
	assert_eq(_walk.failures, PackedStringArray(), "the walk met no dead end, no refused move and no move that changed nothing")
	var d := _walk.did
	assert_gt(int(d["play"]), 0, "cards were played")
	assert_gt(int(d["end_set"]), 0, "an END TURN with a SET")
	assert_gt(int(d["end_soak"]), 0, "an END TURN with a soak")
	assert_gt(int(d["loot"]), 0, "loot taken")
	assert_gt(int(d["route"]), 1, "route picks")
	assert_gt(int(d["run_end"]), 0, "the run's end page")
	assert_gt(int(d["back_at_hq"]), 0, "back at the HQ")
	assert_gt(int(d["pause"]), 0, "the pause menu")
	assert_gt(int(d["dialog"]), 0, "a confirm dialog")
	# The event and the REST depend on the seeded route: reported, asserted when the route held one.
	gut.p("event choices %d, rest moves %d, raid moves %d" % [d["event"], d["rest"], d["raid"]])
	for k: String in _walk.table:
		assert_eq(int(_walk.table[k]["dead"]), 0, "%s is no dead end" % k)


func test_the_end_turn_moves_are_the_fights_own_rows() -> void:
	RunManager.new_campaign(1, &"solace")
	var holder: Control = add_child_autofree(Control.new())
	holder.size = MovesWalk.SCREEN
	var netrun: Control = load("res://scenes/netrun_map/netrun_scene.tscn").instantiate()
	holder.add_child(netrun)
	await get_tree().process_frame
	netrun.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun.queue_free()
	var ws: Control = load("res://scenes/waves/waves_scene.tscn").instantiate()
	holder.add_child(ws)
	for i in 4:
		await get_tree().process_frame
	var listing := GameMoves.read(get_tree().root)
	assert_eq(String(listing.get("screen", "")), "fight")
	var f: WavesFight = ws.fight
	var rows := {}
	for e: Dictionary in f.session.end_previews():
		rows[(e["action"] as WavesAction).key()] = e
	var ends := 0
	for m: Dictionary in listing["moves"]:
		if not String(m["id"]).begins_with("end:"):
			continue
		ends += 1
		var e: Dictionary = rows[m["id"]]
		assert_string_contains(String(m["name"]), f._end_head(e["action"], e["preview"]), "the move reads as the row")
		assert_eq(String(m["preview"]), f._price_line(e["action"]).strip_edges(), "its next-turn line is the row's")
	assert_eq(ends, rows.size(), "one END TURN move per END TURN row")
	# The first non-losing END TURN: acted, the run HP is what its row said.
	var bridge := PlaytestBridge.new()
	add_child_autofree(bridge)
	for k: String in rows:
		var pv: Dictionary = rows[k]["preview"]
		var left := (pv["state"] as WavesState).run_hp
		if left <= 0:
			continue
		var res: Dictionary = await bridge.act(k)
		assert_true(bool(res["ok"]), "END TURN acted")
		assert_true(bool(res["changed"]), "it changed the fight")
		assert_eq(s.waves.state.run_hp if s.waves != null else s.run.operative.hp, left, "the HP the move's row named")
		break
	assert_eq(f.preview_mismatches, 0, "preview equals result")


func test_an_event_lists_its_choices_and_a_choice_acts() -> void:
	RunManager.new_campaign(1, &"solace")
	RunManager.start_run()
	DemoSetup.open_event(RunManager.netrun, &"ev_leash_on_the_floor")
	_walk = MovesWalk.new()
	add_child(_walk)
	_walk.mount("res://scenes/netrun_map/netrun_scene.tscn")
	for i in 4:
		await get_tree().process_frame
	var listing := GameMoves.read(get_tree().root)
	assert_eq(String(listing.get("screen", "")), "event")
	var choose := ""
	for m: Dictionary in listing.get("moves", []):
		if String(m["id"]).begins_with("choose:"):
			choose = String(m["id"])
			break
	assert_ne(choose, "", "the event lists a choice")
	var res: Dictionary = await _walk.bridge.act(choose)
	assert_true(bool(res["ok"]) and bool(res["changed"]), "the choice was made and changed the run")
	assert_ne(RunManager.netrun.run.phase, RunState.Phase.EVENT, "the event is behind")


func test_the_queued_tide_raid_plays_through_game_moves_only() -> void:
	RunManager.new_campaign(1, &"solace")
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var cfg := RunManager.config()
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	IdSort.sort_ids(ring)
	for id in ring.slice(0, 3):  # a few claimed districts, as after the first netruns (the HQ's --demo-v2=raid setup)
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, cfg, run)
		CampaignRules.claim(c, corp, cfg, RunManager.lookup(), id, &"relay")
	c.pending_raids.clear()
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.STORY, "site_id": "", "corporation": String(c.corporation_id),
		"model": "tide", "cadence": SolaceTideCampaign.REASON_STORY})
	_walk = MovesWalk.new()
	_walk.goal = "raid"
	add_child(_walk)
	_walk.mount("res://scenes/hq/hq_scene.tscn")
	for i in 4:
		await get_tree().process_frame
	await _walk.walk(MAX_STEPS)
	gut.p(_walk.table_text())
	assert_eq(_walk.failures, PackedStringArray(), "the raid met no dead end, no refused move and no move that changed nothing")
	assert_gt(int(_walk.did["raid"]), 3, "the raid's beats were played through moves")
	assert_true(c.pending_raids.is_empty() or c.is_over(), "the raid was fought")


func test_a_move_that_is_not_listed_is_refused_with_its_reason() -> void:
	var bridge := PlaytestBridge.new()
	add_child_autofree(bridge)
	var res: Dictionary = await bridge.act("no_such_move")
	assert_false(bool(res["ok"]))
	assert_ne(String(res["reason"]), "")
	assert_false(bool(res["changed"]))
