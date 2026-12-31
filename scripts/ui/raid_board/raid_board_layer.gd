class_name RaidBoardLayer
extends Control
## A layer of the map, drawn on sheets that lie over each other in the order they are laid: what beats by itself has one of its own, and only that one is
## drawn anew in every picture. Whoever draws on a sheet draws on `pen`.
## The layer lays its sheets when it is asked to be drawn (`begin`, `sheet` for each, `end`).

## When a sheet is drawn anew: only when it is laid as another one (another `key`); also in every picture while something happens on the map; always.
enum { STILL, SETTLES, BEATS }

## The sheet that is drawn just now.
var pen: Control = self
var _what: Array[Callable] = []
var _when: Array[int] = []
var _keys: Array = []
var _count := 0  # of those that lie there
var _turn := 0  # whose turn it is to be looked over
var _all := true
var _was := 0


## The sheets are laid now. `all`: each is drawn anew, for they lie elsewhere (another frame, the camera, the hand).
func begin(all: bool = true) -> void:
	_all = all
	_was = _count
	_count = 0


## The next sheet: `what` draws it, `when` (STILL, SETTLES, BEATS); `key`: what it shows, where that is not the same for the whole of a frame.
func sheet(what: Callable, when: int = SETTLES, key: Variant = null) -> void:
	var i := _count
	_count += 1
	if i == get_child_count():
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.draw.connect(_draw_sheet.bind(i))
		_what.append(what)
		_when.append(-1)
		_keys.append(null)
	if _all or i >= _was or _when[i] != when or _keys[i] != key:
		(get_child(i) as Control).queue_redraw()
	_what[i] = what
	_when[i] = when
	_keys[i] = key


func end() -> void:
	for i in maxi(_count, _was):
		(get_child(i) as Control).visible = i < _count


## Another picture, with every sheet where it was. `happens`: something still does on the map. Else those that beat are drawn, and one of the others in turn,
## so that nothing stays wrong for long. True: all have had their turn, and are to be laid again.
func beat(happens: bool) -> bool:
	for i in _count:
		if _when[i] == BEATS or happens and _when[i] == SETTLES:
			(get_child(i) as Control).queue_redraw()
	if happens or _count == 0:
		return true
	_turn = (_turn + 1) % _count
	(get_child(_turn) as Control).queue_redraw()
	return _turn == 0


## Whether each has just had its turn.
func rounds() -> bool:
	return _turn == 0


func _draw_sheet(i: int) -> void:
	if i >= _count:
		return
	pen = get_child(i)
	_what[i].call()
	pen = self
