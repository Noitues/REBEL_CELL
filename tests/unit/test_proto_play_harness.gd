extends GutTest
## Combat prototype P1 play harness (tools/proto_combat/proto_play.py, proto_play.gd): one scripted fight, written as a
## session file of move ids, replays through the harness's Godot side to the same end state as ProtoRules on the same
## seed and moves; a move that does not apply stops the replay and says so. (The PNG needs a window, so it is not
## checked here; the windowed call is exercised by hand and by tester agents.)

const SCENE := "res://tools/proto_combat/proto_combat.tscn"
const SEED := 41
const DIR := "user://proto_play_test"

var view: ProtoCombatView


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(DIR)


func _write_session(moves: Array) -> void:
	var f := FileAccess.open(DIR + "/session.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": SEED, "moves": moves}))
	f.close()


## Plays a whole fight on a plain ProtoRules state: Zap the first target, turn once on turn 2, END TURN. Returns
## {state, moves} with the move ids the harness takes.
func _scripted_fight() -> Dictionary:
	var cfg: ProtoConfig = view.cfg
	var s := ProtoRules.fight_from_seed(cfg, SEED)
	var moves: Array = []
	for t in 40:
		if s.outcome != "":
			break
		if s.turn == 2:
			ProtoRules.turn_tower(s, cfg, 1)
			moves.append("turn_cw")
		for k in 8:
			var zaps := ProtoRules.legal_plays(s, cfg).filter(func(p): return p.kind == "zap")
			if zaps.is_empty():
				break
			ProtoRules.play(s, cfg, int(zaps[0].hand_index), zaps[0].target)
			moves.append(ProtoMoves.move_id("zap", zaps[0].target))
		ProtoRules.end_turn(s, cfg)
		moves.append(ProtoPlay.END_ID)
	return {"state": s, "moves": moves}


func test_a_scripted_fight_through_the_harness_ends_as_the_rules_say() -> void:
	var fight := _scripted_fight()
	var expect: ProtoState = fight.state
	assert_ne(expect.outcome, "", "the scripted fight ends")
	_write_session(fight.moves)
	var res := ProtoPlay.replay(view, DIR)
	assert_eq(String(res.error), "", "every move applies")
	assert_eq(int(res.applied), (fight.moves as Array).size())
	assert_eq(String(res.outcome), expect.outcome, "same outcome as ProtoRules")
	assert_eq(int(res.hp), expect.hp, "same HP as ProtoRules")
	assert_eq(view.state.board_key(), expect.board_key(), "same board")
	assert_string_contains(FileAccess.get_file_as_string(DIR + "/moves.txt"), "THE FIGHT IS OVER")
	assert_string_contains(FileAccess.get_file_as_string(DIR + "/log.txt"), "END TURN cost")


func test_a_move_that_does_not_apply_stops_the_replay_and_the_listing_names_real_moves() -> void:
	_write_session(["turn_cw", "shove_Z_cw", "end_turn"])
	var res := ProtoPlay.replay(view, DIR)
	assert_eq(int(res.applied), 1, "only the first move stands")
	assert_ne(String(res.error), "")
	var listing := FileAccess.get_file_as_string(DIR + "/moves.txt")
	assert_string_contains(listing, "end_turn  END TURN")
	assert_string_contains(listing, "turn_cw")
	assert_eq(FileAccess.get_file_as_string(DIR + "/log.txt"), "", "no log without an END TURN")


func test_move_ids_name_the_card_and_the_drone_and_do_not_shift_after_a_play() -> void:
	var s := ProtoRules.fight_from_seed(view.cfg, SEED)
	s.enemies = [
		{"id": 0, "ring": ProtoState.INNER, "sector": 1, "hp": view.cfg.drone_hp, "step": 0},
		{"id": 1, "ring": ProtoState.OUTER, "sector": 4, "hp": view.cfg.drone_hp, "step": 0},
	]
	s.hand = ["zap", "shove", "brace", "zap"]
	s.energy = 3
	view.state = s
	view.selected = -1
	view._refresh()
	var ids: Array = ProtoMoves.read(view).moves.map(func(m): return String(m.id))
	for want in ["zap_A", "zap_B", "shove_A_cw", "shove_A_ccw", "brace_s0", "turn_cw", "end_turn"]:
		assert_true(ids.has(want), "%s is a move" % want)
	assert_false(ids.has("shove_B_cw"), "an OUTER drone cannot be shoved")
	assert_eq(ProtoMoves.act(view, "zap_B"), "")
	var after: Array = ProtoMoves.read(view).moves.map(func(m): return String(m.id))
	for want in ["zap_A", "zap_B", "shove_A_cw", "shove_A_ccw", "brace_s0"]:
		assert_true(after.has(want), "%s names the same move after a card was played" % want)
	assert_eq(view.state.hand, ["shove", "brace", "zap"], "the first zap in hand was played")


func test_brace_ids_name_the_sector_the_slice_faces_now() -> void:
	var s := ProtoRules.fight_from_seed(view.cfg, SEED)
	s.enemies = [{"id": 0, "ring": ProtoState.INNER, "sector": 1, "hp": view.cfg.drone_hp, "step": 0}]
	s.hand = ["brace"]
	s.energy = 2
	s.rotation = 2
	view.state = s
	view.selected = -1
	view._refresh()
	var ids: Array = ProtoMoves.read(view).moves.map(func(m): return String(m.id))
	assert_true(ids.has("brace_s3"), "slice 1 faces sector 3 at rotation 2")
	assert_eq(ProtoRules.facing_slice(s, view.cfg, 3), 1)
	assert_eq(ProtoMoves.act(view, "brace_s3"), "")
	assert_true(bool(view.state.braced[1]), "brace_s3 braced the slice facing sector 3")
