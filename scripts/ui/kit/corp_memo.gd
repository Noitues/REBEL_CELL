class_name CorpMemo
extends Control
## A memo of the corporation that somebody stole: its paper with letterhead and stamp (`CorpPaperPanel`), a little askew and taped at the top; on it a head
## line, a routing line and the words (`body`). English only. View only.

const TILT_DEG := -1.6
const PAD := Vector2(26, 18)
const TITLE_PX := 20
const META_PX := 12
const TAPE := Vector2(110, 22)
const STAMP := "CLASSIFIED"
const ROUTING := "TO: ALL TIER LEADS    FROM: %s"

var head_word := "INTERNAL MEMO"
var corp_name := ""
var body := VBoxContainer.new()
var _margins := MarginContainer.new()


## A memo of `p_corp` (its display name) in its colour.
func _init(p_corp: String, p_colour: Color) -> void:
	name = "CorpMemo"
	corp_name = p_corp.to_upper()
	rotation_degrees = TILT_DEG
	var sheet := CorpPaperPanel.new()
	sheet.name = "Paper"
	sheet.corp_name = corp_name
	sheet.corp_color = p_colour
	sheet.stamp = STAMP
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margins.add_theme_constant_override(&"margin_left", int(PAD.x))
	_margins.add_theme_constant_override(&"margin_right", int(PAD.x))
	_margins.add_theme_constant_override(&"margin_top", roundi(CorpPaperPanel.LETTERHEAD_H + (TITLE_PX + META_PX) * 1.7 + PAD.y))
	_margins.add_theme_constant_override(&"margin_bottom", roundi(CorpPaperPanel.STAMP_SLOT.y + PAD.y))
	add_child(_margins)
	_margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margins.minimum_size_changed.connect(update_minimum_size)
	body.name = "MemoBody"
	_margins.add_child(body)
	var head := Control.new()
	head.name = "MemoHead"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.draw.connect(_draw_head.bind(head))
	add_child(head)
	head.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func _get_minimum_size() -> Vector2:
	return _margins.get_combined_minimum_size()


func _draw_head(on: Control) -> void:
	on.draw_rect(Rect2(Vector2((size.x - TAPE.x) * 0.5, -TAPE.y * 0.45), TAPE), Palette.NOTE_TAPE)
	var bold := Palette.paper_bold()
	var y := CorpPaperPanel.LETTERHEAD_H + 6.0 + bold.get_ascent(TITLE_PX)
	on.draw_string(bold, Vector2(PAD.x, y), head_word, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_PX, Palette.PAPER_TYPE_INK)
	var small := Palette.paper()
	y += bold.get_descent(TITLE_PX) + small.get_ascent(META_PX) + 4.0
	on.draw_string(small, Vector2(PAD.x, y), ROUTING % corp_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD.x * 2.0, META_PX, Palette.TEXT_LO)
