extends GutTest
## Lane wheel prototype P3 input: real pointer and key events pushed through the viewport reach the board and change the
## state exactly as asked. A click on every card then on every lane (on the socket, mid-board and at the far end) or
## column; a drag of every card onto every target; right click and Esc cancel; the rotate buttons and keys (Q / E and
## the arrows); Space, Z, R; the buttons; the move path; the aimed card's preview equals the real play.

const SCENE := "res://tools/proto_lanewheel/proto_lanewheel.tscn"
const DRAG_STEPS := 8
## X positions inside a lane row to click: the socket, mid-board, the next-wave column.
const ROW_XS := [116.0, 560.0, 990.0]
const HAND := ["gun", "shield", "push", "shift"]

var view: ProtoLaneWheelView
var cfg: ProtoLaneWheelConfig


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	view.set_fight("hard")
	view.start(21)
	cfg = view.cfg
	await get_tree().process_frame


func after_each() -> void:
	Settings.by_mouse = false  # the clicks set it


## A known board: hand `hand`, energy 9, one enemy in every column (lane = column - 1) and one more in lane 5, so every
## PUSH lane and SHIFT column is a target.
func _set_board(hand: Array) -> void:
	var s := ProtoLaneWheelRules.fight_from_seed(cfg, 21)
	s.enemies = []
	for c in range(1, cfg.columns + 1):
		s.enemies.append({"id": c, "lane": c - 1, "col": c, "hp": 2, "kind": "walker"})
	# Lane 5's front is on column 2, so PUSH has it as a target too.
	s.enemies.append({"id": 7, "lane": 5, "col": 2, "hp": 2, "kind": "walker"})
	s.next_id = 10
	s.sockets = ProtoLaneWheelRules.empty_sockets(cfg)
	s.sockets[1] = {"kind": "shield", "hp": 2, "wid": 1}
	s.hand = hand.duplicate()
	s.energy = 9
	view.state = s
	view.selected = -1
	view._refresh()


func _button(pos: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
	get_viewport().push_input(ev, true)


func _move(pos: Vector2, held: bool) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(ev, true)


func _click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	_move(pos, false)
	_button(pos, true, button)
	_button(pos, false, button)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	get_viewport().push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)


## The points to click for target `t` of card `kind`: three in the lane's row, or three down the column.
func _points(kind: String, t: int) -> Array:
	if kind == "shift":
		var x := ProtoLaneWheelView.GRID_X + (t - 0.5) * ProtoLaneWheelView.COL_W
		return [Vector2(x, ProtoLaneWheelView.row_y(0) + 20), Vector2(x, ProtoLaneWheelView.row_y(3) + 40),
				Vector2(x - 50, ProtoLaneWheelView.row_y(5) + 70)]
	var y := ProtoLaneWheelView.row_y(t)
	return [Vector2(ROW_XS[0], y + 40), Vector2(ROW_XS[1], y + 8), Vector2(ROW_XS[2], y + 72)]


func _expected(i: int, t: int) -> String:
	var c := view.state.copy()
	assert_eq(ProtoLaneWheelRules.play(c, cfg, i, t), "")
	return c.signature()


func test_click_every_card_then_every_target_at_three_points() -> void:
	var n := 0
	for i in HAND.size():
		var kind: String = HAND[i]
		_set_board(HAND)
		for t in ProtoLaneWheelRules.targets_for(view.state, cfg, kind):
			for p in _points(kind, t):
				_set_board(HAND)
				var want := _expected(i, t)
				_click(view.card_rect(i).get_center())
				assert_eq(view.selected, i, "card %s picked" % kind)
				_move(p, false)
				assert_eq(ProtoLaneWheelRules.hp_lost_now(view.shown().state, cfg),
						ProtoLaneWheelRules.hp_lost_now(_state_of(want, i, t), cfg), "the aimed preview is the real play")
				_click(p)
				assert_eq(view.state.signature(), want, "%s on %d at %s" % [kind, t, p])
				n += 1
	assert_eq(n, 3 * (6 + 6 + 6 + 6), "every card, every target, three points")


func _state_of(_sig: String, i: int, t: int) -> ProtoLaneWheelState:
	var c := view.state.copy()
	ProtoLaneWheelRules.play(c, cfg, i, t)
	return c


func test_drag_every_card_onto_every_target() -> void:
	for i in HAND.size():
		var kind: String = HAND[i]
		_set_board(HAND)
		for t in ProtoLaneWheelRules.targets_for(view.state, cfg, kind):
			_set_board(HAND)
			var want := _expected(i, t)
			var from := view.card_rect(i).get_center()
			var to: Vector2 = _points(kind, t)[1]
			_move(from, false)
			_button(from, true)
			for k in range(1, DRAG_STEPS + 1):
				_move(from.lerp(to, float(k) / DRAG_STEPS), true)
			_button(to, false)
			assert_eq(view.state.signature(), want, "drag %s onto %d" % [kind, t])


func test_a_drop_off_the_board_right_click_and_esc_cancel() -> void:
	_set_board(HAND)
	var sig := view.state.signature()
	var from := view.card_rect(0).get_center()
	_button(from, true)
	for k in range(1, DRAG_STEPS + 1):
		_move(from.lerp(Vector2(1180, 400), float(k) / DRAG_STEPS), true)
	_button(Vector2(1180, 400), false)
	assert_eq(view.state.signature(), sig)
	assert_eq(view.selected, -1)
	_click(from)
	_click(Vector2(600, 300), MOUSE_BUTTON_RIGHT)
	assert_eq(view.selected, -1, "right click cancels")
	_key(KEY_1)
	assert_eq(view.selected, 0, "key 1 picks the first card")
	_key(KEY_ESCAPE)
	assert_eq(view.selected, -1, "Esc cancels")
	assert_eq(view.state.signature(), sig)


func test_rotate_buttons_and_keys() -> void:
	_set_board(HAND)
	var pairs := [[ProtoLaneWheelView.ROT_UP_RECT.get_center(), ProtoLaneWheelRules.UP],
			[ProtoLaneWheelView.ROT_DOWN_RECT.get_center(), ProtoLaneWheelRules.DOWN]]
	for p in pairs:
		_set_board(HAND)
		var c := view.state.copy()
		ProtoLaneWheelRules.rotate(c, cfg, int(p[1]))
		_move(p[0], false)
		assert_eq(view.shown().state.board_key(), c.board_key(), "hovering a rotate button previews it")
		_click(p[0])
		assert_eq(view.state.signature(), c.signature())
	for p in [[KEY_Q, ProtoLaneWheelRules.UP], [KEY_UP, ProtoLaneWheelRules.UP], [KEY_E, ProtoLaneWheelRules.DOWN],
			[KEY_DOWN, ProtoLaneWheelRules.DOWN]]:
		_set_board(HAND)
		_move(Vector2(640, 700), false)
		var c := view.state.copy()
		ProtoLaneWheelRules.rotate(c, cfg, int(p[1]))
		_key(p[0])
		assert_eq(view.state.signature(), c.signature(), "key %d" % int(p[0]))


func test_space_undo_restart_and_the_buttons() -> void:
	_set_board(HAND)
	_move(Vector2(640, 700), false)
	var sig := view.state.signature()
	_key(KEY_E)
	assert_ne(view.state.signature(), sig)
	_key(KEY_Z)
	assert_eq(view.state.signature(), sig, "Z undoes")
	_key(KEY_E)
	_click(ProtoLaneWheelView.UNDO_RECT.get_center())
	assert_eq(view.state.signature(), sig, "the undo button undoes")
	var c := view.state.copy()
	ProtoLaneWheelRules.end_turn(c, cfg)
	_key(KEY_SPACE)
	assert_eq(view.state.signature(), c.signature(), "Space ends the turn")
	_set_board(HAND)
	c = view.state.copy()
	ProtoLaneWheelRules.end_turn(c, cfg)
	_click(ProtoLaneWheelView.END_RECT.get_center())
	assert_eq(view.state.signature(), c.signature(), "the END TURN button")
	_key(KEY_R)
	assert_eq(view.state.signature(), ProtoLaneWheelRules.fight_from_seed(cfg, 21).signature(), "R restarts")
	_click(ProtoLaneWheelView.NEWSEED_RECT.get_center())
	assert_eq(view.seed, 22)
	_click(ProtoLaneWheelView.FIGHT_RECT.get_center())
	assert_eq(view.fight, "easy")


func test_every_move_id_runs_through_the_view() -> void:
	_set_board(HAND)
	var ids: Array = ProtoLaneWheelMoves.read(view).moves.map(func(m): return String(m.id))
	for want in ["gun_lane0", "shield_lane5", "push_lane2", "shift_col3", "rotate_up", "rotate_down", "end_turn"]:
		assert_true(ids.has(want), "%s is a move" % want)
	var c := view.state.copy()
	ProtoLaneWheelRules.rotate(c, cfg, ProtoLaneWheelRules.DOWN)
	ProtoLaneWheelRules.play(c, cfg, 0, 4)
	assert_eq(ProtoLaneWheelMoves.act(view, "rotate_down"), "")
	assert_eq(ProtoLaneWheelMoves.act(view, "gun_lane4"), "")
	assert_eq(view.state.signature(), c.signature())
	assert_ne(ProtoLaneWheelMoves.act(view, "gun_lane9"), "")
