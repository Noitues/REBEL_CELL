extends Node
## FWB42 capture: the NF28 fight header + legend at 1280x720 for the parity sheet. The three golden states (the kit's golden/ composites: rack, turn,
## corp wedges, signature forced onto the header after the fight's own HUD), plus the guided first fight and AUTOCLAVE as they play.
## Run through tools/run_windowed.py, never a bare windowed godot (muted):
##   python tools/run_windowed.py --log <log> -- --resolution 1280x720 res://tools/fw_lab/fw_header_capture.tscn -- --capture-dir=D:/rc_tmp/fwb42/cap

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
## [file, enemy id, rack, turn, corp, signature]
const GOLDEN: Array = [["golden_1_sterile_field", "sterile", "STERILE FIELD", 3, 6, "CORRODE"],
	["golden_2_quarantine_warden", "warden", "QUARANTINE WARDEN", 12, 3, "JAM"],
	["golden_3_preventative_care", "strike", "PREVENTATIVE CARE", 9, 4, "MARK"]]
const REAL: Array = [["guided", "training"], ["autoclave", "autoclave"]]

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb42/cap"))
	DirAccess.make_dir_recursive_absolute(dir)
	for g: Array in GOLDEN:
		await _open(String(g[1]))
		_screen.view.header.show_state(String(g[2]), int(g[3]), int(g[4]), String(g[5]))
		await _shot(dir, String(g[0]))
	for r: Array in REAL:
		await _open(String(r[1]))
		await _shot(dir, String(r[0]))
	print("fw_header_capture: done")
	get_tree().quit(0)


func _open(enemy: String) -> void:
	if _screen != null:
		_screen.queue_free()
		await get_tree().process_frame
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = false
	add_child(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start(enemy, 3, "virus", "block", PackedStringArray(), null, {}))


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])
	print("fw_header_capture: wrote ", name_, " header ", _screen.view.header.shown)
