extends GutTest
## Slice prototype P2 play harness (tools/proto_slice/proto_slice_play.py, proto_slice_play.gd): one scripted fight,
## written as a session file of move ids, replays through the harness's Godot side to the same end state as
## ProtoSliceRules on the same seed and moves; a move that does not apply stops the replay and says so. (The PNG needs a
## window, so it is not checked here; the windowed call is exercised by hand and by tester agents.)

const SCENE := "res://tools/proto_slice/proto_slice.tscn"
const SEED := 41
const DIR := "user://proto_slice_play_test"

var view: ProtoSliceView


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


## Plays a whole fight on a plain ProtoSliceRules state: each turn installs the first card into the socket of the first
## drone (or socket 0), until no energy is left, then END TURN. Returns {state, moves} with the harness's move ids.
func _scripted_fight() -> Dictionary:
	var cfg: ProtoSliceConfig = view.cfg
	var s := ProtoSliceRules.fight_from_seed(cfg, SEED)
	var moves: Array = []
	for t in 40:
		if s.outcome != "":
			break
		for k in 4:
			if ProtoSliceRules.legal_plays(s, cfg).is_empty():
				break
			var sock := int(s.enemies[k % s.enemies.size()].sector) if not s.enemies.is_empty() else 0
			var kind: String = s.hand[0]
			# A buff with no pick (fight 1's HARDEN, PROTO2f) has its kind alone as its move id.
			if cfg.is_buff(kind) and cfg.area_of(kind) <= 0:
				sock = -1
			ProtoSliceRules.install(s, cfg, 0, sock)
			moves.append(ProtoSliceMoves.move_id(kind, sock))
		ProtoSliceRules.end_turn(s, cfg)
		moves.append(ProtoSlicePlay.END_ID)
	return {"state": s, "moves": moves}


func test_a_scripted_fight_through_the_harness_ends_as_the_rules_say() -> void:
	var fight := _scripted_fight()
	var expect: ProtoSliceState = fight.state
	assert_ne(expect.outcome, "", "the scripted fight ends")
	_write_session(fight.moves)
	var res := ProtoSlicePlay.replay(view, DIR)
	assert_eq(String(res.error), "", "every move applies")
	assert_eq(int(res.applied), (fight.moves as Array).size())
	assert_eq(String(res.outcome), expect.outcome, "same outcome as ProtoSliceRules")
	assert_eq(int(res.hp), expect.hp, "same HP as ProtoSliceRules")
	assert_eq(view.state.board_key(), expect.board_key(), "same board")
	assert_string_contains(FileAccess.get_file_as_string(DIR + "/moves.txt"), "THE FIGHT IS OVER")
	assert_string_contains(FileAccess.get_file_as_string(DIR + "/log.txt"), "END TURN cost")


func test_a_move_that_does_not_apply_stops_the_replay_and_the_listing_names_real_moves() -> void:
	var first: String = ProtoSliceMoves.move_id(ProtoSliceRules.fight_from_seed(view.cfg, SEED).hand[0], 2)
	_write_session([first, "gun_socket9", "end_turn"])
	var res := ProtoSlicePlay.replay(view, DIR)
	assert_eq(int(res.applied), 1, "only the first move stands")
	assert_ne(String(res.error), "")
	var listing := FileAccess.get_file_as_string(DIR + "/moves.txt")
	assert_string_contains(listing, "end_turn  END TURN")
	assert_string_contains(listing, "socket 2 %s" % view.state.sockets[2].kind.to_upper())
	assert_eq(FileAccess.get_file_as_string(DIR + "/log.txt"), "", "no log without an END TURN")


## PROTO2g: a session may name fight 2's deck; the swap move is listed and replays like the rules.
func test_a_deck_session_with_a_swap_replays_as_the_rules_say() -> void:
	var cfg := ProtoSliceConfig.load_fight(ProtoSliceConfig.deck_fight("shields"))
	var s := ProtoSliceRules.fight_from_seed(cfg, SEED)
	var kind: String = s.hand[0]
	ProtoSliceRules.swap(s, cfg, 0)
	ProtoSliceRules.end_turn(s, cfg)
	var f := FileAccess.open(DIR + "/session.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": SEED, "fight": "hard", "deck": "shields", "moves": ["swap_" + kind, "end_turn"]}))
	f.close()
	var res := ProtoSlicePlay.replay(view, DIR)
	assert_eq(String(res.error), "")
	assert_eq(view.deck, "shields")
	assert_eq(view.state.signature(), s.signature(), "same state as ProtoSliceRules")
	var listing := FileAccess.get_file_as_string(DIR + "/moves.txt")
	assert_string_contains(listing, "deck shields")
	assert_string_contains(listing, "swap_%s  Swap" % String(view.state.hand[0]))


func test_move_ids_name_the_card_and_the_socket_and_do_not_shift_after_a_play() -> void:
	var s := ProtoSliceRules.fight_from_seed(view.cfg, SEED)
	s.hand = ["gun", "shield", "gun"]
	s.energy = 2
	view.state = s
	view.selected = -1
	view._refresh()
	var ids: Array = ProtoSliceMoves.read(view).moves.map(func(m): return String(m.id))
	for want in ["gun_socket0", "shield_socket5", "end_turn"]:
		assert_true(ids.has(want), "%s is a move" % want)
	assert_eq(ProtoSliceMoves.act(view, "shield_socket3"), "")
	var after: Array = ProtoSliceMoves.read(view).moves.map(func(m): return String(m.id))
	assert_true(after.has("gun_socket0"), "gun_socket0 names the same move after a card was played")
	assert_eq(view.state.hand, ["gun", "gun"], "the shield was played")
	assert_eq(ProtoSliceMoves.act(view, "gun_socket3"), "")
	assert_false(ProtoSliceMoves.read(view).moves.any(func(m): return String(m.id).begins_with("gun_")),
			"no energy left: no install moves")
