extends Node
## BV1 capture pack: the AUTOCLAVE boss on the fight screen. Opens a boss1 dev scenario in the game root (BGame.start_boss1) and saves one
## PNG per state: phase 1, SEND IT's forecast, an outline with your own wedge, the seals after END TURN, a sealed-wedge refusal, phase 3 with
## three barriers. Windowed only: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/bv1_capture.tscn -- --out=<dir>
## [--scenario=<id>]`.

const SETTLE := 40
const END_SETTLE := 300
const SCENARIO := "boss1-block-ok-h3"

var out_dir: String = "user://bv1_capture"
var scenario: String = SCENARIO
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--scenario="):
			scenario = a.substr(11)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("bv1_capture: ", name)


func _state() -> TakeoverState:
	return game.gs.ss.fs.s


func _run() -> void:
	await _frames(10)
	game.set_dev_strip(true)
	if not game.start_boss1(scenario):
		print("bv1_capture: start failed ", game.refusal_text())
		get_tree().quit(1)
		return
	await _shot("01_phase1")
	game.view.call("_set_send_hot", true)
	await _shot("02_phase1_forecast")
	game.view.call("_set_send_hot", false)
	# an outline that holds your own wedge: the first outlined wedge turns yours
	var s: TakeoverState = _state()
	var out: Array = s.b1["out"]
	s.segs[int(out[0])].owner = TakeoverSegmentState.OWNER_US
	game.refresh()
	await _shot("03_outline_with_your_wedge")
	# END TURN: the outline is sealed, a new one is announced
	game.apply_intent("end")
	await _shot("04_after_end_turn_seals", END_SETTLE)
	# a program held over a sealed wedge: the refusal in the panel
	s = _state()
	if not s.sealed.is_empty():
		s.en = 9  # the capture's hand can pay for any program
		game.refresh()
		var fs: TakeoverSession = game.gs.ss.fs
		for hi in s.deck.hand.size():
			if TakeoverSession.TARGETED.has(fs.C.card(s.deck.hand[hi].k).target):
				game.view.call("press_card", hi)
				game.view.call("set_hover", int(s.sealed[0]))
				await _shot("05_sealed_refusal")
				game.view.call("_drop")
				break
	# phase 3, three barriers (the third comes boss1P3Turns after phase 3 began)
	s = _state()
	s.bp = 3
	s.b1["p3at"] = s.turn - game.gs.K.lv("boss1P3Turns")
	for i in 8:
		s.segs[i].owner = TakeoverSegmentState.OWNER_US
	TakeoverBoss1.next_outline(s, game.gs.K)
	game.refresh()
	await _shot("06_phase3_three_barriers")
	print("bv1_capture: done")
	get_tree().quit(0)
