extends "res://tools/raid_board_lab/raid_panels_mock.gd"
## Mock of the five cards that can be burned, one after another: pointed at, set ready, set alight, and what comes of it, two steps on.
##   godot --path . res://tools/raid_board_lab/raid_cards_mock.tscn -- [--card=spike|ghost|overclock|rewire|kill|powers]

const CARDS := ["spike", "ghost", "overclock", "rewire", "kill"]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [_view, _pointer]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_view.played.connect(func(q: Dictionary) -> void: _said = q)
	await get_tree().process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--card="):
			only = a.trim_prefix("--card=")
	if only == "powers":
		await _powers()
	for called: String in CARDS:
		if only in ["", called]:
			await _burn(called)
	print("MOCK DONE")
	get_tree().quit()


func _burn(called: String) -> void:
	_raid("card_" + called, 2)
	await _wait(0.8)
	var card: RaidBurnCard = _view.burn.cards[called.to_upper()]
	await _over(card, 0.7)
	card.pressed.emit()
	await _wait(0.6)
	card._pressed()
	_next()
	await _over(null, 0.0)
	await _wait(1.6)
	if called == "rewire":
		var q: Array = _view.model.frames[3]["extras"]["reroute"]["from"][0]
		var goal := 0
		for t: Dictionary in _view.model.frames[4]["traps"]:
			if not (_view.model.frames[3]["traps"] as Array).any(func(w: Dictionary) -> bool: return w["corner"] == t["corner"]):
				goal = int(t["corner"])
		for n: int in [int(q[0]), goal]:
			var at := _view.stage.pixel(_view.model.corners[n])
			await _go(at, 0.6)
			_view.carry(at)
			await _wait(0.4)
			_view.press(at)
		_next()
		await _wait(1.0)
	for i in 2:
		_next()
		await _wait(1.0)


## The FIXER sets a sprung trap again, the GUNNER moves a roadblock while they walk.
func _powers() -> void:
	_raid("extras", 9)
	await _wait(0.8)
	await _go(_view.stage.pixel(_view.model.corners[int(_view.model.frames[9]["extras"]["again"][0][0])]), 0.7)
	_next()
	await _wait(1.6)
	_next()
	await _wait(0.8)
	_raid("moved", 2)
	await _wait(0.8)
	for n: int in [int(_view.model.frames[2]["roadblocks"][0]), int(_view.model.frames[3]["roadblocks"][0])]:
		var at := _view.stage.pixel(_view.model.middle(n)[0])
		await _go(at, 0.6)
		_view.carry(at)
		await _wait(0.4)
		_view.press(at)
	_next()
	await _wait(1.8)
