extends Control
## Films the end of a campaign in the joined game (`BGame`), from its last fight to the title: `won`, `nobody` (lost at their HQ, nobody is left), `fell` (our HQ, in a raid), `stopped` or `street`
## (another campaign over it).
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/b_end_lab.tscn -- won
## Its campaign is played by the pilot; the last fight is won or lost by the test key. Dev tool.

const GAME := preload("res://scenes/b/b_game.tscn")
const LOOK := 1.2
const LONGEST := 90.0

var game: BGame


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AudioDirector.muted = true
	BJumpDriver.enable()
	game = GAME.instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	var what := "won"
	for a in OS.get_cmdline_user_args():
		if has_method("_" + a):
			what = a
	await call("_" + what)
	await _wait(LOOK * 2.0)
	print("END done")
	get_tree().quit()


## The campaign stands in the last fight, the camera before its door.
func _last_fight() -> void:
	var pilot := BJumpDriver.new()
	pilot.gs = ClimbStand.campaign()
	while pilot.gs.c.screen != BCampaignState.SCREEN_FIGHT or pilot.gs.c.street.node(pilot.gs.c.street.cur).type != StreetNodeState.T_BOSS:
		pilot.gs.move(pilot.next_move(BJumpDriver.CAMPAIGN_BOSS))
	_more(pilot.gs)
	game.gs = pilot.gs
	game.view.hide()  # the title: nobody came from there
	game.refresh()
	await _until(func() -> bool: return game.view is FwFightScreen)
	await _wait(LOOK * 2.0)


func _more(gs: BCampaignSession) -> void:
	var more := {"MOTH": "GUNNER", "TALLY": "HACKER", "VEX": "FIXER", "JUNO": "GUNNER"}
	for cs: String in more:
		var o := gs.add_op(more[cs], gs.c.crew[0].copy())
		o.cs = cs
		o.cls = more[cs]
	gs.crew_book.sweep(gs)


func _won() -> void:
	await _last_fight()
	game.apply_intent(BJumpDriver.DEV_WIN)
	await _wait(LOOK)
	game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	await _until(func() -> bool: return game.last.won != null and game.last.won.button.visible and not game.last.won.motion_running())
	await _wait(LOOK)
	game.last.won.button.pressed.emit()
	await _file()


func _nobody() -> void:
	await _last_fight()
	var g := game.gs
	for o in g.c.crew.duplicate():
		if o.id != g.c.street.op:
			g.c.crew.erase(o)
			g.c.lost_ops.append(o.cs)
			g.crew_book.person(o.id).merge({"fate": BCrewBook.LOST, "at": "B2"}, true)
			g.crew_book._lost += 1
	g.c.safety_net = false
	game.apply_intent(BJumpDriver.DEV_LOSE)
	await _wait(LOOK)
	game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	await _until(func() -> bool: return game.ending.stage != null and game.ending.stage.verb.visible)
	await _wait(LOOK)
	game.ending.stage.verb.pressed.emit()
	await _file()


## Our HQ falls in a raid nobody stands against.
func _fell() -> void:
	game.gs = FallenStand.campaign()
	game.view.hide()
	game.refresh()
	await _until(func() -> bool: return game.view is BCityPage and (game.view as BCityPage).sign_of(&"raid") != null)
	var page := game.view as BCityPage
	page.play_raid()
	await _until(func() -> bool: return page.raid.trip != null and page.raid.trip.coming != null and page.raid.trip.coming.hand.verb.is_visible_in_tree())
	page.raid.trip.coming.hand.verb.pressed.emit()
	await _until(func() -> bool: return page.raid.trip.board != null)
	await _wait(LOOK * 2.0)
	while game.gs.c.screen != BCampaignState.SCREEN_END:
		if page.raid.trip.live.raid.state.phase == RaidBState.Phase.DONE:
			await _wait(LOOK * 4.0)
		else:
			page.raid.trip.board.finish()  # the raid itself is not what this film is about
		FallenStand.watch(page)
		await get_tree().process_frame
	await _file()


func _file() -> void:
	await _until(func() -> bool: return game.view is BEndPage and (game.view as BEndPage).view.file != null)
	await _wait(LOOK * 6.0)
	(game.view as BEndPage).title_pressed.emit()
	await _until(func() -> bool: return RunBridge.under_way() != null)
	await _until(func() -> bool: return RunBridge.under_way() == null)


## A new campaign over the one that runs: from the city, or (`street`) from the climb.
func _stopped() -> void:
	await _stop(false)


func _street() -> void:
	await _stop(true)


func _stop(street: bool) -> void:
	game.gs = ClimbStand.campaign() if street else BJumpDriver.reach(BJumpDriver.HQ_READY)
	_more(game.gs)
	game.view.hide()
	game.refresh()
	await _until(func() -> bool: return (game.stage.view != null and game.stage.view.rig.is_prepared()) if street else game.view is BCityPage)
	await _wait(LOOK * 3.0)
	(WorldPanels.first_of(&"restart_campaign") as Callable).call()
	await _until(func() -> bool: return RunBridge.under_way() != null)
	await _until(func() -> bool: return RunBridge.under_way() == null)
	await _wait(LOOK * 2.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(there: Callable) -> void:
	var t := 0.0
	while not there.call() and t < LONGEST:
		t += get_process_delta_time()
		await get_tree().process_frame
