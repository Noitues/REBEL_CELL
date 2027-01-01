extends Node
## FWB24 capture: (1) the top wedge carrying 2, 3 and 4 status chips (one column on the center line), one sheet; (2) the seven harm
## stickers (VIRUS, CORRODE, EXPOSED, WEAKENED, TOXIN, JAM, MARK) one each on the top wedge, cropped. Drawing models only.
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_chips_capture.tscn -- --capture-dir=D:/rc_tmp/fwb24
## FWB25: --counts=2,3,4,6 --sheet=rim --harm=0 (only the chip counts sheet). --side=corp draws the top wedge as a corp wedge (print style) instead of ours (slap).

const CROP := Rect2i(780, 40, 360, 300)   ## around the top wedge (center x 960; rim y 96, R0 y 322)
const PAD := 8
const KINDS_6: Array[String] = ["VIRUS", "CORRODE", "EXPOSED", "TOXIN", "WEAKENED", "MARK"]   ## FWB25: up to six chips
const HARMS_7: Array[String] = ["VIRUS", "CORRODE", "EXPOSED", "WEAKENED", "TOXIN", "JAM", "MARK"]


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb24"))
	var side: String = String(args.get("side", "ours"))
	DirAccess.make_dir_recursive_absolute(dir)
	if String(args.get("refit", "0")) == "1":
		await _refit_sheet(dir + "/refit.png")
		get_tree().quit(0)
		return
	if String(args.get("types", "0")) == "1":
		if String(args.get("corp", "0")) == "1":
			await _corp_sheet(dir + "/corp_inverted.png")
			get_tree().quit(0)
			return
		await _types_sheet(dir + "/types.png")
		get_tree().quit(0)
		return
	var imgs: Array[Image] = []
	for n in String(args.get("counts", "2,3,4")).split(","):
		var kinds: Array[String] = []
		kinds.assign(KINDS_6.slice(0, int(n)))
		imgs.append(await _shot(kinds, side))
	_sheet(imgs, dir + "/" + String(args.get("sheet", "chips")) + ".png")
	if String(args.get("harm", "1")) == "0":
		get_tree().quit(0)
		return
	var harm: Array[Image] = []
	for k in HARMS_7:
		var one: Array[String] = [k]
		harm.append(await _shot(one, side))
	_sheet(harm, dir + "/harm.png")
	get_tree().quit(0)


func _shot(kinds: Array[String], side: String, tweak: Dictionary = {}, label: String = "", flagged: bool = false) -> Image:
	var c: FwContent = FwContent.shared()
	var golden: String = "res://tools/proto_web/export_fourwedge/golden/"
	var names: PackedStringArray = DirAccess.get_files_at(golden)
	IdSort.sort_ids(names)
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(golden + names[0]))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(c, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]))
	var m: Dictionary = FwWheelModel.from_board(s, c)
	for w: Dictionary in m["wedges"]:
		w["statuses"] = {}
		w["block"] = 0
		w["immune"] = {}
		w["charged"] = false
		if int(w["angle_deg"]) == -90:
			w["side"] = side
			for k: String in kinds:
				if k == FwWheelKitSticker.STATE_KIND:
					w["charged"] = true
				else:
					(w["statuses"] as Dictionary)[k] = 2
			for k: String in tweak:
				w[k] = tweak[k]
	var view := FwWheelView.new()
	var sv := SubViewport.new()
	sv.size = FwLab.WHEEL_SIZE
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.add_child(view)
	view.build_model(m, "live")
	if label != "":
		var lb := Label.new()
		lb.text = label
		lb.position = Vector2(CROP.position) + Vector2(6, 4)
		lb.add_theme_font_size_override("font_size", 15)
		lb.add_theme_color_override("font_color", Color(1, 0.2, 0.2) if flagged else Color(0.85, 0.9, 0.95))
		lb.add_theme_color_override("font_outline_color", Color.BLACK)
		lb.add_theme_constant_override("outline_size", 6)
		sv.add_child(lb)
	for i in 6:
		await get_tree().process_frame
	var img: Image = sv.get_texture().get_image().get_region(CROP)
	img.convert(Image.FORMAT_RGBA8)
	sv.queue_free()
	return img


func _sheet(imgs: Array[Image], path: String) -> void:
	var out := Image.create_empty(imgs.size() * (CROP.size.x + PAD) + PAD, CROP.size.y + 2 * PAD, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.05, 0.05, 0.07))
	for i in imgs.size():
		out.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, CROP.size), Vector2i(PAD + i * (CROP.size.x + PAD), PAD))
	out.save_png(path)
	print("fw_chips_capture: wrote ", path)


## FWB26: every wedge type / state FwWheelSvg draws, six chips each. [label, side, tweak, type, ours, has_value]
const CASES: Array = [
	["ATTACK ours", "ours", {"type": "ATTACK", "acts": 1, "value": 3, "just_taken": false}],
	["DEFEND ours", "ours", {"type": "DEFEND", "acts": 1, "value": 3, "just_taken": false}],
	["HEAL ours", "ours", {"type": "HEAL", "acts": 1, "value": 3, "just_taken": false}],
	["STATUS ours (x2)", "ours", {"type": "STATUS", "acts": 1, "value": 2, "just_taken": false, "buffs": ["VIRUS"], "under_needle": false}],
	["STATUS ours idle", "ours", {"type": "STATUS", "acts": 1, "value": 0, "just_taken": false, "buffs": [], "under_needle": false}],
	["ATTACK ours jammed", "ours", {"type": "ATTACK", "acts": 0, "value": 3, "just_taken": false}],
	["ATTACK ours just taken", "ours", {"type": "ATTACK", "acts": 0, "value": 3, "just_taken": true}],
	["ATTACK ours charged bomb", "ours", {"type": "ATTACK", "acts": 0, "value": 3, "just_taken": false}],
	["ATTACK corp", "corp", {"type": "ATTACK", "acts": 1, "value": 3, "just_taken": false}],
	["DEFEND corp", "corp", {"type": "DEFEND", "acts": 1, "value": 3, "just_taken": false}],
	["HEAL corp", "corp", {"type": "HEAL", "acts": 1, "value": 3, "just_taken": false}],
	["STATUS corp (x2)", "corp", {"type": "STATUS", "acts": 1, "value": 2, "just_taken": false, "buffs": ["VIRUS"], "under_needle": false}],
	["STATUS corp idle", "corp", {"type": "STATUS", "acts": 1, "value": 0, "just_taken": false, "buffs": [], "under_needle": false}],
	["ATTACK corp JAMMED", "corp", {"type": "ATTACK", "acts": 0, "value": 3, "just_taken": false}],
]
const SIX: Array[String] = ["VIRUS", "CORRODE", "EXPOSED", "TOXIN", "THORNS", "CHARGED"]


func _types_sheet(path: String) -> void:
	var imgs: Array[Image] = []
	var flags: PackedStringArray = []
	for c: Array in CASES:
		var tw: Dictionary = c[2]
		var t: String = String(tw["type"])
		var has_val: bool = int(tw["acts"]) > 0 and not (t == "STATUS" and (tw["buffs"] as Array).is_empty())
		var r: Dictionary = FwChipClearance.measure(t, String(c[1]) == "ours", has_val, 6, -90.0)
		var bad: PackedStringArray = []
		if r["icon_deep"]:
			bad.append("ICON %d%%" % int(round(float(r["reach"]) * 100.0)))
		if r["value"]:
			bad.append("VALUE")
		if r["hp"]:
			bad.append("HP")
		var label: String = String(c[0]) + ("  FLAG: " + " ".join(bad) if not bad.is_empty() else "  ok (tip at most)")
		if not bad.is_empty():
			flags.append("%s: %s" % [c[0], " ".join(bad)])
		imgs.append(await _shot(SIX, String(c[1]), tw, label, not bad.is_empty()))
	_grid(imgs, 4, path)
	print("FLAGS: ", "; ".join(flags) if not flags.is_empty() else "none")


func _grid(imgs: Array[Image], cols: int, path: String) -> void:
	var rows: int = ceili(float(imgs.size()) / cols)
	var out := Image.create_empty(cols * (CROP.size.x + PAD) + PAD, rows * (CROP.size.y + PAD) + PAD, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.05, 0.05, 0.07))
	for i in imgs.size():
		out.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, CROP.size), Vector2i(PAD + (i % cols) * (CROP.size.x + PAD), PAD + (i / cols) * (CROP.size.y + PAD)))
	out.save_png(path)
	print("fw_chips_capture: wrote ", path)


## FWB27: the corp cases, six chips each, inverted (left) and the print style (right) side by side, 2 cases per row.
func _corp_sheet(path: String) -> void:
	var imgs: Array[Image] = []
	for c: Array in CASES:
		if String(c[1]) != "corp":
			continue
		for style: String in [FwWheelKitSticker.CORP_STYLE_INVERTED, FwWheelKitSticker.CORP_STYLE_PRINT]:
			FwWheelKitSticker.corp_style = style
			imgs.append(await _shot(SIX, "corp", c[2], "%s  [%s]" % [c[0], style], false))
	FwWheelKitSticker.corp_style = FwWheelKitSticker.CORP_CHIP_STYLE
	_grid(imgs, 4, path)


## FWB31: a corp wedge holding a kept mode (FIELD REFIT chip, count = sr) alone, and with three other chips (the FIELD REFIT chip last).
func _refit_sheet(path: String) -> void:
	var imgs: Array[Image] = []
	var alone: Array[String] = []
	var three: Array[String] = ["VIRUS", "CORRODE", "THORNS"]
	imgs.append(await _shot(alone, "corp", {"refit": 2, "type": "ATTACK", "acts": 1, "value": 3, "just_taken": false}, "FIELD REFIT alone (sr 2)"))
	imgs.append(await _shot(three, "corp", {"refit": 2, "type": "ATTACK", "acts": 1, "value": 3, "just_taken": false}, "FIELD REFIT + VIRUS CORRODE THORNS"))
	imgs.append(await _shot(alone, "ours", {"refit": 1, "type": "ATTACK", "acts": 1, "value": 3, "just_taken": false}, "ours (slap), sr 1"))
	_sheet(imgs, path)
