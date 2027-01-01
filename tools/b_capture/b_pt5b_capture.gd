extends Node
## PT5b capture: a hand holding GLITCH next to a playable card, GLITCH hovered (its pencil note must not show).
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pt5b_capture.tscn -- --out=<dir> [--seed=N] [--name=after]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const MAX_STEPS := 6000

var out_dir: String = "user://b_pt5b_capture"
var shot_name: String = "after"
var campaign_seed: int = 7
var gs: BCampaignSession = null
var view: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--name="):
			shot_name = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	gs = BCampaignSession.new_campaign(campaign_seed)
	for n in MAX_STEPS:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.c.fight.outcome == "":
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	if gs.c.screen != BCampaignState.SCREEN_FIGHT:
		print("b_pt5b_capture: no fight reached")
		get_tree().quit(1)
		return
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_STREET
	bg.size = Vector2(1280, 720)
	add_child(bg)
	view = VIEW.new()
	view.position = Vector2(0, 34.0)
	view.size = Vector2(1280, 686)
	add_child(view)
	Settings.reduce_effects = true
	view.call("refresh", gs)
	await _frames(30)
	var fs: TakeoverSession = gs.ss.fs
	fs.s.deck.hand[0] = TakeoverCardState.make(960, "GLITCH", 0)
	view.call("_rebuild")
	view.call("_set_card_hot", 0)
	await _frames(25)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s.png" % shot_name))
	print("b_pt5b_capture: ", shot_name)
	get_tree().quit()
