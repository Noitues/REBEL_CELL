class_name PausePage
extends PanelPage
## The pause menu as one of the panels always within reach. The menu itself is PauseMenu.

var menu := PauseMenu.new()
## () -> Vector2: where the menu stands; not valid: in the middle.
var at := Callable()


func fill(_mode: StringName, _facts: PanelFacts) -> void:
	menu.position = at.call() if at.is_valid() else ((get_viewport_rect().size - PauseMenu.MENU_SIZE) / 2.0).floor()
	menu.lies_on_panels()
	first.add_child(menu)


func holds(_at: Vector2) -> bool:
	return true
