extends GutTest
## Combat prototype P1 input (brief P_PROTO1 check 2): real pointer and key events pushed through the viewport reach the
## board and change the state exactly as asked. Tower drags of 1, 2 and 3 slices from 8 start angles both ways; a click
## on every card then on every lit target; a drag of every card onto every target; right click cancels; the keys.

const SCENE := "res://tools/proto_combat/proto_combat.tscn"
## Degrees per pointer motion step of a drag.
const DRAG_STEP_DEG := 10.0
## Pointer motion steps of a card drag.
const CARD_DRAG_STEPS := 8
## Radius on the tower slices where a tower drag starts (between the core and the tower edge).
const TOWER_GRAB_R := 64.0

var view: ProtoCombatView
var cfg: ProtoConfig


func before_each() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	add_child_autofree(layer)
	view = load(SCENE).instantiate()
	layer.add_child(view)
	view.size = Vector2(1280, 720)
	cfg = view.cfg
	await get_tree().process_frame


func after_each() -> void:
	Settings.by_mouse = false


## A known board: hand `hand`, full energy, rotation 0, one INNER drone and two OUTER ones.
func _set_board(hand: Array) -> void:
	var s := ProtoRules.fight_from_seed(cfg, 21)
	s.enemies = [
		{"id": 50, "ring": ProtoState.INNER, "sector": 1, "hp": cfg.drone_hp, "step": 0},
		{"id": 51, "ring": ProtoState.OUTER, "sector": 3, "hp": cfg.drone_hp, "step": 1},
		{"id": 52, "ring": ProtoState.OUTER, "sector": 4, "hp": cfg.drone_hp, "step": -1},
	]
	s.hand = hand.duplicate()
	s.energy = cfg.energy_per_turn
	s.rotation = 0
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


func _on_tower(deg: float) -> Vector2:
	return ProtoCombatView.CENTER + Vector2.from_angle(deg_to_rad(deg)) * TOWER_GRAB_R


## Where target `t` of card `kind` sits on screen.
func _target_pos(kind: String, t: Dictionary) -> Vector2:
	match kind:
		"turn":
			return view.turn_btn_pos(int(t.dir))
		"zap":
			return view.enemy_pos(view.state.enemy(int(t.enemy)))
		"shove":
			return view.chip_pos(view.state.enemy(int(t.enemy)), int(t.dir))
		"brace":
			var sector := ProtoRules.slice_sector(view.state, cfg, int(t.slice))
			return _on_tower(rad_to_deg(ProtoCombatView.sector_angle(sector, cfg.sectors)))
	return Vector2.ZERO


## The state after playing hand card `i` at `t` from the current board (on a copy).
func _expected(i: int, t: Dictionary) -> String:
	var c := view.state.copy()
	assert_eq(ProtoRules.play(c, cfg, i, t), "")
	return c.signature()


# ------------------------------------------------------------------------------------------------ tower drags
func test_tower_drags_of_one_two_and_three_slices_from_eight_angles_both_ways() -> void:
	var tries := 0
	var ok := 0
	for start_i in 8:
		var a0 := start_i * 45.0 + 5.0
		for dir in [-1, 1]:
			for n in [1, 2, 3]:
				_set_board(["zap", "zap", "shove", "brace"])
				var p := _on_tower(a0)
				_move(p, false)
				_button(p, true)
				var steps := int(n * 60.0 / DRAG_STEP_DEG)
				for k in range(1, steps + 1):
					_move(_on_tower(a0 + dir * k * DRAG_STEP_DEG), true)
				_button(_on_tower(a0 + dir * n * 60.0), false)
				tries += 1
				var s := view.state
				var good: bool = s.rotation == posmod(dir * n, cfg.sectors) and s.hand.size() == 4 \
						and s.energy == cfg.energy_per_turn - (n - 1) * cfg.extra_turn_cost and s.undo_stack.size() == n
				if good:
					ok += 1
				else:
					gut.p("drag from %.0f deg dir %d by %d: rotation %d" % [a0, dir, n, s.rotation])
	assert_eq(ok, tries, "every tower drag turns the tower exactly as far as it was dragged (%d / %d)" % [ok, tries])


func test_dragging_the_tower_back_takes_the_turn_back() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	var before := view.state.signature()
	_button(_on_tower(10), true)
	for k in range(1, 7):
		_move(_on_tower(10 + k * DRAG_STEP_DEG), true)
	assert_eq(view.state.rotation, 1, "one slice clockwise")
	for k in range(5, -1, -1):
		_move(_on_tower(10 + k * DRAG_STEP_DEG), true)
	_button(_on_tower(10), false)
	assert_eq(view.state.signature(), before, "dragged back to the start: the turn is taken back")


# ------------------------------------------------------------------------------------------------ cards
func test_click_every_card_then_every_lit_target() -> void:
	var hand := ["zap", "shove", "brace", "zap"]
	var tries := 0
	var ok := 0
	for i in hand.size():
		_set_board(hand)
		for t in ProtoRules.targets_for(view.state, cfg, hand[i]):
			_set_board(hand)
			var want := _expected(i, t)
			_click(view.card_rect(i).get_center())
			assert_eq(view.selected, i, "a click picks card %d" % i)
			_click(_target_pos(hand[i], t))
			tries += 1
			if view.state.signature() == want and view.selected == -1:
				ok += 1
			else:
				gut.p("click %s then %s did not play" % [hand[i], str(t)])
	assert_eq(ok, tries, "every click on a lit target plays the card there (%d / %d)" % [ok, tries])


func test_drag_every_card_onto_every_target() -> void:
	var hand := ["zap", "shove", "brace", "zap"]
	var tries := 0
	var ok := 0
	for i in hand.size():
		_set_board(hand)
		for t in ProtoRules.targets_for(view.state, cfg, hand[i]):
			_set_board(hand)
			var want := _expected(i, t)
			var from := view.card_rect(i).get_center()
			var to := _target_pos(hand[i], t)
			_move(from, false)
			_button(from, true)
			for k in range(1, CARD_DRAG_STEPS + 1):
				_move(from.lerp(to, float(k) / CARD_DRAG_STEPS), true)
			_button(to, false)
			tries += 1
			if view.state.signature() == want:
				ok += 1
			else:
				gut.p("drag %s onto %s did not play" % [hand[i], str(t)])
	assert_eq(ok, tries, "every card dropped on a target plays there (%d / %d)" % [ok, tries])


func test_a_drop_off_target_plays_nothing() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	var before := view.state.signature()
	var from := view.card_rect(0).get_center()
	_button(from, true)
	_move(from + Vector2(0, -200), true)
	_button(Vector2(900, 420), false)
	assert_eq(view.state.signature(), before, "dropped on nothing: no card played")
	assert_eq(view.selected, -1)


func test_right_click_cancels_a_pick_and_a_drag() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	var before := view.state.signature()
	_click(view.card_rect(0).get_center())
	assert_eq(view.selected, 0)
	_button(Vector2(900, 420), true, MOUSE_BUTTON_RIGHT)
	_button(Vector2(900, 420), false, MOUSE_BUTTON_RIGHT)
	assert_eq(view.selected, -1, "right click cancels the pick")
	var from := view.card_rect(0).get_center()
	var to := view.enemy_pos(view.state.enemy(50))
	_button(from, true)
	for k in range(1, CARD_DRAG_STEPS):
		_move(from.lerp(to, float(k) / CARD_DRAG_STEPS), true)
	_button(to, true, MOUSE_BUTTON_RIGHT)
	_button(to, false, MOUSE_BUTTON_RIGHT)
	_button(to, false)
	assert_eq(view.state.signature(), before, "right click mid-drag: nothing played")
	assert_eq(view.selected, -1)


func test_the_turn_buttons_and_the_board_buttons() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	_click(view.turn_btn_pos(1))
	assert_eq(view.state.rotation, 1, "the right arrow turns clockwise")
	_click(view.turn_btn_pos(-1))
	assert_eq(view.state.rotation, 0, "the left arrow turns counter-clockwise")
	assert_eq(view.state.hand.size(), 4, "turning plays no card")
	_click(ProtoCombatView.UNDO_RECT.get_center())
	assert_eq(view.state.rotation, 1, "Undo takes the last one back")
	var turn := view.state.turn
	_click(ProtoCombatView.END_RECT.get_center())
	assert_eq(view.state.turn, turn + 1, "END TURN")
	_click(ProtoCombatView.RESTART_RECT.get_center())
	assert_eq(view.state.signature(), ProtoRules.fight_from_seed(cfg, view.seed).signature(), "Restart")
	var seed := view.seed
	_click(ProtoCombatView.NEWSEED_RECT.get_center())
	assert_eq(view.seed, seed + 1, "New seed")


func test_the_keys() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	for k in 4:
		_key(KEY_1 + k)
		assert_eq(view.selected, k, "key %d picks card %d" % [k + 1, k + 1])
		_key(KEY_ESCAPE)
		assert_eq(view.selected, -1, "Esc cancels")
	_click(view.turn_btn_pos(1))
	assert_eq(view.state.rotation, 1)
	_key(KEY_Z)
	assert_eq(view.state.rotation, 0, "Z undoes")
	var turn := view.state.turn
	_key(KEY_SPACE)
	assert_eq(view.state.turn, turn + 1, "Space ends the turn")
	_key(KEY_R)
	assert_eq(view.state.signature(), ProtoRules.fight_from_seed(cfg, view.seed).signature(), "R restarts")


func test_a_shove_on_an_outer_drone_plays_nothing() -> void:
	_set_board(["shove", "zap", "zap", "brace"])
	var before := view.state.signature()
	_click(view.card_rect(0).get_center())
	_click(view.enemy_pos(view.state.enemy(51)))
	assert_eq(view.state.signature(), before, "Shove does not take an OUTER drone")
	assert_string_contains(view.tooltip_at(view.enemy_pos(view.state.enemy(51))), "INNER drones only")


func test_end_turn_plays_back_and_a_click_or_space_skips_to_the_resolved_board() -> void:
	view.playback_in_headless = true
	for skip_key in [false, true]:
		_set_board(["zap", "zap", "shove", "brace"])
		var expect := view.state.copy(false)
		ProtoRules.end_turn(expect, cfg)
		_click(ProtoCombatView.END_RECT.get_center())
		assert_true(view.playing(), "END TURN plays back")
		assert_eq(view.state.signature(), expect.signature(), "the live state is already the resolved one")
		if skip_key:
			_key(KEY_SPACE)
		else:
			_click(Vector2(900, 420))
		assert_false(view.playing(), "a %s skips" % ("Space" if skip_key else "click"))
		assert_eq(view.state.signature(), expect.signature(), "skipping changes nothing but the drawing")
	_set_board(["zap", "zap", "shove", "brace"])
	_click(ProtoCombatView.END_RECT.get_center())
	var done := await BoundedWait.until(get_tree(), func(): return not view.playing(), 10.0)
	assert_true(done, "the playback ends on its own")
	view.playback_in_headless = false


func test_moves_play_through_the_same_path() -> void:
	_set_board(["zap", "zap", "shove", "brace"])
	var listing := ProtoMoves.read(view)
	assert_eq(String(listing.screen), ProtoMoves.SCREEN)
	var want := _expected(0, {"enemy": 50})
	assert_eq(ProtoMoves.act(view, ProtoMoves.move_id("zap", {"enemy": 50})), "")
	assert_eq(view.state.signature(), want, "a move plays like the mouse")
	assert_eq(ProtoMoves.act(view, "undo"), "")
	assert_ne(ProtoMoves.act(view, "shove_Z_cw"), "", "an unknown move says why")


func test_the_shove_preview_matches_the_real_shove() -> void:
	_set_board(["shove", "zap", "brace", "zap"])
	view.state.enemies.append({"id": 53, "ring": ProtoState.INNER, "sector": 2, "hp": 1, "step": 0})
	view.selected = 0
	for id in [50, 53]:
		for dir in [-1, 1]:
			var h := {"enemy": id, "dir": dir}
			var r := view.shove_result(h)
			var c := view.state.copy(false)
			assert_eq(ProtoRules.play(c, cfg, 0, h), "")
			assert_eq(int(r.lost), ProtoRules.hp_lost_now(c, cfg), "drone %d dir %d: the preview's HP equals the real one" % [id, dir])
			var moved := c.enemy(id)
			if (r.bump as Dictionary).is_empty():
				assert_eq(int(r.sector), int(moved.sector), "the preview's landing sector is where the drone goes")
			else:
				assert_eq(int(r.sector), int(view.state.enemy(id).sector), "a bump leaves the drone where it stood")


func test_hovering_a_shove_chip_shows_its_preview_and_the_tooltip_names_the_cost() -> void:
	_set_board(["shove", "zap", "brace", "zap"])
	view.state.enemies.append({"id": 53, "ring": ProtoState.INNER, "sector": 2, "hp": 1, "step": 0})
	view.selected = 0
	for id in [50, 53]:
		var chip := view.chip_pos(view.state.enemy(id), 1)
		view._hover_pos = chip
		assert_eq(String(view.shove_hover().get("kind", "")), "chip", "the chip under the pointer is the hover")
		assert_string_contains(view.tooltip_at(chip), "END TURN would then cost", "the tooltip gives the result")
		view.queue_redraw()
		await get_tree().process_frame
	view._hover_pos = Vector2(-1, -1)
	assert_true(view.shove_hover().is_empty(), "no pointer, no preview")
