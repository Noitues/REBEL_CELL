extends GutTest
## Lane wheel prototype P3 play harness (tools/proto_lanewheel/proto_lanewheel_play.py, proto_lanewheel_play.gd): a
## scripted fight written as a session file of move ids replays through the harness's Godot side to the same end state
## as ProtoLaneWheelRules on the same seed and moves; a move that does not apply stops the replay and says so. (The PNG
## needs a window, so it is not checked here.)

const SCENE_PATH := "res://tools/proto_lanewheel/proto_lanewheel.tscn"
const SEED := 41
const DIR := "user://proto_lanewheel_play_test"

var view: ProtoLaneWheelView


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE_PATH).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(DIR)


func _write_session(fight: String, moves: Array) -> void:
	var f := FileAccess.open(DIR + "/session.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": SEED, "fight": fight, "moves": moves}))
	f.close()


## A whole fight on plain rules: each turn one wheel step (down on odd turns, up on even), then the first legal play
## until none, then END TURN. Returns {state, moves} with the harness's move ids.
func _scripted_fight(fight: String) -> Dictionary:
	var cfg := ProtoLaneWheelConfig.load_fight(fight)
	var s := ProtoLaneWheelRules.fight_from_seed(cfg, SEED)
	var moves: Array = []
	for t in 60:
		if s.outcome != "":
			break
		var dir := ProtoLaneWheelRules.DOWN if s.turn % 2 == 1 else ProtoLaneWheelRules.UP
		if ProtoLaneWheelRules.rotate(s, cfg, dir) == "":
			moves.append("rotate_down" if dir == ProtoLaneWheelRules.DOWN else "rotate_up")
		for k in 6:
			var ps := ProtoLaneWheelRules.legal_plays(s, cfg)
			if ps.is_empty():
				break
			var p: Dictionary = ps[(t * 5) % ps.size()]
			ProtoLaneWheelRules.play(s, cfg, int(p.hand_index), int(p.target))
			moves.append(ProtoLaneWheelMoves.move_id(String(p.kind), int(p.target)))
		ProtoLaneWheelRules.end_turn(s, cfg)
		moves.append(ProtoLaneWheelPlay.END_ID)
	return {"state": s, "moves": moves}


func test_scripted_fights_through_the_harness_end_as_the_rules_say() -> void:
	for fight in ["easy", "hard"]:
		var f := _scripted_fight(fight)
		var expect: ProtoLaneWheelState = f.state
		assert_ne(expect.outcome, "", "the scripted fight ends")
		_write_session(fight, f.moves)
		var res := ProtoLaneWheelPlay.replay(view, DIR)
		assert_eq(String(res.error), "", "every move applies")
		assert_eq(int(res.applied), (f.moves as Array).size())
		assert_eq(String(res.outcome), expect.outcome)
		assert_eq(int(res.hp), expect.hp)
		assert_eq(view.state.signature(), expect.signature(), "same state as ProtoLaneWheelRules")
		assert_string_contains(FileAccess.get_file_as_string(DIR + "/moves.txt"), "THE FIGHT IS OVER")
		assert_string_contains(FileAccess.get_file_as_string(DIR + "/log.txt"), "END TURN cost")


func test_a_move_that_does_not_apply_stops_the_replay_and_the_listing_names_real_moves() -> void:
	_write_session("easy", ["rotate_down", "gun_lane9", "end_turn"])
	var res := ProtoLaneWheelPlay.replay(view, DIR)
	assert_eq(int(res.applied), 1, "only the first move stands")
	assert_ne(String(res.error), "")
	var listing := FileAccess.get_file_as_string(DIR + "/moves.txt")
	assert_string_contains(listing, "end_turn  END TURN")
	assert_string_contains(listing, "rotate_up  Turn the wheel")
	assert_string_contains(listing, "gun_lane0  Install GUN")
	assert_string_contains(listing, "Wheel turned 1 step")
	assert_eq(FileAccess.get_file_as_string(DIR + "/log.txt"), "", "no log without an END TURN")
