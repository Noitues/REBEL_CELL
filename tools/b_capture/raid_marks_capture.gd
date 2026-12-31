extends Node
## Art lane B batch 4 (A-159: the raid stop marks and the crew states) capture pack of the raid moments a-f in the real
## game at 1920x1080 (Settings.resolution, as street_flow_capture): golden seed 2's Heat 100 raid (route A3 > C1 > HQ) at
## its review, FIELD SUPPLY, a round playing, the site fallen, the HQ stop (plan, the units in), the lost result;
## golden seed 3's held result. Each moment is loaded from a save the golden replay wrote (the moves the game itself
## played), as b_sc2_capture does. One PNG per moment.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/raid_marks_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const LOST_FILE := "01_seed2_won.json"
const HELD_FILE := "02_seed3_won.json"
const LOST_AT: Array = [2125, 2128, 2133, 2144, 2147]
const HELD_AT: Array = [888]
## Frames to let a moment settle (the stamps land, the pencil lays) and the window resize land.
const SETTLE := 40
const SIZE_SETTLE := 10
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://raid_marks_capture"
var game: BGame = null
var saves: Dictionary = {}
var _size := Vector2i(1920, 1080)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	Settings.resolution = _size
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
	print("raid_marks_capture: ", name)


func _view() -> BRaidView:
	return game.view as BRaidView


func _record(file: String, at: Array) -> void:
	var keep := func(i: int, gs: BCampaignSession) -> String:
		if at.has(i):
			saves["%s@%d" % [file, i]] = BCampaignSave.to_text(BCampaignSave.save(gs))
		return ""
	Golden.replay(file, [], int(at.max()) + 1, keep)


func _open(file: String, at: int) -> void:
	game.gs = BCampaignSave.load_save(BCampaignSave.from_text(String(saves["%s@%d" % [file, at]])))
	game.refresh()
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and _view().city_built():
			await _frames(30)
			break
		await get_tree().process_frame
	if _view() != null and _view().step() == BRaidView.STEP_PLAYBACK:
		_press("Primary")


func _press(id: String) -> void:
	var b: Variant = _view().buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


func _talents() -> void:
	for n in 8:
		var any: bool = false
		for o in game.gs.c.rs.d["ops"]:
			if not (o.get("offers", []) as Array).is_empty():
				_press("talent:%d@0" % int(o["id"]))
				any = true
		if not any:
			return


func _run() -> void:
	await _frames(SIZE_SETTLE)
	_record(LOST_FILE, LOST_AT)
	_record(HELD_FILE, HELD_AT)
	await _open(LOST_FILE, 2125)
	await _shot("a_review")
	await _open(LOST_FILE, 2128)
	_talents()
	await _shot("b_field_supply")
	_press("Primary")
	_press("TickNext")
	_press("TickNext")
	_press("TickNext")
	await _shot("c_round_running")
	await _open(LOST_FILE, 2133)
	await _shot("d_site_falls")
	await _open(LOST_FILE, 2144)
	_talents()
	await _shot("e_hq_stop")
	_press("Primary")
	_press("TickEnd")
	await _shot("e_hq_units_in")
	await _open(LOST_FILE, 2147)
	await _shot("f_result_lost")
	await _open(HELD_FILE, 888)
	await _shot("f_result_held")
	get_tree().quit()
