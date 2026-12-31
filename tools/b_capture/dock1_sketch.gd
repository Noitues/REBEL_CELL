extends Node
## DOCK1/DOCK2 sketch tool (A-227 item C): composites real screen captures (the map, a fight, the HQ) with the dock kit (NbIndexTab / NbTabSlide v2:
## two overlapping tabs at the top right, the notebook dropping in) in four states (parked, hover, mid-drop, open) and writes one 3 x 4 sheet.
## Windowed only, two steps (`python tools/run_windowed.py --log <log> -- res://tools/b_capture/dock1_sketch.tscn -- <args>`):
##   1. `--grab --out=<dir> [--seed=N]`: plays a seeded campaign (b_hud1_capture) with the old parked dock hidden; its 03_map, 05_fight and
##      15_hq_disk_map PNGs are the backdrops.
##   2. `--out=<dir> --base=<dir>`: the frames dock1_<row>_<state>.png and dock3_sheet.png.

const Layer := preload("res://tools/b_capture/dock1/sketch_layer.gd")
const FRAME := Vector2(1280.0, 720.0)
const ROWS: Array[Dictionary] = [
	{"key": "03_map", "name": "map", "slot": 0},
	{"key": "05_fight", "name": "fight", "slot": 1},
]
const STATES: Array[String] = ["parked", "mid-drop", "mid-turn", "flip", "open"]
## DOCK3: the open progress t of each column, and the frames of the animated WebP.
const STATE_T: Array[float] = [0.0, 0.2, 0.5, 0.8, 1.0]
const ANIM_FRAMES := 40
const SRC_W := 1280.0
const SLIDE_T := 0.45
const STREAKS := 6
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

var out_dir: String = "user://dock2"
var base_dir: String = ""
var grab: bool = false
## DOCK3: `--parked`: the parked-dock sheet (map, HQ, fight, shop, raid at 1280 x 720, each with a 3x crop of the top-right corner).
var parked: bool = false
var game: BGame = null
var seed_n: int = 7
var open_rects: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--base="):
			base_dir = a.substr(7)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a == "--parked":
			parked = true
		elif a == "--grab":
			grab = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	if grab:
		_grab.call_deferred()
	elif parked:
		_parked_sheet.call_deferred()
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
	var got: Dictionary = {}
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
		elif c.screen == BCampaignState.SCREEN_FIGHT and c.fight.outcome == "" and not got.has("05_fight"):
			got["05_fight"] = true
			await _backdrop("05_fight")
			await _open_shot("05_fight", false)
		elif c.screen == BCampaignState.SCREEN_SAFE and not got.has("07_shop"):
			got["07_shop"] = true
			await _backdrop("07_shop")
		elif c.screen == BCampaignState.SCREEN_RAID and not got.has("09_raid"):
			await _backdrop("09_raid")
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			print("dock3: driver stopped at ", m)
			break
		await get_tree().process_frame
	var f := FileAccess.open(out_dir.path_join("open_rects.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(open_rects))
	f.close()
	print("dock3: grab done")
	get_tree().quit(0)


## The real opened notebook (ROSTER or ARCHIVE) as the game shows it, over the backdrop `nm`; its rect (1280 x 720 px) is kept.
func _open_shot(nm: String, roster: bool) -> void:
	var b := BHudBooks.new()  # the game has no dock any more: PAUSE, HQ and CREW hang in the bar (WorldPanels)
	game.add_child(b)
	b.set_session(game.gs)
	b.visible = true
	var ok: bool = b.open_roster() if roster else b.open_archive()
	if not ok:
		print("dock3: open refused for ", nm)
		b.visible = false
		return
	for i in MOTION_WAIT_CAP:
		if b.stage != null and b.stage.state == NotebookStage.State.OPEN:
			break
		await get_tree().process_frame
	await _frames(CITY_SETTLE)
	var rc: Rect2 = b.call("_book_rect")
	for tb in b.tabs:
		tb.visible = false  # the dock draws its own tabs
	open_rects[nm] = [rc.position.x, rc.position.y, rc.size.x, rc.size.y]
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(nm + "_open.png"))
	print("dock3: open ", nm, " ", rc)
	for tb in b.tabs:
		tb.visible = true
	b.close_now()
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
	await _frames(CITY_SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(nm + ".png"))
	print("dock3: backdrop ", nm)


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
		var closed: Image = Image.load_from_file(base_dir.path_join(row["key"] + ".png"))
		var opened: Image = Image.load_from_file(base_dir.path_join(row["key"] + "_open.png"))
		if closed == null or opened == null:
			push_error("dock3: missing backdrop " + row["key"])
			continue
		for st in STATES.size():
			await _pose_frame(vp, row, closed, opened, rects, STATE_T[st])
			var f: Image = vp.get_texture().get_image()
			f.save_png(out_dir.path_join("dock3_%s_%s.png" % [row["name"], STATES[st].replace(" ", "_")]))
			frames.append(f)
			print("dock3: ", row["name"], " ", STATES[st])
		if row["name"] == "map":
			DirAccess.make_dir_recursive_absolute(out_dir.path_join("anim"))
			for k in ANIM_FRAMES:
				await _pose_frame(vp, row, closed, opened, rects, float(k) / float(ANIM_FRAMES - 1))
				var af: Image = vp.get_texture().get_image()
				af.resize(960, 540, Image.INTERPOLATE_LANCZOS)
				af.save_png(out_dir.path_join("anim/f%02d.png" % k))
	var sheet: Image = await _sheet(frames)
	sheet.save_png(out_dir.path_join("dock3_sheet.png"))
	print("dock3: sheet done")
	get_tree().quit(0)


## One frame of the dock at open progress `t` over the row's backdrop, into `vp` (the real open capture supplies the spread's picture).
func _pose_frame(vp: SubViewport, row: Dictionary, closed: Image, opened: Image, rects: Dictionary, t: float) -> void:
	for c in vp.get_children():
		vp.remove_child(c)
		c.free()
	var img: Image = closed.duplicate()
	img.resize(int(FRAME.x), int(FRAME.y), Image.INTERPOLATE_LANCZOS)
	var bg := TextureRect.new()
	bg.texture = ImageTexture.create_from_image(img)
	bg.size = Vector2(img.get_size())
	vp.add_child(bg)
	var open_rect: Array = rects.get(row["key"], []) as Array
	var rest: Rect2 = NbTabSlide.book_rest(FRAME)
	if open_rect.size() == 4:
		var k: float = FRAME.x / SRC_W
		rest = Rect2(float(open_rect[0]) * k, float(open_rect[1]) * k, float(open_rect[2]) * k, float(open_rect[3]) * k)
	var op: Image = opened.duplicate()
	op.resize(int(FRAME.x), int(FRAME.y), Image.INTERPOLATE_LANCZOS)
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, SCRIM_A * clampf(t * 1.6, 0.0, 1.0))
	scrim.size = FRAME
	vp.add_child(scrim)
	var dock := NbTabDock.new(FRAME, rest)
	dock.set_slot(int(row["slot"]))
	dock.spread = ImageTexture.create_from_image(op.get_region(Rect2i(Vector2i(rest.position), Vector2i(rest.size))))
	vp.add_child(dock)
	dock.set_pose(t)
	await _frames(SETTLE)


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
			im.convert(Image.FORMAT_RGBA8)
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(PAD + c * (CELL.x + PAD), y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet


const PARKED_ROWS: Array[Array] = [["03_map", "map"], ["15_hq_disk_map", "HQ"], ["05_fight", "fight"], ["07_shop", "shop"], ["09_raid", "raid"]]
const CROP := Rect2(880.0, 0.0, 400.0, 80.0)
const CROP_K := 3.0


## DOCK3: the parked dock (NbTabDock at t = 0) over each backdrop at the 1280 x 720 frame, with a 3x crop of the top-right corner.
func _parked_sheet() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FRAME)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var tile := Vector2i(640, 360)
	var crop_px := Vector2i(CROP.size * CROP_K)
	var sheet := Image.create(tile.x + crop_px.x + PAD * 3, (tile.y + PAD) * PARKED_ROWS.size() + PAD, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0b0b10"))
	for i in PARKED_ROWS.size():
		var img: Image = Image.load_from_file(base_dir.path_join(PARKED_ROWS[i][0] + ".png"))
		if img == null:
			print("dock3: missing ", PARKED_ROWS[i][0])
			continue
		for c in vp.get_children():
			vp.remove_child(c)
			c.free()
		img.resize(int(FRAME.x), int(FRAME.y), Image.INTERPOLATE_LANCZOS)
		var bg := TextureRect.new()
		bg.texture = ImageTexture.create_from_image(img)
		bg.size = FRAME
		vp.add_child(bg)
		var dock := NbTabDock.new(FRAME)
		vp.add_child(dock)
		dock.set_pose(0.0)
		await _frames(SETTLE)
		var f: Image = vp.get_texture().get_image()
		f.convert(Image.FORMAT_RGBA8)
		f.save_png(out_dir.path_join("dock3_parked_%s.png" % PARKED_ROWS[i][1]))
		var y: int = PAD + i * (tile.y + PAD)
		var small: Image = f.duplicate()
		small.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(small, Rect2i(Vector2i.ZERO, tile), Vector2i(PAD, y))
		var crop: Image = f.get_region(Rect2i(Vector2i(CROP.position), Vector2i(CROP.size)))
		crop.resize(crop_px.x, crop_px.y, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop_px), Vector2i(tile.x + PAD * 2, y))
		print("dock3: parked ", PARKED_ROWS[i][1])
	sheet.save_png(out_dir.path_join("dock3_parked_sheet.png"))
	print("dock3: parked sheet done")
	get_tree().quit(0)
