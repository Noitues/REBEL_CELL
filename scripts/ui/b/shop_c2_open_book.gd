class_name ShopC2OpenBook
extends Control
## The runner's SLAP STACK lying open on the shop's counter: the reward's own book, small, with what is in the deck stuck on its two pages. The
## mouse lifts it; a press says so (`pressed`), and the owner opens it large. View only.

signal pressed

## The book as it is drawn before it is made small: its height (px) and how small it lies here.
const BOOK_H := 570.0
const SMALL := 0.4
const TILT := -2.0
const LIFT := 5.0
const LIFT_SECONDS := 0.12
## The stickers on a page: their box, columns and rows.
const STICKER := Vector2(88, 70)
const COLUMNS := 2
const ROWS := 3
const ON_PAGE := Rect2(0.06, 0.08, 0.88, 0.86)

var _book: NotebookBook = null
var _lying := Vector2.ZERO
var _lift: Tween = null


## `cards`: what lies in it, [{k, up}], as many as there is room for; `card_of` gives each its card of the old fight, `of` holds those of the four-wedge one.
func _init(cards: Array[Dictionary], card_of: Callable, of: FwContent = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_book = NotebookBook.new(BOOK_H, true)
	_book.position = Vector2.ZERO
	_book.scale = Vector2.ONE * SMALL
	size = _book.size * SMALL
	pivot_offset = size * 0.5
	rotation_degrees = TILT
	add_child(_book)
	var pages: Array[Rect2] = [_book.left_page_rect(), _book.right_page_rect()]
	for i in mini(cards.size(), COLUMNS * ROWS * pages.size()):
		var page := pages[i / (COLUMNS * ROWS)]
		var at := i % (COLUMNS * ROWS)
		var free := Rect2((page.position + page.size * ON_PAGE.position) * SMALL, page.size * ON_PAGE.size * SMALL)
		var cell := free.size / Vector2(COLUMNS, ROWS)
		var st := BRewardSticker.new().setup(String(cards[i]["k"]), int(cards[i]["up"]), card_of.call(String(cards[i]["k"])), STICKER, of)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.focus_mode = Control.FOCUS_NONE
		st.position = free.position + cell * Vector2(at % COLUMNS, at / COLUMNS) + (cell - STICKER) * 0.5
		add_child(st)
		if st.halo_layer != null:  # so small, its spray would lie over its neighbours
			st.halo_layer.hide()
	mouse_entered.connect(_rise.bind(LIFT))
	mouse_exited.connect(_rise.bind(0.0))


func _ready() -> void:
	_lying = position


func _rise(by: float) -> void:
	if _lift != null:
		_lift.kill()
	if not Motion.animating():
		position = _lying
		return
	_lift = create_tween()
	_lift.tween_property(self, ^"position", _lying - Vector2(0.0, by), LIFT_SECONDS).set_trans(Tween.TRANS_SINE)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
