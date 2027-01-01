class_name HqTablePage
extends Control
## The open book on the table of HQ. This one is empty paper; the others lay the campaign's own pages into it.

signal intent(move: String)
## The page asks to be put back.
signal done

var gs: BCampaignSession
var book: NotebookBook


func _init() -> void:
	name = "Page"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Builds the page; it is on the screen's tree and has `gs`.
func lay() -> void:
	book = NotebookBook.new()
	book.position = ((HqTable.LOOK.area - book.size) * 0.5).floor()
	add_child(book)


## The campaign changed: shows it again.
func again() -> void:
	pass


## One step back inside the book. False when there is none: then the book goes back to its place.
func step_back() -> bool:
	return false


## The two pages' paper, in this control's px.
func paper() -> Rect2:
	return Rect2(book.position, book.size)
