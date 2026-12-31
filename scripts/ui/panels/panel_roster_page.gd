class_name PanelRosterPage
extends PanelBookPage
## CREW: the ROSTER (BRosterBook), in every mode. Whoever is out reads as they are now; what the campaign refuses is grey; who did not come back has
## a leaf of their own.

var book := BRosterBook.new()


func lay() -> void:
	book.own_scrim = false
	book.mouse_filter = MOUSE_FILTER_IGNORE
	book.decks = WorldPanels.first_of(&"show_deck").is_valid()
	first.add_child(book)
	book.setup(gs, int(start) if start is int else -1)
	book.closed.connect(done.emit)
	book.intent.connect(_act)
	book.deck_requested.connect(func(id: int) -> void:
		var lay_out := WorldPanels.first_of(&"show_deck")
		done.emit()
		if lay_out.is_valid():
			lay_out.call(id))


func again() -> void:
	gs = WorldPanels.session()
	if gs != null:
		book.setup(gs, book.op_id)


func asks() -> bool:
	return book.has_node("SellConfirm")


func paper() -> Rect2:
	return book.stage_node().get_global_rect() if book.stage_node() != null else Rect2()


func _act(move: String) -> void:
	var act := WorldPanels.first_of(&"act")
	if act.is_valid():
		act.call(move)
		again.call_deferred()  # the sticker that was pressed is on the page that goes
