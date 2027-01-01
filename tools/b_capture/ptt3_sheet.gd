extends Node
## PTT3 capture: row one of the review sheet, the ten talent-tag pictograms and the neutral one at the inner ring's size, each on a die-cut
## sticker (the wheel's black edge) on sticker paper, a magnified copy under it, the tag name under that (sheet labels only).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ptt3_sheet.tscn -- --out=<dir>`. Writes ptt3_row1.png.

const CELL := Vector2(150.0, 250.0)
const ICON_PX := 62.0
const ZOOM := 2.0


class Row:
	extends Control
	var keys: Array[String] = []
	var names: Array[String] = []

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER)
		var font: Font = ThemeDB.fallback_font
		for i in keys.size():
			var x: float = float(i) * CELL.x
			for z in 2:
				var s: float = ICON_PX * (1.0 if z == 0 else ZOOM)
				var y: float = 16.0 if z == 0 else 16.0 + ICON_PX + 14.0
				var r := Rect2(Vector2(x + (CELL.x - s) * 0.5, y), Vector2(s, s))
				var face: Rect2 = HqStickerKit.plate(self, r, Palette.CRT_AMBER)
				var m: float = s * HqStickerKit.W_ICON
				HqStickerKit.motif(self, keys[i], Rect2(r.get_center() - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.INK, Palette.PAPER)
			draw_string(font, Vector2(x, CELL.y - 14.0), names[i], HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 20, Palette.INK)


func _ready() -> void:
	var out_dir: String = "user://ptt3"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _run(out_dir: String) -> void:
	var row := Row.new()
	for t in TalentPictograms.TAGS:
		row.keys.append(TalentPictograms.key_of(t))
		row.names.append(t)
	row.keys.append(TalentPictograms.NEUTRAL)
	row.names.append("(no tag)")
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CELL.x) * row.keys.size(), int(CELL.y))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	row.size = Vector2(vp.size)
	vp.add_child(row)
	for i in 6:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(out_dir.path_join("ptt3_row1.png"))
	print("ptt3: row done")
	get_tree().quit(0)
