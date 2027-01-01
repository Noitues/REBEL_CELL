extends Node
## NF44P capture: the guide tape + arrow (card step, then a refused SEND IT = the hot pen), a boss fight with the bench assists (one used, one picked)
## and the boss marks (barriers, sealed wedges) on the live fight scene at 1920x1080. Each frame saved as <name>.png in --capture-dir.
## Run through tools/run_windowed.py, never a bare windowed godot (muted):
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/nf44p_capture.tscn -- --capture-dir=D:/rc_tmp/nf44p

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
const BENCH: Array = ["GUNNER", "SAPPER", "HACKER", "FIXER"]

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/nf44p"))
	DirAccess.make_dir_recursive_absolute(dir)
	await _open(false, "training", [], [])
	await _shot(dir, "guide_card")
	var ctl: FwFightController = _screen.controller
	_screen._on_send_it()
	await _shot(dir, "guide_card_hot")
	ctl.pick(ctl.state.hand.find("AMP"))
	_screen.refresh()
	await _shot(dir, "guide")
	await _open(false, "autoclave", ["B3"], BENCH)
	ctl = _screen.controller
	var mv: Array = FwPlay.moves(ctl.state, ctl.content)
	if not mv.is_empty():
		ctl.play(int(mv[0]["h"]), int(mv[0]["i"]))
	ctl.send_it()
	ctl.send_it()
	await _shot(dir, "sealed")
	ctl.state.as_left["HACKER"] = 0
	ctl.state.as_left["GUNNER"] = 2
	ctl.changed.emit()
	await _shot(dir, "boss_assist")
	_screen._on_assist_picked("SAPPER")
	await _shot(dir, "boss_assist_picked")
	print("nf44p_capture: done")
	get_tree().quit(0)


func _open(bound: bool, enemy: String, held: Array, bench: Array) -> void:
	if _screen != null:
		_screen.queue_free()
		await get_tree().process_frame
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = bound
	add_child(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start(enemy, 3 if enemy != "training" else 1, "virus", "block", PackedStringArray(), null, {"held": held, "bench": bench}))


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])
	print("nf44p_capture: wrote ", name_)
