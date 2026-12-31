class_name RaidBoardRunOn
extends Control
## The small double arrow at the corner of the STEP sticker: STEP held down runs on, and nothing has to be decided before the next piece can catch somebody.
## It is there or not; while STEP runs the whole sticker is pressed in, until something can be decided.

var _go: RaidSticker
var _look: RaidBoardLookData


func _init(go: RaidSticker, look: RaidBoardLookData) -> void:
	_go = go
	_look = look
	name = "RunOn"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


## `pressed`: STEP is held and they walk on.
func press_in(pressed: bool, delta: float) -> void:
	var to := _look.run_on_pressed if pressed else 1.0
	_go.scale = Vector2.ONE * (to if Settings.reduce_motion else move_toward(_go.scale.x, to, delta * (1.0 - _look.run_on_pressed) / _look.run_on_seconds))


func _draw() -> void:
	var r := _look.run_on_px
	draw_set_transform(size * 0.5 + size * _look.run_on_at, deg_to_rad(_look.run_on_tilt))
	var tab := StyleBoxFlat.new()
	tab.bg_color = Palette.STICKER_DIE_CUT
	tab.set_corner_radius_all(roundi(r * 0.3))
	tab.shadow_color = Palette.VINYL_EXTRUDE
	tab.shadow_size = 1
	tab.shadow_offset = Vector2(0, 3)
	draw_style_box(tab, Rect2(Vector2(-1.15, -0.8) * r, Vector2(2.3, 1.6) * r))
	for x: float in [-0.78, 0.04]:
		draw_colored_polygon(PackedVector2Array([Vector2(x, -0.52) * r, Vector2(x + 0.76, 0.0) * r, Vector2(x, 0.52) * r]), Palette.VINYL_INK)
