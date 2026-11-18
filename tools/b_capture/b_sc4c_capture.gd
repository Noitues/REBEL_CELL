extends Node
## SC4c capture pack (FIELD SUPPLY, held, RESUPPLY, site fell; the same frames before and after) (B-107 raid plates): golden seed 2's Heat 100 raid (route A3 > C1 > HQ)
## at its review, FIELD SUPPLY with a weapon held (and REPLACE SUPPORT when a supporter's slot is there), a round
## playing, the site fallen, the RESUPPLY, the HQ stop (plan and the units in), the lost result; golden seed 3's held
## result. One PNG per moment.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc4c_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const LOST_FILE := "01_seed2_won.json"

const LOST_AT: Array = [2125, 2128, 2133, 2135, 2137, 2144, 2147]

const SETTLE := 8
const CITY_WAIT_CAP := 1800
const REPORT_MARGIN := 0.4

var out_dir: String = "user://b_sc4c_capture"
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


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_sc4c_capture: ", name)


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
func _after_report(name: String) -> void:
	var wait: float = Motion.seconds(&"raid_report_in") + Motion.delay_of(&"raid_report_in") + REPORT_MARGIN
	await get_tree().create_timer(wait).timeout
	await _shot(name)


func _run() -> void:
	_record(LOST_FILE, LOST_AT)
	await _open(LOST_FILE, 2125)
	await _shot("a_review")
	await _open(LOST_FILE, 2128)
	_talents()
	await _shot("b_field_supply")
	_hold_some()
	# SC5h: the pointer stands on the hovered slot, so the held sticker shows where it hangs from it
	var hv: BRaidView = _view()
	if hv.board != null and hv.board.hover >= 0 and hv.board.hover < hv.board.centers.size():
		hv.pointer_seam = hv.board.position + hv.board.centers[hv.board.hover]
	await _frames(3)
	hv._follow_held()
	await _shot("b_held")
	hv.pointer_seam = Vector2(INF, INF)
	_view().hold("")
	await _open(LOST_FILE, 2133)
	await _shot("d_site_falls")
	await _open(LOST_FILE, 2137)
	_talents()
	await _shot("d_resupply")
	get_tree().quit()
