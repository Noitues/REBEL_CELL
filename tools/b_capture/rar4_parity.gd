extends Node
## RAR4 parity: the game's halo (RarityHaloLayer on the kit paper) for each of the kit's 32 goldens (8 cards x 4 tiers) against the golden,
## compared outside the sticker's box (the halo's visible part; the sticker covers the rest). Writes the sheet (golden | mine) and the numbers.
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rar4_parity.tscn -- --gold=<dir> --out=<dir>`.

const BOX := Vector2(148, 108)
const TIERS: Array = ["uncommon", "rare", "epic", "unique"]
const CARDS: Array = ["ACIDRAIN", "FIRESTORM", "BULWARK", "TIMEBOMB", "TOXIN", "ANCHOR", "AEGIS", "PROBE"]
## A pixel counts as matching when every channel is within this many 0..255 steps (kit goldens are exact to +-1).
const TOL := 4

var gold_dir: String = ""
var out_dir: String = "user://rar4_parity"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gold="):
			gold_dir = a.substr(7)
		elif a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _render(id: String, tier: String, paper: Color) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(276, 236)
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sv)
	var bg := ColorRect.new()
	bg.color = paper
	bg.size = Vector2(276, 236)
	sv.add_child(bg)
	var host := Control.new()
	host.size = Vector2(276, 236)
	sv.add_child(host)
	var layer: RarityHaloLayer = RarityHaloLayer.new().setup(tier, id, BOX)
	host.add_child(layer)
	await _frames(4)
	var img: Image = sv.get_texture().get_image()
	sv.queue_free()
	return img


func _run() -> void:
	var lines: PackedStringArray = []
	var sheet := Image.create(4 * 276 * 2, 8 * 236, false, Image.FORMAT_RGB8)
	var tot_abs: float = 0.0
	var tot_in: int = 0
	var tot_n: int = 0
	for ci in CARDS.size():
		for ti in TIERS.size():
			var g: Image = Image.load_from_file(gold_dir.path_join("%s_%s.png" % [CARDS[ci], TIERS[ti]]))
			g.convert(Image.FORMAT_RGB8)
			var paper: Color = g.get_pixel(0, 0)
			var m: Image = await _render(CARDS[ci], TIERS[ti], paper)
			m.convert(Image.FORMAT_RGB8)
			var sabs: float = 0.0
			var inside: int = 0
			var n: int = 0
			for y in 236:
				for x in 276:
					if absf(float(x) + 0.5 - 138.0) < BOX.x * 0.5 and absf(float(y) + 0.5 - 118.0) < BOX.y * 0.5:
						continue
					var a: Color = g.get_pixel(x, y)
					var b: Color = m.get_pixel(x, y)
					var d: float = maxf(absf(a.r8 - b.r8), maxf(absf(a.g8 - b.g8), absf(a.b8 - b.b8)))
					sabs += (absf(a.r8 - b.r8) + absf(a.g8 - b.g8) + absf(a.b8 - b.b8)) / 3.0
					if d <= TOL:
						inside += 1
					n += 1
			lines.append("%s %s: mean abs diff %.3f/255, %.2f%% of px within %d" % [CARDS[ci], TIERS[ti], sabs / float(n), 100.0 * float(inside) / float(n), TOL])
			tot_abs += sabs
			tot_in += inside
			tot_n += n
			sheet.blit_rect(g, Rect2i(0, 0, 276, 236), Vector2i((ti * 2) * 276, ci * 236))
			sheet.blit_rect(m, Rect2i(0, 0, 276, 236), Vector2i((ti * 2 + 1) * 276, ci * 236))
	lines.append("TOTAL mean abs diff %.3f/255, %.2f%% within %d over %d px outside the sticker box (32 goldens)" % [tot_abs / float(tot_n), 100.0 * float(tot_in) / float(tot_n), TOL, tot_n])
	sheet.save_png(out_dir.path_join("parity_sheet.png"))
	var f: FileAccess = FileAccess.open(out_dir.path_join("parity.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	for l in lines:
		print("rar4_parity: ", l)
	get_tree().quit()
