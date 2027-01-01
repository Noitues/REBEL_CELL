class_name NbFontWarm
extends RefCounted
## NB1: Sedgwick Ave Display draws solid glyph boxes through `CanvasItem.draw_string` when nothing has laid
## it out with a Label first in the viewport (seen in the lab, Godot 4.7). One transparent 12 px Label that
## uses the face fixes it, so every piece that letters with the face adds one (`attach`). Costs one tiny node.


## Adds the warm-up Label to `parent` (once per parent).
const WARM_PX := 12


static func attach(parent: Node) -> void:
	if parent.has_node("FontWarm"):
		return
	var l := Label.new()
	l.name = "FontWarm"
	l.text = "ROSTER"
	l.add_theme_font_override("font", GraffitiTitle.face())
	l.add_theme_font_size_override("font_size", WARM_PX)
	l.modulate = NbPalette.N_1_1_1_0p0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
