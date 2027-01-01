class_name EndPlace
extends RefCounted
## Where a run's end is seen (storyboards D3, D4): the street and the house the run ended at, behind the photo and the words of `RunEndStage`, which
## has the one clock. A place shows any moment of it, in any order; it plays nothing itself. This one is nowhere.

## The place stands now (it was not there yet when the run ended).
signal came

## The stage over it: what the place draws flat goes there, under the photo.
var board: Control = null
## How the run ended (`RunEndStage`), and the corporation's name as its signs say it.
var edge: StringName
var corp := ""
var _look: RunEndLookData = null
var _moment := Callable()


## Told once, before anything else.
func begin(p_board: Control, p_edge: StringName, p_corp: String, look: RunEndLookData) -> void:
	board = p_board
	edge = p_edge
	corp = p_corp
	_look = look


## The row of `RunEndLookData.times` this place plays the edge by.
func row() -> StringName:
	return edge


## Whether it can be seen yet; `came` says when.
func stands() -> bool:
	return true


## It stands: finds the house, the sign and where the camera goes.
func build() -> void:
	pass


## Shows the moment `k` tells of: `k.call(part)` is how far that part of the edge is.
func show_at(k: Callable) -> void:
	_moment = k
	_show()


## The picture moves by so much (the knock of a landing).
func shift(_by: Vector2) -> void:
	pass


## The house the run ended at, on the screen when the edge is at rest (px); empty without one.
func home_box() -> Rect2:
	return Rect2()


## Where our mark is on that house now (px); empty without one.
func mark_box() -> Rect2:
	return Rect2()


## The way home, 0 .. 1: the place gets its own light back.
func leave(_share: float) -> void:
	pass


func _show() -> void:
	pass


## How far `part` of the edge is, 0 .. 1.
func _k(part: StringName) -> float:
	return float(_moment.call(part))


## A tube that comes back on: two short tries, then it holds.
static func flicker(k: float) -> float:
	if k <= 0.0 or k >= 1.0:
		return clampf(k, 0.0, 1.0)
	return 1.0 if (k > 0.1 and k < 0.2) or (k > 0.38 and k < 0.52) or k > 0.7 else 0.12
