extends Node
## FWB40 capture: the corp changes a wedge of yours (engine v28): STERILE FIELD on turn 3 (slot 0 NULL, null_wedge.png) and DIALYSIS LOOP on
## turn 4 (slot 6 a forced HEAL, dialysis_heal.png), on the live fight scene, with the hovered wedge's words as a tooltip drawn by the engine.
## Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_null_capture.tscn -- --capture-dir=D:/rc_tmp/fwb40

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
## [file, enemy, turn the fight is advanced to]
const SHOTS: Array = [["null_wedge", "sterile", 3], ["dialysis_heal", "dialysis", 4]]

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb40"))
	DirAccess.make_dir_recursive_absolute(dir)
	for shot: Array in SHOTS:
		if _screen != null:
			_screen.queue_free()
			await get_tree().process_frame
		_screen = (load(SCENE) as PackedScene).instantiate()
		_screen.bound = false
		add_child(_screen)
		await get_tree().process_frame
		var ctl: FwFightController = FwFightController.start(String(shot[1]), 3, "virus", "block", PackedStringArray(), null, {})
		while ctl.state.turn < int(shot[2]):
			FwFight.advance(ctl.state, ctl.content)
		_screen.start(ctl)
		for i in SETTLE_FRAMES:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, String(shot[0])])
		print("fw_null_capture: wrote ", shot[0])
	print("fw_null_capture: done")
	get_tree().quit(0)
