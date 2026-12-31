extends Node
## FWB37 capture: the HQ boss AUTOCLAVE and the bench assists on the live fight scene. boss_p1 (phase 1: barriers, outlined and sealed wedges, the boss
## panel, the four assist buttons), boss_p3 (phase 3: the corp down to three wedges, three barriers), assist (GUNNER picked: the wedges it may go on
## outlined), street_assist (an ordinary street fight, bound like the campaign's: two benched classes, no boss panel). Each frame saved.
## Run through tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_boss_capture.tscn -- --capture-dir=D:/rc_tmp/fwb37

const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 8
const BENCH: Array = ["GUNNER", "SAPPER", "HACKER", "FIXER"]

var _screen: FwFightScreen = null


func _ready() -> void:
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/fwb37"))
	DirAccess.make_dir_recursive_absolute(dir)
	await _open(false, "autoclave", ["B3"], BENCH)
	var ctl: FwFightController = _screen.controller
	_play_a_card(ctl)
	ctl.send_it()
	ctl.send_it()
	await _shot(dir, "boss_p1")
	# phase 3: the corp is down to three wedges (the capture builds the board; the rules are the core's)
	var s: FwState = ctl.state
	var left: int = 0
	for w in s.wedges:
		if w.o == "C":
			left += 1
			if left > 3:
				w.o = "P"
				w.hp = 5
				w.max_hp = 8
	s.bz["ph"] = 3
	s.bz["p3"] = maxi(1, s.turn - 3)
	s.bz["out"] = FwBoss.outline(s, ctl.content)
	ctl.changed.emit()
	await _shot(dir, "boss_p3")
	await _open(false, "autoclave", [], BENCH)
	ctl = _screen.controller
	_screen._on_assist_picked("GUNNER")
	await _shot(dir, "assist")
	await _open(true, "intake", [], ["HACKER", "FIXER"])
	await _shot(dir, "street_assist")
	print("fw_boss_capture: done")
	get_tree().quit(0)


func _open(bound: bool, enemy: String, held: Array, bench: Array) -> void:
	if _screen != null:
		_screen.queue_free()
		await get_tree().process_frame
	_screen = (load(SCENE) as PackedScene).instantiate()
	_screen.bound = bound
	add_child(_screen)
	await get_tree().process_frame
	_screen.start(FwFightController.start(enemy, 3, "virus", "block", PackedStringArray(), null, {"held": held, "bench": bench}))


## One legal card, so the board is not the opening's (the first SEND IT then has something to show).
func _play_a_card(ctl: FwFightController) -> void:
	var mv: Array = FwPlay.moves(ctl.state, ctl.content)
	if not mv.is_empty():
		ctl.play(int(mv[0]["h"]), int(mv[0]["i"]))


func _shot(dir: String, name_: String) -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name_])
	print("fw_boss_capture: wrote ", name_)
