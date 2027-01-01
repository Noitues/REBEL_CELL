extends Node
## FWB18a capture: the live fight at hand start with the first, a middle and the last hand card hovered (set_hovered, as the mouse
## signals do), plus one picked-and-hovered; a 2x2 sheet. Run through tools/run_windowed.py:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_hover_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb18a

## The first file of the golden dir (its name changes at every engine sync: FWB22).
const GOLDEN_DIR := "res://tools/proto_web/export_fourwedge/golden/"
const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 10
const BAKE_FRAMES := 60


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb18a"))
	DirAccess.make_dir_recursive_absolute(dir)
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child(screen)
	await get_tree().process_frame
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_DIR + _golden_first()))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	screen.start(FwFightController.start(String(f["enemy"]), int(f["seed"]), String(f["family"]), String(f["mode"]), deck))
	for i in BAKE_FRAMES:
		await get_tree().process_frame
	var n: int = screen.view.hand_cards().size()
	var picks: Array[int] = [0, n / 2, n - 1, 0]
	var shots: Array[Image] = []
	for s in picks.size():
		if s == 3:
			screen.controller.pick(0)
			for i in SETTLE_FRAMES:
				await get_tree().process_frame
		for c in screen.view.hand_cards():
			c.set_hovered(false)
		screen.view.hand_cards()[picks[s]].set_hovered(true)
		for i in SETTLE_FRAMES:
			await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("%s/hover_%d.png" % [dir, s])
		shots.append(img)
		print("fw_hover_capture: wrote hover_", s, " card ", picks[s], " of ", n)
	var w: int = shots[0].get_width()
	var h: int = shots[0].get_height()
	var sheet := Image.create(w * 2, h * 2, false, shots[0].get_format())
	for i in shots.size():
		shots[i].convert(shots[0].get_format())
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_png(dir + "/sheet.png")
	print("fw_hover_capture: wrote sheet ", sheet.get_size())
	get_tree().quit(0)


func _golden_first() -> String:
	var names: PackedStringArray = DirAccess.get_files_at(GOLDEN_DIR)
	IdSort.sort_ids(names)
	return names[0]
