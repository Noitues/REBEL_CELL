class_name RaidLiveHud
extends Control
## What a live raid tells at the spot: why they stopped, without a word about what would come of it, and why the rules refused a move. It shows, nothing more.
## A stop for a piece of ours: the piece pulses and those in its reach have the board's light. A stop because something changed: a few marker words there.

## What changed, by the rules' own kinds. The others have their own picture: a cross, a combo's name, the trap that sprang.
const CHANGED: Dictionary[RaidBStop.What, String] = {RaidBStop.What.BROKE: "TRUCK BROKE THROUGH"}

var words := RaidBoardWords.new()

var _view: RaidBoardView
## The stop that is shown once they stand.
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
		_view.marks.hint({})
		words.wipe())
	view.played_out.connect(_tell)


func _process(_delta: float) -> void:
	if _stop != null and not _view.cues.running():
		_tell()


func _on_stopped(list: Array[RaidBStop]) -> void:
	_stop = list[0]


func _on_refused(why: String) -> void:
	_stop = null
	words.write(get_local_mouse_position(), why.trim_suffix("."), Palette.PENCIL_THREAT)


func _tell() -> void:
	if _stop == null or _view.at_event():
		return
	var at := target_of(_stop)
	if CHANGED.has(_stop.what) and int(at["id"]) >= 0:
		words.write(_view.marks.spot_of(at), CHANGED[_stop.what], Palette.PENCIL_THREAT)
	elif _stop.use != null:
		at["us"] = Array(_stop.units)
		_view.marks.hint(at)
	_stop = null


## Where stop `w` is on the board.
static func target_of(w: RaidBStop) -> Dictionary:
	if w.use != null:
		return RaidBoardHands.target({RaidBUse.What.TRAP: "corner", RaidBUse.What.SPAN: "feature", RaidBUse.What.YARD: "street"}[w.use.what], w.use.number)
	return RaidBoardHands.target("street", w.street) if w.street != RaidBMap.NONE else RaidBoardHands.target("corner", w.corner)
