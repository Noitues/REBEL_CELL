class_name HqArchivePage
extends HqTablePage
## The ARCHIVE on the table of HQ (BDossierScreen), open at OUR CELL.

var archive := BDossierScreen.new()


func lay() -> void:
	archive.embedded = true
	archive.mouse_filter = MOUSE_FILTER_IGNORE
	archive.section = BDossierScreen.SEC_CELL
	add_child(archive)
	archive.setup(gs)


func again() -> void:
	archive.setup(gs)


func paper() -> Rect2:
	var sheet := archive.find_child("Page", true, false) as Control
	var here := get_global_transform().affine_inverse()
	return here * sheet.get_global_transform() * Rect2(BDossierScreen.BOOK_AT, Vector2(BDossierScreen.BOOK_W, BDossierScreen.BOOK_H))
