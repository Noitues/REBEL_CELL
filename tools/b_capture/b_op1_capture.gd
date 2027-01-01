extends Node
## OP1 capture pack (the operative pick screen): 0 picked, 1 picked with the mouse over the next PICK, 2 picked (START lit).
## A seeded new campaign through BGame; the picks are the screen's own moves. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_op1_capture.tscn -- --out=<dir> [--seed=N]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 30
const HOVER_FRAMES := 6

var out_dir: String = "user://b_op1_capture"
var seed_n: int = 7
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_op1_capture: ", name)


func _hover(button_name: String) -> void:
	var b: Control = game.view.find_child(button_name, true, false) as Control
	if b == null:
		print("b_op1_capture: no button ", button_name)
		return
	var ev := InputEventMouseMotion.new()
	ev.position = b.get_global_rect().get_center()
	ev.global_position = ev.position
	get_viewport().warp_mouse(ev.position)
	Input.parse_input_event(ev)
	await _frames(HOVER_FRAMES)


func _run() -> void:
	game.new_campaign(seed_n)
	game.apply_intent(Driver.next_move(game.gs))
	var cands: Array = game.gs.c.cand
	for k in Array(game.gs.c.pick):  # the driver's move may have picked one: start from none
		game.apply_intent("op:" + String(k))
	await _shot("a_0_picked")
	game.apply_intent("op:" + String(cands[0].cls))
	await _frames(2)
	await _hover("Move_op_" + String(cands[1].cls))
	await _shot("b_1_picked_hover")
	game.apply_intent("op:" + String(cands[1].cls))
	await _shot("c_2_picked")
	get_tree().quit()
