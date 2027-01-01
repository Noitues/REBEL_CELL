extends Node
## FWB36 capture: the guided first fight on the live fight scene (the lab launcher's unbound screen, enemy `training`): step 1 (play AMP: the arrow
## on the card, then on the wedge once it is picked), step 2 (the forecast line, then SEND IT), step 3 (the needle line, then AMP again), step 4
## (SEND IT), and free play (turn 3: the lines of the moment, then the line that stays). Each frame saved.
## Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_guide_capture.tscn -- --capture-dir=D:/rc_tmp/fwb36

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb36"))
	DirAccess.make_dir_recursive_absolute(dir)
	_screen = (load(SCENE) as PackedScene).instantiate()
	add_child(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start("training", 1, "virus", "block"))
	var ctl: FwFightController = _screen.controller
	var s: FwState = ctl.state
	await _shot(dir, "step1")
	ctl.pick(s.hand.find("AMP"))
	await _shot(dir, "step1_picked")
	ctl.play(s.hand.find("AMP"), 3)
	await _shot(dir, "step2_forecast")
	_screen.guide.sticker.pressed.emit()
	await _shot(dir, "step2")
	ctl.send_it()
	await _shot(dir, "step3_needle")
	_screen.guide.sticker.pressed.emit()
	ctl.pick(s.hand.find("AMP"))
	await _shot(dir, "step3")
	ctl.play(s.hand.find("AMP"), 3)
	await _shot(dir, "step4")
	ctl.send_it()
	await _shot(dir, "free_play")
	var k := 0
	while _screen.guide.more:
		_screen.guide.next.pressed.emit()
		k += 1
		await _shot(dir, "free_play_line%d" % k)
	await _shot(dir, "free_play_mouse")
	ctl.pick(s.hand.find("RANGE"))
	await _shot(dir, "free_play_range")
	ctl.pick(-1)
	print("fw_guide_capture: gi ", s.gi, " turn ", s.turn, " outcome ", ctl.outcome(), " line ", _screen.guide.line)
	get_tree().quit(0)


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name_])
	print("fw_guide_capture: wrote ", name_, " line '", _screen.guide.line, "' tip ", _screen.guide.tip)
