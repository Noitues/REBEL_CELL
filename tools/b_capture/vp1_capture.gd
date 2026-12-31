extends Node
## VP1 capture (designer 3A / 4A): before / after of the text-heavy panels and the Scrap Swarm pack. "Before" is the old rows rebuilt from
## the same data (name: full line labels); "after" is the real panel. Shots: fight "Active from talents", raid talent panels, the bench
## assists panel, the Autoclave boss panel, a swarm of 3 and of 1 on the raid board (before = one mark per body, after = one per pack).
## Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/vp1_capture.tscn -- --out=<dir>`. Writes sheet.png.

const CELL := Vector2i(960, 540)
const PAD := 10
const LABEL_H := 30
const SETTLE := 8
const CITY_WAIT_CAP := 1800
const LEVERS := {"wheelRule": 1, "wheel2": 1, "assist2": 1, "scope2": 1, "implPrice2": 1}
const TEXT_PX := 12
const OLD_W := 330.0
const CROP := Vector2i(360, 200)

var out_dir: String = "user://vp1_capture"
var _words: Array[String] = []
var _imgs: Array[Image] = []
var game: BGame = null
var _holder: Control = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(words: String) -> void:
	await _frames(SETTLE)
	var img: Image = get_viewport().get_texture().get_image()
	_imgs.append(img)
	_words.append(words)
	print("vp1: ", words)


func _page(left: Control, right: Control, ltag: String, rtag: String) -> void:
	game.visible = false
	if _holder != null:
		_holder.queue_free()
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	var back := ColorRect.new()
	back.color = Color("#1b1a24")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.add_child(back)
	var cols: Array = [[left, ltag, 40.0], [right, rtag, 680.0]]
	for c in cols:
		var t := Label.new()
		t.text = String(c[1])
		t.add_theme_font_size_override("font_size", 22)
		t.add_theme_color_override("font_color", Color("#D4FF00"))
		t.position = Vector2(float(c[2]), 20.0)
		_holder.add_child(t)
		var node: Control = c[0]
		node.position = Vector2(float(c[2]), 70.0)
		_holder.add_child(node)


func _glass(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", GlassPanel.make(Palette.CELL_ACID, Color(Palette.DESK_DARK, 0.9), 8.0))
	p.add_child(c)
	return p


func _old_label(t: String, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(OLD_W, 0.0)
	l.add_theme_font_override("font", Palette.mono())
	l.add_theme_font_size_override("font_size", TEXT_PX)
	l.add_theme_color_override("font_color", col)
	return l


func _vbox(parts: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	for p in parts:
		v.add_child(p)
	return v


func _wheel(core: String, majors: Array, minors: Array) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in majors.size():
		(w["seg"] as Array)[i] = majors[i]
	for i in minors.size():
		(w["seg"] as Array)[3 + i] = minors[i]
	return w


## A wheel whose stickers all act in a fight (as many as the config finds).
func _fight_wheel() -> Dictionary:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var ids: Array = C.w2_talents.keys()
	IdSort.sort_ids(ids)
	var core: String = ""
	var majors: Array = []
	var minors: Array = []
	for id in ids:
		var r: Dictionary = C.w2_talents[id]
		var kind: String = String(r.get("kind", ""))
		if r.has("cross_of") or bool(r.get("bench_major", false)):
			continue
		var w: Dictionary = TalentWheel2.empty()
		w["core"] = "CQB"
		if kind == TalentWheel2.KIND_SIGNATURE:
			w["core"] = String(id)
		elif kind == TalentWheel2.KIND_MAJOR:
			(w["seg"] as Array)[0] = String(id)
		else:
			(w["seg"] as Array)[3] = String(id)
		var hit: bool = false
		for row in TalentWheel2.fight_list({"wheel": w, "holster": ""}):
			if String(row["id"]) == String(id):
				hit = true
		if not hit:
			continue
		if kind == TalentWheel2.KIND_SIGNATURE and core == "":
			core = String(id)
		elif kind == TalentWheel2.KIND_MAJOR and majors.size() < 3:
			majors.append(String(id))
		elif kind == TalentWheel2.KIND_MINOR and minors.size() < 6:
			minors.append(String(id))
	return _wheel(core if core != "" else "CQB", majors, minors)


func _reach(pred: Callable, state: String, bench: bool) -> BCampaignSession:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	d.gs.apply_levers(LEVERS)
	d.gs.c.w2 = 1
	var added: bool = false
	for n in BJumpDriver.MAX_MOVES:
		if bench and not added and d.gs.c.crew.size() == 1:
			d.gs.c.crew.append(BOperativeState.from_digest({"id": 71, "cs": "SPARK", "cls": "SAPPER", "lv": 1, "deck": [], "wheel": _wheel("CQB", ["MENDER"], [])}))
			d.gs.c.crew.append(BOperativeState.from_digest({"id": 72, "cs": "VEIL", "cls": "HACKER", "lv": 1, "deck": []}))
			added = true
		if bool(pred.call(d)):
			return d.gs
		var m: String = d.next_move(state)
		if m == "" or not bool(d.gs.move(m)["ok"]):
			print("vp1: pilot stuck at ", d.gs.c.screen, " move '", m, "'")
			return null
	return null


func _wait_city(v: Control) -> void:
	for i in CITY_WAIT_CAP:
		if v != null and v.has_method("city_built") and bool(v.call("city_built")):
			break
		await get_tree().process_frame
	await _frames(40)


func _crop(img: Image, centre: Vector2) -> Image:
	var o := Vector2i(clampi(int(centre.x) - CROP.x / 2, 0, img.get_width() - CROP.x), clampi(int(centre.y) - CROP.y / 2, 0, img.get_height() - CROP.y))
	return img.get_region(Rect2i(o, CROP))


func _pair(a: Image, b: Image, words: String) -> void:
	var w: int = a.get_width() + b.get_width() + 20
	var img := Image.create(w, maxi(a.get_height(), b.get_height()), false, Image.FORMAT_RGBA8)
	img.fill(Color("#1b1a24"))
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	img.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	img.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 20, 0))
	_imgs.append(img)
	_words.append(words)


func _run() -> void:
	game.visible = false
	BJumpDriver.enable()
	var wide: Dictionary = _fight_wheel()
	var gk: BCampaignSession = BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	var rk: RaidContent = gk.RK
	# 1 fight "Active from talents": before / after
	var rows: Array = TalentWheel2.fight_list({"wheel": wide, "holster": ""})
	var old1: Array = [_old_label(tr("ACTIVE FROM TALENTS"), Palette.CELL_ACID)]
	var new1: Array = [_old_label(tr("ACTIVE FROM TALENTS"), Palette.CELL_ACID)]
	for r in rows:
		old1.append(_old_label("%s: %s" % [TalentW2Text.name_of(String(r["id"])), TalentW2Text.netrun(String(r["id"]))], Palette.TEXT_HI))
		new1.append(BIconRow.of_talent(String(r["id"]), rk, false, Palette.TEXT_HI, TEXT_PX))
	_page(_glass(_vbox(old1)), _glass(_vbox(new1)), "BEFORE: name and the whole line", "AFTER: a pictogram and the name (line on hover)")
	await _shot("1  fight: Active from talents (%d rows)" % rows.size())
	# 2 raid talent panels
	var gr: BCampaignSession = BJumpDriver.reach(BJumpDriver.RAID_INCOMING, BCitySource.maker())
	if gr != null:
		gr.apply_levers(LEVERS)
		gr.c.w2 = 1
		for oo in gr.c.crew:
			(oo as BOperativeState).wheel = wide.duplicate(true)
		gr.move("deploy:0")
		game.gs = gr
		game.refresh()
		var rv: BRaidView = game.view as BRaidView
		await _wait_city(rv)
		var st: BRaidState = rv.shown_state()
		var pans: Array = BRaidTalentPanels.data(st, gr.RK)
		var old2: Array = []
		for p in pans:
			old2.append(_old_label("%s  %s" % [String(p["cs"]).to_upper(), tr("ACTIVE FROM TALENTS")], Palette.CELL_ACID))
			for r in p["rows"]:
				var ln: String = TalentW2Text.raid(String(r["id"]))
				old2.append(_old_label("%s: %s" % [TalentW2Text.name_of(String(r["id"])), ln if ln != "" else String(r["line"])], Palette.TEXT_HI))
		var new2 := BRaidTalentPanels.new().setup(pans, Palette.CELL_ACID, GlassPanel.FILL, gr.RK)
		_page(_glass(_vbox(old2)), new2, "BEFORE: raid talent panel", "AFTER: icons and names (raid line on hover)")
		await _shot("2  raid: the talent panels of the stationed operatives")
	# 3 the bench assists panel
	var gf: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.NETRUN_BOSS), BJumpDriver.NETRUN_BOSS, true)
	if gf != null:
		var s: TakeoverState = gf.ss.fs.s
		var old3: Array = [_old_label(tr("BENCH ASSISTS"), Palette.CELL_ACID)]
		for r in BFightAssistPanel.data(s):
			old3.append(_old_label("%s  %s  %d/%d" % [String(r["cs"]).to_upper(), String(r["cls"]), int(r["left"]), int(r["uses"])], Palette.TEXT_HI))
			old3.append(_old_label(String(r["line"]), Palette.TEXT_LO))
		var new3: BFightAssistPanel = BFightAssistPanel.new().setup(s, gf.ss.fs.C)
		_page(_glass(_vbox(old3)), _glass(new3), "BEFORE: bench assists", "AFTER: class pictogram, one line, uses as pips")
		await _shot("3  fight: bench assists")
	# 4 the Autoclave boss panel
	_close_page()
	game.visible = true
	await _frames(10)
	game.set_dev_strip(true)
	if game.start_boss1("boss1-block-ok-h3"):
		await _frames(40)
		var bs: TakeoverState = game.gs.ss.fs.s
		var bl: Array[String] = Boss1Panel.lines(bs, game.gs.K, null, "")
		var old4: Array = [_old_label(bl[0], Palette.NEON_VIOLET), _old_label(bl[1], Palette.TEXT_HI)]
		(old4[1] as Label).custom_minimum_size = Vector2(Boss1Panel.WIDTH - 24.0, 0.0)
		var np := Boss1Panel.new()
		np.position = Vector2.ZERO
		np.sync(bs, game.gs.K, null, "")
		var op := PanelContainer.new()
		op.add_theme_stylebox_override("panel", GlassPanel.make(Palette.NEON_VIOLET, Color(Palette.DESK_DARK, 0.9), 8.0))
		op.add_child(_vbox(old4))
		_page(op, np, "BEFORE: Autoclave panel", "AFTER: icon rows, counters as pips (words on hover)")
		np.position = Vector2(680.0, 70.0)
		await _shot("4  fight: the Autoclave boss panel")
	_close_page()
	# 5 / 6 a swarm on the raid board: 3 bodies, then 1
	# the same frame dicts and RaidLookMarks functions the board uses, drawn by RaidVehicle on a plain page
	for n in [3, 1]:
		var fr: Array = []
		var old: Array = []
		for i in n:
			fr.append({"id": 11 + i, "k": "N", "cell": 0, "hp": 2, "st": "", "bodies": n, "pk": 11})
			old.append({"id": 11 + i, "k": "N", "cell": 0, "hp": 2, "st": "", "bodies": n, "pk": -1})
		var lk: RaidLook = RaidLook.shared()
		var pa := _Marks.new()
		pa.units = old
		pa.look = lk
		pa.custom_minimum_size = Vector2(300.0, 300.0)
		var pb := _Marks.new()
		pb.units = RaidLookMarks.pack_leads(fr)
		pb.look = lk
		pb.custom_minimum_size = Vector2(300.0, 300.0)
		_page(pa, pb, "BEFORE: a mark per body", "AFTER: one mark per pack (bodies left: %d)" % n)
		await _shot("%d  Scrap Swarm pack, %d bodies alive" % [5 if n == 3 else 6, n])
	_close_page()
	var sheet: Image = await _make_sheet()
	sheet.save_png(out_dir.path_join("sheet.png"))
	print("vp1: sheet done")
	get_tree().quit(0)


## The swarm marks as the raid board draws them: RaidLookMarks.unit_icon_type per unit, RaidVehicle.draw, the board's stagger.
class _Marks extends Control:
	var units: Array = []
	var look: RaidLook = null

	func _draw() -> void:
		var r: float = 40.0
		for u in units:
			var off := Vector2(float(int(u["id"]) % 3 - 1), float(int(u["id"]) / 3 % 3 - 1)) * r * 0.5
			RaidVehicle.draw(self, Vector2(150.0, 150.0) + off, r, RaidLookMarks.unit_icon_type(look, u), &"solace", 1.0)


func _close_page() -> void:
	if _holder != null:
		_holder.queue_free()
		_holder = null


func _make_sheet() -> Image:
	var cols: int = 2
	var rows: int = int(ceil(float(_imgs.size()) / float(cols)))
	var w: int = PAD + (CELL.x + PAD) * cols
	var h: int = (LABEL_H + CELL.y + PAD) * rows + PAD
	var sheet := Image.create(w, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0b0b10"))
	var lab_vp := SubViewport.new()
	lab_vp.size = Vector2i(w, h)
	lab_vp.transparent_bg = true
	lab_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(lab_vp)
	for i in _imgs.size():
		var x: int = PAD + (i % cols) * (CELL.x + PAD)
		var y: int = PAD + (i / cols) * (LABEL_H + CELL.y + PAD)
		var l := Label.new()
		l.text = _words[i]
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_color", Color("#D4FF00"))
		l.position = Vector2(x, y)
		lab_vp.add_child(l)
		var im: Image = _imgs[i].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		var k: float = minf(float(CELL.x) / float(im.get_width()), float(CELL.y) / float(im.get_height()))
		im.resize(int(im.get_width() * k), int(im.get_height() * k), Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
