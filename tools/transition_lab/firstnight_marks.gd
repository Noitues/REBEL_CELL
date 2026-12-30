class_name FirstnightMarks
extends CityViewMarks
## Lab: the city view's marks, one after another as the first night brings them; their tower is a building here, not a drawing.


func _draw() -> void:
	if state.get("marks", true):
		super._draw()


func _tower(_at: Vector2, _open: bool) -> void:
	pass


func _words(text: String, at: Vector2, px: int, color: Color) -> void:
	if text != "SOLACE HQ" or state.get("named", true):
		super._words(text, at + (Vector2(36, 0) if text == "SOLACE HQ" else Vector2.ZERO), px, color)
