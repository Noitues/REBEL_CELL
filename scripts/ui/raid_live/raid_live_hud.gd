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
	view.stays.connect(_on_stays)


func _process(_delta: float) -> void:
	if _stop != null and not _view.cues.running():
		_tell()


func _on_stopped(list: Array[RaidBStop]) -> void:
	_stop = list[0]


func _on_refused(why: String) -> void:
	_stop = null
	words.write(get_local_mouse_position(), why.trim_suffix("."), Palette.PENCIL_PLAN)


## Who was pressed is bound to their post: beside their photo.
func _on_stays(why: String, at: Vector2) -> void:
	_stop = null
	words.write(at, why.trim_suffix("."), Palette.PENCIL_PLAN)


func _tell() -> void:
	if _stop == null or _view.at_event():
		return
	var at := target_of(_stop)
	if CHANGED.has(_stop.what) and int(at["id"]) >= 0:
		words.write(_view.marks.spot_of(at), CHANGED[_stop.what], Palette.PENCIL_THREAT)
	elif _stop.use != null or not _stop.units.is_empty():
		at["us"] = Array(_stop.units)
		_view.marks.hint(at)
	_stop = null


## Where stop `w` is on the board: the piece it is about, the first of several, or the roadblock to move; else the place where it happens.
static func target_of(w: RaidBStop) -> Dictionary:
	var use: RaidBUse = w.use if w.use != null or w.pieces.is_empty() else w.pieces[0]
	if use != null:
		return RaidBoardHands.target({RaidBUse.What.TRAP: "corner", RaidBUse.What.SPAN: "feature", RaidBUse.What.YARD: "street"}[use.what], use.number)
	if w.block != RaidBMap.NONE:
		return RaidBoardHands.target("street", w.block)
	return RaidBoardHands.target("street", w.street) if w.street != RaidBMap.NONE else RaidBoardHands.target("corner", w.corner)
