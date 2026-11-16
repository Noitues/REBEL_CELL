class_name BRaidWorkOrder
extends Control
## The intercepted corp work order (S8c placeholder; art seam `WorkOrder`, set 7 / 8 corner card): the incoming waves
## as pictures, not sentences (PORT_SPEC 7.3): one row per round, per route letter one glyph per unit kind with its
## count; the round now is marked, rounds done are struck. Header: Heat mark, target, routes. Read only.

## Rows: [{round, lanes: {lane: {kind: n}}}] from the raid's waves (`rows_of`).
var rows: Array = []
var round_now: int = 1
var heat: int = 0
var target: String = ""
var k: RaidContent = null
## The raid look (RaidWorkOrderLook, a child) draws the order: skip the placeholder.
var look_on: bool = false

const ROW_H := 30.0
const HEAD_H := 44.0


## The waves of raid state `s` as picture rows: the units that will come (cut ones left out), counted per lane and kind
## (kinds in content id order).
static func rows_of(s: BRaidState) -> Array:
	var out: Array = []
	var waves: Array = s.d.get("waves", [])
	for i in waves.size():
		var lanes: Dictionary = {}
		for u in waves[i]:
			if bool(u.get("cut", false)):
				continue
			var ln: int = int(u.get("lane", 1))
			if not lanes.has(ln):
				lanes[ln] = {}
			var kd: String = String(u["k"])
			lanes[ln][kd] = int(lanes[ln].get(kd, 0)) + 1
		out.append({"round": i + 1, "lanes": lanes})
	return out


## The number of units the order shows (every round, every lane).
static func unit_count(rows_: Array) -> int:
	var n: int = 0
	for r in rows_:
		for ln in r["lanes"]:
			for kd in r["lanes"][ln]:
				n += int(r["lanes"][ln][kd])
	return n


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if look_on:
		return
	var font: Font = get_theme_default_font()
	var fs: int = UiTheme.font_px(UiTheme.CAPTION)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.NOTE_PAPER)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK, false, 1.0)
	draw_string(font, Vector2(8, 16), tr("WORK ORDER"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)
	draw_string(font, Vector2(8, 34), tr("HEAT %d  >  %s") % [heat, target], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.HARM_INK)
	var y: float = HEAD_H
	for r in rows:
		var n: int = int(r["round"])
		if n == round_now:
			draw_rect(Rect2(2, y, size.x - 4, ROW_H - 2), Color(Palette.NOTE_YELLOW, 0.8))
		draw_string(font, Vector2(8, y + ROW_H * 0.65), "R%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)
		var x: float = 40.0
		var lanes: Array = (r["lanes"] as Dictionary).keys()
		IdSort.sort_ids(lanes)
		for ln in lanes:
			draw_string(font, Vector2(x, y + ROW_H * 0.65), char(64 + int(ln)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.HARM_INK)
			x += 14.0
			var kinds: Array = (r["lanes"][ln] as Dictionary).keys()
			IdSort.sort_ids(kinds)
			for kd in kinds:
				var col: Color = BRaidLook.unit_color(k, String(kd)) if k != null else Palette.HARM
				draw_circle(Vector2(x + 9, y + ROW_H * 0.45), 9.0, col)
				draw_string(font, Vector2(x + 4, y + ROW_H * 0.45 + fs * 0.35), String(kd), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)
				draw_string(font, Vector2(x + 20, y + ROW_H * 0.65), "%d" % int(r["lanes"][ln][kd]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)
				x += 40.0
			x += 6.0
		if n < round_now:
			draw_line(Vector2(4, y + ROW_H * 0.5), Vector2(size.x - 4, y + ROW_H * 0.5), Color(Palette.INK, 0.6), 1.5)
		y += ROW_H


## The height the order needs for its rows.
func needed_height() -> float:
	return HEAD_H + ROW_H * rows.size() + 6.0
