extends Node
## PTT2 capture (the talent wheel 2 on screen): the wheel empty and full on the roster page, a sheet offer being placed, a sheet for a full
## wheel (DISCARD), a fight with "active from talents", a raid with the per-operative panels, the SECOND HOLSTER and MENDER picks.
## Capture-only state: the operatives' wheels are set directly (no rules are run). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ptt2_capture.tscn -- --out=<dir>`. Writes ptt2_<n>.png, ptt2_sheet.png.

const CELL := Vector2i(640, 360)
const PAD := 10
const LABEL_H := 30
const SETTLE := 8
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://ptt2_w2"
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
	img.save_png(out_dir.path_join("ptt2_%d.png" % _imgs.size()))
	_imgs.append(img)
	_words.append(words)
	print("ptt2: ", words)


func _wait_city() -> void:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		var built: bool = true
		if v != null and v.has_method("city_built"):
			built = bool(v.call("city_built"))
		var nc: NeonCity = v.get_node_or_null("CityBackdrop") as NeonCity if v != null else null
		if nc != null:
			built = nc.view3d == null or nc.view3d.built()
		if built:
			await _frames(40)
			return
		await get_tree().process_frame


## A wheel2 wheel with core `core`, MAJORs `majors` (cells 0-2) and MINORs `minors` (cells 3-8).
func _wheel(core: String, majors: Array, minors: Array) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in majors.size():
		(w["seg"] as Array)[i] = majors[i]
	for i in minors.size():
		(w["seg"] as Array)[3 + i] = minors[i]
	return w


## A wheel whose stickers all act in a fight (TalentWheel2.fight_list), as many as the config finds.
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


func _page(node: Control) -> void:
	if _holder != null:
		_holder.queue_free()
	_holder = Control.new()
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	var back := ColorRect.new()
	back.color = Color("#1b1a24")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.add_child(back)
	_holder.add_child(node)


func _close_page() -> void:
	if _holder != null:
		_holder.queue_free()
		_holder = null


func _sheet_offer() -> Array:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	return [[{"k": majors[0], "m": [minors[0], minors[1]], "ring": 0}, {"k": majors[1], "m": [minors[2], minors[3]], "ring": 0}]]


func _run() -> void:
	game.visible = false
	BJumpDriver.enable()
	var g: BCampaignSession = BJumpDriver.reach(BJumpDriver.HQ_READY, BCitySource.maker())
	if g == null:
		print("ptt2: no session")
		get_tree().quit(1)
		return
	g.c.w2 = 1
	var o: BOperativeState = g.c.crew[0]
	var wide: Dictionary = _fight_wheel()
	print("ptt2: fight wheel ", wide)
	# 1 / 2 the roster page: empty, full
	o.wheel = TalentWheel2.empty()
	_page(BRosterBook.new().setup(g, o.id))
	await _shot("1  wheel2 empty")
	o.wheel = wide.duplicate(true)
	_page(BRosterBook.new().setup(g, o.id))
	await _shot("2  wheel2 full")
	# 3 a sheet offer: the MAJOR and one MINOR laid
	var rec: Dictionary = g.raid.op_record(o)
	rec["wheel"] = _wheel(String(wide["core"]), [], [])
	rec["offers"] = _sheet_offer()
	var p: TalentPickPanel = TalentPickPanel.new().setup(g.RK, rec, Callable(), 1)
	_page(p)
	await _frames(SETTLE)
	p.wheel._drop(TalentWheelHit.TRAY + 0, 1)
	p.wheel._drop(TalentWheelHit.TRAY + 1, 4)
	await _shot("3  a sheet offer being placed")
	# 4 a sheet for a full wheel: DISCARD offered, any major cell may be replaced
	var rec4: Dictionary = g.raid.op_record(o)
	rec4["wheel"] = wide.duplicate(true)
	var segs: Array = rec4["wheel"]["seg"]
	for i in segs.size():
		if String(segs[i]) == "":
			segs[i] = "SHOT" if i >= 3 else "AP"
	rec4["offers"] = _sheet_offer()
	var p4: TalentPickPanel = TalentPickPanel.new().setup(g.RK, rec4, Callable(), 1)
	_page(p4)
	await _frames(SETTLE)
	p4.wheel.held = TalentWheelHit.TRAY
	p4.wheel._mouse = p4.wheel.size * Vector2(0.5, 0.3)
	p4.wheel.queue_redraw()
	await _shot("4  a sheet for a full wheel (DISCARD, targets lit)")
	_close_page()
	# 5 a fight with the active list
	var gf: BCampaignSession = BJumpDriver.reach(BJumpDriver.NETRUN_BOSS, BCitySource.maker())
	if gf != null:
		gf.c.w2 = 1
		var rn: BOperativeState = gf.c.op(gf.c.fighter)
		rn.wheel = wide.duplicate(true)
		game.visible = true
		game.gs = gf
		game.refresh()
		await _frames(30)
		await _shot("5  a fight: ACTIVE FROM TALENTS")
	# 6 a raid with the per-operative panels
	var gr: BCampaignSession = BJumpDriver.reach(BJumpDriver.RAID_INCOMING, BCitySource.maker())
	if gr != null:
		gr.c.w2 = 1
		for oo in gr.c.crew:
			(oo as BOperativeState).wheel = wide.duplicate(true)
		var r6: Dictionary = gr.move("deploy:0")
		print("ptt2: deploy ", r6.get("ok"), " screen ", gr.c.screen)
		game.gs = gr
		game.refresh()
		await _wait_city()
		await _shot("6  a raid: talent panels (%s)" % gr.c.screen)
	# 7 the SECOND HOLSTER and MENDER picks over the workshop
	var gh: BCampaignSession = BJumpDriver.reach(BJumpDriver.HQ_READY, BCitySource.maker())
	if gh != null:
		gh.c.w2 = 1
		var oh: BOperativeState = gh.c.crew[0]
		var wh: Dictionary = _wheel("CQB", [TalentWheel2.HOLSTER], [])
		oh.wheel = wh
		gh.c.root_dmg = [1, 3]
		gh.c.mend_q = 1
		game.visible = false
		var hq := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
		_page(hq)
		hq.setup(gh)
		await _frames(30)
		await _shot("7  SECOND HOLSTER + MENDER picks (%s)" % gh.c.screen)
	_close_page()
	var sheet: Image = await _make_sheet()
	sheet.save_png(out_dir.path_join("ptt2_sheet.png"))
	print("ptt2: sheet done")
	get_tree().quit(0)


func _make_sheet() -> Image:
	var cols: int = 3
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
		im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(x, y + LABEL_H))
	await _frames(4)
	var cap_img: Image = lab_vp.get_texture().get_image()
	cap_img.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(cap_img, Rect2i(Vector2i.ZERO, cap_img.get_size()), Vector2i.ZERO)
	return sheet
