class_name PausePage
extends PanelPage
## The pause menu as one of the panels always within reach. The menu itself is PauseMenu.

var menu := PauseMenu.new()
## () -> Vector2: where the menu stands; not valid: in the middle.
var at := Callable()


func fill(_mode: StringName, _facts: PanelFacts) -> void:
	menu.position = at.call() if at.is_valid() else ((get_viewport_rect().size - PauseMenu.book_size()) / 2.0).floor()
	menu.lies_on_panels()
	first.add_child(menu)
	var gs := WorldPanels.session()
	if gs != null:
		var crew: Array[Dictionary] = []
		for o in gs.c.crew:
			crew.append({"cls": o.cls, "cs": o.cs})
		menu.put_crew(crew)
		menu.put_taken(TakenTicket.taken(gs))
	if not at.is_valid():
		menu.resized.connect(_in_the_middle)
		_in_the_middle()


## It is as tall as what it holds: the middle moves with it.
func _in_the_middle() -> void:
	menu.position.y = floorf((get_viewport_rect().size.y - menu.size.y) * 0.5)


func holds(_at: Vector2) -> bool:
	return true
