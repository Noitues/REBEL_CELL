class_name RaidLiveHud
extends Control
## What the board needs besides when a raid is live: RUN beside STEP (STOP while they walk by themselves), and a few words
## at the spot when they stopped by themselves or when the rules refused a move. It asks and shows, nothing more.

const RUN := "RUN"
const STOP := "STOP"
const REFUSED := "NO"
const KEY := KEY_R
## Between RUN and STEP (px at 1080).
const GAP := 14.0
## Half of what the words stand beside: a trap with its ring (px at 1080).
const SPOT := 34.0

var run: RaidSticker
var words := RaidBoardTip.new()

var _live: RaidLive
var _view: RaidBoardView
## The stop that is told once they stand.
var _stop: RaidBStop = null


func _init(live: RaidLive, view: RaidBoardView) -> void:
	name = "LiveHud"
	_live = live
	_view = view
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(words)
	live.stopped.connect(_on_stopped)
	live.refused.connect(_on_refused)
	live.moved.connect(func() -> void:
		_stop = null
		words.drop())
	view.played_out.connect(_tell)


func _process(_delta: float) -> void:
	var go := _view.go
	var walks: bool = go != null and go.visible and _view.marks.frame().get("phase", "") == "run"
	_say(STOP if _live.is_running() else RUN)
	run.visible = walks and (_live.is_running() or not _view.at_event())
	if walks:
		run.position = go.position + Vector2(-run.size.x - GAP * _k(), (go.size.y - run.size.y) * 0.5)
		run.modulate.a = 1.0 if _live.is_running() else go.modulate.a
	words.clear = Rect2(_view.fuse.position, _view.fuse.size)
	if _stop != null and not _view.cues.running():
		_tell()


## Any press of the mouse stops them; a trap it lands on goes off as always.
func _input(e: InputEvent) -> void:
	if e.is_pressed() and (e is InputEventKey or e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		_live.press(e is InputEventMouseButton)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k.pressed and not k.echo and k.keycode == KEY and run != null and run.visible:
		_live.play({"do": "go"})
		get_viewport().set_input_as_handled()


func _k() -> float:
	return size.y / 1080.0


func _say(word: String) -> void:
	if run != null and run.text == word:
		return
	if run != null:
		run.queue_free()
	run = RaidSticker.new(word, UiTheme.HEADING)
	run.name = "Run"
	run.focus_mode = Control.FOCUS_NONE
	run.pressed.connect(func() -> void: _live.play({"do": "go"}))
	add_child(run)


func _on_stopped(list: Array[RaidBStop]) -> void:
	_stop = list[0]


func _on_refused(why: String) -> void:
	_stop = null
	words.drop()
	words.tell(Rect2(get_local_mouse_position(), Vector2.ZERO).grow(SPOT * _k()), REFUSED, why)


func _tell() -> void:
	if _stop == null or _view.at_event():
		return
	var at := spot_of(_stop)
	words.drop()
	if at != Vector2.INF:
		words.tell(Rect2(at, Vector2.ZERO).grow(SPOT * _k()), STOP, _stop.text)
	_stop = null


## Where stop `w` is on the screen (INF: nowhere in particular).
func spot_of(w: RaidBStop) -> Vector2:
	var what := "corner"
	var id := w.corner
	if w.use != null:
		what = {RaidBUse.What.TRAP: "corner", RaidBUse.What.SPAN: "feature", RaidBUse.What.YARD: "street"}[w.use.what]
		id = w.use.number
	elif w.street != RaidBMap.NONE:
		what = "street"
		id = w.street
	return _view.marks.spot_of(RaidBoardHands.target(what, id)) if id >= 0 else Vector2.INF
