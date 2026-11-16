class_name BEndLog
extends Control
## Campaign B end screen (D1 v2 "sample log"): the corp's typed log of the identified operatives on a sheet of report
## paper: each operative of the crew at the end with its class and level ("ON FILE"), then each operative lost, struck
## through in ink and marked LOST in red. Look only: `rows` are what the screen hands it.

var look: BEndLook = BEndLook.shared()
var heading: String = ""
## {name, sub, status, lost (bool)}, in the order the screen gives.
var rows: Array[Dictionary] = []


func _init(p_heading: String = "") -> void:
	heading = p_heading
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if look == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	PaperLie.draw_contact_shadow(self, r, look.board.y)
	draw_rect(r, Palette.END_REPORT)
	draw_rect(r, look.ink_soft, false, 1.0)
	var pad := float(UiTheme.SP_M)
	var bold := EndFaces.typed_bold()
	var typed := EndFaces.typed()
	var hs := UiTheme.font_px(UiTheme.BODY)
	var fs := UiTheme.font_px(UiTheme.CAPTION)
	var y := pad + bold.get_ascent(hs)
	var w := size.x - pad * 2.0
	HighContrast.draw_text(self, bold, Vector2(pad, y), heading, HORIZONTAL_ALIGNMENT_LEFT, w, hs, look.ink)
	y += UiTheme.SP_XS * 1.5
	draw_line(Vector2(pad, y), Vector2(size.x - pad, y), look.ink, 1.0)
	y += look.log_row_h * 0.25
	var status_w := w * 0.32
	for row in rows:
		y += look.log_row_h
		if y > size.y - UiTheme.SP_XS:
			break
		var lost: bool = bool(row.get("lost", false))
		var name_text := "%s   %s" % [String(row.get("name", "")), String(row.get("sub", ""))]
		HighContrast.draw_text(self, bold, Vector2(pad, y), name_text, HORIZONTAL_ALIGNMENT_LEFT, w - status_w, fs, look.ink)
		HighContrast.draw_text(self, typed, Vector2(pad + w - status_w, y), String(row.get("status", "")), HORIZONTAL_ALIGNMENT_LEFT,
			status_w, fs, look.red if lost else look.ink)
		if lost:
			var nw := minf(bold.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, w - status_w)
			var sy := y - bold.get_ascent(fs) * 0.35
			draw_line(Vector2(pad, sy), Vector2(pad + nw, sy), look.ink, 1.5)
