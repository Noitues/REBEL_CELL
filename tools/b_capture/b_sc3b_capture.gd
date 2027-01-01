extends Node
## SC3b capture pack: the T11 campaign-loss dossier (HQ integrity 0) shown in BGame on a real played campaign: a city
## campaign (seed 7, its own city) played by the flow driver up to its first raid, then the end set on the shown session
## as the rules set it when a raid brings HQ integrity to 0 (a capture tool, never game code). One shot mid-arrival (the
## T11 drop) and one settled once the survey photo is developed. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc3b_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const CAMPAIGN_SEED := 7
const MAX_STEPS := 6000
const SETTLE := 10
const PHOTO_WAIT_CAP := 600
const ARRIVAL_WAIT_CAP := 600

var out_dir: String = "user://b_sc3b_capture"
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
	print("b_sc3b_capture: ", name)


func _run() -> void:
	# a real city campaign (seed 7, its own city), played by the flow driver up to its first raid
	var g := BCampaignSession.new_campaign(CAMPAIGN_SEED, null, null, BCitySource.maker())
	for i in MAX_STEPS:
		# the driver plays no raid briefing (the golden's bot injections): stop at the first raid
		if g.c.screen in [BCampaignState.SCREEN_END, BCampaignState.SCREEN_BRIEF]:
			break
		var m: String = Driver.next_move(g)
		if m == "" or not bool(g.move(m)["ok"]):
			print("b_sc3b_capture: stopped at ", g.c.screen, " ", m)
			break
	var c: BCampaignState = g.c
	print("b_sc3b_capture: raids ", c.raids.size(), " lost ", c.lost_ops, " moves ", c.moves)
	c.screen = BCampaignState.SCREEN_END
	c.result = "lost"
	c.end_kind = "hq"
	c.hq_hp = 0
	game.gs = g
	game.refresh()
	await _frames(20)
	await _shot("01_dossier_arriving")
	var s := game.view as BEndScreen
	for i in ARRIVAL_WAIT_CAP:
		if s == null or not s.motion_running():
			break
		await get_tree().process_frame
	for i in PHOTO_WAIT_CAP:
		if s == null or s.photo == null or s.photo.developed() or s.photo.get("_vp") == null:
			break
		await get_tree().process_frame
	await _frames(30)
	await _shot("02_dossier")
	print("b_sc3b_capture: facts ", s.facts if s != null else [])
	print("b_sc3b_capture: done")
	get_tree().quit()
