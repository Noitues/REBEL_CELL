extends Node
## AV1 capture (G1-G3 in the build, one sheet for the designer): the full wheel with a sheet, the fight with ACTIVE FROM TALENTS and
## BENCH ASSISTS (and an assist hover forecast), raid planning with the talent panels, the doctrine page, a shop implant chip with its
## carrier, the SUPPLY LINES head line, the raid card with EARLY WARNING, the HQ price pills and the HQ picker panel.
## Capture-only state (wheels, doctrines and levers are set directly). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/av1_capture.tscn -- --out=<dir>`. Writes av1_<n>.png, sheet.png.

const CELL := Vector2i(640, 360)
const PAD := 10
const LABEL_H := 30
const SETTLE := 8
const CITY_WAIT_CAP := 1800
const DOC_SUPPLY := "b_cell_doctrine_supply_lines"
const DOC_EARLY := "b_cell_doctrine_early_warning"
const DOC_BLACK := "b_cell_doctrine_black_budget"
const LEVERS := {"wheelRule": 1, "wheel2": 1, "assist2": 1, "scope2": 1, "implPrice2": 1}

var out_dir: String = "user://av1_capture"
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
	img.save_png(out_dir.path_join("av1_%d.png" % _imgs.size()))
	_imgs.append(img)
	_words.append(words)
	print("av1: ", words)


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


## A new campaign (seed 2) with the G1-G3 levers on and `docs` on /root, played by the jump pilot until `pred(driver)` holds
## (`state` picks the pilot's route). `bench`: two extra operatives join the cell as soon as the first one exists (a bench for the assists).
func _reach(pred: Callable, state: String, docs: Dictionary, bench: bool) -> BCampaignSession:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	d.gs.apply_levers(LEVERS)
	d.gs.c.w2 = 1
	if not docs.is_empty():
		d.gs.c.doc = docs
		d.gs.cell.refresh()
	var added: bool = false
	for n in BJumpDriver.MAX_MOVES:
		if bench and not added and d.gs.c.crew.size() == 1:
			var w: Dictionary = _wheel("CQB", ["MENDER"], [])
			d.gs.c.crew.append(BOperativeState.from_digest({"id": 71, "cs": "SPARK", "cls": "SAPPER", "lv": 1, "deck": [], "wheel": w}))
			d.gs.c.crew.append(BOperativeState.from_digest({"id": 72, "cs": "VEIL", "cls": "HACKER", "lv": 1, "deck": []}))
			added = true
		if bool(pred.call(d)):
			return d.gs
		var m: String = d.next_move(state)
		if m == "" or not bool(d.gs.move(m)["ok"]):
			print("av1: pilot stuck at ", d.gs.c.screen, " move '", m, "'")
			return null
	return null


func _show(g: BCampaignSession) -> void:
	game.visible = true
	game.gs = g
	game.refresh()


func _run() -> void:
	game.visible = false
	BJumpDriver.enable()
	var wide: Dictionary = _fight_wheel()
	# 1 a full wheel with a sheet in hand
	var g1: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.HQ_READY), BJumpDriver.HQ_READY, {}, false)
	if g1 != null:
		var o1: BOperativeState = g1.c.crew[0]
		var rec4: Dictionary = g1.raid.op_record(o1)
		rec4["wheel"] = wide.duplicate(true)
		var segs: Array = rec4["wheel"]["seg"]
		for i in segs.size():
			if String(segs[i]) == "":
				segs[i] = "SHOT" if i >= 3 else "AP"
		rec4["offers"] = _sheet_offer()
		var p4: TalentPickPanel = TalentPickPanel.new().setup(g1.RK, rec4, Callable(), 1)
		game.visible = false
		_page(p4)
		await _frames(SETTLE)
		p4.wheel.held = TalentWheelHit.TRAY
		p4.wheel._mouse = p4.wheel.size * Vector2(0.5, 0.3)
		p4.wheel.queue_redraw()
		await _shot("1  talent wheel: full, a sheet in hand")
		_close_page()
	# 2 / 3 the fight: ACTIVE FROM TALENTS and BENCH ASSISTS, then an assist hover forecast
	var gf: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.NETRUN_BOSS), BJumpDriver.NETRUN_BOSS, {}, true)
	if gf != null:
		gf.c.op(gf.c.fighter).wheel = wide.duplicate(true)
		_show(gf)
		await _frames(30)
		await _shot("2  fight: ACTIVE FROM TALENTS + BENCH ASSISTS")
		var panel: BFightAssistPanel = game.view.find_child("AssistList", true, false) as BFightAssistPanel
		if panel != null:
			for r in BFightAssistPanel.data(gf.ss.fs.s):
				if (r["targets"] as Array).size() > 0:
					panel.show_forecast(int(r["oid"]), int((r["targets"] as Array)[0]))
					break
		await _shot("3  fight: hover an assist wedge, the forecast line (preview = result)")
	# 4 raid planning with the talent panels
	var gr: BCampaignSession = BJumpDriver.reach(BJumpDriver.RAID_INCOMING, BCitySource.maker())
	if gr != null:
		gr.apply_levers(LEVERS)
		gr.c.w2 = 1
		for oo in gr.c.crew:
			(oo as BOperativeState).wheel = wide.duplicate(true)
		print("av1: deploy ", gr.move("deploy:0").get("ok"), " screen ", gr.c.screen)
		_show(gr)
		await _wait_city()
		await _shot("4  raid planning: talent panels at the top of the info (%s)" % gr.c.screen)
	# 5 the doctrine page (the milestone pick) over the HQ
	var gd: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.HQ_READY), BJumpDriver.HQ_READY, {}, false)
	if gd != null:
		gd.c.doc_offer = PackedStringArray(["b_cell_doctrine_early_warning", "b_cell_doctrine_supply_lines", "b_cell_doctrine_deep_bench"])
		game.visible = false
		var hq5 := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
		_page(hq5)
		hq5.setup(gd)
		await _frames(30)
		await _shot("5  doctrine page: pick a doctrine")
		_close_page()
	# 6 the shop: an implant chip with its carrier
	var gs6: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.gs.c.screen == BCampaignState.SCREEN_SAFE and d.gs.c.offer != null \
		and d.gs.c.offer.imp_sale != "", BJumpDriver.NETRUN_BOSS, {}, false)
	if gs6 != null:
		_show(gs6)
		await _frames(60)
		await _shot("6  shop: the implant for sale says who would carry it")
	# 7 the SUPPLY LINES head line on the first payload page
	var g7: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.gs.c.screen == BCampaignState.SCREEN_REWARD and d.gs.c.offer != null \
		and d.gs.c.offer.supply, BJumpDriver.NETRUN_BOSS, {0: DOC_SUPPLY}, false)
	if g7 != null:
		_show(g7)
		await _frames(60)
		await _shot("7  SUPPLY LINES: the head line on the first payload page")
	# 8 the raid card with EARLY WARNING
	var g8: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.RAID_INCOMING), BJumpDriver.RAID_INCOMING, {0: DOC_EARLY}, false)
	if g8 != null:
		_show(g8)
		await _wait_city()
		await _shot("8  raid card: EARLY WARNING (to round N)")
	# 9 the HQ price pills (BLACK BUDGET) and 10 the HQ picker panel
	var gh: BCampaignSession = _reach(func(d: BJumpDriver) -> bool: return d.is_state(BJumpDriver.HQ_READY), BJumpDriver.HQ_READY, {0: DOC_BLACK}, false)
	if gh != null:
		gh.c.credits = 900
		game.visible = false
		var hq9 := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
		_page(hq9)
		hq9.setup(gh)
		await _frames(30)
		await _shot("9  HQ price pills: the price the move charges (BLACK BUDGET)")
		(gh.c.crew[0] as BOperativeState).wheel = _wheel("CQB", [TalentWheel2.HOLSTER], [])
		gh.c.root_dmg = [1, 3]
		gh.c.mend_q = 1
		hq9.refresh()
		await _frames(30)
		await _shot("10  HQ picker panel: SECOND HOLSTER + MENDER (clear of the crew)")
	_close_page()
	var sheet: Image = await _make_sheet()
	sheet.save_png(out_dir.path_join("sheet.png"))
	print("av1: sheet done")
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
