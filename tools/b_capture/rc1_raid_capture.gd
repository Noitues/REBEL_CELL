extends Node
## RC1 capture: the raid plan view at stop 1 of a Solace city-mode campaign, seeds 1 and 2 (a raid built as
## tests/unit/test_raid_compact.gd does: tiers 1 and 2 claimed, one operative stationed at tier 2). One PNG per seed.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rc1_raid_capture.tscn -- --out=<dir>`.

const SEEDS: Array[int] = [1, 2]
const SETTLE := 40
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://rc1_raid_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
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
	print("rc1_raid_capture: ", name)


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and (game.view as BRaidView).city_built():
			await _frames(30)
			return
		await get_tree().process_frame
	print("rc1_raid_capture: city wait hit the cap")


func _press(id: String) -> void:
	var b: Variant = (game.view as BRaidView).buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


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
	for seed in SEEDS:
		game.gs = _session(seed)
		game.refresh()
		await _wait_city()
		var stops: Array = game.gs.c.rctx["stops"]
		var cty: Dictionary = (game.gs.raid._stop_gspecs[String(stops[0])] as Dictionary)["city"]
		print("rc1_raid_capture: seed ", seed, " stops ", stops.size(), " stop1 city ", cty)
		await _shot("seed%d_a_brief" % seed)
		_press("Primary")
		await _frames(10)
		await _wait_city()
		await _shot("seed%d_b_plan" % seed)
	TakeoverContent.shared().levers["routeRule"] = saved
	get_tree().quit()
