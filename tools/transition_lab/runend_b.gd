extends Control
## Films how a run ends in the campaign as it is played (`BGame`, `BRunEnd`), pressed by itself: the room, its fight, the end, up to the city and what it tells.
##   --edge=LOST: the first fight lost (D3)     --edge=NET: the same, and the safety net catches them     --edge=WON: the last room won (D4), its reward skipped
##   --edge=CORE: lost in a fight of the run at their HQ after three rooms, or after --step=<n>; NETCORE: the same with the safety net; LASTCORE and LAST: nobody is left
##   (their HQ, a street); UPCORE: the runner dies at their HQ outside a fight
##   --edge=IN: how a run begins: on the city a place and a runner are chosen, down into the street, into the first room up to its fight
##   --edge=BUY: a raid waits, and pieces are bought for it on the city
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/runend_b.tscn -- --edge=LOST
## Prints "RUNEND <what> frame <n>" at every joint.

const GAME := preload("res://scenes/b/b_game.tscn")
const READ := 0.8
const TAIL := 2.0
const LONGEST := 90.0

## What is taken from the report of a won run: --take=<offer>.
var _choice := "nr:skip"
var _game: BGame
var _pilot := BJumpDriver.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := "LOST"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
		elif a.begins_with("--take="):
			_choice = "nr:take:%d" % int(a.trim_prefix("--take="))
	AudioDirector.muted = true
	BJumpDriver.enable()
	RunWorld.forced = true
	BCityPage.forced = true
	_game = GAME.instantiate()
	_game.autosave = false
	add_child(_game)
	var core := edge in ["CORE", "NETCORE", "LASTCORE", "UPCORE"]
	var gs := ClimbStand.campaign() if core else BCampaignSession.new_campaign(2, null, null, Callable(), true)
	_pilot.gs = gs
	if core:
		ClimbStand.put(gs, _step())
	if edge == "BUY":
		await _buy(gs)
		print("RUNEND DONE")
		get_tree().quit()
		return
	if edge == "IN":
		await _in(gs)
		print("RUNEND DONE")
		get_tree().quit()
		return
	while not core and not _starts(gs, edge == "WON"):
		gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	gs.c.safety_net = edge in ["NET", "NETCORE"]
	if edge in ["LAST", "LASTCORE"]:
		_went_before(gs, ["FLINT", "MOTH"])
	elif gs.c.crew.size() < 2:  # somebody is left
		gs.add_op(gs.c.crew[0].cls, gs.c.crew[0].copy())
		gs.c.crew.back().cs = "FLINT"
	_game.gs = gs
	_game.refresh()
	await _until(func() -> bool: return _game.stage.view != null and _game.stage.view.rig.is_prepared() and not _game.stage.moving(), "the street")
	await _wait(READ)
	if edge == "UPCORE":
		var st := gs.c.street
		gs.ss.street_death(gs.c.op(st.op), {}, st.node(st.cur))
		_game.refresh()
		await _end()
		print("RUNEND DONE")
		get_tree().quit()
		return
	_say("room")
	_game.apply_intent(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	await _until(func() -> bool: return _game.view is FwFightScreen and not _game.stage.moving(), "the fight")
	await _wait(READ)
	_game.apply_intent("dev:win" if edge == "WON" else "dev:lose")
	while _game.ending.stage == null:
		await _wait(READ)
		await _until(func() -> bool: return _game.stage.opening == null or not _game.stage.opening.playing, "the door")
		_say("%s goes on" % gs.c.screen)
		_game.apply_intent(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	await _end()
	print("RUNEND DONE")
	get_tree().quit()


func _buy(gs: BCampaignSession) -> void:
	while gs.c.screen != BCampaignState.SCREEN_MAP:
		gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	gs.c.claim_seq += 1
	gs.c.site("C1")["state"] = "claimed"
	gs.c.site("C1")["claimedAt"] = gs.c.claim_seq
	gs.c.credits = 48
	gs.heat_add(gs.K.lv(gs.cr.heat_mark_levers[0]))
	gs.maybe_raid()
	_game.gs = gs
	_game.refresh()
	await _until(func() -> bool: return _game.view is BCityPage and (_game.view as BCityPage).sign_of(&"pieces") != null, "the city")
	var city := _game.view as BCityPage
	await _wait(TAIL)
	_say("the hand")
	city.sign_of(&"pieces").pressed.emit()
	await _wait(READ)
	for slot: int in [0, 1, 0, 2]:
		city.round.view._buy(slot)
		await _wait(READ)
	_say("no more")
	city._pieces.card_of("JAM").pressed.emit()
	await _wait(READ)
	city.sign_of(&"pieces").pressed.emit()
	await _wait(TAIL)


func _step() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--step="):
			return int(a.trim_prefix("--step="))
	return 3


## Only the runner is left; `names` were lost in earlier runs.
func _went_before(gs: BCampaignSession, names: Array[String]) -> void:
	var last := gs.c.op(gs.c.street.op)
	gs.c.crew.assign([last])
	for cs in names:
		gs.add_op(last.cls, last.copy())
		var o: BOperativeState = gs.c.crew.back()
		o.cs = cs
		gs.crew_book.sweep(gs)
		gs.c.crew.erase(o)
		gs.c.lost_ops.append(cs)
		gs.crew_book.person(o.id).merge({"fate": BCrewBook.LOST, "at": "B2"}, true)
		gs.crew_book._lost += 1


## Before the first room's fight, or before the last one's.
func _starts(gs: BCampaignSession, last: bool) -> bool:
	var st := gs.c.street
	if gs.c.screen != BCampaignState.SCREEN_NETRUN or st == null:
		return false
	return st.next_nodes().any(func(n: StreetNodeState) -> bool: return n.layer == st.layers.size() - 1) if last else st.path.is_empty()


## The way in, as a player presses it.
func _in(gs: BCampaignSession) -> void:
	gs.guided_first = false
	while gs.c.screen != BCampaignState.SCREEN_MAP:
		gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	_game.gs = gs
	_game.refresh()
	await _until(func() -> bool: return _game.view is BCityPage and (_game.view as BCityPage).sign_of(&"network") != null, "the city")
	var view := (_game.view as BCityPage).round.view
	await _wait(READ)
	_say("a place")
	view.pick_site(view.model.places()[0])
	await _wait(READ * 2.0)
	_say("a runner")
	view.send_person(view.model.at_hand()[0])
	await _wait(READ * 2.0)
	_say("JACK IN")
	view.go()
	await _until(func() -> bool: return _game.stage.view != null, "the street's page")
	_say("the street's page")
	await _until(func() -> bool: return _game.stage.is_ready() and not _game.stage.moving(), "the street")
	_say("the street")
	await _wait(READ * 2.0)
	var stage := _game.stage
	var to: String = stage.run.options[0]
	for id: String in stage.run.options:
		if String((stage.view.data.rooms()[id] as Dictionary)["kind"]) == "fight":
			to = id
			break
	stage.view.node_selected.emit(to)
	_say("a room")
	await _wait(READ)
	stage.view.node_confirmed.emit(to)
	_say("ENTER")
	await _until(func() -> bool: return not stage.moving(), "the room")
	_say("the room")
	await _wait(TAIL)


func _end() -> void:
	var stage := _game.ending.stage
	_say("end %s" % stage.edge)
	await _until(func() -> bool: return not stage.verb.disabled and stage.verb.visible and not stage.motion_running() or _game.view is BNetrunRewardView, "a verb")
	await _wait(READ)
	if _game.view is BNetrunRewardView:
		_say("reward")
		await _wait(READ)
		(_game.view as BNetrunRewardView).intent.emit(_choice)
	else:
		_say("TO THE CITY")
		stage.verb.pressed.emit()
	if _game.gs.c.screen == BCampaignState.SCREEN_END:
		await _until(func() -> bool: return _game.view is BEndPage and (_game.view as BEndPage).view.file != null, "the case file")
		_say("case file")
		await _wait(TAIL)
		return
	await _until(func() -> bool: return _game.view is BCityPage and (_game.view as BCityPage).facts != null, "the city")
	var city := _game.view as BCityPage
	await _until(func() -> bool: return not city._telling, "the news")
	_say("told")
	await _wait(TAIL)


func _until(done: Callable, what: String) -> void:
	var t := 0.0
	while not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > LONGEST:
			print("RUNEND never came: " + what)
			get_tree().quit(1)
			await get_tree().create_timer(LONGEST).timeout


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _say(what: String) -> void:
	print("RUNEND %s frame %d" % [what, Engine.get_process_frames()])
