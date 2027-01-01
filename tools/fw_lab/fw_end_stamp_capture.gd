extends Node
## FWB19 capture: the end stamp over the live wheel (golden fight 01 at turn 1), VICTORY and DEFEAT at 0 / 0.32 / 0.64 / 1.0 s plus the
## DEFEAT red variant at 0.64 / 1.0 s; each frame saved whole (end_<word>_<ms>.png). The 2-row comparison sheet is composed by
## tools/fw_lab/fw_end_stamp_sheet.py. Run through tools/run_windowed.py:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_end_stamp_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb19

## The first file of the golden dir (its name changes at every engine sync: FWB22).
const GOLDEN_DIR := "res://tools/proto_web/export_fourwedge/golden/"
const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 6
const BAKE_FRAMES := 60
const TIMES: Array[float] = [0.0, 0.32, 0.64, 1.0]
const RED_TIMES: Array[float] = [0.64, 1.0]


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb19"))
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
	var stamp: FwEndStamp = screen.view.end_stamp
	for word in ["VICTORY", "DEFEAT"]:
		stamp.palette = "blue"
		stamp.play(word, false)
		for t in TIMES:
			await _shot(stamp, dir, "end_%s_%03d" % [word, int(round(t * 100.0))], t)
	stamp.palette = "red"
	stamp.play("DEFEAT", false)
	for t in RED_TIMES:
		await _shot(stamp, dir, "end_DEFEAT_red_%03d" % int(round(t * 100.0)), t)
	get_tree().quit(0)


func _shot(stamp: FwEndStamp, dir: String, name_: String, t: float) -> void:
	stamp.apply(t)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name_])
	print("fw_end_stamp_capture: wrote ", name_, " ", img.get_size())


func _golden_first() -> String:
	var names: PackedStringArray = DirAccess.get_files_at(GOLDEN_DIR)
	IdSort.sort_ids(names)
	return names[0]
