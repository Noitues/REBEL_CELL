extends Node
## SC1 capture pack: the HQ workshop screens (Recruit, Weapons + roster, Talents + dossier) and the map's STAY / GO
## advance stickers in their main states (B-107 plates' States lists), on golden seed 2 sessions replayed headless and
## shown in BGame. The states that need a value the golden does not reach (no credits, no offer) set it on the shown
## session (a capture tool, never game code). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc1_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const SETTLE := 10
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://b_sc1_capture"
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
	print("b_sc1_capture: ", name)


## Waits (capped) for the map's 3D city.
func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v == null or not v.has_method("city_built") or bool(v.call("city_built")):
			await _frames(60)
			return
		await get_tree().process_frame
	print("b_sc1_capture: city wait hit the cap")


func _show(g: BCampaignSession) -> void:
	game.gs = g
	game.refresh()
	await _wait_city()


func _at(m: String, nth: int = 0) -> int:
	var moves: Array = (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(FILE))) as Dictionary)["moves"]
	var seen: int = 0
	for i in moves.size():
		if String(moves[i]).begins_with(m):
			if seen == nth:
				return i
			seen += 1
	return -1


func _run() -> void:
	var g: BCampaignSession = Golden.replay(FILE, [], _at("recruit:"))["session"]
	await _show(g)
	# Talents: on the map (the dossier, no pick waiting or a pick waiting greyed), then at an aftermath with a pick
	g = Golden.replay(FILE, [], _at("recruit:", 1))["session"]
	await _show(g)
	game.open_workshop(BWorkshopScreen.TAB_TALENTS)
	await _shot("07_talents_map")
	for rec in Golden.raids_of(FILE):
		# SC3b: the golden's raid records changed shape in SY6 (v47 stops); skip a record without its aftermath index
		if not (rec.get("after") is Dictionary) or not (rec["after"] as Dictionary).has("at"):
			continue
		var g2: BCampaignSession = Golden.replay(FILE, [], int(rec["after"]["at"]) + 1)["session"]
		var who: BOperativeState = null
		for o in g2.c.crew:
			if not o.offers.is_empty():
				who = o
				break
		if who == null or g2.c.screen != BCampaignState.SCREEN_AFTER:
			continue
		game.gs = g2
		game.refresh()
		await _frames(30)
		game.open_workshop(BWorkshopScreen.TAB_TALENTS)
		(game.overlay as BTalentsScreen).select_move("talent:%d@1" % who.id)
		await _shot("08_talents_pick_waiting")
		break
	# Advance: STAY / GO on the map after a won netrun
	game._close_overlay()
	g = Golden.replay(FILE, [], _at("advance:yes", 1))["session"]
	await _show(g)
	await _shot("09_advance_stay_go")
	get_tree().quit()
