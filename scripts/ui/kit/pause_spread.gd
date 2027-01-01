class_name PauseSpread
extends Control
## A spread that opens from PAUSE in the same book: OPTIONS (OptionsSpread) and CODEX (CodexSpread). BACK, its key or Esc goes back to PAUSE.

signal closed

var look: PauseLook = load(PauseLook.PATH)
var book: NotebookBook
var back_button: VerbSticker


func _init() -> void:
	size = PauseMenu.book_size()
	custom_minimum_size = size
	book = NotebookPieces.book(Vector2.ZERO, size.y, true)
	add_child(book)
	back_button = sticker(book.right_page, "Back", "BACK", look.back_px, look.back_at)
	back_button.pressed.connect(closed.emit)
	(back_button.get_node(KeyBind.HINT_NAME) as Label).text = "[Esc]"


func sticker(page: Control, p_name: String, word: String, px: float, at: Vector2, fill := VerbSticker.Fill.WHITE) -> VerbSticker:
	return put_sticker(page, p_name, word, px, at, fill, look.row_tilt)


## A sticker at `at` of `page` with room for its key in marker beside it.
static func put_sticker(page: Control, p_name: String, word: String, px: float, at: Vector2, fill: VerbSticker.Fill, tilt: float) -> VerbSticker:
	var b := BVerb.sticker(word, fill, px, tilt)
	b.name = p_name
	b.position = at
	page.add_child(b)
	MarkerKey.beside(b)
	return b


static func pen(page: Control, words: String, at: Vector2, px: int, wide := 0.0) -> Label:
	var l := NotebookPieces.pen(words, px, wide)
	l.position = at
	page.add_child(l)
	return l


## A head in pen with the marker behind it.
static func head(page: Control, words: String, at: Vector2, px: int) -> void:
	var l := NotebookPieces.pen(words, px)
	var swipe := NotebookPieces.highlight(Vector2(l.size.x + 24.0, l.size.y * 0.8), 0, -1.2)
	swipe.position = at + Vector2(-8.0, l.size.y * 0.15)
	l.position = at
	page.add_child(swipe)
	page.add_child(l)
