extends "res://tools/transition_lab/b_end_lab.gd"
## The ends of a campaign with nothing but the mouse (`MousePlayer`): after each press it notes what can be pressed and what is shown but cannot.
##   -- won | nobody | fell | stopped | won_next | nobody_next
## The last fight itself is won or lost by the test key.

## What leads on in a raid.
const GO: Array[String] = ["START", "STEP", "NEXT", "SKIP", "KEEP NOTHING"]
const WAITS := 90.0

var player := MousePlayer.new()
var _fails := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Motion.force_live = true
	TitleCity.forced = true
	RunWorld.forced = true
	BCityPage.forced = true
	FirstNight.forced = true
	PracticeFlight.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	game = GAME.instantiate()
	game.autosave = false
	game.session_log_on = false
	player.game = game
	add_child(game)
	add_child(player)
	var what := "won"
	for a in OS.get_cmdline_user_args():
		if has_method("_" + a):
			what = a
	await get_tree().process_frame
	await call("_" + what)
	player._hear()
	print("ENDED %s not reached %d, found %d, screen %s" % [what, _fails, player.findings.size(), player.place()])
	get_tree().quit()


func _won() -> void:
	await _to_file(true)
	await _file_pause()
	await _press("main menu")
	await _seen("title")


func _won_next() -> void:
	await _to_file(true)
	await _press("new campaign")
	await _seen("after new campaign")


func _nobody() -> void:
	await _to_file(false)
	await _file_pause()
	await _press("main menu")
	await _seen("title")


func _nobody_next() -> void:
	await _to_file(false)
	await _press("new campaign")
	await _seen("after new campaign")


func _to_file(win: bool) -> void:
	await _last_fight()
	await _seen("last fight")
	if not win:
		var g := game.gs
		for o in g.c.crew.duplicate():
			if o.id != g.c.street.op:
				g.c.crew.erase(o)
				g.c.lost_ops.append(o.cs)
				g.crew_book.person(o.id).merge({"fate": BCrewBook.LOST, "at": "B2"}, true)
				g.crew_book._lost += 1
		g.c.safety_net = false
	game.apply_intent(BJumpDriver.DEV_WIN if win else BJumpDriver.DEV_LOSE)
	await _press("continue")
	if win:
		await _press("their file")
	else:
		await _press("to the city")
	await _until(func() -> bool: return game.view is BEndPage)
	await _seen("file")


func _fell() -> void:
	game.gs = FallenStand.campaign()
	game.view.hide()
	game.refresh()
	await _press("defend")
	await _seen("raid at hand")
	await _press("to the posts")
	await _seen("raid")
	await _press("ozzy")
	await _seen("crew in hand")
	var from := player.clock
	var quiet := 0
	while game.gs.c.screen != BCampaignState.SCREEN_END and player.clock - from < 600.0:
		await player._wait(0.5)
		var can := player._look()
		var go := can.filter(func(f: Dictionary) -> bool: return String(f["words"]) in GO)
		quiet = 0 if not go.is_empty() else quiet + 1
		if quiet > 12:  # no button for six seconds: whatever else is there
			go = can.filter(func(f: Dictionary) -> bool: return not f["on"] is PanelTabs and not f["on"] is RaidBoardPageTab)
			quiet = 0
		if not go.is_empty():
			await player._press_one(go)
	print("HQ %d, screen %s after %.0f s" % [game.gs.c.hq_hp, game.gs.c.screen, player.clock - from])
	await _until(func() -> bool: return game.view is BEndPage)
	await _seen("file")
	await _file_pause()
	await _press("main menu")
	await _seen("title")


func _stopped() -> void:
	game.gs = BJumpDriver.reach(BJumpDriver.HQ_READY)
	game.view.hide()
	game.refresh()
	await _seen("city")
	await _press("tab pause")
	await _press("restart the campaign")
	await _seen("asked once more")
	await _press("restart")
	await _seen("after restart")
	await _until(func() -> bool: return RunBridge.under_way() == null)
	await _seen("the new city")


## On the file: only PAUSE is there, it opens and lets go.
func _file_pause() -> void:
	await _press("tab pause")
	await _seen("pause on the file")
	await _press("resume")


func _seen(where: String) -> void:
	await player._rest()
	await player._wait(3.0)  # what comes by and by has come
	var can: Array[String] = []
	var not_: Array[String] = []
	for f in player._look():
		var free := (f["points"] as Array).any(func(at: Vector2) -> bool: return get_viewport().get_visible_rect().has_point(at) and player._in_the_way(f["on"], at) == null)
		(can if free else not_).append(String(f["key"]))
	print("SEEN %s (%s)\n   can: %s\n   shown, not reached: %s" % [where, player.place(), can, not_])


func _press(words: String) -> void:
	var from := player.clock
	while player.clock - from < WAITS:
		await player._wait(0.2)
		for f in player._look():
			if not String(f["words"]).to_lower().contains(words):
				continue
			for at: Vector2 in f["points"]:
				if player._in_the_way(f["on"], at) == null:
					await player._wait(0.1)
					player._do(f, at)
					await player._wait(0.3)
					return
	_fails += 1
	print("NOT REACHED: %s in %s" % [words, player.place()])
	await _seen("instead")
