extends "res://tools/raid_board_lab/raid_panels_mock.gd"
## Mock of the extra pieces in hand, done with the pointer: a trap is doubled, one gets a tripwire, a sprung trap is set again, a
## container comes down, and a netrun card is burned to move a trap.
##   godot --path . res://tools/raid_board_lab/raid_extras_mock.tscn


## Clicks the thing at `at` with what is in hand, which has to make a move `does`, then shows the frame it led to.
func _do(does: String, at: Vector2, frames: int = 1) -> void:
	await _go(at, 0.6)
	_view.carry(at)
	await _wait(0.45)
	_said = {}
	_view.press(at)
	if _said.get("do", "") != does:
		push_error("frame %d: %s said %s" % [_frame, does, _said])
	for i in frames:
		_next()
		await _wait(STEP if i < frames - 1 else 0.5)


func _take(kind: String) -> void:
	var c: RaidBoardCard = _view.extra_cards[kind]
	await _over(c, 0.8)
	_view._hold(kind)
	await _over(null, 0.0)


func _corner_px(n: int) -> Vector2:
	return _view.stage.pixel(_view.model.corners[n])


func _at_frame(did: String) -> Dictionary:
	return _view.model.frames.filter(func(f: Dictionary) -> bool: return f["did"] == did)[0]


## The corner of the trap for which `is_it` holds in the frame of `did`.
func _trap(did: String, is_it: Callable) -> int:
	return int((_at_frame(did)["traps"] as Array).filter(is_it)[0]["corner"])


func _steps_to(did: String) -> void:
	while _frame + 1 < _view.model.frames.size() and _view.model.frames[_frame + 1]["did"] != did:
		_next()
		await _wait(STEP + 0.15)


func _combos() -> void:
	_raid("extras", 3)
	await _wait(0.8)
	await _take("DOUBLE")
	await _do("double", _corner_px(_trap("doubled", func(t: Dictionary) -> bool: return t["twin"])))
	await _take("WIRE")
	await _do("wire", _corner_px(_trap("wired", func(t: Dictionary) -> bool: return t["wired"])))
	await _go(_middle(_view.go), 0.5)
	await _steps_to("again")
	await _wait(3.0)
	var gone: Array = _view.model.frames[_frame]["extras"]["again"][0]
	await _do("again", _corner_px(int(gone[0])))
	await _steps_to("container")
	await _wait(2.5)
	await _take("YARD")
	var had: Array = _view.model.frames[_frame]["containers"]
	var e: float = (_at_frame("container")["containers"] as Array).filter(func(q: float) -> bool: return not had.has(q))[0]
	await _do("container", _view.stage.pixel(_view.model.middle(int(e))[0]))
	await _wait(3.5)


func _spoils() -> void:
	var card: RaidBurnCard = _view.burn.cards["REWIRE"]
	card.grab_focus()
	await _over(card, 1.4)
	card.pressed.emit()
	await _wait(0.9)
	_said = {}
	card._pressed()
	if _said.get("do", "") != "burn":
		push_error("the card said %s" % _said)
	card.release_focus()
	await _over(null, 0.0)
	_next()
	await _wait(1.0)
	var q: Array = _view.model.frames[_frame]["extras"]["reroute"]["from"][0]
	await _do("", _corner_px(int(q[0])), 0)
	await _do("reroute", _corner_px(int(q[1][0])))
	await _wait(0.8)
	_next()
	await _wait(1.5)
