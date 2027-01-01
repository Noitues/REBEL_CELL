extends Node
## FWB38 capture: each of the five street-end racks on the live fight scene, after one card and one SEND IT (rack_<id>.png).
## Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_rack_capture.tscn -- --capture-dir=D:/rc_tmp/fwb38

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb38"))
	DirAccess.make_dir_recursive_absolute(dir)
	for id in FwContent.shared().cfg.racks:
		if _screen != null:
			_screen.queue_free()
			await get_tree().process_frame
		_screen = (load(SCENE) as PackedScene).instantiate()
		_screen.bound = false
		add_child(_screen)
		await get_tree().process_frame
		_screen.start(FwFightController.start(String(id), 3, "virus", "block", PackedStringArray(), null, {}))
		var ctl: FwFightController = _screen.controller
		var mv: Array = FwPlay.moves(ctl.state, ctl.content)
		if not mv.is_empty():
			ctl.play(int(mv[0]["h"]), int(mv[0]["i"]))
		ctl.send_it()
		for i in SETTLE_FRAMES:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/rack_%s.png" % [dir, String(id)])
		print("fw_rack_capture: wrote ", id)
	print("fw_rack_capture: done")
	get_tree().quit(0)
