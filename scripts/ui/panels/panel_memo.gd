class_name PanelMemo
extends Control
## The corporation's paper about its boss, taped into the notebook: the letterhead, then one line for each thing the boss can do. What it has
## lost for good is barred over. The sheet is the game's corp paper (CorpPaperPanel), the tape and the bars are drawn here.

const HEAD_H := 36.0
const PAD := 16.0
const COUNT_AT := 56.0
const FIRST := 80.0
const LINE := 23.0
const PX := 15
## How far a bar reaches past its line, to the sides and in all upwards.
const BAR := Vector2(5, 5)
const TILT := 0.8

var powers: Array[Dictionary] = []
var _top := Control.new()


func _init(corp: Dictionary, p_powers: Array[Dictionary], r: Rect2) -> void:
	name = "Memo"
	powers = p_powers
	position = r.position
	size = r.size
	pivot_offset = r.size * 0.5
	rotation_degrees = TILT
	mouse_filter = MOUSE_FILTER_IGNORE
	var sheet := CorpPaperPanel.new()
	sheet.corp_name = String(corp.get("name", "")).to_upper()
	sheet.letterhead_name = String(corp.get("letterhead", "")).to_upper()
	sheet.corp_color = corp.get("color", Palette.INK)
	sheet.stamp = ""
	sheet.clip = false
	sheet.text_k = 1.0
	sheet.head_h = HEAD_H
	sheet.size = r.size
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(sheet)
	_top.size = r.size
	_top.mouse_filter = MOUSE_FILTER_IGNORE
	_top.draw.connect(_print)
	add_child(_top)


## Where line `i` stands, on this control.
func line_rect(i: int) -> Rect2:
	return Rect2(PAD, FIRST + i * _step() - PX, size.x - PAD * 2.0, PX + BAR.y)


## The lines draw together when there are more than the sheet holds.
func _step() -> float:
	return minf(LINE, (size.y - FIRST - 6.0) / maxi(1, powers.size() - 1))


func _print() -> void:
	var f := CorpPaperPanel.courier()
	var lost := powers.filter(func(q: Dictionary) -> bool: return q["gone"]).size()
	PanelKit.say(_top, "Their boss has lost %d of %d" % [lost, powers.size()], Vector2(PAD, COUNT_AT), PX, Palette.INK, 0.0, f)
	for i in powers.size():
		var q := powers[i]
		var at := Vector2(PAD, FIRST + i * _step())
		var words := CorpPaperPanel.ellipsize(f, "%s: %s" % [String(q["name"]).to_upper(), PanelKit.first_line(String(q["says"]))], PX, size.x - PAD * 2.0)
		PanelKit.say(_top, words, at, PX, Palette.INK, 0.0, f)
		if q["gone"]:
			var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
			_top.draw_rect(Rect2(at - Vector2(BAR.x, PX * 0.86), Vector2(w + BAR.x * 2.0, PX + BAR.y)), Palette.INK)
	NotebookKit.tape(_top, Vector2(8, 4), -38.0)
	NotebookKit.tape(_top, Vector2(size.x - 8, 4), 36.0)
