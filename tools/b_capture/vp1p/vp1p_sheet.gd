extends Node
## VP1P capture: every new panel pictogram at row size (1x) and 4x next to its old stand-in, the same in greyscale, and the rows as the
## port draws them (round sticker, icon inside at 0.6 of it, one line). Sheet labels only.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/vp1p/vp1p_sheet.tscn -- --out=<dir>`.
## Writes vp1p_sheet.png.

const ROW_H := 84.0
const ICON_PX := 20.0
const BENCH_FIELD := Palette.CELL_ACID
const BOSS_FIELD := Palette.NEON_VIOLET
## key -> [old stand-in talent tag, field, row line]
const ITEMS: Array = [
	["pnl_sapper", "BOMBARD", "bench", "SAPPER  Blast 2"],
	["pnl_hacker", "SLOW", "bench", "HACKER  Slow 1"],
	["pnl_gunner", "DAMAGE", "bench", "GUNNER  Hit 3"],
	["pnl_fixer", "BLOCK", "bench", "FIXER  Mend 2"],
	["pnl_held", "KIT", "boss", "Hold 3 of 6"],
	["pnl_barrier", "BLOCK", "boss", "Barriers"],
	["pnl_quarantine", "SLOW", "boss", "Quarantine: 2, 5"],
	["pnl_sealed", "BLOCK", "boss", "Sealed: wedge 4"],
	["pnl_wiped", "SHRED", "boss", "Wiped: 3"],
	["pnl_endturn", "", "boss", "Only move: END TURN"],
]
const COLS := ["key", "new 1x", "new 4x", "old 1x", "old 4x", "new grey 1x", "new grey 4x", "row (port)"]
const COL_X: Array = [6.0, 150.0, 200.0, 300.0, 350.0, 450.0, 520.0, 620.0]


class Sheet:
	extends Control

	func _icon(key: String, old_tag: String, c: Vector2, outer: float, field: Color, new: bool) -> void:
		draw_circle(c, outer * 0.5, Palette.INK)
		draw_circle(c, outer * 0.5 - 1.5, field)
		var r := Rect2(c, Vector2.ZERO).grow(outer * 0.3)
		if new:
			PanelPictograms.draw(self, key, r, TalentStickerKit.icon_ink(field), field)
		else:
			TalentStickerKit.icon(self, TalentPictograms.key_of(old_tag), r, field)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER)
		var font: Font = ThemeDB.fallback_font
		for ci in COLS.size():
			draw_string(font, Vector2(COL_X[ci], 16.0), COLS[ci], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.INK)
		for i in ITEMS.size():
			var it: Array = ITEMS[i]
			var y: float = 24.0 + float(i) * ROW_H
			var field: Color = BENCH_FIELD if it[2] == "bench" else BOSS_FIELD
			draw_string(font, Vector2(COL_X[0], y + 44.0), String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.INK)
			_icon(it[0], it[1], Vector2(COL_X[1] + 10.0, y + 42.0), ICON_PX, field, true)
			_icon(it[0], it[1], Vector2(COL_X[2] + 40.0, y + 42.0), ICON_PX * 4.0, field, true)
			_icon(it[0], it[1], Vector2(COL_X[3] + 10.0, y + 42.0), ICON_PX, field, false)
			_icon(it[0], it[1], Vector2(COL_X[4] + 40.0, y + 42.0), ICON_PX * 4.0, field, false)
			# the row as the port draws it, on the dark panel
			draw_rect(Rect2(COL_X[7] - 6.0, y + 24.0, 260.0, 36.0), Palette.INK.lightened(0.08))
			_icon(it[0], it[1], Vector2(COL_X[7] + 10.0, y + 42.0), ICON_PX, field, true)
			draw_string(font, Vector2(COL_X[7] + 26.0, y + 47.0), String(it[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.TEXT_HI)


func _ready() -> void:
	var out_dir: String = "user://vp1p"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _run(out_dir: String) -> void:
	var sh := Sheet.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(900, int(24.0 + ROW_H * float(ITEMS.size()) + 8.0))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	sh.size = Vector2(vp.size)
	vp.add_child(sh)
	for i in 6:
		await get_tree().process_frame
	var img: Image = vp.get_texture().get_image()
	# the greyscale columns: a luminance copy of the new-icon cells, pasted into the two grey columns
	img.convert(Image.FORMAT_RGBA8)
	var grey: Image = img.duplicate()
	grey.convert(Image.FORMAT_L8)
	grey.convert(Image.FORMAT_RGBA8)
	for i in ITEMS.size():
		var y: int = int(24.0 + float(i) * ROW_H)
		img.blit_rect(grey, Rect2i(int(COL_X[1]) - 2, y, 44, int(ROW_H) - 4), Vector2i(int(COL_X[5]) - 2, y))
		img.blit_rect(grey, Rect2i(int(COL_X[2]), y, 90, int(ROW_H) - 4), Vector2i(int(COL_X[6]), y))
	img.save_png(out_dir.path_join("vp1p_sheet.png"))
	print("vp1p: sheet done")
	get_tree().quit(0)
