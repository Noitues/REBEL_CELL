class_name HqRosterPage
extends HqTablePage
## The ROSTER on the table of HQ: the crew's own book (BRosterBook).

var roster := BRosterBook.new()


func lay() -> void:
	roster.own_scrim = false
	roster.decks = false
	roster.mouse_filter = MOUSE_FILTER_IGNORE
	roster.closed.connect(done.emit)
	roster.intent.connect(func(m: String) -> void: intent.emit(m))
	add_child(roster)
	roster.setup(gs)


func again() -> void:
	roster.setup(gs, roster.op_id)


func paper() -> Rect2:
	var s := roster.stage_node()
	return Rect2(s.position, s.size)
