extends Control
## Lab: a raid played by the game's own rules on the raid board. It takes the ground, crew and hand of a raid the judge
## knows (tests/fixtures/raid_b/raids) and lets you play it another way.
##   godot --path . res://tools/raid_b/raid_live_lab.tscn -- [--raid=alone_96_0] [--plays]
## Keys: Left / Right another raid, R the same again. --plays: a pointerless player plays it to its end and prints what it did.

const RAIDS := "res://tests/fixtures/raid_b/raids/"
const BOARD := "res://tools/raid_board_lab/fixtures/"
const RULES := preload("res://content/config/raid_b.tres")
const LINE_AT := Vector2(420, 660)
const LINE_WIDTH := 640.0
## Seconds the player waits before each move.
const THINKS := 0.4

var _raids: PackedStringArray = []
var _at := 0
var _view: RaidBoardView
var _live: RaidLive
var _says := Label.new()
var _judge := RaidBJudge.new()
var _plays := false
var _think := 0.0
var _slowest := 0.0
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for f in DirAccess.get_files_at(RAIDS):
		_raids.append(f.get_basename())
	_raids.sort()
	_at = _raids.find("alone_96_0")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--raid="):
			_at = maxi(0, _raids.find(a.trim_prefix("--raid=")))
		elif a == "--plays":
			_plays = true
	_says.position = LINE_AT
	_says.size.x = LINE_WIDTH
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.z_index = 50
	_says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_says)
	await get_tree().process_frame
	_open()


func _open() -> void:
	for c: Node in [_view, _live]:
		if c != null:
			c.queue_free()
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAIDS + _raids[_at] + ".json"))
	_view = RaidBoardView.new()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live = RaidLive.new()
	add_child(_live)
	_live.refused.connect(_say)
	_live.reported.connect(func(r: RaidBReport) -> void: _say(r.line))
	_live.stopped.connect(func(l: Array[RaidBStop]) -> void: _say("STOP. " + l[0].text))
	_live.finished.connect(func() -> void: _say("%s: %d of %d left." % [_raids[_at], _live.raid.state.evidence, _live.raid.state.start]))
	var from := Time.get_ticks_msec()
	_live.open(RaidB.open(_judge.order_of(f), _judge.ground, RULES), _view, RaidBoardCity.read(BOARD + "city.json"), RaidBoardBook.read(BOARD + "book.json"))
	_say("%s, open after %d ms" % [_raids[_at], Time.get_ticks_msec() - from])


func _say(line: String) -> void:
	_says.text = line
	print("%6.2f  step %2d  %s" % [_t, _live.raid.state.steps if _live.raid != null else 0, line])


func _process(delta: float) -> void:
	_t += delta
	if not _plays or _live == null or _live.raid == null:
		return
	_think += delta
	if _think < THINKS or _live.is_busy() or _live.is_running():
		return
	_think = 0.0
	var move := RaidLivePlayer.next(_live)
	if move.is_empty():
		print("LIVE DONE %.1f, %d frames" % [_t, _live.model.frames.size()])
		get_tree().quit()
		return
	print("%6.2f  %s" % [_t, move])
	_live.play(move)


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	match (e as InputEventKey).keycode:
		KEY_LEFT:
			_at = posmod(_at - 1, _raids.size())
			_open()
		KEY_RIGHT:
			_at = posmod(_at + 1, _raids.size())
			_open()
		KEY_R:
			_open()
