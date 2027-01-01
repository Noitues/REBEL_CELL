extends Control
## Walks through one whole evening of the campaign as it is played (`BGame`), with the mouse, and measures every joint: the seconds from a press until the next
## thing can be pressed, and what blinks on the way (a sticker that is there, goes and comes back).
##   --part=run: a run's rooms, then its report and the city     --part=raid: the last room of a run that calls a raid, the city, DEFEND, the raid, KEEP, the city, HQ and back
##   --rooms=<n>: so many rooms at the most     --seed=<n>
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/evening_lab.tscn -- --part=run
## Prints "EVENING <seconds> <joint> | frames <from>-<to> | <what can be pressed>", and "EVENING BLINK ..." for what came back.

const GAME := preload("res://scenes/b/b_game.tscn")
const READ := 0.6
const LONGEST := 60.0
## What is lighter than this cannot be read as pressable.
const THERE := 0.6
## Gone for less than so many seconds, and at the same place again: it blinked.
const BLINK := 1.0
## The tabs of the corner are always there; they say nothing about a page.
const TABS: PackedStringArray = ["PAUSE", "HQ", "CREW", "ESC", "H", "C"]

var _game: BGame
var _pilot := BJumpDriver.new()
var _eyes := PlaytestBridge.new()
var _t := 0.0
var _pressed_at := 0.0
var _frame_at := 0
var _was := "start"
var _gone: Dictionary[String, float] = {}
var _seen: Dictionary[String, bool] = {}
var _kinds: Dictionary[String, int] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AudioDirector.muted = true
	BJumpDriver.enable()
	RunWorld.forced = true
	BCityPage.forced = true
	add_child(_eyes)
	_game = GAME.instantiate()
	_game.autosave = false
	add_child(_game)
	move_child(_game, 0)
	var gs := BCampaignSession.new_campaign(int(_arg("seed", "2")), null, null, Callable(), true)
	gs.guided_first = false
	_pilot.gs = gs
	var raid := _arg("part", "run") == "raid"
	while not _starts(gs, raid):
		gs.move(_pilot.next_move(BJumpDriver.NETRUN_BOSS))
	if _arg("later", "0") == "1":  # as any run and raid but the campaign's first are shown
		gs.streets_started += 1
		if gs.c.raid_b == null:
			gs.c.raid_b = RaidBStand.new()
		gs.c.raid_b.raids += 1
	_game.gs = gs
	_game.refresh()
	await _run(int(_arg("rooms", "99")))
	if raid:
		await _raid()
		await _table()
	print("EVENING DONE")
	get_tree().quit()


func _arg(what: String, otherwise: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % what):
			return a.get_slice("=", 1)
	return otherwise


## In a street before its first room, or before its last.
func _starts(gs: BCampaignSession, last: bool) -> bool:
	var st := gs.c.street
	if gs.c.screen != BCampaignState.SCREEN_NETRUN or st == null:
		return false
	return st.next_nodes().any(func(n: StreetNodeState) -> bool: return n.layer == st.layers.size() - 1) if last else st.path.is_empty()


func _process(delta: float) -> void:
	_t += delta
	var now: Dictionary[String, bool] = {}
	for r in _there():
		var at: Vector2 = (r["rect"] as Rect2).get_center().snapped(Vector2(24, 24))
		now["%s @%s" % [r["label"], at]] = true
	for k: String in _seen:
		if not now.has(k):
			_gone[k] = _t
	for k: String in now:
		if _gone.has(k):
			if _t - _gone[k] < BLINK:
				print("EVENING BLINK %s gone for %.2f s, frame %d, after %s" % [k, _t - _gone[k], Engine.get_process_frames(), _was])
			_gone.erase(k)
	_seen = now


## The buttons that can be seen and pressed now.
func _there() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _eyes.scan():
		var c := _eyes._live[r["id"]]["owner"] as CanvasItem
		if r["enabled"] and r["kind"] != "inert" and c != null and _light(c) >= THERE:
			r["owner"] = c
			out.append(r)
	return out


static func _light(c: CanvasItem) -> float:
	var out := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		out *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return out


## The buttons of the page itself, by their words.
func _of_page() -> Array[Dictionary]:
	return _there().filter(func(r: Dictionary) -> bool: return not (r["label"] as String).get_slice(" [", 0) in TABS)


func _named(words: PackedStringArray) -> Dictionary:
	var there := _of_page()
	for w in words:
		for r in there:
			if (r["label"] as String).begins_with(w):
				return r
	return {}


## Waits until `done`, then tells how long the joint `what` took from the last press.
func _joint(what: String, done: Callable) -> void:
	var from := _t
	while not done.call():
		await get_tree().process_frame
		if _t - from > LONGEST:
			print("EVENING NEVER %s, screen %s, view %s, stage %s ready %s moving %s run %s: %s" % [what, _game.gs.c.screen, _game.view, _game.stage.view, _game.stage.is_ready(), _game.stage.moving(), _game.stage.run.options if _game.stage.run != null else null, _words()])
			get_tree().quit(1)
			await get_tree().create_timer(LONGEST).timeout
	print("EVENING %.2f %s | frames %d-%d | %s" % [_t - _pressed_at, what, _frame_at, Engine.get_process_frames(), _words()])
	await _wait(READ)


func _words() -> String:
	return ", ".join(_of_page().map(func(r: Dictionary) -> String: return r["label"]))


func _press(what: String) -> void:
	_was = what
	_pressed_at = _t
	_frame_at = Engine.get_process_frames()


func _click(r: Dictionary) -> void:
	_press(r["label"])
	var at := (r["rect"] as Rect2).get_center()
	for down: int in [-1, 1, 0]:
		var e: InputEventMouse = InputEventMouseMotion.new() if down < 0 else InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		if e is InputEventMouseButton:
			(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
			(e as InputEventMouseButton).pressed = down == 1
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func _move(m: String) -> void:
	_press(m)
	_game.apply_intent(m)


## Presses the button called one of `words`; if there is none or it changes nothing, the move `otherwise` is made.
func _go_on(words: PackedStringArray, otherwise: String) -> void:
	var said := _game.gs.inputs.size()
	var r := _named(words)
	if not r.is_empty():
		await _click(r)
		var until := _t + READ * 2.0
		while _game.gs.inputs.size() == said and _t < until:
			await get_tree().process_frame
	if _game.gs.inputs.size() == said:
		print("EVENING no press for %s" % otherwise)
		_move(otherwise)


## The run to its end, and the city after it at rest.
func _run(rooms: int) -> void:
	var c := _game.gs.c
	while not _game.view is BCityPage:
		match c.screen:
			BCampaignState.SCREEN_NETRUN:
				var stage := _game.stage
				await _joint("the street", func() -> bool: return stage.view != null and stage.is_ready() and not stage.moving() and stage.run != null and not stage.run.options.is_empty())
				if rooms <= 0:
					return
				rooms -= 1
				var to := _next_room()
				stage.view.node_selected.emit(to)
				await _wait(READ)
				_press("ENTER %s" % _kind_of(to))
				stage.view.node_confirmed.emit(to)
				await get_tree().process_frame
			BCampaignState.SCREEN_FIGHT:
				if not _game.gs.ss.fw.is_over():
					await _joint("the fight", func() -> bool: return not _named(["SEND IT"]).is_empty())
					_move("dev:win")
				await _joint("the fight is won", func() -> bool: return c.screen != BCampaignState.SCREEN_FIGHT or not _of_page().is_empty() and _named(["SEND IT"]).is_empty())
				if c.screen == BCampaignState.SCREEN_FIGHT:
					await _go_on(["CONTINUE"], BJumpDriver.MOVE_CONTINUE)
			BCampaignState.SCREEN_NRWARD:
				await _joint("the run's report", func() -> bool: return _game.view is BNetrunRewardView and not _named(["SKIP"]).is_empty())
				if _arg("part", "run") == "raid":
					_game.gs.heat_add(_game.gs.K.lv(_game.gs.cr.heat_mark_levers[0]))  # not before: the pilot calms a raid that is called in a run
				await _click(_named(["SKIP"]))
				break
			_:
				if _game.ending.stage != null:
					break
				var screen := String(c.screen)
				await _joint("the page of %s" % screen, func() -> bool: return _game.view != null and not _game.stage.moving() and not _of_page().is_empty())
				if screen == BCampaignState.SCREEN_REWARD:  # a sticker is picked, or all is left; then on
					await _click(_named(["Card_", "SKIP"]))
					await _wait(READ)
					if _named(["CONTINUE"]).is_empty():
						await _click(_named(["SKIP"]))  # what else lies there stays
					await _joint("the pick", func() -> bool: return not _named(["CONTINUE"]).is_empty())
				await _go_on(["CONTINUE", "Move_leave", "LEAVE"], _pilot.next_move(BJumpDriver.NETRUN_BOSS))
		await get_tree().process_frame
	await _joint("the city", func() -> bool: return _game.view is BCityPage and not (_game.view as BCityPage)._telling and not (_game.view as BCityPage)._signs.is_empty())
	var city := _game.view as BCityPage
	if city.asking():
		await _click(_named(["MOVE IN", "BACK TO"]))
		await _joint("the city after the answer", func() -> bool: return not city.asking() and not _named(["MARKET"]).is_empty())


func _next_room() -> String:
	var best := ""
	for id: String in _game.stage.run.options:
		if best == "" or _kinds.get(_kind_of(id), 0) < _kinds.get(_kind_of(best), 0):
			best = id
	_kinds[_kind_of(best)] = _kinds.get(_kind_of(best), 0) + 1
	return best


func _kind_of(id: String) -> String:
	return String((_game.stage.view.data.rooms()[id] as Dictionary)["kind"])


func _raid() -> void:
	var page := _game.view as BCityPage
	await _joint("a raid is known", func() -> bool: return not _named(["DEFEND"]).is_empty())
	await _click(_named(["DEFEND"]))
	await _joint("the raid is announced", func() -> bool: return page.raid.trip != null and page.raid.trip.coming != null and _shown(page.raid.trip.coming.hand.verb))
	await _click(_row_of(page.raid.trip.coming.hand.verb))
	await _joint("the board", func() -> bool: return page.raid.trip.board != null and not _named(["START", "NEXT"]).is_empty())
	var trip := page.raid.trip
	var live := trip.live
	while live.raid.state.phase != RaidBState.Phase.DONE:  # the raid itself is not what this is about
		if not live.is_busy() and not live.is_running() and live.after.is_ready():
			live.play(RaidLivePlayer.next(live))
		if live.raid.state.phase != RaidBState.Phase.DONE:
			trip.board.finish()
		_press("the raid's last step")
		await get_tree().process_frame
	while is_instance_valid(trip) and not live._has_left:
		var phase: String = live.model.frames[-1]["phase"]
		await _joint("the raid: %s" % phase, func() -> bool: return live._has_left or not live.is_busy() and live.model.frames[-1]["phase"] == phase and _shown(trip.board.go) and not trip.board.go.text in ["STEP", "START"])
		if live._has_left:
			break
		if phase == "keep":
			_press("KEEP one")
			live.play({"do": "keep", "play": 0})
			await _wait(READ)
			if live.model.frames[-1]["phase"] == phase:
				await _click(_row_of(trip.board.go))
		else:
			await _click(_row_of(trip.board.go))
			await _until_other(live, phase)
	await _joint("the city after the raid", func() -> bool: return not page.holds() and not _named(["MARKET"]).is_empty())


func _until_other(live: RaidLive, phase: String) -> void:
	var from := _t
	while is_instance_valid(live) and not live._has_left and live.model.frames[-1]["phase"] == phase and _t - from < LONGEST:
		await get_tree().process_frame


## HQ's table and back to the city.
func _table() -> void:
	await _click(_named(["HQ"]) if not _named(["HQ"]).is_empty() else _row_of((_game.view as BCityPage).sign_of(&"hq")))
	await _joint("HQ's table", func() -> bool: return _game.overlay != null and not _game.overlay.call("moving") and not _named(["BACK"]).is_empty())
	_press("the book ROSTER")
	_game.overlay.call("turn_to", 1)
	await _joint("a book of the table", func() -> bool: return not _game.overlay.call("moving"))
	await _click(_named(["BACK"]))
	await _wait(READ)
	if _game.overlay != null:
		await _joint("the table again", func() -> bool: return not _game.overlay.call("moving") and not _named(["BACK"]).is_empty())
		await _click(_named(["BACK"]))
	await _joint("the city after the table", func() -> bool: return _game.overlay == null and not _named(["MARKET"]).is_empty())


func _shown(c: Control) -> bool:
	return c != null and not _row_of(c).is_empty()


func _row_of(c: Control) -> Dictionary:
	for r in _there():
		if r["owner"] == c:
			return r
	return {}


func _wait(s: float) -> void:
	var until := _t + s
	while _t < until:
		await get_tree().process_frame
