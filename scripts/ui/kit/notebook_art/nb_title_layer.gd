class_name NbTitleLayer
extends Control
## NB1: one drawing layer of a GraffitiTitle (dark outer ring, white ring, gradient fill), so the
## fill alone carries the gradient shader. Internal: GraffitiTitle owns three of these.

enum Mode { OUTER, WHITE, FILL }

var _title: GraffitiTitle
var _mode: Mode = Mode.OUTER


func _init(p_title: GraffitiTitle, p_mode: Mode) -> void:
	_title = p_title
	_mode = p_mode
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _mode == Mode.FILL:
		var mat := ShaderMaterial.new()
		mat.shader = GraffitiTitle.FILL_SHADER
		mat.set_shader_parameter(&"top_color", GraffitiTitle.COLOR_TOP)
		mat.set_shader_parameter(&"bottom_color", GraffitiTitle.COLOR_BOTTOM)
		material = mat
	resized.connect(queue_redraw)


func _draw() -> void:
	if _title == null or _title.text == "":
		return
	var f := GraffitiTitle.face()
	var fs: int = _title.font_size
	var rings := _title.ring_px()
	var org := _title.origin()
	var grow: float = 0.0
	var col: Color = NbPalette.H_FFFFFF
	match _mode:
		Mode.OUTER:
			grow = rings.x + rings.y
			col = GraffitiTitle.OUTLINE_DARK
		Mode.WHITE:
			grow = rings.x
			col = GraffitiTitle.OUTLINE_WHITE
		Mode.FILL:
			var by := _title.body_y()
			(material as ShaderMaterial).set_shader_parameter(&"y_top", by.x)
			(material as ShaderMaterial).set_shader_parameter(&"y_bottom", by.y)
	if grow > 0.0:
		draw_string_outline(f, org, _title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(ceilf(grow * 2.0)), col)
	draw_string(f, org, _title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if _mode == Mode.OUTER:  # NB1b: the drips are the outline's colour (the dark ring), thin, not ringed
		for d in _title.drips():
			_draw_drip(_title.drip_origin(d), float(d[1]), 0.0, col)


func _draw_drip(o: Vector2, length: float, grow: float, col: Color) -> void:
	var w: float = float(_title.font_size) * GraffitiTitle.DRIP_W_K
	var r: float = w * GraffitiTitle.DRIP_TIP_K
	var top_w: float = w + grow * 2.0
	var mid_w: float = w * 0.55 + grow * 2.0
	var tip_c := Vector2(o.x, o.y + length)
	# a tapered stem (wide at the letter, thin through the middle) then a raindrop tip
	var pts := PackedVector2Array([
		Vector2(o.x - top_w * 0.5, o.y - grow),
		Vector2(o.x + top_w * 0.5, o.y - grow),
		Vector2(o.x + mid_w * 0.5, o.y + length * 0.55),
		Vector2(tip_c.x + mid_w * 0.5, tip_c.y),
		Vector2(tip_c.x - mid_w * 0.5, tip_c.y),
		Vector2(o.x - mid_w * 0.5, o.y + length * 0.55),
	])
	draw_colored_polygon(pts, col)
	draw_circle(tip_c, r + grow, col)
