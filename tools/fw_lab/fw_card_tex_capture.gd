extends Node
## FWB17 capture: the card face filters from the NF3 tiles (FwCardTex), side by side. For each card of `--cards=A,B,...` the face is baked
## with the passes off ("before") and on ("after"), and the sheet shows ref | before | after, with mean / p99 abs diff against the ref PNG
## (both over grey 128, 0..255 per channel, as the art-pass check does). Run through tools/run_windowed.py:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_card_tex_capture.tscn -- --out=D:/rc_tmp/captures/fwb17 --ref-dir=<dir with <ID>.png>
const GREY := 0.5
const CARDS := "FORTIFY,VIRUS,DRAIN,PAYLOAD,COUNTER"
const PAD := 8.0
const DIGIT := Rect2i(6, 6, 70, 90)   ## the wax cost digit, card px
const BODY := Rect2i(48, 96, 190, 150)   ## the card body (zine disc / shield / gem)
const ZOOM := 3


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("out", "D:/rc_tmp/captures/fwb17"))
	var ref_dir: String = String(args.get("ref-dir", "D:/rc_tmp/fwb17/ap/docs/handoff/art_fw1/port/refs/cards"))
	DirAccess.make_dir_recursive_absolute(dir)
	var ids: PackedStringArray = String(args.get("cards", CARDS)).split(",", false)
	var cell: int = int(FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0))
	var rows: Array = []
	var report: Array[String] = []
	for id in ids:
		FwCardTex.enabled = false
		FwKit._tex_cache.clear()
		FwCardView._baked.clear()
		var before: Texture2D = await FwCardView.baked_texture(self, id)
		FwCardTex.enabled = true
		FwKit._tex_cache.clear()
		FwCardView._baked.clear()
		var after: Texture2D = await FwCardView.baked_texture(self, id)
		var ref: Image = Image.load_from_file("%s/%s.png" % [ref_dir, id])
		if before == null or after == null or ref == null:
			report.append("%s: missing" % id)
			continue
		ref.convert(Image.FORMAT_RGBA8)
		if ref.get_width() != cell:
			ref.resize(cell, cell, Image.INTERPOLATE_LANCZOS)
		var b_img: Image = before.get_image()
		var a_img: Image = after.get_image()
		var nb: Dictionary = _diff(ref, b_img)
		var na: Dictionary = _diff(ref, a_img)
		report.append("%s: before mean %.2f p99 %d | after mean %.2f p99 %d" % [id, nb["mean"], nb["p99"], na["mean"], na["p99"]])
		for rg in [["digit", DIGIT], ["body", BODY]]:
			var rb: Dictionary = _diff(ref.get_region(rg[1]), b_img.get_region(rg[1]))
			var ra: Dictionary = _diff(ref.get_region(rg[1]), a_img.get_region(rg[1]))
			report.append("   %s %s: before mean %.2f p99 %d | after mean %.2f p99 %d" % [id, rg[0], rb["mean"], rb["p99"], ra["mean"], ra["p99"]])
		a_img.save_png("%s/after_%s.png" % [dir, id])
		b_img.save_png("%s/before_%s.png" % [dir, id])
		rows.append([ref, b_img, a_img])
	var w: int = int(3 * (cell + PAD) + PAD)
	var h: int = int(maxi(rows.size(), 1) * (cell + PAD) + PAD)
	var sheet: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(GREY, GREY, GREY, 1.0))
	for r in rows.size():
		for c in 3:
			var im: Image = rows[r][c]
			sheet.blend_rect(im, Rect2i(0, 0, cell, cell), Vector2i(int(PAD + c * (cell + PAD)), int(PAD + r * (cell + PAD))))
	sheet.save_png(dir + "/sheet.png")
	var zw: int = int(3 * (BODY.size.x * ZOOM + PAD) + PAD)
	var zh: int = int(maxi(rows.size(), 1) * ((BODY.size.y + DIGIT.size.y) * ZOOM + 2.0 * PAD) + PAD)
	var zoom: Image = Image.create(zw, zh, false, Image.FORMAT_RGBA8)
	zoom.fill(Color(GREY, GREY, GREY, 1.0))
	for r in rows.size():
		var y0: int = int(PAD + r * ((BODY.size.y + DIGIT.size.y) * ZOOM + 2.0 * PAD))
		for c in 3:
			var x0: int = int(PAD + c * (BODY.size.x * ZOOM + PAD))
			for rg in [DIGIT, BODY]:
				var piece: Image = rows[r][c].get_region(rg)
				piece.resize(rg.size.x * ZOOM, rg.size.y * ZOOM, Image.INTERPOLATE_NEAREST)
				zoom.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(x0, y0))
				y0 += rg.size.y * ZOOM + int(PAD)
			y0 = int(PAD + r * ((BODY.size.y + DIGIT.size.y) * ZOOM + 2.0 * PAD))
	zoom.save_png(dir + "/zoom.png")
	for line in report:
		print("fw_card_tex_capture: ", line)
	print("fw_card_tex_capture: wrote sheet ", sheet.get_size())
	get_tree().quit(0)


## Mean and 99th percentile of the abs channel difference (RGB, 0..255) of two faces over grey.
func _diff(a: Image, b: Image) -> Dictionary:
	var ga: Image = _on_grey(a)
	var gb: Image = _on_grey(b)
	var hist := PackedInt32Array()
	hist.resize(256)
	var sum: float = 0.0
	var n: int = 0
	for y in ga.get_height():
		for x in ga.get_width():
			var ca: Color = ga.get_pixel(x, y)
			var cb: Color = gb.get_pixel(x, y)
			for d in [absf(ca.r - cb.r), absf(ca.g - cb.g), absf(ca.b - cb.b)]:
				var v: int = int(round(d * 255.0))
				hist[v] += 1
				sum += v
				n += 1
	var acc: int = 0
	var p99: int = 255
	for v in 256:
		acc += hist[v]
		if acc >= int(ceil(0.99 * n)):
			p99 = v
			break
	return {"mean": sum / maxf(n, 1.0), "p99": p99}


func _on_grey(im: Image) -> Image:
	var out: Image = Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Color(GREY, GREY, GREY, 1.0))
	out.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i.ZERO)
	return out
