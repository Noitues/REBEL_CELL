extends Node
## DOCK1 sketch tool (A-227 item C, designer pick: option 1, INDEX TABS): composites real screen captures (the map, a fight, the HQ)
## with the dock kit (NbIndexTab / NbTabSlide) in four states (parked, hover, sliding in, open) and writes one 3 x 4 sheet.
## Windowed only, two steps (`python tools/run_windowed.py --log <log> -- res://tools/b_capture/dock1_sketch.tscn -- <args>`):
##   1. `--grab --out=<dir> [--seed=N]`: plays a seeded campaign (b_hud1_capture) with the old parked dock hidden; its 03_map, 05_fight and
##      15_hq_disk_map PNGs are the backdrops.
##   2. `--out=<dir> --base=<dir>`: the frames dock1_<row>_<state>.png and dock1_sheet.png.

const Layer := preload("res://tools/b_capture/dock1/sketch_layer.gd")
const FRAME := Vector2(1920.0, 1080.0)
const ROWS: Array[Dictionary] = [
	{"key": "03_map", "name": "map", "slot": 0},
	{"key": "05_fight", "name": "fight", "slot": 1},
	{"key": "15_hq_disk_map", "name": "HQ", "slot": 0},
]
const STATES: Array[String] = ["parked", "hover", "sliding in", "open"]
const SLIDE_T := 0.45
const SCRIM_A := 0.55
const SETTLE := 5
const CELL := Vector2i(640, 360)
const LABEL_H := 44
const HEAD_H := 40
const PAD := 10

var out_dir: String = "user://dock1"
var base_dir: String = ""
var grab: bool = false
var cap: Node = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--base="):
			base_dir = a.substr(7)
		elif a == "--grab":
			grab = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	if grab:
		cap = load("res://tools/b_capture/b_hud1_capture.tscn").instantiate()
		add_child(cap)  # reads the same --out= / --seed= args
	else:
		_run.call_deferred()


func _process(_dt: float) -> void:
	if cap == null:
		return
	var g: Object = cap.get("game")
	if g != null and g.get("books") != null:
		(g.get("books") as Control).visible = false  # the dock kit replaces the parked books


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FRAME)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var frames: Array[Image] = []
	for row in ROWS:
		var img: Image = Image.load_from_file(base_dir.path_join(row["key"] + ".png"))
		if img == null:
			push_error("dock1: missing backdrop " + row["key"])
			continue
		img.resize(int(FRAME.x), int(FRAME.y), Image.INTERPOLATE_LANCZOS)
		for st in STATES.size():
			for c in vp.get_children():
				vp.remove_child(c)
				c.free()
			var bg := TextureRect.new()
			bg.texture = ImageTexture.create_from_image(img)
			bg.size = FRAME
			vp.add_child(bg)
			_dock(vp, int(row["slot"]), st)
			await _frames(SETTLE)
			var f: Image = vp.get_texture().get_image()
			f.save_png(out_dir.path_join("dock1_%s_%s.png" % [row["name"], STATES[st].replace(" ", "_")]))
			frames.append(f)
			print("dock1: ", row["name"], " ", STATES[st])
	var sheet: Image = await _sheet(frames)
	sheet.save_png(out_dir.path_join("dock1_sheet.png"))
	print("dock1: sheet done")
	get_tree().quit(0)


## Builds the dock in state `st` (0 parked, 1 hover, 2 sliding in, 3 open) for the tab `slot` on `host`.
func _dock(host: Node, slot: int, st: int) -> void:
	var t: float = 0.0
	if st == 2:
		t = SLIDE_T
	elif st == 3:
		t = 1.0
	if t > 0.0:
		var scrim := ColorRect.new()
		scrim.color = Color(0, 0, 0, SCRIM_A * t)
		scrim.size = FRAME
		host.add_child(scrim)
	var title: String = String(NbTabSlide.TABS[slot]["word"])
	var rect: Rect2 = NbTabSlide.book_rect(FRAME, t)
	if st == 2:
		var nb := ClosedNotebook.new(title, NotebookCoverArt.STYLE_ARCHIVE if slot == 1 else NotebookCoverArt.STYLE_ROSTER)
		nb.fit(rect.size, 1.0)
		nb.rotation_degrees = 0.0
		nb.pivot_offset = Vector2.ZERO
		nb.position = rect.position
		host.add_child(nb)
	elif st == 3:
		var bk: NotebookBook = NotebookPieces.book(Vector2.ZERO, rect.size.y)
		bk.position = Vector2(FRAME.x - bk.size.x - NbTabSlide.BOOK_MARGIN.x, (FRAME.y - bk.size.y) * 0.5)
		host.add_child(bk)
		rect = Rect2(bk.position, bk.size)
	for s in NbTabSlide.TABS.size():
		var tab := NbIndexTab.new(s)
		var mine: bool = s == slot
		tab.hot = st == 1 and mine
		var tr: Rect2 = NbTabSlide.tab_rect(s, FRAME, t if mine else 0.0, tab.hot)
		if mine and st == 3:
			tr.position.x = rect.position.x - NbTabSlide.TAB_SIZE.x + NbTabSlide.RIDE_OVERLAP
		tab.position = tr.position
		host.add_child(tab)


## One sheet: 3 rows (screens) x 4 columns (states), a header band with the state names and a caption band per row.
func _sheet(frames: Array[Image]) -> Image:
	var w: int = PAD + (CELL.x + PAD) * STATES.size()
	var h: int = HEAD_H + (LABEL_H + CELL.y + PAD) * ROWS.size()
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
	for c in STATES.size():
		caps.text(font, Vector2(PAD + c * (CELL.x + PAD), 28), "%d  %s" % [c + 1, STATES[c]], 24, Color("#D4FF00"))
	for i in ROWS.size():
		var y: int = HEAD_H + i * (LABEL_H + CELL.y + PAD)
		caps.text(font, Vector2(PAD, y + 28), "%s   (tab %s, key %s)" % [ROWS[i]["name"], NbTabSlide.TABS[ROWS[i]["slot"]]["word"], NbTabSlide.TABS[ROWS[i]["slot"]]["key"]], 22, Color("#5CE1FF"))
		for c in STATES.size():
			var k: int = i * STATES.size() + c
			if k >= frames.size():
				continue
			var im: Image = frames[k].duplicate()
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(PAD + c * (CELL.x + PAD), y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
