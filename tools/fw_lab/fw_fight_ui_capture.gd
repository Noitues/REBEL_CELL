extends Node
## FWB47 capture: the fight screen at 1920x1080 with the plate idle.png's numbers (operative 5, two free-loss shields, energy 0 / 3), SEND IT at
## rest and hovered / pressed / disabled. Run through tools/run_windowed.py (muted):
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_fight_ui_capture.tscn -- --capture-dir=D:/rc_tmp/fwb47/cap

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb47/cap"))
	DirAccess.make_dir_recursive_absolute(dir)
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	screen.bound = false
	add_child(screen)
	await get_tree().process_frame
	screen.start(FwFightController.start("training", 3, "virus", "block", PackedStringArray(), null, {}))
	var v: FwFightView = screen.view
	v.show_hud({"enemy_name": "INTAKE DAEMON", "integrity": 5, "shields": 2, "energy": 0, "energy_max": 3, "hand": []})
	await _shot(dir, "idle")
	v.show_hud({"enemy_name": "INTAKE DAEMON", "integrity": 5, "shields": 2, "energy": 2, "energy_max": 3, "hand": []})
	await _shot(dir, "energy2")
	v.send_button.disabled = true
	await _shot(dir, "disabled")
	print("fw_fight_ui_capture: done")
	get_tree().quit(0)


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])
