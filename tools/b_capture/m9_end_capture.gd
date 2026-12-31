extends Node
## M9RAIDEND capture pack: the raid's end moment (BRaidEnd) on golden seed 2's lost raid (breached), seed 3's held raid and the
## lost raid with the HQ hit written onto the record (hq_hit). One PNG each, shot when the stamp has landed.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/m9_end_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const LOST_FILE := "01_seed2_won.json"
const HELD_FILE := "02_seed3_won.json"
const LOST_AT: Array = [2147]
const HELD_AT: Array = [888]
const SETTLE := 8
const CITY_WAIT_CAP := 1800
const STAMP_WAIT := 2.5

var out_dir: String = "user://m9_end_capture"
var game: BGame = null
var saves: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The shot is the end moment itself: the report page (which comes to rest over the middle of the map a second later) is
## hidden, so the stamp and the pen marks on the stops read.
func _shot(name: String) -> void:
	var page: Node = _view().find_child("FactsPanel", true, false)
	if page is CanvasItem:
		(page as CanvasItem).visible = false
	await get_tree().create_timer(STAMP_WAIT).timeout
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("m9_end_capture: ", name)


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


## Holds a weapon; prefers one that may replace a supporter's weapon (hovered there), else hovers its first slot.
func _hold_some() -> bool:
	var v: BRaidView = _view()
	var first: String = ""
	for pc in v.model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON:
			continue
		var pid: String = String(pc["id"])
		if first == "" and not v.model.targets(pid).is_empty():
			first = pid
		for c in v.model.slots(pid):
			if v.model.replaces_support(pid, c):
				v.hold(pid)
				_view().board.set_hover(c)
				return true
	if first != "":
		v.hold(first)
		_view().board.set_hover(_view().model.targets(first)[0])
	return false


## SC2b: the after-action report slides in after the map moment (`raid_report_in`): wait it out, then shoot.
func _run() -> void:
	TakeoverFightConfig.proto_replay = true  # the recorded campaign was played under the prototype draw rule
	_record(LOST_FILE, LOST_AT)
	_record(HELD_FILE, HELD_AT)
	await _open(LOST_FILE, 2147)
	await _shot("breached")
	await _open(HELD_FILE, 888)
	await _shot("held")
	await _open(LOST_FILE, 2147)
	game.gs.c.after["hqDmg"] = 4
	game.gs.c.after["leaked"] = maxi(2, int(game.gs.c.after.get("leaked", 0)))
	_view()._end_key = ""
	game.refresh()
	await _shot("hq_hit")
	get_tree().quit()
