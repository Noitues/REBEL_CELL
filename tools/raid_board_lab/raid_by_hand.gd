extends Control
## Plays a whole recorded raid as a player does: with a pointer that moves and clicks through the engine's own input, as soon as the board lets it. It
## prints what it did and when, how long the board kept it waiting, and every click that did nothing.
##   bash tools/cloud/render.sh <out.avi> 15 res://tools/raid_board_lab/raid_by_hand.tscn -- --raid=hand [--from=0] [--to=99]

const DIR := "res://tools/raid_board_lab/fixtures/"
const ARROW := [Vector2(0, 0), Vector2(0, 26), Vector2(6, 20), Vector2(11, 30), Vector2(16, 28), Vector2(11, 18), Vector2(19, 18)]
## Seconds: a move of the pointer, a look before a click, a thought before the next move, and how long it waits for the board before it says so.
const MOVES := 0.35
const LOOKS := 0.12
const THINKS := 0.35
const PATIENCE := 14.0

## All it said, for a test.
var lines: PackedStringArray = []
var _view := RaidBoardView.new()
var _pointer := Control.new()
var _at := Vector2(640, 420)
var _frame := 0
var _t := 0.0
var _came := 0.0  # when the frame at hand came
var _said: Dictionary = {}


func _ready() -> void:
	var raid := "hand"
	var last := 999
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		match q[0]:
			"raid":
				raid = q[1]
			"from":
				_frame = int(q[1])
			"to":
				last = int(q[1])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [_view, _pointer]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.z_index = 100
	_pointer.draw.connect(_draw_pointer)
	await get_tree().process_frame
	_view.played.connect(_on_said)
	_view.go_pressed.connect(func() -> void: _on_said({"do": "go"}))
	_view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), _frame, _frame == 0)
	_say("open %s at %d" % [raid, _frame])
	while _frame + 1 < mini(_view.model.frames.size(), last + 1):
		var was := _frame
		await _move_on()
		if _frame == was:
			_say("STUCK before %d %s: shown by force" % [_frame + 1, _view.model.frames[_frame + 1]["did"]])
			_next()
	await _wait(12.0 if _view.model.frames[_frame]["phase"] == "done" else 3.0)  # how it ends, too
	print("BY HAND DONE %.1f" % _t)
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta


func _say(line: String) -> void:
	lines.append(line)
	print("%6.2f  %2d  %s" % [_t, _frame, line])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _on_said(move: Dictionary) -> void:
	_said = move
	if _frame + 1 < _view.model.frames.size():
		_next.call_deferred()


func _next() -> void:
	_frame += 1
	_came = _t
	var f: Dictionary = _view.model.frames[_frame]
	_say("     -> %s %s  (%s)" % [f["phase"], f["did"], _said])
	_view.show_frame(_frame)


func _draw_pointer() -> void:
	var p := PackedVector2Array()
	for v: Vector2 in ARROW:
		p.append(_at + v)
	RaidBoardGlyphs.outline(_pointer, p, Palette.VINYL_INK, 4.0)
	_pointer.draw_colored_polygon(p, Palette.STICKER_DIE_CUT)


func _put_at(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = p - _at
	_at = p
	_pointer.queue_redraw()
	get_viewport().push_input(e, true)


func _go(to: Vector2) -> void:
	var tw := create_tween()
	tw.tween_method(_put_at, _at, to, MOVES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _click() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = _at
		e.global_position = _at
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## Goes to where `where` says and clicks until `done` holds; every click without an effect is told.
func _hit(what: String, where: Callable, done: Callable) -> bool:
	var idle := 0
	for i in 8:
		var from := _t
		while where.call() == Vector2.INF and _t - from < PATIENCE:
			await get_tree().process_frame
		var to: Vector2 = where.call()
		if to == Vector2.INF:
			_say("NOTHING TO CLICK for %s" % what)
			continue
		await _go(to)
		await _wait(LOOKS)
		if done.call():
			return true
		if not what.begins_with("burn") and (where.call() as Vector2).distance_to(_at) > 12.0:
			_say("MOVED AWAY under the pointer: %s, %.0f px" % [what, (where.call() as Vector2).distance_to(_at)])
			continue
		var plays: bool = is_instance_valid(_view) and (_view.cues.running() or _view._waits)  # then the first press ends what is shown
		await _click()
		if done.call():
			if idle > 0:
				_say("%s took %d clicks" % [what, idle + 1])
			return true
		idle += 1
		_say("%s on %s (running %s, lands in %.2f)" % ["ENDED WHAT PLAYED" if plays else "DEAD CLICK", what, _view.cues.running(), _view._lands_in])
		await _wait(0.4)
	return false


## Waits until `c` can be pressed, or the board goes on by itself (false).
func _until_ready(what: String, c: Callable) -> bool:
	var was := _frame
	var from := _t
	while _t - from < PATIENCE:
		if _frame != was:
			_say("goes on by itself after %.2f" % (_t - from))
			return false
		var b: Variant = c.call()
		if b is Control and (b as Control).is_visible_in_tree() and (b as Control).modulate.a > 0.5 and Rect2(Vector2.ZERO, size).has_point((b as Control).get_global_rect().get_center()) and not (b is BaseButton and (b as BaseButton).disabled):
			var kept := _t - _came
			if kept > THINKS + 0.2:
				_say("%s ready %.2f after the last" % [what, kept])
			return true
		await get_tree().process_frame
	_say("NOT READY in %.0f: %s" % [PATIENCE, what])
	return true


func _move_on() -> void:
	var m := _view.model
	var now: Dictionary = m.frames[_frame]
	var then: Dictionary = m.frames[_frame + 1]
	var was := _frame
	var moved := func() -> bool: return _frame != was
	await _wait(THINKS)
	if moved.call():
		return
	match then["did"]:
		"post":
			for q: Array in then["posts"]:
				if not (now["posts"] as Array).has(q):
					var row := func() -> Control: return _view.crew.rows.get(q[0])
					if await _until_ready("crew row", row) and await _hit("row of %s" % q[0], _middle.bind(row), func() -> bool: return _view.marks.hands.person == q[0]):
						await _hit("site %d" % int(q[1]), func() -> Vector2: return _view.marks.site_pixel(int(q[1])), moved)
					return
		"roadblock":
			await _place(RaidBoardHands.WALL, func() -> Control: return _view.cards.get("WALL"), _street.bind(_new(now["roadblocks"], then["roadblocks"])), moved)
		"taken_back":
			await _hit("roadblock taken back", _street.bind(_new(then["roadblocks"], now["roadblocks"])), moved)
		"moved":
			if await _hit("roadblock lifted", _street.bind(_new(then["roadblocks"], now["roadblocks"])), func() -> bool: return _view.marks.hands.held == RaidBoardHands.DRIVE):
				await _hit("its new street", _street.bind(_new(now["roadblocks"], then["roadblocks"])), moved)
		"trap":
			var t := _new_trap(now, then)
			await _place(t["kind"], func() -> Control: return _view.cards.get(t["kind"]), _corner.bind(int(t["corner"])), moved)
		"doubled", "wired":
			var key: String = {"doubled": "twin", "wired": "wired"}[then["did"]]
			for t: Dictionary in then["traps"]:
				if t[key] and not (now["traps"] as Array).any(func(w: Dictionary) -> bool: return w["corner"] == t["corner"] and w[key]):
					var kind: String = {"doubled": "DOUBLE", "wired": "WIRE"}[then["did"]]
					await _place(kind, func() -> Control: return _view.extra_cards.get(kind), _corner.bind(int(t["corner"])), moved)
					return
		"container":
			await _place("YARD", func() -> Control: return _view.extra_cards.get("YARD"), _street.bind(_new(now["containers"], then["containers"])), moved)
		"again":
			for q: Array in RaidBoardHands.again(now):
				if RaidBoardPowers._is_back(now, then, int(q[0])):
					await _hit("sprung trap", _corner.bind(int(q[0])), moved)
		"burned":
			var card := func() -> Control: return _view.burn.cards.get(RaidBoardAsh.card_of(now, then))
			if await _until_ready("burn card", card) and await _hit("burn card", _middle.bind(card), func() -> bool: return (card.call() as RaidBurnCard).ready_to_burn):
				await _hit("burn card again", _middle.bind(card), moved)
		"rerouted":
			var from := _new_trap(then, now)
			if await _hit("trap to move", _corner.bind(int(from["corner"])), func() -> bool: return _view.marks.hands.from >= 0):
				await _hit("its new corner", _corner.bind(int(_new_trap(now, then)["corner"])), moved)
		"trap_sprung", "feature":
			if now["phase"] == "plan":
				await _press_go(moved)
			else:
				var used: Array = then["used"]
				var spot := func() -> Vector2:
					if then["did"] == "feature":
						return _view.marks.spot_of(RaidBoardHands.target("feature", int(used.filter(func(q: float) -> bool: return not (now["used"] as Array).has(q))[0])))
					for t: Dictionary in now["traps"]:
						var after: Array = (then["traps"] as Array).filter(func(w: Dictionary) -> bool: return w["corner"] == t["corner"])
						if (after.is_empty() or int(after[0]["cool"]) != int(t["cool"])) and (now["reaches"] as Array).any(func(r: Dictionary) -> bool: return r.has("trap") and int(r["trap"]) == int(t["corner"])):
							return _view.stage.pixel(m.corners[int(t["corner"])])
					return Vector2.INF
				await _hit(then["did"], spot, moved)
		"stay":
			var stays: bool = (then["result"] as Dictionary).get("stayed", true) or then["phase"] == "run"
			var sticker := func() -> Control: return _view.choice.stay if stays else _view.choice.leave
			if await _until_ready("the choice", sticker):
				await _wait(1.0)
				await _hit("STAY" if stays else "GET OUT", _middle.bind(sticker), moved)
		_:
			await _press_go(moved)


func _press_go(moved: Callable) -> void:
	if await _until_ready(_view.go.text if _view.go is Button else "go", func() -> Control: return _view.go):
		await _hit("the big sticker", _middle.bind(func() -> Control: return _view.go), moved)


func _place(kind: String, card: Callable, where: Callable, moved: Callable) -> void:
	if _view.marks.hands.held != kind:
		if not await _until_ready(kind, card) or not await _hit("card %s" % kind, _middle.bind(card), func() -> bool: return _view.marks.hands.held == kind):
			return
	else:
		_say("%s is still in hand" % kind)
	await _hit("place for %s" % kind, where, moved)


func _middle(c: Callable) -> Vector2:
	var on: Variant = c.call()
	if not on is Control or not (on as Control).is_visible_in_tree():
		return Vector2.INF
	return (on as Control).get_global_rect().intersection(Rect2(Vector2.ZERO, size)).get_center()  # what of it is on the screen


func _street(e: int) -> Vector2:
	return _view.marks.bar_at(e)[0] if e >= 0 else Vector2.INF  # where its roadblock lies, clear of the sign of a site


func _corner(n: int) -> Vector2:
	return _view.stage.pixel(_view.model.corners[n])


## What `then` has that `was` has not (-1: nothing).
static func _new(was: Array, then: Array) -> int:
	for e: float in then:
		if not was.has(e):
			return int(e)
	return -1


static func _new_trap(was: Dictionary, then: Dictionary) -> Dictionary:
	for t: Dictionary in then["traps"]:
		if not (was["traps"] as Array).any(func(w: Dictionary) -> bool: return w["corner"] == t["corner"] and w["kind"] == t["kind"]):
			return t
	return {}
