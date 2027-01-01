class_name FwNf44Text
extends Control
## NF44P: a block of text in kit px, drawn SS times larger and scaled back so the glyphs stay sharp under the frame scale (as FwBossDoc does). It wraps
## to `width` (kit px) and can shrink its size until the block fits `max_h`, so a line never overflows its sticker. A painter: it changes no state.

const SS: int = 4
const SHRINK_STEP: float = 0.5

var text: String = ""
var px: float = 12.0
var para := TextParagraph.new()
var _font: Font = null
var _col: Color = FwKit.WHITE
var _track: float = 0.0


## Lays the text out: `font_name` a file in assets/fonts (no extension), `px0` the wanted size, shrunk (down to `min_px`) until the block is at most `max_h` tall
## (`max_h` <= 0: no limit); `width` the wrap width (<= 0: one line); `reserve` kit px kept free at the end of the last line (for a mark).
func setup(p_text: String, font_name: String, px0: float, min_px: float, p_col: Color, width: float, max_h: float, track: float = 0.0, reserve: float = 0.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	text = p_text
	_col = p_col
	_track = track
	px = px0
	_font = FwNf44.font(font_name, track * SS)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	while true:
		_layout(width, reserve, align)
		if max_h <= 0.0 or height() <= max_h or px <= min_px:
			break
		px = maxf(min_px, px - SHRINK_STEP)
	var w: float = width if width > 0.0 else para.get_size().x / SS
	size = Vector2(w, height())
	scale = Vector2.ONE / float(SS)
	size *= float(SS)
	queue_redraw()


func _layout(width: float, reserve: float, align: int) -> void:
	para.clear()
	para.alignment = align as HorizontalAlignment
	para.width = (width - reserve) * SS if width > 0.0 else -1.0
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	para.add_string(text, _font, px * SS)


## The block's height in kit px.
func height() -> float:
	return para.get_size().y / SS


## The widest line in kit px.
func line_w() -> float:
	var w: float = 0.0
	for i in para.get_line_count():
		w = maxf(w, para.get_line_size(i).x)
	return w / SS


## The end of the last line (kit px, relative to the block's top left): x = its width, y = its baseline.
func last_end() -> Vector2:
	var n: int = para.get_line_count()
	if n == 0:
		return Vector2.ZERO
	var top: float = 0.0
	for i in n - 1:
		top += para.get_line_size(i).y
	var base: float = top + para.get_line_ascent(n - 1)
	return Vector2(para.get_line_size(n - 1).x, base) / SS


func _draw() -> void:
	para.draw(get_canvas_item(), Vector2.ZERO, _col)


## STFX4: the block onto `ci` (the caller's transform holds this node's position and its 1 / SS scale), tinted by `mod`.
func paint(ci: CanvasItem, mod: Color) -> void:
	para.draw(ci.get_canvas_item(), Vector2.ZERO, _col * mod)
