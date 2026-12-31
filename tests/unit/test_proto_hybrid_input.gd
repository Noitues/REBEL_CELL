extends GutTest
## Hybrid prototype P4 input: real pointer and key events pushed through the viewport reach the board and change the
## state exactly as asked. A click on every card then on every lane (on the socket, mid-board and at the far end); a
## drag of every card onto every target; a buff with no pick anywhere on the board; the swap / keep spot by drag, click
## and S; right click and Esc cancel; the rotate buttons and keys; Space, Z, R; the Fight, Deck and hand-move buttons;
## the move path; the aimed card's preview equals the real play.

const SCENE := "res://tools/proto_hybrid/proto_hybrid.tscn"
const DRAG_STEPS := 8
## X positions inside a lane row to click: the socket, mid-board, the next-wave column.
const ROW_XS := [116.0, 560.0, 975.0]
const HAND := ["gun", "shield", "amp", "harden", "mirror"]

var view: ProtoHybridView
var cfg: ProtoHybridConfig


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


## A known board: hand `hand`, energy 9, one enemy in every lane, a SHIELD in lane 1.
func _set_board(hand: Array) -> void:
	var s := ProtoHybridRules.fight_from_seed(cfg, 21)
	s.enemies = []
	for l in cfg.lanes:
		s.enemies.append({"id": l, "lane": l, "col": 1 + l % cfg.columns, "hp": 2, "kind": "walker"})
	s.next_id = 10
	s.sockets = ProtoHybridRules.empty_sockets(cfg)
	s.sockets[1] = {"kind": "shield", "hp": 2, "life": 2, "wid": 1}
	s.hand = hand.duplicate()
	s.energy = 9
	s.buffs = []
	s.keep = []
	s.swaps = 0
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


func _drag(from: Vector2, to: Vector2) -> void:
	_move(from, false)
	_button(from, true)
	for k in range(1, DRAG_STEPS + 1):
		_move(from.lerp(to, float(k) / DRAG_STEPS), true)
	_button(to, false)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	get_viewport().push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)


## Three points in lane `t`'s row (any lane row for a buff with no pick: rows 0, 3, 5).
func _points(t: int) -> Array:
	if t < 0:
		return [Vector2(ROW_XS[0], ProtoHybridView.row_y(0) + 40), Vector2(ROW_XS[1], ProtoHybridView.row_y(3) + 8),
				Vector2(ROW_XS[2], ProtoHybridView.row_y(5) + 72)]
	var y := ProtoHybridView.row_y(t)
	return [Vector2(ROW_XS[0], y + 40), Vector2(ROW_XS[1], y + 8), Vector2(ROW_XS[2], y + 72)]


func _after(i: int, t: int) -> ProtoHybridState:
	var c := view.state.copy()
	assert_eq(ProtoHybridRules.play(c, cfg, i, t), "")
	return c


func test_click_every_card_then_every_target_at_three_points() -> void:
	var n := 0
	for i in HAND.size():
		var kind: String = HAND[i]
		for t in ProtoHybridRules.targets_for(cfg, kind):
			for p in _points(t):
				_set_board(HAND)
				var want := _after(i, t)
				_click(view.card_rect(i).get_center())
				assert_eq(view.selected, i, "card %s picked" % kind)
				_move(p, false)
				assert_eq(ProtoHybridRules.preview(view.shown().state, cfg).back(),
						ProtoHybridRules.preview(want, cfg).back(), "the aimed preview is the real play")
				_click(p)
				assert_eq(view.state.signature(), want.signature(), "%s on %d at %s" % [kind, t, p])
				n += 1
	assert_eq(n, 3 * (6 + 6 + 6 + 1 + 6), "every card, every target, three points")


func test_drag_every_card_onto_every_target() -> void:
	for i in HAND.size():
		var kind: String = HAND[i]
		for t in ProtoHybridRules.targets_for(cfg, kind):
			_set_board(HAND)
			var want := _after(i, t)
			_drag(view.card_rect(i).get_center(), _points(t)[1])
			assert_eq(view.state.signature(), want.signature(), "drag %s onto %d" % [kind, t])


func test_swap_by_drag_by_click_and_by_s() -> void:
	for how in ["drag", "click", "key"]:
		_set_board(HAND)
		var c := view.state.copy()
		assert_eq(ProtoHybridRules.swap(c, cfg, 2), "")
		match how:
			"drag":
				_drag(view.card_rect(2).get_center(), ProtoHybridView.CONS_RECT.get_center())
			"click":
				_click(view.card_rect(2).get_center())
				_click(ProtoHybridView.CONS_RECT.get_center())
			"key":
				_click(view.card_rect(2).get_center())
				_key(KEY_S)
		assert_eq(view.state.signature(), c.signature(), "swap by %s" % how)


func test_keep_by_the_spot_and_the_toggle_switches_the_move() -> void:
	_click(ProtoHybridView.CONS_TOGGLE_RECT.get_center())
	assert_eq(view.cfg.consistency, "keep", "the toggle picks keep-1")
	cfg = view.cfg
	_set_board(HAND)
	_drag(view.card_rect(1).get_center(), ProtoHybridView.CONS_RECT.get_center())
	assert_eq(view.state.keep, ["shield"])
	_key(KEY_Z)
	assert_eq(view.state.keep, [], "Z takes the mark back")
	_click(ProtoHybridView.CONS_TOGGLE_RECT.get_center())
	assert_eq(view.cfg.consistency, "swap")


func test_a_drop_off_the_board_right_click_and_esc_cancel() -> void:
	_set_board(HAND)
	var sig := view.state.signature()
	_drag(view.card_rect(0).get_center(), Vector2(1180, 400))
	assert_eq(view.state.signature(), sig)
	assert_eq(view.selected, -1)
	_click(view.card_rect(0).get_center())
	_click(Vector2(600, 300), MOUSE_BUTTON_RIGHT)
	assert_eq(view.selected, -1, "right click cancels")
	_key(KEY_1)
	assert_eq(view.selected, 0, "key 1 picks the first card")
	_key(KEY_ESCAPE)
	assert_eq(view.selected, -1, "Esc cancels")
	assert_eq(view.state.signature(), sig)


func test_rotate_buttons_and_keys() -> void:
	for p in [[ProtoHybridView.ROT_UP_RECT.get_center(), ProtoHybridRules.UP],
			[ProtoHybridView.ROT_DOWN_RECT.get_center(), ProtoHybridRules.DOWN]]:
		_set_board(HAND)
		var c := view.state.copy()
		ProtoHybridRules.rotate(c, cfg, int(p[1]))
		_move(p[0], false)
		assert_eq(view.shown().state.board_key(), c.board_key(), "hovering a rotate button previews it")
		_click(p[0])
		assert_eq(view.state.signature(), c.signature())
	for p in [[KEY_Q, ProtoHybridRules.UP], [KEY_UP, ProtoHybridRules.UP], [KEY_E, ProtoHybridRules.DOWN],
			[KEY_DOWN, ProtoHybridRules.DOWN]]:
		_set_board(HAND)
		_move(Vector2(640, 700), false)
		var c := view.state.copy()
		ProtoHybridRules.rotate(c, cfg, int(p[1]))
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
	_click(ProtoHybridView.UNDO_RECT.get_center())
	assert_eq(view.state.signature(), sig, "the undo button undoes")
	var c := view.state.copy()
	ProtoHybridRules.end_turn(c, cfg)
	_key(KEY_SPACE)
	assert_eq(view.state.signature(), c.signature(), "Space ends the turn")
	_set_board(HAND)
	c = view.state.copy()
	ProtoHybridRules.end_turn(c, cfg)
	_click(ProtoHybridView.END_RECT.get_center())
	assert_eq(view.state.signature(), c.signature(), "the END TURN button")
	_key(KEY_R)
	assert_eq(view.state.signature(), ProtoHybridRules.fight_from_seed(cfg, 21).signature(), "R restarts")
	_click(ProtoHybridView.NEWSEED_RECT.get_center())
	assert_eq(view.seed, 22)
	_click(ProtoHybridView.DECK_RECT.get_center())
	assert_eq(view.deck, "guns", "the Deck button cycles fight 2's decks")
	assert_eq(view.cfg.start_hp, cfg.deck_hp("guns"))
	_click(ProtoHybridView.FIGHT_RECT.get_center())
	assert_eq(view.fight, "easy")


func test_every_move_id_runs_through_the_view() -> void:
	_set_board(HAND)
	var ids: Array = ProtoHybridMoves.read(view).moves.map(func(m): return String(m.id))
	for want in ["gun_lane0", "shield_lane5", "amp_lane2", "harden", "mirror_lane3", "swap_gun", "rotate_up",
			"rotate_down", "end_turn", "switch_deck", "switch_consistency"]:
		assert_true(ids.has(want), "%s is a move" % want)
	var c := view.state.copy()
	ProtoHybridRules.rotate(c, cfg, ProtoHybridRules.DOWN)
	ProtoHybridRules.play(c, cfg, 0, 4)
	assert_eq(ProtoHybridMoves.act(view, "rotate_down"), "")
	assert_eq(ProtoHybridMoves.act(view, "gun_lane4"), "")
	assert_eq(view.state.signature(), c.signature())
	assert_ne(ProtoHybridMoves.act(view, "gun_lane9"), "")
