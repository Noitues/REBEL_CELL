class_name HqRosterPage
extends HqLeavesPage
## The ROSTER on the table of HQ. Its first leaf is the crew's own book (BRosterBook); POSTS moves people between the sites and keeps the safety net;
## HOLSTER is there while somebody's wheel holds SECOND HOLSTER.

var roster := BRosterBook.new()


func lay() -> void:
	leaves = [HqRosterCrew.new(), HqRosterPosts.new()]
	if not BWheel2Pickers.holster_ops(gs.c).is_empty():
		leaves.append(HqRosterHolster.new())
	roster.own_scrim = false
	roster.decks = false
	roster.on_table = true
	roster.mouse_filter = MOUSE_FILTER_IGNORE
	roster.closed.connect(done.emit)
	roster.pick_asked.connect(func() -> void: roster.open_pick(func(m: String) -> void: intent.emit(m)))
	roster.intent.connect(func(m: String) -> void: intent.emit(m))
	add_child(roster)
	roster.setup(gs)
	super()
	roster.laid.connect(_only_on_the_crew)


func again() -> void:
	super()
	roster.visible = leaf == 0
	book.visible = leaf != 0
	roster.setup(gs, roster.op_id)
	_only_on_the_crew()


## Out of somebody's pages, or of those who did not come back, to the crew.
func step_back() -> bool:
	return leaf == 0 and (roster.op_id >= 0 or roster.lost_leaf) and roster.back()


## One person's pages fill the book: no stickers to turn over them.
func _only_on_the_crew() -> void:
	for t in tabs:
		t.visible = leaf != 0 or roster.op_id < 0
