class_name HqChestPage
extends HqTablePage
## The WAR CHEST open on the table of HQ: three leaves, WORKSHOP, ORDER and ARMORY, turned with the stickers at its head or the keys 1 to 3.

const LOOK := HqTable.LOOK
const NAMES: PackedStringArray = ["WORKSHOP", "ORDER", "ARMORY"]

var leaves: Array[HqChestLeaf] = [HqChestWorkshop.new(), HqChestOrder.new(), HqChestArmory.new()]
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
			on.remove_child(n)
			n.queue_free()
	leaves[leaf].buttons.clear()
	leaves[leaf].lay(_pages[0], _pages[1])
	tabs.clear()
	for n in NAMES.size():
		var t: VerbSticker = BVerb.sticker(NAMES[n], VerbSticker.Fill.PINK if n == leaf else VerbSticker.Fill.WHITE, LOOK.buy_px, 0.0)
		t.name = "Leaf%d" % n
		BVerb.seat(t, Vector2(_pages[1].size.x * (n + 0.5) / NAMES.size() - LOOK.leaf_tab.x * 0.5, LOOK.leaf_tab_y), LOOK.leaf_tab)
		t.pressed.connect(turn.bind(n))
		_pages[0].add_child(t)
		tabs.append(t)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode < KEY_1 + leaves.size():
		get_viewport().set_input_as_handled()
		turn(key.keycode - KEY_1)
