class_name LockGlass
extends Control
## The ring's picture on the glass, exactly where the lock has it on the door (`RoomLock.ring_px`): whole while they fight, in two halves
## that go with the leaves once they part. A fight screen that draws its own ring needs this only from the moment the door opens.

var lock: RoomLock = null
## The ring's size against its place (an elite's arrives too large), and its light.
var grown := 1.0
var level := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(lock) or lock.face == null or not lock.on_glass:
		return
	var at := lock.ring_px()
	var r := float(at["radius"]) * grown
	var c: Vector2 = at["center"]
	var tint := Color(level, level, level)
	var parted := lock.parted_px()
	var by := float(parted["by"])
	if by <= 0.0:
		draw_texture_rect(lock.face, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)
		return
	var tex := lock.face.get_size()
	for side: float in [-1.0, 1.0]:
		var x0 := c.x + side * by + (-r if side < 0.0 else 0.0)
		var a := maxf(x0, float(parted["from"]))
		var b := minf(x0 + r, float(parted["to"]))
		if b <= a:
			continue
		var u := (0.0 if side < 0.0 else 0.5) + (a - x0) / r * 0.5
		draw_texture_rect_region(lock.face, Rect2(a, c.y - r, b - a, r * 2.0), Rect2(u * tex.x, 0.0, (b - a) / r * 0.5 * tex.x, tex.y), tint)
