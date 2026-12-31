class_name MarkerKey
extends RefCounted
## The key of a sticker in the notebook, written on the paper in marker beside it. KeyBind.attach writes its "[O]" into it instead of on the sticker.


## The empty key of `b`, to its right.
static func beside(b: Control) -> Label:
	var look: PauseLook = load(PauseLook.PATH)
	var l := words("[Esc]")
	l.name = KeyBind.HINT_NAME
	b.add_child(l)
	var lay := func() -> void:
		l.position = Vector2(b.size.x + look.key_gap, (b.size.y - l.get_combined_minimum_size().y) * 0.5)
	b.resized.connect(lay)  # a sticker has its size only in the tree
	lay.call()
	return l


static func words(text: String) -> Label:
	var look: PauseLook = load(PauseLook.PATH)
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override(&"font", Palette.marker())
	l.add_theme_font_size_override(&"font_size", look.key_px)
	l.add_theme_color_override(&"font_color", look.key_ink)
	return l
