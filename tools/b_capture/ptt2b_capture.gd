extends Node
## PTT2b capture (the talent wheel on screen): five frames in a contact sheet, on the real ROSTER operative spread and the level-up pick panel
## of a city-mode session: 1 an empty wheel, 2 a signature picked, 3 a sheet being placed (seam preview), 4 a full wheel with two synergies,
## 5 a sticker being moved at HQ. Capture-only state: the operative's wheel is set directly (no rules are run).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ptt2b_capture.tscn -- --out=<dir> [--seed=N]`.
## Writes ptt2_<n>.png and ptt2_sheet.png.

const FRAME := Vector2i(1280, 720)
const CELL := Vector2i(640, 360)
const PAD := 10
const LABEL_H := 36
const SETTLE := 8
const WORDS: Array[String] = ["1  empty wheel", "2  signature picked", "3  a sheet being placed (seam preview)", "4  full wheel, two synergies",
	"5  a move at HQ (drag in hand)"]

var out_dir: String = "user://ptt2"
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


func _vp() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = FRAME
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _run() -> void:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed_n, null, null, BCitySource.maker())
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	print("ptt2b: wheel_on ", g.wheel_on(), " crew ", g.c.crew.size())
	var o: BOperativeState = g.c.crew[0]
	var frames: Array[Image] = []
	var full: Dictionary = TalentWheel.empty()
	full["core"] = "W_DEADSHOT"
	var fill: Array[String] = ["SCOPE", "W_TRACER", "SIGNAL", "DMG", "W_EDGE", "W_TRIGGER", "STATIC", "W_JAM", "FORT"]
	for i in fill.size():
		full["seg"][i] = fill[i]
	print("ptt2b: synergies of the full wheel ", TalentWheel.synergies(full, g.RK).size())
	# 1 empty
	o.wheel = TalentWheel.empty()
	o.tal = PackedStringArray()
	frames.append(await _roster(g, o, -1))
	# 2 a signature picked: the pick panel, the second signature chosen
	var rec: Dictionary = g.raid.op_record(o)
	rec["offers"] = [[{"k": "W_DEADSHOT", "core": true}, {"k": "W_WRECK", "core": true}, {"k": "CQB", "core": true}]]
	frames.append(await _panel(g, rec, 0, []))
	# 3 a sheet being placed: ring 0 offered, two of three laid
	var rec3: Dictionary = g.raid.op_record(o)
	rec3["wheel"] = {"core": "W_DEADSHOT", "seg": TalentWheel.empty()["seg"]}
	rec3["tal"] = ["W_DEADSHOT"]
	rec3["offers"] = [[{"k": "SCOPE", "m": ["W_TRACER", "SIGNAL"], "ring": 0}, {"k": "DMG", "m": ["W_EDGE", "W_TRIGGER"], "ring": 0}]]
	frames.append(await _panel(g, rec3, 0, [[1, 1], [2, 2]]))
	# 4 full wheel with synergies
	o.wheel = full.duplicate(true)
	o.tal = PackedStringArray(["W_DEADSHOT"] + fill)
	frames.append(await _roster(g, o, -1))
	# 5 a move at HQ: the sticker on segment 1 is in hand over segment 4's ring
	frames.append(await _roster(g, o, 1))
	var sheet: Image = await _sheet(frames)
	sheet.save_png(out_dir.path_join("ptt2_sheet.png"))
	print("ptt2b: sheet done")
	get_tree().quit(0)


func _roster(g: BCampaignSession, o: BOperativeState, hold: int) -> Image:
	var vp: SubViewport = _vp()
	var rb := BRosterBook.new().setup(g, o.id)
	vp.add_child(rb)
	await _frames(SETTLE)
	if hold >= 0:
		var wv: TalentWheelView = rb.find_child("Wheel", true, false) as TalentWheelView
		if wv != null:
			wv.held = hold
			wv._mouse = wv.size * Vector2(0.5, 0.2)
			wv.queue_redraw()
		await _frames(2)
	var img: Image = vp.get_texture().get_image()
	img.save_png(out_dir.path_join("ptt2_roster_%d.png" % hold))
	vp.queue_free()
	await _frames(2)
	return img


func _panel(g: BCampaignSession, rec: Dictionary, choice: int, laid: Array) -> Image:
	var vp: SubViewport = _vp()
	var back := ColorRect.new()
	back.color = Color("#1b1a24")
	back.size = Vector2(FRAME)
	vp.add_child(back)
	var p: TalentPickPanel = TalentPickPanel.new().setup(g.RK, rec)
	vp.add_child(p)
	await _frames(SETTLE)
	p.select(choice)
	await _frames(2)
	for l in laid:
		p.wheel._drop(TalentWheelHit.TRAY + int(l[0]), TalentWheel.cell(int(rec["offers"][0][0].get("ring", 0)), int(l[1])))
	await _frames(SETTLE)
	var img: Image = vp.get_texture().get_image()
	img.save_png(out_dir.path_join("ptt2_panel_%d.png" % laid.size()))
	vp.queue_free()
	await _frames(2)
	return img


func _sheet(frames: Array[Image]) -> Image:
	var cols: int = 3
	var rows: int = 2
	var w: int = PAD + (CELL.x + PAD) * cols
	var h: int = (LABEL_H + CELL.y + PAD) * rows + PAD
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0b0b10"))
	var lab_vp := SubViewport.new()
	lab_vp.size = Vector2i(w, h)
	lab_vp.transparent_bg = true
	lab_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lab_vp)
	var font: Font = ThemeDB.fallback_font
	for i in frames.size():
		var x: int = PAD + (i % cols) * (CELL.x + PAD)
		var y: int = PAD + (i / cols) * (LABEL_H + CELL.y + PAD)
		var l := Label.new()
		l.text = WORDS[i]
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color("#D4FF00"))
		l.position = Vector2(x, y)
		lab_vp.add_child(l)
		var im: Image = frames[i].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(x, y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
