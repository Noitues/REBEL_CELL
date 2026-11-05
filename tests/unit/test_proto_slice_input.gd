extends GutTest
## Slice prototype P2 input: real pointer and key events pushed through the viewport reach the board and change the state
## exactly as asked. A click on every card then on every socket (at the socket's middle and near both of its edges); a
## drag of every card onto every socket; a drop off the tower; right click and Esc cancel; the keys; the buttons; the
## END TURN playback; the move path; the hovered install's preview equals the real install.

const SCENE := "res://tools/proto_slice/proto_slice.tscn"
## Pointer motion steps of a card drag.
const CARD_DRAG_STEPS := 8
## Click points inside one socket: off its center line (deg) and its radius from the tower center (px).
const SOCKET_POINTS := [[0.0, 61.0], [-22.0, 44.0], [22.0, 84.0]]
## Fight 1's hand and fight 2's (PROTO2e: every buff card beside the slices).
const SLICE_HAND := ["gun", "shield", "gun", "shield"]
const BUFF_HAND := ["amp", "extend", "harden", "gun", "shield"]

var view: ProtoSliceView
var cfg: ProtoSliceConfig


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	cfg = view.cfg
	await get_tree().process_frame


## A known board: hand `hand`, full energy, a slice in socket 1, one INNER drone and two OUTER ones.
func _set_board(hand: Array) -> void:
	var s := ProtoSliceRules.fight_from_seed(cfg, 21)
	s.enemies = [
		{"id": 50, "ring": ProtoSliceState.INNER, "sector": 1, "hp": cfg.drone_hp, "step": 0},
		{"id": 51, "ring": ProtoSliceState.OUTER, "sector": 3, "hp": cfg.drone_hp, "step": 0},
		{"id": 52, "ring": ProtoSliceState.OUTER, "sector": 4, "hp": cfg.drone_hp, "step": 0},
	]
	s.sockets = ProtoSliceRules.empty_sockets(cfg)
	s.sockets[1] = {"kind": "shield", "hp": cfg.hp_of("shield"), "life": cfg.life_of("shield")}
	s.hand = hand.duplicate()
	s.energy = cfg.energy_per_turn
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


func _click(pos: Vector2) -> void:
	_move(pos, false)
	_button(pos, true)
	_button(pos, false)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	get_viewport().push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)


## A point inside socket `sock`: `off_deg` off its center line, `r` px from the tower center.
func _in_socket(sock: int, off_deg: float, r: float) -> Vector2:
	var a := ProtoSliceView.sector_angle(sock, cfg.sectors) + deg_to_rad(off_deg)
	return ProtoSliceView.CENTER + Vector2.from_angle(a) * r


## The state after installing hand card `i` into `sock` from the current board (on a copy).
func _expected(i: int, sock: int) -> String:
	var c := view.state.copy()
	assert_eq(ProtoSliceRules.install(c, cfg, i, sock), "")
	return c.signature()


# ------------------------------------------------------------------------------------------------ cards
func test_click_every_card_then_every_socket() -> void:
	_click_every_card_then_every_socket(SLICE_HAND)


func test_click_and_drag_every_card_onto_every_socket_in_fight_2() -> void:
	view.set_fight("hard")
	view.start(view.seed)
	cfg = view.cfg
	_click_every_card_then_every_socket(BUFF_HAND)
	_drag_every_card_onto_every_socket(BUFF_HAND)


## PROTO2f: every card of the pool (two hands of five) clicked and dragged onto every socket, on fight 2 with the whole
## pool in its deck.
func test_click_and_drag_every_card_of_the_pool_onto_every_socket() -> void:
	view.set_fight("hard")
	var c: ProtoSliceConfig = view.cfg.duplicate(true)
	var d: Dictionary = {}
	for k in ProtoSliceRules.KINDS:
		d[k] = 2
	c.deck_counts = d
	view.cfg = c
	view.start(view.seed)
	cfg = view.cfg
	for hand in [["sweep", "repel", "decoy", "mirror", "charge"], ["draw", "amp", "extend", "harden", "gun"]]:
		_click_every_card_then_every_socket(hand)
		_drag_every_card_onto_every_socket(hand)


func test_the_fight_button_switches_the_fight_on_the_same_seed() -> void:
	var seed := view.seed
	var order := ProtoSliceConfig.FIGHT_ORDER
	for k in order.size():
		_click(ProtoSliceView.FIGHT_RECT.get_center())
		var want: String = order[(k + 1) % order.size()]
		assert_eq(view.fight, want)
		assert_eq(view.cfg, ProtoSliceConfig.load_fight(want))
		assert_eq(view.state.signature(), ProtoSliceRules.fight_from_seed(view.cfg, seed).signature(),
				"%s starts fresh on the same seed" % want)
	assert_eq(view.fight, "easy", "the button cycles back to fight 1")
	assert_eq(ProtoSliceMoves.act(view, "switch_fight"), "", "the move does the same")
	assert_eq(view.fight, "hard")


## PROTO2g: the deck button cycles fight 2's decks on the same seed; on fight 1 it goes to fight 2; the move does the same.
func test_the_deck_button_cycles_fight_2s_decks_on_the_same_seed() -> void:
	var seed := view.seed
	assert_eq(view.fight, "easy")
	_click(ProtoSliceView.DECKPICK_RECT.get_center())
	assert_eq(view.fight, "hard", "on fight 1 the deck button goes to fight 2")
	assert_eq(view.deck, "main")
	var order := ProtoSliceConfig.DECK_ORDER
	for k in order.size():
		_click(ProtoSliceView.DECKPICK_RECT.get_center())
		var want: String = order[(k + 1) % order.size()]
		assert_eq(view.deck, want)
		assert_eq(view.cfg, ProtoSliceConfig.load_fight(ProtoSliceConfig.deck_fight(want)))
		assert_eq(view.state.signature(), ProtoSliceRules.fight_from_seed(view.cfg, seed).signature(),
				"%s starts fresh on the same seed" % want)
		assert_eq(view.state.hp, view.cfg.start_hp, "%s has its own HP" % want)
	assert_eq(ProtoSliceMoves.act(view, "switch_deck"), "")
	assert_eq(view.deck, "guns", "the move does the same")
	view.set_fight("hard_tempo")
	assert_eq([view.fight, view.deck], ["hard", "tempo"], "an old fight name picks its deck")


## PROTO2g: the consistency move by every input: drag a card onto the spot, pick a card then click the spot, pick then
## S, and the move id; each does what the rules do on a copy. Every card of a hand, in each mode.
func test_the_consistency_move_by_drag_click_key_and_move() -> void:
	view.set_fight("hard")
	for mode in ["swap", "keep", "redraw"]:
		var c: ProtoSliceConfig = ProtoSliceConfig.load_fight("hard").duplicate(true)
		c.consistency = mode
		view.cfg = c
		view.start(view.seed)
		cfg = view.cfg
		var tries := 0
		var ok := 0
		for way in ["drag", "click", "key", "move"]:
			for i in BUFF_HAND.size():
				if mode == "redraw" and i > 0:
					break
				_set_board(BUFF_HAND)
				var want := view.state.copy(false)
				if mode == "redraw":
					ProtoSliceRules.redraw(want, cfg)
				elif mode == "swap":
					ProtoSliceRules.swap(want, cfg, i)
				else:
					ProtoSliceRules.toggle_keep(want, cfg, i)
				var spot := ProtoSliceView.CONS_RECT.get_center()
				match way:
					"drag":
						if mode == "redraw":
							_click(spot)
						else:
							var from := view.card_rect(i).get_center()
							_move(from, false)
							_button(from, true)
							for k in range(1, CARD_DRAG_STEPS + 1):
								_move(from.lerp(spot, float(k) / CARD_DRAG_STEPS), true)
							_button(spot, false)
					"click":
						if mode != "redraw":
							_click(view.card_rect(i).get_center())
						_click(spot)
					"key":
						if mode != "redraw":
							_key((KEY_1 + i) as Key)
						_key(KEY_S)
					"move":
						var id := "redraw" if mode == "redraw" else "%s_%s" % [mode, BUFF_HAND[i]]
						assert_eq(ProtoSliceMoves.act(view, id), "", id)
				tries += 1
				var vs := view.state.copy(false)
				vs.undo_stack = []
				want.undo_stack = []
				if vs.signature() == want.signature() and view.selected == -1:
					ok += 1
				else:
					gut.p("%s by %s on card %d did not apply" % [mode, way, i])
		assert_eq(ok, tries, "%s: every input makes the move (%d / %d)" % [mode, ok, tries])


func test_an_unaffordable_card_can_still_be_picked_and_swapped() -> void:
	view.set_fight("hard")
	view.start(view.seed)
	cfg = view.cfg
	_set_board(["sweep", "gun", "shield"])
	view.state.energy = 1
	_click(view.card_rect(0).get_center())
	assert_eq(view.selected, 0, "SWEEP (2 energy) is picked to swap it")
	var before := view.state.copy(false)
	_click(view.socket_pos(2))
	assert_eq(view.state.signature(), before.signature(), "it still can't be installed")
	assert_eq(view.selected, 0, "and stays picked")
	_key(KEY_S)
	assert_eq(view.state.discard.back(), "sweep", "S swaps it")


func _click_every_card_then_every_socket(hand: Array) -> void:
	var tries := 0
	var ok := 0
	for i in hand.size():
		for sock in cfg.sectors:
			for pt in SOCKET_POINTS:
				_set_board(hand)
				var want := _expected(i, sock)
				_click(view.card_rect(i).get_center())
				assert_eq(view.selected, i, "a click picks card %d" % i)
				_click(_in_socket(sock, pt[0], pt[1]))
				tries += 1
				if view.state.signature() == want and view.selected == -1:
					ok += 1
				else:
					gut.p("click %s then socket %d at %s did not install" % [hand[i], sock, str(pt)])
	assert_eq(ok, tries, "every click on a socket installs the picked card there (%d / %d)" % [ok, tries])


func test_drag_every_card_onto_every_socket() -> void:
	_drag_every_card_onto_every_socket(SLICE_HAND)


func _drag_every_card_onto_every_socket(hand: Array) -> void:
	var tries := 0
	var ok := 0
	for i in hand.size():
		for sock in cfg.sectors:
			_set_board(hand)
			var want := _expected(i, sock)
			var from := view.card_rect(i).get_center()
			var to := view.socket_pos(sock)
			_move(from, false)
			_button(from, true)
			for k in range(1, CARD_DRAG_STEPS + 1):
				_move(from.lerp(to, float(k) / CARD_DRAG_STEPS), true)
			_button(to, false)
			tries += 1
			if view.state.signature() == want:
				ok += 1
			else:
				gut.p("drag %s onto socket %d did not install" % [hand[i], sock])
	assert_eq(ok, tries, "every card dropped on a socket installs there (%d / %d)" % [ok, tries])


func test_a_drop_off_the_tower_plays_nothing() -> void:
	_set_board(["gun", "shield", "gun"])
	var before := view.state.signature()
	var from := view.card_rect(0).get_center()
	_button(from, true)
	_move(from + Vector2(0, -200), true)
	_button(Vector2(900, 420), false)
	assert_eq(view.state.signature(), before, "dropped on nothing: no card played")
	assert_eq(view.selected, -1)


func test_clicking_a_drone_or_the_board_with_a_card_picked_installs_nothing() -> void:
	_set_board(["gun", "shield", "gun"])
	var before := view.state.signature()
	_click(view.card_rect(0).get_center())
	_click(view.enemy_pos(view.state.enemy(51)))
	assert_eq(view.state.signature(), before, "a drone is not a socket")
	_click(Vector2(900, 420))
	assert_eq(view.selected, -1, "a click on nothing cancels the pick")
	assert_eq(view.state.signature(), before)


func test_right_click_and_esc_cancel_a_pick_and_a_drag() -> void:
	_set_board(["gun", "shield", "gun"])
	var before := view.state.signature()
	_click(view.card_rect(0).get_center())
	assert_eq(view.selected, 0)
	_button(Vector2(900, 420), true, MOUSE_BUTTON_RIGHT)
	_button(Vector2(900, 420), false, MOUSE_BUTTON_RIGHT)
	assert_eq(view.selected, -1, "right click cancels the pick")
	_click(view.card_rect(1).get_center())
	_key(KEY_ESCAPE)
	assert_eq(view.selected, -1, "Esc cancels the pick")
	var from := view.card_rect(0).get_center()
	var to := view.socket_pos(3)
	_button(from, true)
	for k in range(1, CARD_DRAG_STEPS):
		_move(from.lerp(to, float(k) / CARD_DRAG_STEPS), true)
	_button(to, true, MOUSE_BUTTON_RIGHT)
	_button(to, false, MOUSE_BUTTON_RIGHT)
	_button(to, false)
	assert_eq(view.state.signature(), before, "right click mid-drag: nothing played")
	assert_eq(view.selected, -1)


func test_the_board_buttons() -> void:
	_set_board(["gun", "shield", "gun"])
	_click(view.card_rect(0).get_center())
	_click(view.socket_pos(0))
	assert_eq(String(view.state.sockets[0].kind), "gun")
	_click(ProtoSliceView.UNDO_RECT.get_center())
	assert_eq(String(view.state.sockets[0].kind), "", "Undo takes the install back")
	var turn := view.state.turn
	_click(ProtoSliceView.END_RECT.get_center())
	assert_eq(view.state.turn, turn + 1, "END TURN")
	_click(ProtoSliceView.RESTART_RECT.get_center())
	assert_eq(view.state.signature(), ProtoSliceRules.fight_from_seed(cfg, view.seed).signature(), "Restart")
	var seed := view.seed
	_click(ProtoSliceView.NEWSEED_RECT.get_center())
	assert_eq(view.seed, seed + 1, "New seed")


func test_the_keys() -> void:
	_set_board(["gun", "shield", "gun"])
	for k in 3:
		_key(KEY_1 + k)
		assert_eq(view.selected, k, "key %d picks card %d" % [k + 1, k + 1])
		_key(KEY_ESCAPE)
		assert_eq(view.selected, -1, "Esc cancels")
	_key(KEY_4)
	assert_eq(view.selected, -1, "key 4 with three cards picks nothing")
	_key(KEY_2)
	_click(view.socket_pos(5))
	assert_eq(String(view.state.sockets[5].kind), "shield", "a key pick then a socket click installs")
	_key(KEY_Z)
	assert_eq(String(view.state.sockets[5].kind), "", "Z undoes")
	var turn := view.state.turn
	_key(KEY_SPACE)
	assert_eq(view.state.turn, turn + 1, "Space ends the turn")
	_key(KEY_R)
	assert_eq(view.state.signature(), ProtoSliceRules.fight_from_seed(cfg, view.seed).signature(), "R restarts")


func test_end_turn_plays_back_and_a_click_or_space_skips_to_the_resolved_board() -> void:
	view.playback_in_headless = true
	for skip_key in [false, true]:
		_set_board(["gun", "shield", "gun"])
		var expect := view.state.copy(false)
		ProtoSliceRules.end_turn(expect, cfg)
		_click(ProtoSliceView.END_RECT.get_center())
		assert_true(view.playing(), "END TURN plays back")
		assert_eq(view.state.signature(), expect.signature(), "the live state is already the resolved one")
		if skip_key:
			_key(KEY_SPACE)
		else:
			_click(Vector2(900, 420))
		assert_false(view.playing(), "a %s skips" % ("Space" if skip_key else "click"))
		assert_eq(view.state.signature(), expect.signature(), "skipping changes nothing but the drawing")
	_set_board(["gun", "shield", "gun"])
	_click(ProtoSliceView.END_RECT.get_center())
	var done := await BoundedWait.until(get_tree(), func(): return not view.playing(), 10.0)
	assert_true(done, "the playback ends on its own")
	view.playback_in_headless = false


func test_moves_play_through_the_same_path() -> void:
	_set_board(["gun", "shield", "gun"])
	var listing := ProtoSliceMoves.read(view)
	assert_eq(String(listing.screen), ProtoSliceMoves.SCREEN)
	var ids: Array = listing.moves.map(func(m): return String(m.id))
	for kind in ["gun", "shield"]:
		for sock in cfg.sectors:
			assert_true(ids.has(ProtoSliceMoves.move_id(kind, sock)), "a move per card kind and socket")
	var want := _expected(0, 4)
	assert_eq(ProtoSliceMoves.act(view, "gun_socket4"), "")
	assert_eq(view.state.signature(), want, "a move plays like the mouse")
	assert_eq(ProtoSliceMoves.act(view, "undo"), "")
	assert_ne(ProtoSliceMoves.act(view, "gun_socket9"), "", "an unknown move says why")


func test_hovering_a_socket_with_a_card_previews_the_real_install() -> void:
	_set_board(["gun", "shield", "gun"])
	for i in 2:
		view.selected = i
		for sock in cfg.sectors:
			view._hover_pos = view.socket_pos(sock)
			var h := view.install_hover()
			assert_eq(int(h.get("socket", -1)), sock, "the socket under the pointer is the hover")
			var r := view.install_result(h)
			var c := view.state.copy(false)
			ProtoSliceRules.install(c, cfg, i, sock)
			assert_eq(int(r.lost), ProtoSliceRules.hp_lost_now(c, cfg), "the hover's HP equals the real install's")
			assert_string_contains(view.tooltip_at(view._hover_pos), "END TURN then costs %d HP" % int(r.lost))
			view.queue_redraw()
			await get_tree().process_frame
	view._hover_pos = Vector2(-1, -1)
	assert_true(view.install_hover().is_empty(), "no pointer, no preview")


# ------------------------------------------------------------------------------------------------ buff cards (PROTO2e)
func test_hovering_a_socket_with_a_buff_picked_shows_the_arc_that_starts_there() -> void:
	view.set_fight("hard")
	view.start(view.seed)
	cfg = view.cfg
	_set_board(BUFF_HAND)
	for i in 3:
		var kind: String = BUFF_HAND[i]
		view.selected = i
		for sock in cfg.sectors:
			view._hover_pos = _in_socket(sock, 0.0, 61.0)
			var h := view.install_hover()
			assert_eq(int(h.get("socket", -99)), sock, "the hovered socket is where %s's area starts" % kind)
			var want: Array = []
			var area := cfg.area_of(kind)
			for k in (cfg.sectors if area == 0 else area):
				want.append(posmod(sock + k, cfg.sectors) if area > 0 else k)
			assert_eq(view.play_sockets(kind, sock), want, "%s on socket %d covers %s" % [kind, sock, str(want)])
			var r := view.install_result(h)
			var c := view.state.copy(false)
			ProtoSliceRules.install(c, cfg, i, sock)
			assert_eq(int(r.lost), ProtoSliceRules.hp_lost_now(c, cfg), "the hover's HP equals the real play's")
			assert_eq((r.state as ProtoSliceState).buff_key(), c.buff_key(), "the hover holds the real buff")
			assert_string_contains(view.tooltip_at(view._hover_pos), "END TURN then costs %d HP" % int(r.lost))
			view.queue_redraw()
			await get_tree().process_frame
	view._hover_pos = Vector2(-1, -1)


func test_a_buff_with_no_pick_plays_on_the_core_too() -> void:
	view.set_fight("hard")
	view.start(view.seed)
	cfg = view.cfg
	_set_board(BUFF_HAND)
	var want := _expected(2, -1)
	_click(view.card_rect(2).get_center())
	_click(ProtoSliceView.CENTER)
	assert_eq(view.state.signature(), want, "HARDEN clicked on the core plays")
	_set_board(BUFF_HAND)
	var from := view.card_rect(2).get_center()
	_move(from, false)
	_button(from, true)
	for k in range(1, CARD_DRAG_STEPS + 1):
		_move(from.lerp(ProtoSliceView.CENTER, float(k) / CARD_DRAG_STEPS), true)
	_button(ProtoSliceView.CENTER, false)
	assert_eq(view.state.signature(), want, "HARDEN dropped on the core plays")
	assert_eq(ProtoSliceMoves.act(view, "undo"), "")
	assert_eq(ProtoSliceMoves.act(view, "harden"), "", "the move id of a buff with no pick is its kind")
	assert_eq(view.state.signature(), want)
	assert_eq(ProtoSliceMoves.act(view, "amp_socket5"), "", "an arc's move names its first socket")
	assert_eq(ProtoSliceRules.buff_sockets(cfg, view.state.buffs.back()), [5, 0], "the arc wraps clockwise")


func test_the_five_keys_pick_the_five_cards() -> void:
	view.set_fight("hard")
	view.start(view.seed)
	cfg = view.cfg
	_set_board(BUFF_HAND)
	for i in BUFF_HAND.size():
		_key((KEY_1 + i) as Key)
		assert_eq(view.selected, i, "key %d picks card %d" % [i + 1, i])
		_key(KEY_ESCAPE)