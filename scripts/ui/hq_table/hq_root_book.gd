class_name HqRootBook
extends HqClosedBook
## /root on the table: plain marble, the title box and the doctrine wheel. No words, no splats.

var wheel := HqWheel.new()


func _init() -> void:
	super(0)
	cover_seed = HqWheel.MARBLE_SEED
	var on := front()
	var r := on.size.x * LOOK.wheel_radius + HqWheel.RIM
	wheel.size = Vector2(r, r) * 2.0
	wheel.position = Vector2(on.get_center().x, size.y * LOOK.wheel_down) - Vector2(r, r)
	add_child(wheel)


func _dress(on: Rect2) -> void:
	NotebookCover.paint(self, on.position, on.size, cover_seed, [] as Array[Dictionary])
	draw_set_transform_matrix(Transform2D.IDENTITY)
