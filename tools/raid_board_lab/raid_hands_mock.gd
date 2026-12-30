extends Control
## Mock of a raid played by hand, in two real turns of the browser build. --part=hand: the crew goes to its posts, a roadblock is set
## down, taken back and set down again, traps are laid, then a roadblock is driven elsewhere, one more goes up and a trap is sprung.
## --part=stay: they stand at the site, STAY is weighed and chosen, and after the report a play is kept. The pointer does it all through the board's own input; what the
## board says was played must be what the record did next, or the mock says so.
##   godot --path . res://tools/raid_board_lab/raid_hands_mock.tscn -- --part=hand|stay [--from=4 --to=9: only these frames of the hand]

const DIR := "res://tools/raid_board_lab/fixtures/"
const ARROW := [Vector2(0, 0), Vector2(0, 26), Vector2(6, 20), Vector2(11, 30), Vector2(16, 28), Vector2(11, 18), Vector2(19, 18)]
const STEP := 0.6

var _view := RaidBoardView.new()
var _pointer := Control.new()
var _at := Vector2(640, 600)
var _frame := 0
var _said: Dictionary = {}
var _last := 999


func _ready() -> void:
	var part := "hand"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.trim_prefix("--part=")
		elif a.begins_with("--from="):
			_frame = int(a.trim_prefix("--from="))
		elif a.begins_with("--to="):
			_last = int(a.trim_prefix("--to="))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [_view, _pointer]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_view.played.connect(func(q: Dictionary) -> void: _said = q)
	await get_tree().process_frame
	_view.open(RaidBoardModel.read(DIR + "raid_%s.json" % part, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), _frame, part == "hand" and _frame == 0)
	await _wait(_view.look.arrive_seconds + 0.6 if part == "hand" and _frame == 0 else 0.6)
	_view._part_pressed()  # what comes on by itself is there
	if part == "stay":
		await _stay()
	else:
		await _hand()
	await _wait(1.6 if _last < 999 else 0.0)
	print("MOCK DONE")
	get_tree().quit()


func _draw_pointer() -> void:
	var p := PackedVector2Array()
	for v: Vector2 in ARROW:
		p.append(_at + v)
	RaidBoardGlyphs.outline(_pointer, p, Palette.VINYL_INK, 4.0)
	_pointer.draw_colored_polygon(p, Palette.STICKER_DIE_CUT)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _go(to: Vector2, seconds: float = 0.55) -> void:
	var tw := create_tween()
	tw.tween_method(func(p: Vector2) -> void:
		_at = p
		_pointer.queue_redraw()
		_view.carry(p), _at, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _middle(c: Control) -> Vector2:
	return c.global_position + c.size * 0.5


func _next(jump: bool = false) -> void:
	_frame += 1
	_view.show_frame(_frame, jump)


## Clicks where the pointer is; the board must say `what`.
func _press(what: String) -> void:
	_said = {}
	await _wait(0.3)
	_view.press(_at)
	if _said.get("do", "") != what:
		push_error("wanted %s, the board said %s" % [what, _said])


## The streets that have a roadblock in the next frame and not in this one, or the other way round.
func _new_street(gone: bool = false) -> int:
	var now: Array = _view.model.frames[_frame]["roadblocks"]
	var then: Array = _view.model.frames[_frame + 1]["roadblocks"]
	for e: float in now if gone else then:
		if not (then if gone else now).has(e):
			return int(e)
	return -1


func _street(e: int) -> Vector2:
	return _view.stage.pixel(_view.model.middle(e)[0])


func _hand() -> void:
	var m := _view.model
	while _frame + 1 < mini(m.frames.size(), _last + 1):
		var then: Dictionary = m.frames[_frame + 1]
		match then["did"]:
			"post":
				var q: Array = (then["posts"] as Array).back()
				await _go(_middle(_view.crew.rows[q[0]]), 0.4)
				(_view.crew.rows[q[0]] as Button).pressed.emit()
				await _go(_view.marks.site_pixel(int(q[1])), 0.5)
				await _press("post")
			"roadblock":
				await _go(_middle(_view.cards["WALL"]))
				_view._hold(RaidBoardHands.WALL)
				if _frame < 5:  # first where it may not go
					await _go(_view.stage.pixel(m.corners[int(m.data["entry"])]), 0.6)
					await _wait(0.3)
					_view.press(_at)  # it stays in hand
					await _wait(0.5)
				await _go(_street(_new_street()), 0.6)
				await _press("wall")
			"taken_back":
				await _press("take_back")
			"trap":
				var had: Array = (m.frames[_frame]["traps"] as Array).map(func(t: Dictionary) -> int: return int(t["corner"]))
				var t: Dictionary = (then["traps"] as Array).filter(func(q: Dictionary) -> bool: return not had.has(int(q["corner"])))[0]
				await _go(_middle(_view.cards[t["kind"]]))
				_view._hold(t["kind"])
				await _go(_view.stage.pixel(m.corners[int(t["corner"])]))
				await _press("trap")
			"start":
				await _go(_middle(_view.go))
			"moved":
				await _go(_street(_new_street(true)))
				_view.press(_at)
				await _go(_street(_new_street()), 0.7)
				await _press("drive")
			"trap_sprung":
				await _go(_view.stage.pixel(m.corners[RaidBoardView.sprung_corner(m.frames[_frame], then)]))
				await _wait(0.5)
				await _press("spring")
				_next()
				await _wait(3.2)
				continue
		_next()
		await _wait(STEP if then["did"] == "step" else 0.35)


func _stay() -> void:
	_frame = _view.model.frames.size() - 6
	_view.show_frame(_frame, true)
	await _wait(0.8)
	_next()
	await _wait(STEP)
	_next()
	await _wait(_view.look.zoom_seconds + 0.8)
	await _go(_middle(_view.choice.leave), 0.6)
	await _wait(0.5)
	await _go(_middle(_view.choice.stay), 0.4)
	_view.choice.stay.mouse_entered.emit()
	await _wait(1.0)
	_view.choice.stay.pressed.emit()
	if _said != {"do": "stay", "yes": true}:
		push_error("the board said %s" % _said)
	_pointer.hide()
	_next()
	await _wait(4.4)
	_pointer.show()
	await _go(_middle(_view.go), 0.6)
	await _wait(0.2)
	_next()
	await _wait(_view.look.zoom_seconds + 0.6)
	for i in [1, 0]:  # weighs the plays, keeps the first
		await _go(_view.marks.play_pixel(i), 0.6)
		await _wait(0.5)
	await _press("keep")
	_next()
	await _wait(2.0)
