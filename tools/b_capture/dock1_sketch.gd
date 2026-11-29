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
	{"key": "15_hq_disk_map", "name": "HQ", "slot": 0, "avoid": [Rect2(1470.0, 100.0, 430.0, 940.0)]},
]
const STATES: Array[String] = ["parked", "hover", "sliding in", "open"]
const SRC_W := 1280.0
const SLIDE_T := 0.2
const STREAKS := 6
const GUTTER := Color("#070a1c")
const SCRIM_A := 0.55
const SETTLE := 5
const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 2000
const START_WAIT_CAP := 1800
const CITY_SETTLE := 90
const MOTION_WAIT_CAP := 2400
const CELL := Vector2i(640, 360)
const LABEL_H := 44
const HEAD_H := 40
const PAD := 10

var out_dir: String = "user://dock1"
var base_dir: String = ""
var grab: bool = false
var game: BGame = null
var seed_n: int = 7
var open_rects: Dictionary = {}
var _reserve: float = 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--base="):
			base_dir = a.substr(7)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a == "--grab":
			grab = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	if grab:
		_grab.call_deferred()
	else:
		_run.call_deferred()


## Step 1: the backdrops (the map, the HQ over it, a fight) with the old parked dock hidden.
func _grab() -> void:
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	await _frames(3)
	game.new_campaign(seed_n)
	for i in START_WAIT_CAP:
		if game.gs != null:
			break
		await get_tree().process_frame
	var have_map: bool = false
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_MAP and not have_map:
			have_map = true
			await _backdrop("03_map")
			await _open_shot("03_map", true)
			game.open_hq()
			await _backdrop("15_hq_disk_map")
			await _open_shot("15_hq_disk_map", true)
			game._close_overlay()
		elif c.screen == BCampaignState.SCREEN_FIGHT and c.fight.outcome == "":
			await _backdrop("05_fight")
			await _open_shot("05_fight", false)
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			print("dock1: driver stopped at ", m)
			break
		await get_tree().process_frame
	var f := FileAccess.open(out_dir.path_join("open_rects.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(open_rects))
	f.close()
	print("dock1: grab done")
	get_tree().quit(0)


## The real opened notebook (ROSTER or ARCHIVE) as the game shows it, over the backdrop `nm`; its rect (1280 x 720 px) is kept.
func _open_shot(nm: String, roster: bool) -> void:
	var b: BHudBooks = game.books
	b.visible = true
	var ok: bool = b.open_roster() if roster else b.open_archive()
	if not ok:
		print("dock1: open refused for ", nm)
		b.visible = false
		return
	for i in MOTION_WAIT_CAP:
		if b.stage != null and b.stage.state == NotebookStage.State.OPEN:
			break
		await get_tree().process_frame
	(b.archive_nb if roster else b.roster_nb).visible = false  # the other parked strip is the old dock: not part of the sketch
	await _frames(CITY_SETTLE)
	var rc: Rect2 = b.call("_book_rect")
	open_rects[nm] = [rc.position.x, rc.position.y, rc.size.x, rc.size.y]
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(nm + "_open.png"))
	print("dock1: open ", nm, " ", rc)
	b.close_now()
	(b.archive_nb if roster else b.roster_nb).visible = true
	b.visible = false
	await _frames(SETTLE)


func _backdrop(nm: String) -> void:
	for i in MOTION_WAIT_CAP:
		if not (game.jacking or game.fx.motion_running() or game.jack.motion_running()):
			break
		await get_tree().process_frame
	for i in START_WAIT_CAP:
		if game.view == null or not game.view.has_method("city_built") or bool(game.view.call("city_built")):
			break
		await get_tree().process_frame
	if game.books != null:
		game.books.visible = false  # the dock kit replaces the parked books
	await _frames(CITY_SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(nm + ".png"))
	print("dock1: backdrop ", nm)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FRAME)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rects: Dictionary = {}
	var jf: String = base_dir.path_join("open_rects.json")
	if FileAccess.file_exists(jf):
		rects = JSON.parse_string(FileAccess.get_file_as_string(jf))
	var frames: Array[Image] = []
	for row in ROWS:
		var avoid: Array[Rect2] = []
		for r in row.get("avoid", []):
			avoid.append(r)
		var closed: Image = Image.load_from_file(base_dir.path_join(row["key"] + ".png"))
		var opened: Image = Image.load_from_file(base_dir.path_join(row["key"] + "_open.png"))
		if closed == null or opened == null:
			push_error("dock1: missing backdrop " + row["key"])
			continue
		var reserve: float = 0.0 if NbTabSlide.fits(FRAME, avoid) else NbTabSlide.reserve_px()
		_reserve = reserve
		for st in STATES.size():
			for c in vp.get_children():
				vp.remove_child(c)
				c.free()
			var img: Image = (opened if st == 3 else closed).duplicate()
			img.resize(int(FRAME.x - reserve), int(FRAME.y), Image.INTERPOLATE_LANCZOS)
			var gut := ColorRect.new()  # the strip the host keeps free when no band is clear of its panels
			gut.color = GUTTER
			gut.size = FRAME
			vp.add_child(gut)
			var bg := TextureRect.new()
			bg.texture = ImageTexture.create_from_image(img)
			bg.size = Vector2(img.get_size())
			vp.add_child(bg)
			_dock(vp, int(row["slot"]), st, avoid, rects.get(row["key"], []) as Array)
			await _frames(SETTLE)
			var f: Image = vp.get_texture().get_image()
			f.save_png(out_dir.path_join("dock1_%s_%s.png" % [row["name"], STATES[st].replace(" ", "_")]))
			frames.append(f)
			print("dock1: ", row["name"], " ", STATES[st])
	var sheet: Image = await _sheet(frames)
	sheet.save_png(out_dir.path_join("dock1_sheet.png"))
	print("dock1: sheet done")
	get_tree().quit(0)


## Builds the dock in state `st` (0 parked, 1 hover, 2 sliding in, 3 open) for the tab `slot` on `host`. `open_rect`: the real opened
## notebook's rect in the game's 1280 x 720 px (state 3).
func _dock(host: Node, slot: int, st: int, avoid: Array[Rect2], open_rect: Array) -> void:
	var t: float = SLIDE_T if st == 2 else 0.0
	var title: String = String(NbTabSlide.TABS[slot]["word"])
	var rect: Rect2 = NbTabSlide.book_rect(FRAME, t)
	if st == 2:
		var scrim := ColorRect.new()
		scrim.color = Color(0, 0, 0, SCRIM_A * t)
		scrim.size = FRAME
		host.add_child(scrim)
		for i in STREAKS:  # speed streaks behind the book: it is moving
			var y: float = rect.position.y + rect.size.y * (float(i) + 0.5) / float(STREAKS)
			var ln := ColorRect.new()
			ln.color = Color(Palette.PAPER, 0.18)
			ln.position = Vector2(rect.position.x + rect.size.x * 0.1, y)
			ln.size = Vector2(FRAME.x - rect.position.x, 3.0)
			host.add_child(ln)
		var nb := ClosedNotebook.new(title, NotebookCoverArt.STYLE_ARCHIVE if slot == 1 else NotebookCoverArt.STYLE_ROSTER)
		nb.fit(rect.size, 1.0)
		nb.rotation_degrees = 0.0
		nb.pivot_offset = Vector2.ZERO
		nb.position = rect.position
		host.add_child(nb)
	for s in NbTabSlide.TABS.size():
		var tab := NbIndexTab.new(s)
		var mine: bool = s == slot
		tab.hot = st == 1 and mine
		var tr: Rect2 = NbTabSlide.tab_rect(s, FRAME, t if mine else 0.0, tab.hot, avoid)
		if mine and st == 3 and open_rect.size() == 4:
			tr = NbTabSlide.tab_riding(s, FRAME, float(open_rect[0]) * (FRAME.x - _reserve) / SRC_W, avoid)  # on the real book's left edge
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
		if ROWS[i].has("avoid"):
			caps.text(font, Vector2(PAD + 520, y + 28), "HQ needs a %d px strip on the right (build's layout call)" % roundi(NbTabSlide.reserve_px()), 22, Color("#D4FF00"))
		for c in STATES.size():
			var k: int = i * STATES.size() + c
			if k >= frames.size():
				continue
			var im: Image = frames[k].duplicate()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(PAD + c * (CELL.x + PAD), y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
