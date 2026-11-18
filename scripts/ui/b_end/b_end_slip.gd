class_name BEndSlip
extends Control
## Campaign B end screen (D1 v2 "routing slip"): the corp's circulation slip clipped to the folder, its departments
## ticked with the readers' initials in ballpoint (won: two read it and the file goes on; lost: all of them, the file
## is closed) and the ACTION line. Look only: the screen hands it the words and how many are ticked.

## Critic end r1: the initials column (a share of the slip's width) and the least px a long department shrinks to.
const INITIALS_AT := 0.72
const MIN_PX := 8

var look: BEndLook = BEndLook.shared()
var heading: String = ""
var departments: PackedStringArray = PackedStringArray()
var ticked: int = 0
var action_caption: String = ""
var action: String = ""


func _init(p_heading: String = "", p_departments: PackedStringArray = PackedStringArray(), p_ticked: int = 0,
		p_caption: String = "", p_action: String = "") -> void:
	heading = p_heading
	departments = p_departments
	ticked = p_ticked
	action_caption = p_caption
	action = p_action
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if look == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	PaperLie.draw_contact_shadow(self, r, look.board.y)
	draw_rect(r, look.slip_stock)
	var pad := float(UiTheme.SP_S)
	var bold := EndFaces.typed_bold()
	var typed := EndFaces.typed()
	var hand := EndFaces.ballpoint()
	var fs := UiTheme.font_px(UiTheme.CAPTION)
	var hs := UiTheme.font_px(UiTheme.BODY)
	var head_h := bold.get_height(fs) + pad
	draw_rect(Rect2(0, 0, size.x, head_h), look.slip_head)
	HighContrast.draw_text(self, bold, Vector2(pad, pad * 0.5 + bold.get_ascent(fs)), heading, HORIZONTAL_ALIGNMENT_LEFT, size.x - pad * 2.0, fs, look.ink)
	var n := departments.size()
	var row_h := (size.y - head_h - bold.get_height(fs) * 2.0) / float(maxi(1, n))
	var box := bold.get_ascent(fs)
	for i in n:
		var y := head_h + row_h * (float(i) + 0.75)
		var b := Rect2(pad, y - box, box, box)
		draw_rect(b, look.ink, false, 1.0)
		var line_x := pad + box + UiTheme.SP_XS
		# critic end r1: a long department shrinks to its column (it ends before the initials) instead of clipping
		var room: float = size.x * INITIALS_AT - line_x - UiTheme.SP_XS
		var w: float = typed.get_string_size(departments[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var dfs: int = maxi(MIN_PX, floori(fs * room / w)) if w > room else fs
		HighContrast.draw_text(self, typed, Vector2(line_x, y), departments[i], HORIZONTAL_ALIGNMENT_LEFT, room, dfs, look.ink)
		draw_line(Vector2(size.x * 0.66, y + 2.0), Vector2(size.x - pad, y + 2.0), look.ink_soft, 1.0)
		if i < ticked:
			draw_polyline(PackedVector2Array([b.position + Vector2(box * 0.15, box * 0.5), b.position + Vector2(box * 0.45, box * 0.9),
				b.position + Vector2(box * 1.1, -box * 0.1)]), Palette.END_BALLPOINT, 2.0, true)
			if i < look.slip_initials.size():
				HighContrast.draw_text(self, hand, Vector2(size.x * INITIALS_AT, y), look.slip_initials[i], HORIZONTAL_ALIGNMENT_LEFT,
					size.x * 0.3, hs, Palette.END_BALLPOINT)
	var ay := size.y - pad
	HighContrast.draw_text(self, bold, Vector2(pad, ay), action_caption, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.4, fs, look.ink)
	HighContrast.draw_text(self, hand, Vector2(pad + bold.get_string_size(action_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + UiTheme.SP_XS, ay),
		action, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.6, hs, Palette.END_BALLPOINT)
