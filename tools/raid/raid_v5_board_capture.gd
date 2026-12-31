extends Node
## B5 (sweep 5; tools/cohesion/raid_board_capture.gd of art/cohesion-2 plus `--seed=N` and `--probe`): the raid board
## on single lots (RC1), plan / place / execute, for the cohesion judges. The raid is built
## as tools/b_capture/rc1_raid_capture.gd builds it (Solace city mode, tiers 1 and 2 claimed, one operative stationed
## at tier 2). Shots: a_plan (the plan view at rest), b_place_held (the first piece held, its slots lit), c_placed (it
## placed on its first legal slot), d_execute (the playback running), e_after (the raid's result page).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/raid/raid_v5_board_capture.tscn -- --seed=<n> --out=<dir>`.
## `--probe`: after a_plan, one shot per view child hidden in turn (probe_NN_<name>), then quit (which layer draws what).

var seed_n: int = 1
const SETTLE := 40
## Frames the playback runs before its shot, and the cap on waiting for the city and for the result page.
const PLAY_FRAMES := 150
const CITY_WAIT_CAP := 1800
const AFTER_WAIT_CAP := 3600
## Frames between DONE presses while waiting for the result page.
const DONE_EVERY := 300

var out_dir: String = "user://raid_v5_board_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	Settings.resolution = Vector2i(1920, 1080)
	Settings.apply_display()
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("raid_v5_board_capture: ", name)


func _view() -> BRaidView:
	return game.view as BRaidView


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		if _view() != null and _view().city_built():
			await _frames(30)
			return
		await get_tree().process_frame
	print("raid_v5_board_capture: city wait hit the cap")


func _press(id: String) -> bool:
	var b: Variant = _view().buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()
		return true
	print("raid_v5_board_capture: no live button ", id)
	return false


func _session(seed: int) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == g.c.our_row and (int(x["col"]) == 1 or int(x["col"]) == 2):
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == 2:
				t2 = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _run() -> void:
	var saved: int = TakeoverContent.shared().levers["routeRule"]
	TakeoverContent.shared().levers["routeRule"] = 1
	game.gs = _session(seed_n)
	game.refresh()
	await _wait_city()
	_press("Primary")
	await _frames(10)
	await _wait_city()
	await _shot("a_plan")
	if OS.get_cmdline_user_args().has("--probe"):
		var vv := _view()
		for ch in vv.get_children():
			if ch is CanvasItem and (ch as CanvasItem).visible:
				(ch as CanvasItem).visible = false
				await _shot("probe_%02d_%s" % [ch.get_index(), ch.name])
				(ch as CanvasItem).visible = true
		get_tree().quit()
		return
	var v := _view()
	if v.model != null:
		var pid := ""
		for p in v.model.pieces():
			if int(p["at"]) < 0 and not v.model.slots(String(p["id"])).is_empty():
				pid = String(p["id"])
				break
		if pid != "":
			v.hold(pid)
			await _shot("b_place_held")
			for c in v.model.slots(pid):
				if v.model.why(pid, c).is_empty():
					v.click_cell(c)
					break
			await _frames(10)
			await _shot("c_placed")
		else:
			print("raid_v5_board_capture: no piece to place")
	_press("Primary")
	await _frames(PLAY_FRAMES)
	await _shot("d_execute")
	# The playback holds on its last round until DONE (Primary): pressed every DONE_EVERY frames until the result shows.
	var reached := false
	for i in AFTER_WAIT_CAP:
		if _view() != null and _view().step() == BRaidView.STEP_AFTER:
			reached = true
			break
		if i % DONE_EVERY == DONE_EVERY - 1:
			_press("Primary")
		await get_tree().process_frame
	if not reached:
		print("raid_v5_board_capture: after wait hit the cap")
	await _shot("e_after")
	TakeoverContent.shared().levers["routeRule"] = saved
	get_tree().quit()
