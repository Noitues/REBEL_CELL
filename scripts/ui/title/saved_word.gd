class_name SavedWord
extends Label
## The word SAVED on the ways out of the game (P2, P4): always in the same quiet corner, bottom right, and only while the picture stands or goes dark.

const EDGE := Vector2(24, 24)
const OUTLINE := 10
const COMES := 0.15
const STAYS := 0.4
const GOES := 0.15

var _tween: Tween


## Puts it on `under`, a screen of `screen` px.
static func on(under: Node, screen: Vector2) -> SavedWord:
	var w := SavedWord.new()
	w.name = "Saved"
	w.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.text = "> SAVED"
	w.add_theme_font_override(&"font", Palette.mono())
	w.add_theme_font_size_override(&"font_size", EdgeLayer.LOOK.said_px)
	w.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	w.add_theme_color_override(&"font_outline_color", Palette.INK)
	w.add_theme_constant_override(&"outline_size", OUTLINE)
	under.add_child(w)
	w.size = w.get_combined_minimum_size()
	w.position = screen - w.size - EDGE
	return w


## It is written, stands and is gone again.
func say() -> void:
	MotionSkip.register_passive(self)
	visible_ratio = 0.0
	_tween = create_tween()
	_tween.tween_property(self, ^"visible_ratio", 1.0, COMES)
	_tween.tween_interval(STAYS)
	_tween.tween_property(self, ^"modulate:a", 0.0, GOES)
	_tween.tween_callback(queue_free)


## MotionSkip: it is being said.
func motion_running() -> bool:
	return _tween != null and _tween.is_running()


## MotionSkip: gone at once.
func complete_motion() -> void:
	if _tween != null:
		_tween.kill()
	queue_free()
