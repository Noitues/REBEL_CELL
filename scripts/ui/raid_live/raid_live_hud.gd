class_name RaidLiveHud
extends Control
## A few words at the spot when a raid is live: why they stopped, and why the rules refused a move. It shows, nothing more.

const STOP := "STOP"
const REFUSED := "NO"
## Half of what the words stand beside: a trap with its ring (px at 1080).
const SPOT := 34.0

var words := RaidBoardTip.new()

var _view: RaidBoardView
## The stop that is told once they stand.
var _stop: RaidBStop = null


func _init(live: RaidLive, view: RaidBoardView) -> void:
	name = "LiveHud"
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
	words.clear = Rect2(_view.fuse.position, _view.fuse.size)
	if _stop != null and not _view.cues.running():
		_tell()


func _k() -> float:
	return size.y / 1080.0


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
