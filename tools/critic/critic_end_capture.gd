extends Node
## Critic loop (art, 2026-11-17), UI lane: the campaign end screens where r0's tools were harness artifacts. A lost
## campaign is a city campaign here (seed 7, played by tests/helpers/b_flow_driver.gd to its first raid, as
## b_sc3b_capture): golden mode has no city, so the dossier's survey photo fell back to the schematic grid; and a lost end
## sets every field the rules set (result, end_kind, HQ integrity), never `result` alone. Every shot after the arrival
## waits for it to finish (stamps down, verbs armed, the photo developed). Shots:
##   lost_memo_arriving, lost_memo   the HQ-overrun dossier on its own (as b_look_capture's lost memo)
##   won_in_game                     golden seed 2 won, in BGame, once arrived
##   lost_in_game                    the city campaign lost with every runner gone (end_kind "cell"), in BGame, arrived
## Windowed only, through the critic_hires wrapper:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/critic/critic_hires.tscn -- \
##       --tool=res://tools/critic/critic_end_capture.tscn --out=<dir>

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const CAMPAIGN_SEED := 7
const MAX_STEPS := 6000
const SETTLE := 30
## Frames into the arrival for the mid-arrival shot (as b_look_capture's lost memo mid-arrival).
const ARRIVING_FRAMES := 6
const ARRIVAL_WAIT_CAP := 1200
const PHOTO_WAIT_CAP := 1800
const QUIT_FRAMES := 5

var out_dir: String = "user://critic_end_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("critic_end_capture: ", name)


## A city campaign played to its first raid (the driver plays no raid), ended as the rules end it with `kind`.
func _lost_city(kind: String) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(CAMPAIGN_SEED, null, null, BCitySource.maker())
	for i in MAX_STEPS:
		if g.c.screen in [BCampaignState.SCREEN_END, BCampaignState.SCREEN_BRIEF]:
			break
		var m: String = Driver.next_move(g)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	var c: BCampaignState = g.c
	c.screen = BCampaignState.SCREEN_END
	c.result = "lost"
	c.end_kind = kind
	if kind == "hq":
		c.hq_hp = 0
	elif kind == "cell":
		for o in c.crew:
			c.lost_ops.append(o.cs)
	return g


## Waits (capped) until end screen `s` has arrived and its photo (if any) is developed.
func _arrived(s: BEndScreen) -> void:
	for i in ARRIVAL_WAIT_CAP:
		if s == null or not s.motion_running():
			break
		await get_tree().process_frame
	for i in PHOTO_WAIT_CAP:
		if s == null or s.photo == null or s.photo.developed() or s.photo.get("_vp") == null:
			break
		await get_tree().process_frame


func _run() -> void:
	# the HQ-overrun dossier on its own, on a city campaign
	var g: BCampaignSession = _lost_city("hq")
	var end := (load("res://scenes/b/b_end.tscn") as PackedScene).instantiate() as BEndScreen
	add_child(end)
	end.setup(g)
	await _shot("lost_memo_arriving", ARRIVING_FRAMES)
	await _arrived(end)
	await _shot("lost_memo")
	remove_child(end)
	end.queue_free()
	# in BGame: golden seed 2 won, once arrived
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	await _frames(2)
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	game.gs = rp["session"]
	game.refresh()
	await _arrived(game.view as BEndScreen)
	await _shot("won_in_game")
	# in BGame: the city campaign lost with every runner gone
	game.gs = _lost_city("cell")
	game.refresh()
	await _arrived(game.view as BEndScreen)
	await _shot("lost_in_game")
	print("critic_end_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
