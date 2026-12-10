extends Node
## FWB7 capture: the live fight scene (scenes/fw/fw_fight.tscn) on golden fight 01 at turn 1, a card picked (legal wedges outlined),
## after two plays (forecast pen), after SEND IT (snapped to the result), and the end panel; each frame saved, then a 2x2 sheet of
## turn 1 / two plays / after SEND IT / end panel. Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_fight_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb7

## The first file of the golden dir (its name changes at every engine sync: FWB22).
const GOLDEN_DIR := "res://tools/proto_web/export_fourwedge/golden/"
const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
const SHEET_FRAMES: Array[String] = ["01_turn1", "03_two_plays", "04_after_send_it", "05_end_panel"]
const SEND_IT_GUARD := 40

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb7"))
	DirAccess.make_dir_recursive_absolute(dir)
	_screen = (load(SCENE) as PackedScene).instantiate()
	add_child(_screen)
	await get_tree().process_frame
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_DIR + _golden_first()))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	_screen.start(FwFightController.start(String(f["enemy"]), int(f["seed"]), String(f["family"]), String(f["mode"]), deck))
	var ctl: FwFightController = _screen.controller
	var shots: Dictionary = {}
	shots["01_turn1"] = await _shot(dir, "01_turn1")
	var first: Dictionary = f["steps"][0]
	ctl.pick(int(first["play"][0]))
	shots["02_picked"] = await _shot(dir, "02_picked")
	ctl.play(int(first["play"][0]), int(first["play"][1]))
	# a second play: the first legal move, so the forecast shows two plays' worth
	var moves: Array = FwPlay.moves(ctl.state, ctl.content)
	if not moves.is_empty():
		ctl.play(int(moves[0]["h"]), int(moves[0]["i"]))
	shots["03_two_plays"] = await _shot(dir, "03_two_plays")
	ctl.send_it()
	shots["04_after_send_it"] = await _shot(dir, "04_after_send_it")
	var guard: int = 0
	while not ctl.is_over() and guard < SEND_IT_GUARD:
		ctl.send_it()
		guard += 1
	shots["05_end_panel"] = await _shot(dir, "05_end_panel")
	_sheet(dir, shots)
	print("fw_fight_capture: placeholder faces ", _screen.view.placeholder_ids(), " outcome ", ctl.outcome())
	get_tree().quit(0)


func _shot(dir: String, name_: String) -> Image:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name_])
	print("fw_fight_capture: wrote ", name_, " ", img.get_size())
	return img


func _sheet(dir: String, shots: Dictionary) -> void:
	var a: Image = shots[SHEET_FRAMES[0]]
	var w: int = a.get_width()
	var h: int = a.get_height()
	var sheet := Image.create(w * 2, h * 2, false, a.get_format())
	for i in SHEET_FRAMES.size():
		var img: Image = shots[SHEET_FRAMES[i]]
		img.convert(a.get_format())
		sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_png(dir + "/sheet.png")
	print("fw_fight_capture: wrote sheet ", sheet.get_size())


func _golden_first() -> String:
	var names: PackedStringArray = DirAccess.get_files_at(GOLDEN_DIR)
	IdSort.sort_ids(names)
	return names[0]
