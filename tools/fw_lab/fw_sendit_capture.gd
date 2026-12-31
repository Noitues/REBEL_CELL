extends Node
## FWB8 capture: one SEND IT playback in the live fight scene, on the kit's sample turn (test_fwb7_pen.kit_fight: the turn
## sendit_motion.json was made from), six frames at fixed playback times (the clock set by hand, so the frames are the same every
## run): before the first contact, our attack (mid_sendit_ours_attack's time), the take of wedge 1, the corp attack
## (mid_sendit_corp_attack's time), mid spin, spin end (spin_end's time); then a 3 x 2 strip at half size. Run through
## tools/run_windowed.py, never a bare windowed godot:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/fw_lab/fw_sendit_capture.tscn -- --capture-dir=D:/rc_tmp/captures/fwb8

const Pen := preload("res://tests/unit/test_fwb7_pen.gd")
const SCENE := "res://scenes/fw/fw_fight.tscn"
const SETTLE_FRAMES := 6
const STRIP_COLS := 3
const STRIP_SCALE := 0.5
## Playback times (s): the kit stills' anim times where there is one (pk_wheel.js pkInfo).
const TIMES: Array[float] = [0.55, 1.876, 2.6, 5.451, 9.1, 10.35]

var _screen: FwFightScreen = null


func _ready() -> void:
	Motion.force_live = true
	var args: Dictionary = FwFightScreen.parse_args(OS.get_cmdline_user_args())
	var dir: String = String(args.get("capture-dir", "D:/rc_tmp/captures/fwb8"))
	DirAccess.make_dir_recursive_absolute(dir)
	_screen = (load(SCENE) as PackedScene).instantiate()
	add_child(_screen)
	await get_tree().process_frame
	var ctl := FwFightController.new()
	ctl.content = FwContent.shared()
	ctl.state = Pen.kit_fight(ctl.content)
	_screen.start(ctl)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_screen.view.send_it_pressed.emit()
	var player: FwSenditPlayer = _screen.view.player
	player.set_process(false)
	var shots: Array[Image] = []
	var times: Array[float] = TIMES
	if String(args.get("times", "")) != "":   ## --times=1.2,3.4: other frames (KVG2: a BLOCK / PATCH sticker, a TAKEN / LOST stamp)
		times = []
		for tx: String in String(args["times"]).split(","):
			times.append(tx.to_float())
	for n in times.size():
		player.t = times[n]
		player._apply()
		shots.append(await _shot(dir, "%02d_t%s" % [n + 1, str(times[n]).replace(".", "_")]))
	for st: Dictionary in ctl.playback.timeline.steps:
		print("fw_sendit_capture: step ", st["kind"], " ", st.get("type", ""), " t0 ", st["t0"], " t1 ", st["t1"])
	player.complete_motion()
	_strip(dir, shots)
	print("fw_sendit_capture: total ", ctl.playback.timeline.total, " steps ", ctl.playback.timeline.steps.size())
	get_tree().quit(0)


func _shot(dir: String, name_: String) -> Image:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name_])
	print("fw_sendit_capture: wrote ", name_, " ", img.get_size())
	return img


func _strip(dir: String, shots: Array[Image]) -> void:
	var w: int = int(shots[0].get_width() * STRIP_SCALE)
	var h: int = int(shots[0].get_height() * STRIP_SCALE)
	var rows: int = ceili(float(shots.size()) / STRIP_COLS)
	var strip := Image.create(w * STRIP_COLS, h * rows, false, Image.FORMAT_RGBA8)
	for i in shots.size():
		var img: Image = shots[i]
		img.convert(Image.FORMAT_RGBA8)
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
		strip.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % STRIP_COLS) * w, (i / STRIP_COLS) * h))
	strip.save_png(dir + "/strip.png")
	print("fw_sendit_capture: wrote strip ", strip.get_size())
