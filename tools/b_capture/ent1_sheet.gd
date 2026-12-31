extends Node
## ENT1 capture: the seven doctrine motifs in a row at the wedge icon's size and at 2x, the motif name under each (sheet labels only),
## and one doctrine_wedge carrying "entrench" at the right.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ent1_sheet.tscn -- --out=<dir>`. Writes ent1_sheet.png.

const CELL := Vector2(150.0, 250.0)
const WEDGE_W := 300.0
const ICON_PX := 62.0
const ZOOM := 2.0


class Sheet:
	extends Control

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER)
		var font: Font = ThemeDB.fallback_font
		for i in HqStickerKit.MOTIFS.size():
			var x: float = float(i) * CELL.x
			for z in 2:
				# the wedge icon is W_ICON of the wedge's short side; ICON_PX stands for that icon square, 2x is the magnified copy
				var m: float = ICON_PX * (1.0 if z == 0 else ZOOM)
				var y: float = 16.0 if z == 0 else 16.0 + ICON_PX + 14.0
				var r := Rect2(Vector2(x + (CELL.x - m) * 0.5, y), Vector2(m, m))
				draw_rect(r.grow(4.0), Palette.CRT_AMBER)
				HqStickerKit.motif(self, HqStickerKit.MOTIFS[i], r, Palette.INK, Palette.PAPER)
			draw_string(font, Vector2(x, CELL.y - 14.0), HqStickerKit.MOTIFS[i], HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 20, Palette.INK)
		var cx: float = float(HqStickerKit.MOTIFS.size()) * CELL.x
		HqStickerKit.doctrine_wedge(self, Vector2(cx + WEDGE_W * 0.5, CELL.y + 20.0), 90.0, 220.0, 0.0, 60.0, "b_cell_doctrine_entrench",
			Palette.CRT_AMBER)


func _ready() -> void:
	var out_dir: String = "user://ent1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred(out_dir)


func _run(out_dir: String) -> void:
	var sheet := Sheet.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CELL.x) * HqStickerKit.MOTIFS.size() + int(WEDGE_W), int(CELL.y))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	sheet.size = Vector2(vp.size)
	vp.add_child(sheet)
	for i in 6:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(out_dir.path_join("ent1_sheet.png"))
	print("ent1: sheet done")
	get_tree().quit(0)
