extends Node
## PTT1 sketch tool (designer review 2026-11-28, item 2.7): the operative's talent view as a picture sheet of two options, on the real ROSTER
## operative spread (BRosterBook, PHB3 page size), the same operative and the same real talents (read from content). The left page is the
## game's own; the right page (the talent view) is swapped for the option:
##   (a) boxes in columns (a column = one level-up pick) joined by grease-pen lines; a pick greys its column and what it cuts off;
##   (b) a wheel of nested /root platter rings with talent stickers in the wedges; a sticker on the ring above combines with the one below.
## Three frames each: empty / mid-campaign / one combo shown (the combo and the (a) links are HYPOTHETICAL: no such data in content).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ptt1_sketch.tscn -- --out=<dir> [--seed=N]`.
## Writes ptt1_<a|b>_<empty|mid|combo>.png and ptt1_sheet.png. No game code, content or data is changed.

const Data := preload("res://tools/b_capture/ptt1/ptt1_data.gd")
const BoxesView := preload("res://tools/b_capture/ptt1/boxes_view.gd")
const WheelView := preload("res://tools/b_capture/ptt1/wheel_view.gd")
const Layer := preload("res://tools/b_capture/dock1/sketch_layer.gd")
const FRAME := Vector2i(1280, 720)
const CELL := Vector2i(800, 450)
const HEAD_H := 40
const LABEL_H := 44
const FOOT_H := 70
const PAD := 10
const SETTLE := 6
const FRAMES: Array[String] = ["empty", "mid", "combo"]
const FRAME_WORDS: Array[String] = ["1  empty: nothing picked yet", "2  mid-campaign: some picks made", "3  one synergy shown (hypothetical)"]
const OPTIONS: Array[String] = ["a", "b"]
const OPTION_WORDS: Array[String] = ["(a)  boxes joined by lines", "(b)  talent sticker wheel"]
const COMBO_WORDS := "SYNERGY: hypothetical"

var out_dir: String = "user://ptt1"
var seed_n: int = 5


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var g := BCampaignSession.new_campaign(seed_n)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	var o: BOperativeState = g.c.crew[0]
	var pool: Array[Dictionary] = Data.pool(g, o)
	print("ptt1: operative ", o.id, " ", o.cls, " pool ", pool.size())
	for l in pool:
		print("ptt1:   ", l["name"], " bench=", l["bench"], " own=", l["own"])
	var frames: Array[Image] = []
	for opt in OPTIONS:
		for fr in FRAMES:
			var vp := SubViewport.new()
			vp.size = FRAME
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(vp)
			var rb := BRosterBook.new().setup(g, o.id)
			vp.add_child(rb)
			await _frames(SETTLE)
			var page: Control = (rb.get("_book") as NotebookBook).right_page
			for c in page.get_children():
				page.remove_child(c)
				c.free()
			print("ptt1: right page ", page.size)
			var v: Control = _boxes(pool, fr) if opt == "a" else _wheel(pool, fr)
			v.position = Vector2.ZERO
			v.size = page.size
			page.add_child(v)
			if v.has_method("build"):
				v.call("build")
			await _frames(SETTLE)
			var img: Image = vp.get_texture().get_image()
			img.save_png(out_dir.path_join("ptt1_%s_%s.png" % [opt, fr]))
			frames.append(img)
			print("ptt1: ", opt, " ", fr)
			vp.queue_free()
			await _frames(2)
	var sheet: Image = await _sheet(frames)
	sheet.save_png(out_dir.path_join("ptt1_sheet.png"))
	print("ptt1: sheet done")
	get_tree().quit(0)


## Option (a): 4 columns (picks) x 3 boxes from the pool; the BENCH talent sits in column 2, row 2.
func _boxes(pool: Array[Dictionary], fr: String) -> Control:
	var v: Control = BoxesView.new()
	var ps: Array[Dictionary] = pool.duplicate()
	var bi: int = -1
	for i in ps.size():
		if bool(ps[i]["bench"]):
			bi = i
			break
	if bi >= 0:
		var tmp: Dictionary = ps[4]
		ps[4] = ps[bi]
		ps[bi] = tmp
	var cols: Array = []
	for c in BoxesView.COLS:
		var col: Array = []
		for r in BoxesView.ROWS:
			col.append(ps[(c * BoxesView.ROWS + r) % ps.size()])
		cols.append(col)
	v.leaves = cols
	match fr:
		"mid":
			v.picks.assign([0, 1, -1, -1])
		"combo":
			v.picks.assign([0, 1, 2, 0])
			v.combo = [[1, 1], [2, 2]]
			v.combo_label = "COMBO: name hypothetical"
	return v


## Option (b): the core + three rings. Mid: some segments filled; combo: ring 2 segment 0 (over ring 1 segments 0 and 1) and ring 1
## segment 0 filled, so their shared border lights. The six kit pictograms are handed out in turn (there are no talent icons yet).
func _wheel(pool: Array[Dictionary], fr: String) -> Control:
	var v: Control = WheelView.new()
	var b: Dictionary = {}
	var rest: Array[Dictionary] = []
	for l in pool:
		if b.is_empty() and bool(l["bench"]):
			b = l
		else:
			rest.append(l)
	var all: Array[Dictionary] = [b]
	all.append_array(rest)
	for i in all.size():
		all[i]["motif"] = HqStickerKit.MOTIFS[i % HqStickerKit.MOTIFS.size()]
	var put := func(key: String, leaf: Dictionary) -> void: v.placed[key] = leaf
	match fr:
		"mid":
			put.call("0:0", rest[0])
			put.call("0:1", rest[1])
			put.call("0:3", b)
			put.call("1:1", rest[2])
			put.call("2:4", rest[3])
		"combo":
			v.core = rest[4]
			put.call("0:0", rest[0])
			put.call("0:1", rest[1])
			put.call("0:3", b)
			put.call("1:0", rest[3])
			put.call("2:4", rest[2])
			v.synergy = [1, 0, 0]
			v.synergy_words = COMBO_WORDS
	return v


func _sheet(frames: Array[Image]) -> Image:
	var w: int = PAD + (CELL.x + PAD) * FRAMES.size()
	var h: int = HEAD_H + (LABEL_H + CELL.y + PAD) * OPTIONS.size() + FOOT_H
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0b0b10"))
	var lab_vp := SubViewport.new()
	lab_vp.size = Vector2i(w, h)
	lab_vp.transparent_bg = true
	lab_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lab_vp)
	var caps: Control = Layer.new()
	caps.size = Vector2(w, h)
	lab_vp.add_child(caps)
	var font: Font = ThemeDB.fallback_font
	for c in FRAMES.size():
		caps.text(font, Vector2(PAD + c * (CELL.x + PAD), 28), FRAME_WORDS[c], 24, Color("#D4FF00"))
	for i in OPTIONS.size():
		var y: int = HEAD_H + i * (LABEL_H + CELL.y + PAD)
		caps.text(font, Vector2(PAD, y + 30), OPTION_WORDS[i], 24, Color("#5CE1FF"))
		for c in FRAMES.size():
			var im: Image = frames[i * FRAMES.size() + c].duplicate()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(PAD + c * (CELL.x + PAD), y + LABEL_H))
	var fy: int = h - FOOT_H + 26
	caps.text(font, Vector2(PAD, fy), "Same operative, same real talents (read from content). Left page = the game's own. The columns' links and the synergy are hypothetical:", 20, Color("#FFFFFF"))
	caps.text(font, Vector2(PAD, fy + 26), "no talent tier, prerequisite or combo rule exists in content. Wheel icons are placeholders. BENCH tag (PCW1) shown on one talent in each option.", 20, Color("#FFFFFF"))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
