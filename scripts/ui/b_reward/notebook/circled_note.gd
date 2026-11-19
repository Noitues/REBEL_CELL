class_name CircledNote
extends Control
## Reward A2: words written on the page in the notebook pen and circled (concept alt_d3: "unbanked until a rack" ringed by
## hand; CO2 batch 2: the pen, not the red pen: red is reserved for HARM, and a note is not a threat): Permanent Marker caps at the look's label size x `scale_k`, the ring one felt-tip circle running a little past
## its start (NotebookInk.circle). Its size holds the ring. Look: NotebookLook. View only.

var look: NotebookLook = NotebookLook.shared()
var text: String = ""
var ink: Color = Palette.NO_TINT
var _px: int = 0


func _init(p_text: String = "", p_ink: Color = Palette.NO_TINT, scale_k: float = 1.4) -> void:
	text = p_text.to_upper()
	ink = p_ink if p_ink != Palette.NO_TINT else look.pen
	name = "CircledNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_px = roundi(look.label_px * scale_k)
	var f: Font = Palette.hand()
	var ts := Vector2(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x, f.get_height(_px))
	size = ts + look.circle_pad * 2.0 + Vector2.ONE * look.mark_px * 2.0
	custom_minimum_size = size


func _draw() -> void:
	var f: Font = Palette.hand()
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var at := Vector2((size.x - w) * 0.5, (size.y - f.get_height(_px)) * 0.5 + f.get_ascent(_px))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, ink)
	var radii: Vector2 = size * 0.5 - Vector2.ONE * look.mark_px
	NotebookInk.circle(self, size * 0.5, radii, ink, look.mark_px, look.circle_turns, absi(text.hash()) % 1000, look)
