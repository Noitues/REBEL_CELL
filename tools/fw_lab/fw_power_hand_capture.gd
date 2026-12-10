extends Node
## FWB21 capture: a live fight (scenes/fw/fw_fight.tscn) whose deck is power cards only, turn 1, so the hand shows the family-tinted rings.
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_power_hand_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb21

const SCENE := "res://scenes/fw/fw_fight.tscn"
const GOLDEN_DIR := "res://tools/proto_web/export_fourwedge/golden/"
const DECK: Array[String] = ["BREACH", "FOCUS", "BELT", "CARRIER", "LIFELINE", "FEEDBACK", "KWALL", "ULINE", "SOLDER", "ECHO", "NEXUS", "DEADHAND"]
const SETTLE_FRAMES := 90   ## the hand faces bake asynchronously


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb21"))
	DirAccess.make_dir_recursive_absolute(dir)
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child(screen)
	await get_tree().process_frame
	var names: PackedStringArray = DirAccess.get_files_at(GOLDEN_DIR)
	IdSort.sort_ids(names)
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_DIR + names[0]))
	var deck := PackedStringArray()
	for k in DECK:
		deck.append(k)
	screen.start(FwFightController.start(String(f["enemy"]), int(f["seed"]), String(f["family"]), String(f["mode"]), deck))
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/fight_power_hand.png")
	print("fw_power_hand_capture: wrote ", img.get_size())
	get_tree().quit(0)
