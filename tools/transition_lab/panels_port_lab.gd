extends Control
## Lab for PAUSE, HQ and CREW over the port's game (docs/storyboards/PORT_PANELS.md): drives a campaign to a screen and plays one edge there.
##   bash tools/cloud/render.sh out.avi 30 res://tools/transition_lab/panels_port_lab.tscn -- [--edge=PA|PB|PC|P1|RESTART] [--at=map|netrun|fight|brief]
##       [--id=crew|hq]
## Nothing is saved over the player's game: the campaign's file is the lab's own.

const SEED := 2
const MOVES := 200
const SETTLE_S := 1.2
## How long a page is read.
const READ_S := 1.6

var game: BGame


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "PA"
	var at := BCampaignState.SCREEN_FIGHT
	var id := &"crew"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
		elif a.begins_with("--at="):
			at = a.trim_prefix("--at=")
		elif a.begins_with("--id="):
			id = StringName(a.trim_prefix("--id="))
	await get_tree().process_frame
	BJumpDriver.enable()
	game = (load("res://scenes/b/b_game.tscn") as PackedScene).instantiate()
	game.process_mode = PROCESS_MODE_PAUSABLE
	game.save_path = "user://panels_port_lab.save"
	game.session_log_on = false
	add_child(game)
	game.gs = _drive(at)
	game.refresh()
	await _wait(SETTLE_S)
	while game.view.has_method("city_built") and not bool(game.view.call("city_built")):
		await get_tree().process_frame
	print("PANELS cut from frame %d" % Engine.get_process_frames())
	await _wait(0.6)
	var layer := WorldPanels.layer()
	match edge:
		"RESTART":
			WorldPanels.place().restart_fight = func() -> void: print("PANELS again: the fight")
			WorldPanels.place().restart_campaign = func() -> void: print("PANELS again: the campaign")
			layer.open(&"pause")
			await _wait(READ_S)
			(layer.pause_menu.find_child("RestartFight", true, false) as BaseButton).pressed.emit()
			await _wait(READ_S)
			(layer.pause_menu.find_child("RestartFight", true, false) as BaseButton).pressed.emit()
		"PB":
			layer.open(id)
			layer.finish()
			await _wait(READ_S)
			layer.open(&"hq" if id == &"crew" else &"crew")
			await _wait(READ_S)
		"PC":
			layer.open(id)
			layer.finish()
			await _wait(READ_S)
			layer.close()
		"P1":
			layer.open(&"pause")
			await _wait(READ_S)
			layer.pause_menu.show_options()
			await _wait(READ_S)
			layer.pause_menu.show_codex()
			await _wait(READ_S)
			layer.close()
		_:
			layer.open(id)
			await _wait(READ_S)
	await _wait(1.0)
	get_tree().quit()


## A campaign played to screen `at` by the jump pilot.
func _drive(at: String) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	var d := BJumpDriver.new()
	d.gs = g
	for i in MOVES:
		if g.c.screen == at:
			break
		var m := d.next_move(BJumpDriver.RAID_INCOMING if at == BCampaignState.SCREEN_BRIEF else BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	return g


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
