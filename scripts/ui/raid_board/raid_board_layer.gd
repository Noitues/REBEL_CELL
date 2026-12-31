class_name RaidBoardLayer
extends Control
## A layer of the map, drawn on sheets that lie over each other in the order they are laid: what beats by itself has one of its own, and only that one is
## drawn anew in every picture. Whoever draws on a sheet draws on `pen`.
## The layer lays its sheets when it is asked to be drawn (`begin`, `sheet` for each, `end`).

## The sheet that is drawn just now.
var pen: Control = self
var _what: Array[Callable] = []
var _beats: Array[bool] = []
var _count := 0  # of those that lie there
var _turn := 0  # whose turn it is to be looked over
var _quiet := false
var _was := 0


## The sheets are laid now. `quiet`: nothing has happened, they are only looked over: what is drawn stays.
func begin(quiet: bool = false) -> void:
	_quiet = quiet
	_was = _count
	_count = 0


## The next sheet: `what` draws it. `beats`: it is drawn anew in every picture.
func sheet(what: Callable, beats: bool = false) -> void:
	var i := _count
	_count += 1
	if i == get_child_count():
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.draw.connect(_draw_sheet.bind(i))
		_what.append(what)
		_beats.append(beats)
	_what[i] = what
	_beats[i] = beats


func end() -> void:
	var all := not _quiet or _was != _count
	for i in maxi(_count, _was):
		var c := get_child(i) as Control
		c.visible = i < _count
		if all and i < _count:
			c.queue_redraw()


## Another picture in which nothing has happened: those that beat, and one of the others in turn, so that nothing stays wrong for long. True: all have had
## their turn, and may be laid again.
func beat() -> bool:
	for i in _count:
		if _beats[i]:
			(get_child(i) as Control).queue_redraw()
	if _count == 0:
		return true
	_turn = (_turn + 1) % _count
	(get_child(_turn) as Control).queue_redraw()
	return _turn == 0


func _draw_sheet(i: int) -> void:
	if i >= _count:
		return
	pen = get_child(i)
	_what[i].call()
	pen = self
