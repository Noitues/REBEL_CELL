class_name FwGuideOverlay
extends Control
## FWB36 (engine v25): the guided first fight's coach. One short sticker (the current line, in the kit's plate look; a press goes on to the next line
## of the moment) and a grease-pen arrow from the sticker to what the line is about. A refused move during a forced step does nothing but
## pulse the arrow (a heavier red stroke until the next change; no timed motion). A SKIP button leaves the fight. View only: it shows what the
## screen hands it (Call Down) and says only that SKIP was pressed (Signal Up).

signal skip_pressed

const STICKER_LEFT := Rect2(40, 366, 520, 140)   ## FWB42: moved down 76 px, under SKIP
const STICKER_RIGHT := Rect2(1380, 250, 500, 140)
const STICKER_CARD := Rect2(40, 740, 600, 84)
const STICKER_SEND := Rect2(1370, 790, 520, 84)
const SKIP_RECT := Rect2(48, 300, 200, 46)   ## FWB42: moved down 104 px, under the new header's tape
const LINE_FS: int = 24
const SKIP_FS: int = 18
const NEXT_MARK: String = "  >>"
const STROKE_PX: float = 6.0
const PULSE_PX: float = 11.0
const HEAD_LEN: float = 34.0
const HEAD_DEG: float = 28.0
const STOP_SHORT: float = 22.0
const BOW: float = 0.12
const SHAFT_POINTS: int = 20
const BORDER_PX: int = 4
const WOBBLE_PX: float = 2.5

var sticker: Button = null
var skip_button: Button = null
## The line shown now, where the arrow points (frame px) and where the sticker sits.
var line: String = ""
var more: bool = false
var tip: Vector2 = Vector2.ZERO
var from_rect: Rect2 = STICKER_LEFT
var pulsing: bool = false
var _seq: Array[Dictionary] = []
var _idx: int = 0
var _key: String = ""
var _ink: Color = Palette.NO_TINT
var _bad: Color = Palette.NO_TINT


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	_ink = Color(String(wv["you"]))
	_bad = Color(String(wv["bad"]))
	var paper := Color(String(wv["paper"]))
	var plate := Color(String(wv["plate"]))
	sticker = Button.new()
	sticker.name = "Sticker"
	sticker.focus_mode = Control.FOCUS_NONE
	sticker.add_theme_font_override("font", FwKit.font_for("IBM Plex Mono", 700))
	sticker.add_theme_font_size_override("font_size", LINE_FS)
	sticker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = plate
		sb.border_color = _ink
		sb.set_border_width_all(BORDER_PX)
		sb.set_content_margin_all(12)
		sticker.add_theme_stylebox_override(st, sb)
	for col: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		sticker.add_theme_color_override(col, paper)
	sticker.pressed.connect(_on_sticker)
	add_child(sticker)
	skip_button = Button.new()
	skip_button.name = "Skip"
	skip_button.text = TextDb.mark("SKIP GUIDE")
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.position = SKIP_RECT.position
	skip_button.size = SKIP_RECT.size
	skip_button.add_theme_font_override("font", FwKit.font_for("IBM Plex Mono", 700))
	skip_button.add_theme_font_size_override("font_size", SKIP_FS)
	skip_button.pressed.connect(func() -> void: skip_pressed.emit())
	add_child(skip_button)
	hide_all()


## Hides the sticker, the arrow and SKIP (the fight is over, or it is not guided).
func hide_all() -> void:
	line = ""
	_seq.clear()
	_key = ""
	if sticker != null:
		sticker.visible = false
		skip_button.visible = false
	queue_redraw()


## Call Down: shows the moment. `seq` = FwGuideModel.lines; `key` = FwGuideModel.key (a new key starts at the first line); `tip_for` = Callable(at) -> frame point.
func show_moment(seq: Array[Dictionary], key: String, tip_for: Callable) -> void:
	if seq.is_empty():
		hide_all()
		return
	if key != _key:
		_key = key
		_idx = 0
		pulsing = false
	_seq = seq
	_idx = mini(_idx, seq.size() - 1)
	_apply(tip_for)
	_tip_for = tip_for


var _tip_for: Callable = Callable()


func _apply(tip_for: Callable) -> void:
	var row: Dictionary = _seq[_idx]
	var at: String = String(row["at"])
	line = TextDb.ui(String(row["line"]), String(row["line"]))
	more = _idx < _seq.size() - 1
	tip = tip_for.call(at)
	from_rect = _rect_for(at)
	sticker.text = line + (NEXT_MARK if more else "")
	sticker.position = from_rect.position
	sticker.size = from_rect.size
	sticker.visible = true
	skip_button.visible = true
	queue_redraw()


## The sticker's room for target `at`: near the hand for a card, over the SEND IT button for the send, under the legend for the forecast, left of the wheel for the rest.
static func _rect_for(at: String) -> Rect2:
	if at == "card":
		return STICKER_CARD
	if at == "send":
		return STICKER_SEND
	if at == "forecast":
		return STICKER_RIGHT
	return STICKER_LEFT


## A press on the sticker goes on to the next line of the moment (the last one stays).
func _on_sticker() -> void:
	if _idx < _seq.size() - 1:
		_idx += 1
		pulsing = false
		_apply(_tip_for)


## A refused move: the arrow pulses (heavier, red) until the moment changes.
func pulse() -> void:
	pulsing = true
	queue_redraw()


## The arrow's start: the sticker's edge point facing the tip.
func start_point() -> Vector2:
	var c: Vector2 = from_rect.get_center()
	var d: Vector2 = tip - c
	if d == Vector2.ZERO:
		return c
	var half: Vector2 = from_rect.size * 0.5
	var k: float = minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	return c + d * k


## The shaft's points: a bowed stroke from the sticker to just short of the tip, with a seeded wobble (the wax is not a ruler).
func shaft() -> PackedVector2Array:
	var a: Vector2 = start_point()
	var d: Vector2 = tip - a
	var len: float = d.length()
	var pts := PackedVector2Array()
	if len < STOP_SHORT * 2.0:
		return pts
	var b: Vector2 = a + d * ((len - STOP_SHORT) / len)
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	for k in SHAFT_POINTS + 1:
		var t: float = float(k) / SHAFT_POINTS
		var bow: float = sin(t * PI) * len * BOW
		var wob: float = sin(t * 17.0 + len) * WOBBLE_PX
		pts.append(a.lerp(b, t) + n * (bow + wob))
	return pts


func _draw() -> void:
	if line == "":
		return
	var pts: PackedVector2Array = shaft()
	if pts.size() < 2:
		return
	var col: Color = _bad if pulsing else _ink
	var w: float = PULSE_PX if pulsing else STROKE_PX
	draw_polyline(pts, col, w, true)
	var end: Vector2 = pts[pts.size() - 1]
	var back: Vector2 = (pts[pts.size() - 2] - end).normalized()
	for sgn in [-1.0, 1.0]:
		draw_line(end, end + back.rotated(deg_to_rad(HEAD_DEG) * sgn) * HEAD_LEN, col, w, true)


## Every line of tools/proto_web/export_fourwedge/data/guide.json as a code literal, so the text export puts it in strings.csv (the key is the English);
## the sticker shows it through TextDb.ui. test_fwb36_guide checks this list equals the guide data's lines (a line changed in the export fails there).
static func words() -> PackedStringArray:
	return PackedStringArray([
		TextDb.mark("Play AMP on your ATTACK wedge."),
		TextDb.mark("This is what will happen."),
		TextDb.mark("SEND IT."),
		TextDb.mark("The wheel turned. Under a needle, a wedge acts twice."),
		TextDb.mark("Play AMP on it."),
		TextDb.mark("At 0 it is yours."),
		TextDb.mark("This is what the corp will do."),
		TextDb.mark("Your DEFEND wedges block."),
		TextDb.mark("Take every wedge."),
	])
