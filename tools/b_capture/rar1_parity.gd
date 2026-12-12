extends Node
## RAR1 parity: the baked NF50 band (RarityBand) on the die-cut body of each of the kit's 32 goldens, compared with the golden inside
## the band's clip mask; writes the sheet (golden | mine per tier) and the numbers. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rar1_parity.tscn -- --out=<dir> --golden=<dir>`.

const GOLD: Array = [["ACIDRAIN", "ATTACK"], ["FIRESTORM", "ATTACK"], ["BULWARK", "BLOCK"], ["TIMEBOMB", "DELAY"],
	["TOXIN", "CHAIN"], ["ANCHOR", "POS"], ["AEGIS", "POWER"], ["PROBE", "DRAW"]]
const TIERS: Array = ["uncommon", "rare", "epic", "unique"]
const BOX := Vector2(148.0, 108.0)
const TOL := 24.0

var out_dir: String = "user://rar1_parity"
var golden_dir: String = ""


class Plate extends Control:
	var kind: String = ""
	var tier: String = ""
	var bg: Color = Color.WHITE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), bg)
		draw_set_transform(size * 0.5, 0.0, Vector2.ONE)
		var look: DefaceLook = DefaceLook.shared()
		var nb: NotebookLook = NotebookLook.shared()
		var body: Vector2 = BOX * BRewardSticker.BODY_SHARE
		var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(kind), body)
		var k: float = clampf(BOX.x / 180.0, 0.4, 1.0)
		var border: float = look.die_cut_for(look.name_px) * nb.sticker_border_k * k
		DefaceDraw.die_cut(self, shape, look.kind_color(kind), look, border, false, 0.0)
		RarityBand.draw(self, kind, shape, body, k, tier, -(BOX * 0.5 + Vector2.ONE * BRewardSticker.BODY_MARGIN))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--golden="):
			golden_dir = a.substr(9)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	var look: DefaceLook = DefaceLook.shared()
	var sheet: Image = null
	var tot_abs: float = 0.0
	var tot_in: int = 0
	var tot_n: int = 0
	var lines: PackedStringArray = []
	var row: int = 0
	for g in GOLD:
		var col: int = 0
		for tier in TIERS:
			var gold: Image = Image.load_from_file("%s/%s_%s.png" % [golden_dir, g[0], tier])
			gold.convert(Image.FORMAT_RGBA8)
			var vp := SubViewport.new()
			vp.size = gold.get_size()
			vp.transparent_bg = false
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var pl := Plate.new()
			pl.kind = g[1]
			pl.tier = tier
			pl.bg = gold.get_pixel(0, 0)
			pl.size = Vector2(vp.size)
			vp.add_child(pl)
			add_child(vp)
			await get_tree().process_frame
			await get_tree().process_frame
			var mine: Image = vp.get_texture().get_image()
			mine.convert(Image.FORMAT_RGBA8)
			vp.queue_free()
			# the band's clip mask, in golden pixels (centre of the golden = centre of the box)
			var body: Vector2 = BOX * BRewardSticker.BODY_SHARE
			var k: float = clampf(BOX.x / 180.0, 0.4, 1.0)
			var shape: PackedVector2Array = DefaceDraw.silhouette(look.kind_shape(g[1]), body)
			var mask: PackedByteArray = RarityBand.band_mask(shape, body, k, RarityBand.outline_px(k))
			var mw: int = int(ceil(body.x)) * RarityBand.SS
			var mh: int = int(ceil(body.y)) * RarityBand.SS
			var ox: int = int(gold.get_width() / 2.0 - body.x / 2.0)
			var oy: int = int(gold.get_height() / 2.0 - body.y / 2.0)
			var n: int = 0
			var inside: int = 0
			var sabs: float = 0.0
			for y in int(body.y):
				for x in int(body.x):
					if mask[(y * RarityBand.SS) * mw + x * RarityBand.SS] == 0:
						continue
					var a: Color = gold.get_pixel(ox + x, oy + y)
					var b: Color = mine.get_pixel(ox + x, oy + y)
					var d: float = (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0 * 255.0
					sabs += d
					n += 1
					if d <= TOL:
						inside += 1
			tot_abs += sabs
			tot_in += inside
			tot_n += n
			lines.append("%s %s: mean abs diff %.2f/255, %.1f%% of band px within %d" % [g[0], tier, sabs / maxf(1.0, n), 100.0 * inside / maxf(1.0, n), int(TOL)])
			if sheet == null:
				sheet = Image.create(gold.get_width() * 8, gold.get_height() * GOLD.size(), false, Image.FORMAT_RGBA8)
			sheet.blit_rect(gold, Rect2i(Vector2i.ZERO, gold.get_size()), Vector2i(col * 2 * gold.get_width(), row * gold.get_height()))
			sheet.blit_rect(mine, Rect2i(Vector2i.ZERO, mine.get_size()), Vector2i((col * 2 + 1) * gold.get_width(), row * gold.get_height()))
			col += 1
		row += 1
	lines.append("TOTAL mean abs diff %.2f/255, %.1f%% within %d over %d band px" % [tot_abs / maxf(1.0, tot_n), 100.0 * tot_in / maxf(1.0, tot_n), int(TOL), tot_n])
	sheet.save_png(out_dir.path_join("parity_sheet.png"))
	var f: FileAccess = FileAccess.open(out_dir.path_join("parity.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	for l in lines:
		print("rar1_parity: ", l)
	get_tree().quit()
