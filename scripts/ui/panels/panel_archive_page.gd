class_name PanelArchivePage
extends PanelBookPage
## HQ: the ARCHIVE (BDossierScreen), in every mode, open at OUR CELL, or at the page of what was looked up.

var book := BDossierScreen.new()


func lay() -> void:
	book.embedded = true
	book.name = "ArchiveBook"
	book.mouse_filter = MOUSE_FILTER_IGNORE
	book.section = BDossierScreen.SEC_CELL
	first.add_child(book)
	book.setup(gs)
	book.roster_requested.connect(func() -> void: turn.emit(&"crew", null))
	if start is PackedStringArray:
		show_entry(start)


func again() -> void:
	gs = WorldPanels.session()
	if gs != null:
		book.setup(gs)


## Turns to the page of `entry` ([kind, id]).
func show_entry(entry: PackedStringArray) -> void:
	book.open_entry(entry[0], entry[1])


func paper() -> Rect2:
	var sheet := book.find_child("Page", true, false) as Control
	return sheet.get_global_transform() * Rect2(BDossierScreen.BOOK_AT, Vector2(BDossierScreen.BOOK_W, BDossierScreen.BOOK_H)) if sheet != null else Rect2()
