class_name HqLeavesPage
extends HqTablePage
## An open book on the table of HQ with leaves, turned with the stickers at the head of its right page or the keys 1, 2, 3.

const LOOK := HqTable.LOOK

var leaves: Array[HqLeaf] = []
var leaf := 0
var tabs: Array[VerbSticker] = []
var _pages: Array[Control] = []


func lay() -> void:
	book = NotebookBook.new(0.0, true)
	book.position = ((LOOK.area - book.size) * 0.5).floor()
	add_child(book)
	for of: Control in [book.left_page, book.right_page]:
		var on := Control.new()
		on.size = of.size
		on.mouse_filter = MOUSE_FILTER_IGNORE
		of.add_child(on)
		_pages.append(on)
	for l in leaves:
		l.gs = gs
		l.intent.connect(intent.emit)
		l.changed.connect(again)
	again()


## Turns to leaf `n`.
func turn(n: int) -> void:
	if n != leaf and n >= 0 and n < leaves.size():
		leaf = n
		again()


func again() -> void:
	for on in _pages:
		for n in on.get_children():
			BView.bury(n)
	leaves[leaf].buttons.clear()
	leaves[leaf].lay(_pages[0], _pages[1])
	_tabs()


## The stickers that turn to the leaves; none when there is only one.
func _tabs() -> void:
	for t in tabs:
		t.queue_free()
	tabs.clear()
	for n in leaves.size() if leaves.size() > 1 else 0:
		var t: VerbSticker = BVerb.sticker(leaves[n].title(), VerbSticker.Fill.PINK if n == leaf else VerbSticker.Fill.WHITE, LOOK.buy_px, 0.0)
		t.name = "Leaf%d" % n
		var wide := minf(LOOK.leaf_tab.x, LOOK.leaf_tabs_wide / leaves.size())
		BVerb.seat(t, Vector2(LOOK.area.x * 0.5 + LOOK.words_gap + n * wide, book.position.y + LOOK.leaf_tab_y), Vector2(wide, LOOK.leaf_tab.y))
		t.pressed.connect(turn.bind(n))
		add_child(t)
		tabs.append(t)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode < KEY_1 + leaves.size():
		get_viewport().set_input_as_handled()
		turn(key.keycode - KEY_1)
