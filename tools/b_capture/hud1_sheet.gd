extends SceneTree
## HUD1: builds one contact sheet from the capture pack's PNGs (headless is fine: images only).
## `godot --headless --path . -s tools/b_capture/hud1_sheet.gd -- --dir=<shots> --out=<sheet.png>`

const NAMES: Array[String] = ["02_class_pick", "03_map", "04_street", "05_fight", "08_reward", "09_mainframe", "10_terminal",
	"13_brief_route", "15_hq_disk_map", "16_hq_recruit", "16_hq_weapons", "16_hq_talents", "17_end"]
const TILE := Vector2i(640, 360)
const COLS := 3


func _init() -> void:
	var dir: String = ""
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.substr(6)
		elif a.begins_with("--out="):
			out = a.substr(6)
	var rows: int = (NAMES.size() + COLS - 1) / COLS
	var sheet := Image.create(COLS * TILE.x, rows * TILE.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color.BLACK)
	for i in NAMES.size():
		var im := Image.load_from_file(dir.path_join(NAMES[i] + ".png"))
		if im == null:
			print("missing ", NAMES[i])
			continue
		im.convert(Image.FORMAT_RGB8)
		im.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, TILE), Vector2i((i % COLS) * TILE.x, (i / COLS) * TILE.y))
	sheet.save_png(out)
	print("sheet ", out)
	quit(0)
