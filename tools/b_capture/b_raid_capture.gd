extends Node
## S8c capture pack of the raid screen: a site raid (golden seed 2, raid 1) and the PURGE road raid (golden seed 2,
## raid 4 with the golden's planning), one PNG per step and per readability item (work order, held piece with lit
## slots, refused slot, docked reach on hover, playback frames with kills and chain callouts, the facts result).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_raid_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const SETTLE := 8
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://b_raid_capture"
var game: BGame = null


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
	print("b_raid_capture: ", name)


func _view() -> BRaidView:
	return game.view as BRaidView


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		if game.view is BRaidView and _view().city_built():
			await _frames(30)
			return
		await get_tree().process_frame
	print("b_raid_capture: city wait hit the cap")


func _open(stop: int) -> void:
	var r: Dictionary = Golden.replay(FILE, [], stop)
	game.gs = r["session"]
	game.refresh()
	await _wait_city()


func _press(id: String) -> void:
	var b: Variant = _view().buttons.get(id)
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


func _run() -> void:
	var raids: Array = Golden.raids_of(FILE)
	var mv: Array = (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(FILE))) as Dictionary)["moves"]
	# Site raid: briefing, plan, a held weapon (lit slots, a legal hover, a refused hover), docked, playback, aftermath.
	await _open(int(raids[0]["brief"]["at"]) + 1)
	await _shot("01_site_brief")
	_press("Primary")
	await _shot("02_site_plan")
	var v: BRaidView = _view()
	var pid: String = ""
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.WEAPON:
			pid = String(pc["id"])
			break
	if pid != "":
		v.hold(pid)
		var legal: Array[int] = v.model.targets(pid)
		if not legal.is_empty():
			v.board.set_hover(legal[0])
			await _shot("03_site_held_legal")
		for c in game.gs.c.rs.grid.cells.size():
			if not legal.has(c):
				v.board.set_hover(c)
				v.click_cell(c)
				break
		await _shot("04_site_held_refused")
		if not legal.is_empty():
			v.click_cell(legal[0])
			_view().board.set_hover(legal[0])
			await _shot("05_site_docked_reach")
	_press("Primary")
	_view().set_tick(_view().gs.c.rev["frames"].size() / 2)
	await _shot("06_site_playback")
	# v42 route slots (S8e): raid 2 as the golden's bot planned it, a barricade in hand and one on the map: the held
	# device lights the route slots (a weapon's slot refused as "weapon here"), then a weapon refused on the device's.
	await _open(mv.find("round", int(raids[1]["brief"]["at"])))
	await _shot("10_v42_plan")
	v = _view()
	var s: BRaidState = game.gs.c.rs
	var dev: String = ""
	for pc in v.model.pieces():
		if String(pc["kind"]) == BRaidPlaceModel.DEVICE and int(pc["at"]) < 0 and RaidDock.slot_piece(s, game.gs.RK, String(pc["key"])):
			dev = String(pc["id"])
	if dev != "":
		v.hold(dev)
		v = _view()
		for c in v.model.slots(dev):
			if RaidDock.weapon_on(s, c):
				v.board.set_hover(c)
				v.click_cell(c)
				break
		await _shot("11_v42_device_refused_by_weapon_slot")
		v.hold("")
	var dcell: int = -1
	for d in s.d.get("dev", []):
		if RaidDock.slot_piece(s, game.gs.RK, String(d["k"])) and int(d["hp"]) > 0:
			dcell = int(d["cell"])
	for pc in _view().model.pieces():
		if dcell >= 0 and String(pc["kind"]) == BRaidPlaceModel.WEAPON and _view().model.slots(String(pc["id"])).has(dcell):
			_view().hold(String(pc["id"]))
			_view().board.set_hover(dcell)
			_view().click_cell(dcell)
			break
	await _shot("12_v42_weapon_refused_by_device_slot")
	_view().hold("")
	# PURGE with the golden's setup: plan, playback with callouts, aftermath.
	await _open(mv.find("round", int(raids[3]["brief"]["at"])))
	await _shot("07_purge_plan")
	# The first round whose frames carry chain callouts (talent picks first, as the flow test does).
	var best: int = -1
	for r in 8:
		for o in game.gs.c.rs.d["ops"]:
			if not (o.get("offers", []) as Array).is_empty():
				_press("talent:%d@0" % int(o["id"]))
		_press("Primary")
		if _view().step() != BRaidView.STEP_PLAYBACK:
			break
		var fr: Array = _view().gs.c.rev["frames"]
		for t in fr.size():
			if not (fr[t]["calls"] as Array).is_empty() and (best < 0 or (fr[t]["calls"] as Array).size() > (fr[best]["calls"] as Array).size()):
				best = t
		if best >= 0:
			_view().set_tick(best)
			break
		_press("Primary")
	await _shot("08_purge_playback_callouts")
	var guard: int = 0
	while game.gs.c.screen == BCampaignState.SCREEN_RAID and guard < 40:
		guard += 1
		if _view().step() == BRaidView.STEP_PLAYBACK:
			_press("Primary")
			continue
		for o in game.gs.c.rs.d["ops"]:
			if not (o.get("offers", []) as Array).is_empty():
				_press("talent:%d@0" % int(o["id"]))
		_press("Primary")
	await _shot("09_purge_after_facts")
	get_tree().quit(0)
