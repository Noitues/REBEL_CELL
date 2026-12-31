extends GutTest
## Hybrid prototype P4 play harness (tools/proto_hybrid/proto_hybrid_play.py, proto_hybrid_play.gd): a scripted fight
## written as a session file of move ids (wheel steps, cards, swaps or keep marks) replays through the harness's Godot
## side to the same end state as ProtoHybridRules on the same seed and moves; a move that does not apply stops the
## replay and says so. (The PNG needs a window, so it is not checked here.)

const SCENE_PATH := "res://tools/proto_hybrid/proto_hybrid.tscn"
const SEED := 41
const DIR := "user://proto_hybrid_play_test"

var view: ProtoHybridView


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE_PATH).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(DIR)


func _write_session(fight: String, deck: String, cons: String, moves: Array) -> void:
	var f := FileAccess.open(DIR + "/session.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": SEED, "fight": fight, "deck": deck, "consistency": cons, "moves": moves}))
	f.close()


## A whole fight on plain rules: each turn the consistency move on the first card on odd turns, one wheel step (down on
## odd turns, up on even), then a legal play until none, then END TURN. Returns {state, moves} with move ids.
func _scripted_fight(fight: String, deck: String, cons: String) -> Dictionary:
	var cfg := ProtoHybridConfig.load_fight(fight, deck, cons)
	var s := ProtoHybridRules.fight_from_seed(cfg, SEED)
	var moves: Array = []
	for t in 60:
		if s.outcome != "":
			break
		if s.turn % 2 == 1:
			var ms := ProtoHybridRules.consistency_moves(s, cfg)
			if not ms.is_empty():
				ProtoHybridRules.apply_consistency(s, cfg, ms[0])
				moves.append("%s_%s" % [String(ms[0].do), String(ms[0].kind)])
		var dir := ProtoHybridRules.DOWN if s.turn % 2 == 1 else ProtoHybridRules.UP
		if ProtoHybridRules.rotate(s, cfg, dir) == "":
			moves.append("rotate_down" if dir == ProtoHybridRules.DOWN else "rotate_up")
		for k in 6:
			var ps := ProtoHybridRules.legal_plays(s, cfg)
			if ps.is_empty():
				break
			var p: Dictionary = ps[(t * 5) % ps.size()]
			ProtoHybridRules.play(s, cfg, int(p.hand_index), int(p.target))
			moves.append(ProtoHybridMoves.move_id(String(p.kind), int(p.target)))
		ProtoHybridRules.end_turn(s, cfg)
		moves.append(ProtoHybridPlay.END_ID)
	return {"state": s, "moves": moves}


func test_scripted_fights_through_the_harness_end_as_the_rules_say() -> void:
	for spec in [["easy", "", "swap"], ["hard", "tempo", "keep"], ["hard", "main", "swap"]]:
		var f := _scripted_fight(spec[0], spec[1], spec[2])
		var expect: ProtoHybridState = f.state
		assert_ne(expect.outcome, "", "the scripted fight ends")
		_write_session(spec[0], spec[1], spec[2], f.moves)
		var res := ProtoHybridPlay.replay(view, DIR)
		assert_eq(String(res.error), "", "every move applies (%s)" % str(spec))
		assert_eq(int(res.applied), (f.moves as Array).size())
		assert_eq(String(res.outcome), expect.outcome)
		assert_eq(int(res.hp), expect.hp)
		assert_eq(view.state.signature(), expect.signature(), "same state as ProtoHybridRules")
		assert_string_contains(FileAccess.get_file_as_string(DIR + "/moves.txt"), "THE FIGHT IS OVER")
		assert_string_contains(FileAccess.get_file_as_string(DIR + "/log.txt"), "END TURN cost")


func test_a_move_that_does_not_apply_stops_the_replay_and_the_listing_names_real_moves() -> void:
	_write_session("easy", "", "swap", ["rotate_down", "gun_lane9", "end_turn"])
	var res := ProtoHybridPlay.replay(view, DIR)
	assert_eq(int(res.applied), 1, "only the first move stands")
	assert_ne(String(res.error), "")
	var listing := FileAccess.get_file_as_string(DIR + "/moves.txt")
	assert_string_contains(listing, "end_turn  END TURN")
	assert_string_contains(listing, "rotate_up  Turn the wheel")
	assert_string_contains(listing, "gun_lane0  Install GUN")
	assert_string_contains(listing, "swap_gun  Swap GUN")
	assert_string_contains(listing, "Wheel turned 1 step")
	assert_eq(FileAccess.get_file_as_string(DIR + "/log.txt"), "", "no log without an END TURN")
