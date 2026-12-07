class_name FwCaptionNode
extends Node2D
## FW6 lab: one grease-pen caption (forecast number, TAKE / LOSE word) of a wheel still: the Permanent Marker string with its ink
## outline, drawn at full opacity. The caller parents it to a CanvasGroup whose modulate alpha is the caption's opacity, so the
## stamped outline copies and the fill fade as one shape (stamping each copy at 20 % alpha stacked them to a solid dark mark that
## hid the stencil number under it). Views never change state: this only draws.

var caption: Dictionary = {}


## Binds one caption (an FwPenLayer.captions() entry) and redraws.
func setup(c: Dictionary) -> void:
	caption = c
	queue_redraw()


func _draw() -> void:
	if caption.is_empty():
		return
	var font: Font = FwKit.font_for("Permanent Marker")
	var fs: int = int(roundf(float(caption.get("font_size", 22)) * float(caption.get("scale", 1.0))))
	var txt: String = String(caption.get("text", ""))
	var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0: float = -w * 0.5 if String(caption.get("anchor", "start")) == "middle" else 0.0
	draw_set_transform(Vector2(float(caption["x"]), float(caption["y"])), deg_to_rad(float(caption.get("rotation_deg", 0.0))))
	if float(caption.get("outline_width", 0.0)) > 0.0:
		FwSvgText.draw_stroked(self, font, Vector2(x0, 0.0), txt, fs, float(caption["outline_width"]) * FwSvgText.OUTLINE_K, Color(str(caption.get("outline_colour", "#0b0a10"))))
	draw_string(font, Vector2(x0, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(str(caption.get("fill", "#ffffff"))))
