extends Node
## S8d G3 capture pack (beside b_capture's screens and b_raid_capture's raid steps): the golden seed 2 campaign played
## on the session (the page bot's pseudo-moves injected as the golden replay does), shown in BGame at: the first
## MAINFRAME shop, the HQ workshop overlay and the menu overlay on the map, a raid playback tick with our walls or the corp's snipes, the
## end screen won, and the same end screen lost. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_g3_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const SETTLE := 8
const CITY_WAIT_CAP := 1800
## Critic reward_16: the most frames to wait for the shop's pencil words (the clerk's note) to finish writing on.
const PENCIL_WAIT_CAP := 600

var out_dir: String = "user://b_g3_capture"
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
	print("b_g3_capture: ", name)


## Waits (capped) for the shown view's 3D city.
## Lands every grease-pencil word on the view written (its write-on completed: a word waiting to arm, or writing, ends
## written), after the frames the view takes to lay them; then waits (capped) for any that still runs.
func _wait_pencil() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for i in PENCIL_WAIT_CAP:
		var busy: bool = false
		for n in game.find_children("*", "Node2D", true, false):
			if n is GreasePencilWord:
				(n as GreasePencilWord).complete_motion()
				busy = busy or (n as GreasePencilWord).motion_running()
		if not busy:
			return
		await get_tree().process_frame


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		var built: bool = true
		if v != null and v.has_method("city_built"):
			built = bool(v.call("city_built"))
		var nc: NeonCity = v.get_node_or_null("CityBackdrop") as NeonCity if v != null else null
		if nc != null:
			built = nc.view3d == null or nc.view3d.built()
		if built:
			await _frames(60)
			return
		await get_tree().process_frame
	print("b_g3_capture: city wait hit the cap")


## The tick of round record `ev` with the most walls + snipes on it (-1 = none).
func _busy_tick(ev: Dictionary) -> int:
	var best: int = -1
	var best_n: int = 0
	var fr: Array = ev.get("frames", [])
	for t in fr.size():
		var n: int = (fr[t].get("walls", []) as Array).size()
		for sn in ev.get("snipes", []):
			if int(sn.get("t", -1)) == int(fr[t].get("t", -2)):
				n += 3
		if n > best_n:
			best_n = n
			best = t
	return best


func _run() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(FILE)))
	var raids: Array = Golden.raids_of(FILE)
	var moves: Array = g["moves"]
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(g["seed"]))
	var ri: int = -1
	var bi: int = 0
	var shot_hq: bool = false
	var shot_walls: bool = false
	var shot_shop: bool = false
	for i in moves.size():
		var m: String = String(moves[i])
		if m == "bot:brief_slots":
			gs.bot_slots(raids[ri]["slots_bot"])
			continue
		if m == "bot:raid_setup":
			gs.inject_raid(raids[ri]["bots"][bi]["after"])
			bi += 1
			continue
		var sc0: String = gs.c.screen
		if not bool(gs.move(m)["ok"]):
			print("b_g3_capture: refused ", i, " ", m)
			break
		if sc0 != BCampaignState.SCREEN_BRIEF and gs.c.screen == BCampaignState.SCREEN_BRIEF:
			ri += 1
			bi = 0
		if m == "round" and not shot_walls and gs.c.rev is Dictionary:
			var t: int = _busy_tick(gs.c.rev)
			if t >= 0:
				shot_walls = true
				game.gs = gs
				game.refresh()
				await _wait_city()
				(game.view as BRaidView).set_tick(t)
				await _shot("01_raid_playback_walls_snipes")
		if not shot_shop and gs.c.screen == BCampaignState.SCREEN_SAFE:
			shot_shop = true
			game.gs = gs
			game.refresh()
			await _wait_pencil()
			await _shot("00_shop")
		if not shot_hq and ri >= 0 and gs.c.screen == BCampaignState.SCREEN_MAP:
			shot_hq = true
			game.gs = gs
			game.refresh()
			await _wait_city()
			game.open_hq()
			await _shot("02_hq_workshop")
			game.open_menu()
			await _shot("03_menu")
			game.overlay.emit_signal("closed")
	game.gs = gs
	game.refresh()
	await _shot("04_end_won")
	gs.c.result = "lost"
	game.refresh()
	(game.view as Object).call("setup", gs)
	await _shot("05_end_lost")
	print("b_g3_capture: done ri=%d walls=%s hq=%s" % [ri, shot_walls, shot_hq])
	get_tree().quit(0)
