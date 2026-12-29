extends "res://tools/raid_board_lab/raid_hands_mock.gd"
## Mock of the raid's panels: what a card, a unit and a carried upgrade say when they are pointed at, two combos landing and coming down
## on the page, then after a raid a new upgrade for an old one.
##   godot --path . res://tools/raid_board_lab/raid_panels_mock.tscn

var _on: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [_view, _pointer]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_view.played.connect(func(q: Dictionary) -> void: _said = q)
	await get_tree().process_frame
	await _combos()
	await _spoils()
	print("MOCK DONE")
	get_tree().quit()


func _raid(called: String, at: int) -> void:
	_frame = at
	_view.open(RaidBoardModel.read(DIR + "raid_%s.json" % called, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), at)


## Moves onto `c` and tells it so, as the engine would.
func _over(c: Control, seconds: float) -> void:
	if _on != null and is_instance_valid(_on):
		_on.mouse_exited.emit()
	_on = c
	if c == null:
		return
	await _go(_middle(c), 0.5)
	c.mouse_entered.emit()
	await _wait(seconds)


func _combos() -> void:
	_raid("wall", 3)
	await _wait(0.8)
	await _over(_view.cards["FOAM"], 1.4)
	await _over(_view.crew.rows.values()[0], 1.2)
	await _over(null, 0.0)
	var u: Dictionary = (_view.model.frames[_frame]["units"] as Array).filter(func(q: Dictionary) -> bool: return not q["out"] and int(q["corner"]) >= 0 and q["kind"] == "TRUCK")[0]
	await _go(_view.stage.pixel(_view.model.corners[int(u["corner"])]), 0.6)
	await _wait(1.6)
	await _go(_middle(_view.go), 0.5)
	for i in 2:
		_next()
		await _wait(STEP + 0.2)
	await _wait(3.4)
	await _over(_view.page_tab, 0.3)
	_view.page_tab.pressed.emit()
	await _wait(2.6)
	await _over(_view.page.stickers.values()[0], 1.6)
	await _over(null, 0.0)
	_view.page.closed.emit()
	await _wait(0.5)


func _spoils() -> void:
	_raid("spoils", 2)
	await _wait(0.6)
	await _over(_view.page_tab, 0.2)
	_view.page_tab.pressed.emit()
	await _wait(2.0)
	_view.page.closed.emit()
	_frame = 6
	_next()
	await _wait(1.0)
	var sheet: Dictionary = _view.pick.offers
	for id: String in ["NIGHT", "LIGHTS"]:
		await _over(sheet[id], 0.9)
	(sheet["LIGHTS"] as Button).pressed.emit()
	await _wait(0.6)
	await _over(_view.pick.carried["LOOSE"], 1.6)
	_said = {}
	(_view.pick.carried["LOOSE"] as Button).pressed.emit()
	if _said.get("do", "") != "pick" or _said.get("drop", "") != "LOOSE":
		push_error("the pick said %s" % _said)
	_on = null
	_next()
	await _wait(1.6)
