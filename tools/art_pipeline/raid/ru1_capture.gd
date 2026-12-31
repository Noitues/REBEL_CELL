extends Node
## RU1 in-raid capture: the golden seed-2 site raid on the real city with the four C5 units (A walker, Z rover, K crawler,
## N swarm) on the board through the raid look's own path, and the state variants (shield up, rover hidden, swarm 2 / 1)
## drawn by RaidVehicle on an overlay beside them. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/art_pipeline/raid/ru1_capture.tscn -- --out=<dir>`.

const CITY_WAIT_CAP := 1800

var game: BGame = null
var out_dir: String = "user://ru1_capture"
var _extra: Array[Dictionary] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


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
	game = load("res://scenes/b/b_game.tscn").instantiate()
	game.save_path = "user://ru1_capture.save"
	add_child(game)
	await _frames(20)
	Settings.resolution = Vector2i(1920, 1080)
	Settings.apply_display()
	TakeoverContent.shared().levers["routeRule"] = 1
	game.gs = _session(1)
	game.refresh()
	var v: BRaidView = null
	for i in CITY_WAIT_CAP:
		v = game.view as BRaidView
		if v != null and v.city_built():
			break
		await get_tree().process_frame
	await _frames(30)
	var pb: Variant = v.buttons.get("Primary")
	if pb is Button and not (pb as Button).disabled:
		(pb as Button).pressed.emit()
	await _frames(30)
	v = game.view as BRaidView
	for i in CITY_WAIT_CAP:
		if v.city_built():
			break
		await get_tree().process_frame
	await _frames(60)
	var b: BRaidBoard = v.board
	var n: int = b.centers.size()
	var kinds: Array[String] = ["A", "Z", "K", "N"]
	var units: Array = []
	for i in kinds.size():
		units.append({"id": i + 1, "k": kinds[i], "cell": i * 10 + 3, "hp": 8, "st": ""})
	print("ru1_capture: cells ", n, " screen ", game.gs.c.screen)
	# the variants the board look does not pick yet (build's wiring): drawn directly, a row below the four
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(overlay)
	var variants: Array[String] = [RaidVehicle.WALKER, RaidVehicle.ROVER, RaidVehicle.CRAWLER, RaidVehicle.SWARM, RaidVehicle.WALKER_SHIELD, RaidVehicle.ROVER_HIDDEN, "swarm2", "swarm1"]
	overlay.draw.connect(func() -> void:
		for i in variants.size():
			var c: Vector2 = b.cell_center(3 + i * 5)
			RaidVehicle.draw(overlay, c, 14.0, variants[i], &"solace", 1.0))
	overlay.queue_redraw()
	if v.skin != null and v.skin.board_look != null:
		v.skin.board_look.queue_redraw()
	b.queue_redraw()
	await _frames(60)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("ru1_raid.png"))
	print("ru1_capture: done")
	get_tree().quit()
