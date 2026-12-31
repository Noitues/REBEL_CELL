class_name PanelRosterPage
extends PanelBookPage
## CREW: the ROSTER (BRosterBook), in every mode; `start` is nothing, a person's id, or {op, pick}: that person with their level's pick open. Whoever is out reads as they are now; what the campaign refuses is grey; who did not come back has
## a leaf of their own.

var book := BRosterBook.new()


func lay() -> void:
	book.own_scrim = false
	book.mouse_filter = MOUSE_FILTER_IGNORE
	book.decks = WorldPanels.first_of(&"show_deck").is_valid()
	first.add_child(book)
	var asked: Dictionary = start if start is Dictionary else {"op": start if start is int else -1}
	book.setup(gs, int(asked["op"]))
	book.closed.connect(done.emit)
	book.pick_asked.connect(open_pick)
	book.intent.connect(_act)
	book.deck_requested.connect(func(id: int) -> void:
		var lay_out := WorldPanels.first_of(&"show_deck")
		done.emit()
		if lay_out.is_valid():
			lay_out.call(id))
	if bool(asked.get("pick", false)):
		open_pick()


func again() -> void:
	gs = WorldPanels.session()
	if gs != null:
		book.setup(gs, book.op_id)


## Lays the level that waits for the open person over the page, from a raid or from the cell's pool. False when nobody is open or nothing waits.
func open_pick() -> bool:
	var id := book.op_id
	return book.open_pick(func(move: String) -> void:
		var had := _held(id)
		_act(move)
		if _held(id) != had:  # else the rules refused it
			picked.emit(&"talent", id, move))


## What person `id` has and still waits for, to see whether a pick was taken.
static func _held(id: int) -> Array:
	var o := WorldPanels.session().c.op(id)
	return [] if o == null else [o.lv, o.offers.size()]


## Where the photo of the open person stands on the screen; empty in the crew's list.
func photo_rect() -> Rect2:
	return book.photo_rect()


func asks() -> bool:
	return book.has_node("SellConfirm") or book.has_node("TalentPickPanel")


func paper() -> Rect2:
	return book.stage_node().get_global_rect() if book.stage_node() != null else Rect2()


func _act(move: String) -> void:
	var act := WorldPanels.first_of(&"act")
	if act.is_valid():
		act.call(move)
		again.call_deferred()  # the sticker that was pressed is on the page that goes
