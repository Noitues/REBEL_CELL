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


func _shot(kinds: Array[String], side: String) -> Image:
	var c: FwContent = FwContent.shared()
	var golden: String = "res://tools/proto_web/export_fourwedge/golden/"
	var names: PackedStringArray = DirAccess.get_files_at(golden)
	names.sort()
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
				(w["statuses"] as Dictionary)[k] = 2
	var view := FwWheelView.new()
	var sv := SubViewport.new()
	sv.size = FwLab.WHEEL_SIZE
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	sv.add_child(view)
	view.build_model(m, "live")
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
