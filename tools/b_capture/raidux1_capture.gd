extends Node
## RAIDUX1 capture: the raid planner with a held device (MINE when the moment has one), a refused click (the rules' reason
## at the cursor) and the SEND IT question for undocked weapons. Golden seed 2's HQ stop plan, loaded from a save the
## golden replay wrote. Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/raidux1_capture.tscn -- --out=<png>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FILE := "01_seed2_won.json"
const AT_PLAN := 2144
const SETTLE := 40
const SIZE_SETTLE := 10
const CITY_WAIT_CAP := 1800

var out_png: String = "user://raidux1_planner.png"
var game: BGame = null
var _save: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_png = a.substr(6)
	TakeoverFightConfig.proto_replay = true  # the golden moves were recorded under the prototype draw rule
	Settings.resolution = Vector2i(1920, 1080)
	Settings.apply_display()
	DirAccess.make_dir_recursive_absolute(out_png.get_base_dir())
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	await _frames(SIZE_SETTLE)
	var keep := func(i: int, gs: BCampaignSession) -> String:
		if i == AT_PLAN:
			_save = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(FILE, [], AT_PLAN + 1, keep)
	game.gs = BCampaignSave.load_save(BCampaignSave.from_text(_save))
	game.refresh()
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and (game.view as BRaidView).city_built():
			await _frames(30)
			break
		await get_tree().process_frame
	var v: BRaidView = game.view as BRaidView
	if v.step() == BRaidView.STEP_PLAYBACK:
		v.close_playback()
		await _frames(SETTLE)
		v = game.view as BRaidView
	# one docked weapon off its slot, so the mark and the SEND IT question show
	for p in v.model.pieces():
		if String(p["kind"]) == "w" and int(p["at"]) >= 0:
			game.apply_intent(v.model.lift_move(String(p["id"])))
			break
	await _frames(SETTLE)
	v = game.view as BRaidView
	# a piece to hold: a device (MINE) if there is one in hand, else the first piece with a refused cell
	var pid: String = ""
	var bad: int = -1
	for want_dev in [true, false]:
		for p in v.model.pieces():
			if (String(p["kind"]) == "d") != want_dev or int(p["at"]) >= 0:
				continue
			var best: float = INF
			for c in v.model.s.grid.cells.size():
				var d: float = v.board.centers[c].distance_to(Vector2(960.0, 540.0))
				if d < best and not v.model.why(String(p["id"]), c).is_empty():
					pid = String(p["id"])
					bad = c
					best = d
			if pid != "":
				break
		if pid != "":
			break
	print("raidux1_capture: held ", pid, " refused cell ", bad, " undocked ", v.model.undocked())
	v.hold(pid)
	await _frames(SETTLE)
	v = game.view as BRaidView
	v.pointer_seam = v.board.centers[bad] + v.board.position
	v.click_cell(bad)
	v.say_refusal(v.refusal_text)  # the chip lasts a few seconds; the settle frames of a windowed city run longer
	var tip: Control = v.get_node("RefusalTip") as Control
	print("raidux1_capture: seam ", v.pointer_seam, " chip ", tip.position, " size ", tip.size, " view ", v.size)
	await _frames(3)
	await _shot(out_png)
	if v.undocked_count() > 0:
		v.send_it()
		await _frames(SETTLE)
		await _shot(out_png.replace(".png", "_send.png"))
	get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("raidux1_capture: ", path)
