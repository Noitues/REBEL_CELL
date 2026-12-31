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


## Lays the waiting level of the open person over the page (TalentPickPanel). False when nobody is open or nothing waits.
func open_pick() -> bool:
	var o := gs.c.op(book.op_id)
	if o == null or not gs.wheel_on() or (o.offers.is_empty() and not gs.levels.why(o.id).is_empty()):
		return false
	var rec := gs.raid.op_seen(o)
	if o.offers.is_empty():  # a level of the pool that they could take (BLevels)
		rec["offers"] = [gs.levels.offer(o.id)]
	TalentPickPanel.open(book, gs.RK, rec, func(id: String) -> bool: return gs.cell != null and not gs.cell.bench_of(id).is_empty(),
			TalentWheel.sheet_full_of(gs.cc), func(move: String) -> void:
				var waiting := o.offers.size() + gs.c.levels
				_act(move)
				var now := WorldPanels.session().c.op(o.id)
				if now != null and now.offers.size() + WorldPanels.session().c.levels < waiting:  # else the rules refused it
					picked.emit(&"talent", o.id, move))
	return true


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
