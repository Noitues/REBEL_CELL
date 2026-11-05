class_name ProtoLaneWheelView
extends Control
## Lane wheel prototype P3 screen (docs/design/proto/LANEWHEEL_PROTO.md): one Control that draws the board with flat
## shapes (placeholder look) and reads the pointer itself. Our wheel stands on the LEFT; enemies come from the RIGHT.
## Every input (mouse, keys, ProtoLaneWheelMoves) goes through `act`, the one path per action.
## Flags (after "--"): --seed=N, --fight=easy|hard, --no-words (hide every word; digits and enemy letters stay),
## --shots=DIR (capture the read-test set, quit), --play=DIR (the tester harness: replay a session, save the board, quit).

signal acted(action: Dictionary)

const DEFAULT_SEED := 1

# Layout at 1280x720 (presentation only).
const ROW_TOP := 36.0
const ROW_H := 80.0
const WHEEL_X := 70.0
const WHEEL_W := 92.0
const SOCKET_PAD := 8.0
const GRID_X := 190.0
const COL_W := 122.0
const NEXT_X := GRID_X + COL_W * 6.0 + 10.0
const NEXT_W := 92.0
const ENEMY_R := 22.0
const ROT_UP_RECT := Rect2(8, 196, 54, 100)
const ROT_DOWN_RECT := Rect2(8, 316, 54, 100)
const CARD_SIZE := Vector2(140, 140)
const CARD_GAP := 14.0
const CARD_TOP := 568.0
const CARD_LEFT := 190.0
const UNDO_RECT := Rect2(1100, 20, 164, 40)
const RESTART_RECT := Rect2(1100, 68, 164, 40)
const NEWSEED_RECT := Rect2(1100, 116, 164, 40)
const FIGHT_RECT := Rect2(1100, 164, 164, 40)
const END_RECT := Rect2(1100, 606, 164, 96)
const LOST_POS := Vector2(1182, 470)
const DRAG_START_PX := 10.0
const PIP_R := 4.5

const C_BG := Color("101318")
const C_ROW_A := Color("161c26")
const C_ROW_B := Color("1a2130")
const C_LINE := Color("2c3648")
const C_WHEEL := Color("252d3d")
const C_GUN := Color("f0a030")
const C_SHIELD := Color("3d8bff")
const C_EMPTY := Color("2a2f3a")
const C_WALKER := Color("d94a6a")
const C_TOUGH := Color("a8324e")
const C_DRIFTER := Color("c070ff")
const C_SHOT := Color("ffd54a")
const C_HIT := Color("ff4040")
const C_BLOCK := Color("c8d0dc")
const C_GHOST := Color("8a93a6")
const C_TEXT := Color("e8ecf2")
const C_DIM := Color("6b7383")
const C_CARD := Color("232a38")
const C_SEL := Color("50f0d0")
const C_PUSH := Color("60e0a0")
const C_SHIFT := Color("ff9a5a")
const C_ENERGY := Color("ffd54a")

const CARD_TEXT := {
	"gun": ["GUN", "Shoots the nearest", "enemy in its lane", "1 a turn."],
	"shield": ["SHIELD", "Blocks enemies that", "reach the wheel.", ""],
	"push": ["PUSH", "The front enemy of", "a lane goes back 1.", ""],
	"shift": ["SHIFT", "Every enemy of a", "column moves 1 lane", "down."],
}
const KIND_TEXT := {"walker": "Walker", "tough": "Tough", "drifter": "Drifter"}

var cfg: ProtoLaneWheelConfig
var state: ProtoLaneWheelState
var seed: int = DEFAULT_SEED
var fight: String = ProtoLaneWheelConfig.DEFAULT_FIGHT
var no_words: bool = false
## The hand index picked (-1 = none).
var selected: int = -1
## HP the last END TURN cost (-1 = none yet this fight).
var last_lost: int = -1
var _hover_pos := Vector2(-1, -1)
var _drag: Dictionary = {}
var _note: String = ""
var _font: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_font = ThemeDB.fallback_font
	var shots := ""
	var play_dir := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s == "--no-words":
			no_words = true
		elif s.begins_with("--fight="):
			fight = s.trim_prefix("--fight=")
		elif s.begins_with("--seed="):
			seed = int(s.trim_prefix("--seed="))
		elif s.begins_with("--shots="):
			shots = s.trim_prefix("--shots=")
		elif s.begins_with("--play="):
			play_dir = s.trim_prefix("--play=")
	set_fight(fight)
	start(seed)
	grab_focus()
	if play_dir != "":
		ProtoLaneWheelPlay.run.call_deferred(self, play_dir)
	if shots != "":
		ProtoLaneWheelShots.capture.call_deferred(self, shots)


## Picks fight `name` (an unknown name picks the default) and loads its config. Call start() after it.
func set_fight(name: String) -> void:
	fight = name if ProtoLaneWheelConfig.FIGHTS.has(name) else ProtoLaneWheelConfig.DEFAULT_FIGHT
	cfg = ProtoLaneWheelConfig.load_fight(fight)


## The fight after the current one (the fight button's target).
func next_fight() -> String:
	var order := ProtoLaneWheelConfig.FIGHT_ORDER
	return order[(order.find(fight) + 1) % order.size()]


## Starts the fight of `seed_value` (Restart = the same seed again).
func start(seed_value: int) -> void:
	seed = seed_value
	state = ProtoLaneWheelRules.fight_from_seed(cfg, seed)
	selected = -1
	_drag = {}
	last_lost = -1
	_note = ""
	_refresh()


func _refresh() -> void:
	if selected >= state.hand.size():
		selected = -1
	queue_redraw()


# ------------------------------------------------------------------------------------------------ the one input path
## Does one action and returns "" or why it did nothing. {do: "select", hand} / {do: "cancel"} /
## {do: "play", hand, target} / {do: "rotate", dir} / {do: "end"} / {do: "undo"} / {do: "restart"} /
## {do: "new_seed"} / {do: "fight"}.
func act(a: Dictionary) -> String:
	var why := ""
	match String(a.get("do", "")):
		"select":
			var i := int(a.hand)
			if i == selected:
				selected = -1
			else:
				why = ProtoLaneWheelRules.why_not(state, cfg, i)
				if why == "":
					selected = i
		"cancel":
			selected = -1
			_drag = {}
		"play":
			why = ProtoLaneWheelRules.play(state, cfg, int(a.hand), int(a.target))
			if why == "":
				selected = -1
		"rotate":
			why = ProtoLaneWheelRules.rotate(state, cfg, int(a.dir))
		"end":
			if state.outcome != "":
				why = "The fight is over"
			else:
				var ev := ProtoLaneWheelRules.end_turn(state, cfg)
				last_lost = int(ev.back().hp_lost)
				selected = -1
		"undo":
			if not ProtoLaneWheelRules.undo(state):
				why = "Nothing to undo this turn"
			else:
				selected = -1
		"restart":
			start(seed)
		"new_seed":
			start(seed + 1)
		"fight":
			set_fight(String(a.get("name", next_fight())))
			start(seed)
		_:
			why = "Unknown action"
	_note = why
	_refresh()
	acted.emit(a)
	return why


# ------------------------------------------------------------------------------------------------ pointer and keys
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_pos = event.position
		_on_motion(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		act({"do": "cancel"})
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hover_pos = event.position
		if event.pressed:
			_on_press(event.position)
		else:
			_on_release(event.position)
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			act({"do": "select", "hand": k.keycode - KEY_1})
		KEY_Q, KEY_UP:
			act({"do": "rotate", "dir": ProtoLaneWheelRules.UP})
		KEY_E, KEY_DOWN:
			act({"do": "rotate", "dir": ProtoLaneWheelRules.DOWN})
		KEY_SPACE:
			act({"do": "end"})
		KEY_Z:
			act({"do": "undo"})
		KEY_R:
			act({"do": "restart"})
		KEY_ESCAPE:
			act({"do": "cancel"})
		_:
			return
	get_viewport().set_input_as_handled()


func _on_press(pos: Vector2) -> void:
	var h := hit(pos)
	if String(h.get("kind", "")) == "card":
		_drag = {"hand": int(h.hand), "start": pos, "moved": false}
	else:
		_drag = {}
		_click(h)


func _on_motion(pos: Vector2) -> void:
	if _drag.is_empty():
		return
	if not _drag.moved and pos.distance_to(_drag.start) >= DRAG_START_PX:
		_drag.moved = true
		var why := ProtoLaneWheelRules.why_not(state, cfg, int(_drag.hand))
		if why != "":
			_note = why
			_drag = {}
			return
		selected = int(_drag.hand)


func _on_release(pos: Vector2) -> void:
	var d := _drag
	_drag = {}
	if d.is_empty():
		return
	if not d.moved:
		act({"do": "select", "hand": int(d.hand)})
		return
	var t := target_at(int(d.hand), pos)
	if t == -1:
		act({"do": "cancel"})
	else:
		act({"do": "play", "hand": int(d.hand), "target": t})


## A click on hit `h` (not a card press).
func _click(h: Dictionary) -> void:
	match String(h.get("kind", "")):
		"end":
			act({"do": "end"})
		"undo":
			act({"do": "undo"})
		"restart":
			act({"do": "restart"})
		"new_seed":
			act({"do": "new_seed"})
		"fight":
			act({"do": "fight"})
		"rot_up":
			act({"do": "rotate", "dir": ProtoLaneWheelRules.UP})
		"rot_down":
			act({"do": "rotate", "dir": ProtoLaneWheelRules.DOWN})
		"board":
			if selected >= 0:
				var t := target_at(selected, _hover_pos)
				if t != -1:
					act({"do": "play", "hand": selected, "target": t})
				else:
					act({"do": "cancel"})
		_:
			if selected >= 0:
				act({"do": "cancel"})


# ------------------------------------------------------------------------------------------------ geometry
## Top-left y of lane `lane`'s row.
static func row_y(lane: int) -> float:
	return ROW_TOP + lane * ROW_H


## The center of the cell at `lane`, column `col` (1 = next to the wheel).
static func cell_center(lane: int, col: int) -> Vector2:
	return Vector2(GRID_X + (col - 0.5) * COL_W, row_y(lane) + ROW_H * 0.5)


## The rectangle of the socket facing lane `lane`.
static func socket_rect(lane: int) -> Rect2:
	return Rect2(WHEEL_X + SOCKET_PAD, row_y(lane) + SOCKET_PAD, WHEEL_W - 2 * SOCKET_PAD, ROW_H - 2 * SOCKET_PAD)


## The rectangle of hand card `i`.
func card_rect(i: int) -> Rect2:
	return Rect2(Vector2(CARD_LEFT + i * (CARD_SIZE.x + CARD_GAP), CARD_TOP), CARD_SIZE)


## The lane under `pos` on the board (wheel or grid; -1 = none).
static func lane_at(pos: Vector2) -> int:
	if pos.x < WHEEL_X or pos.x >= NEXT_X + NEXT_W or pos.y < ROW_TOP or pos.y >= ROW_TOP + ROW_H * 6:
		return -1
	return int((pos.y - ROW_TOP) / ROW_H)


## The column under `pos` (1..columns; -1 = none).
func col_at(pos: Vector2) -> int:
	if lane_at(pos) < 0 or pos.x < GRID_X or pos.x >= GRID_X + COL_W * cfg.columns:
		return -1
	return int((pos.x - GRID_X) / COL_W) + 1


## The target card `hand` would be played on with the pointer at `pos` (-1 = none, or not a legal target): a lane for a
## slice or PUSH, a column for SHIFT.
func target_at(hand: int, pos: Vector2) -> int:
	if hand < 0 or hand >= state.hand.size():
		return -1
	var kind := String(state.hand[hand])
	var t := col_at(pos) if kind == "shift" else lane_at(pos)
	if t == -1 or not ProtoLaneWheelRules.targets_for(state, cfg, kind).has(t):
		return -1
	return t


## What is under `pos`: {kind: "card", hand} / "end" / "undo" / "restart" / "new_seed" / "fight" / "rot_up" /
## "rot_down" / "board" (with lane, col) / {} (nothing).
func hit(pos: Vector2) -> Dictionary:
	for i in state.hand.size():
		if card_rect(i).has_point(pos):
			return {"kind": "card", "hand": i}
	for pair in [[END_RECT, "end"], [UNDO_RECT, "undo"], [RESTART_RECT, "restart"], [NEWSEED_RECT, "new_seed"],
			[FIGHT_RECT, "fight"], [ROT_UP_RECT, "rot_up"], [ROT_DOWN_RECT, "rot_down"]]:
		if (pair[0] as Rect2).has_point(pos):
			return {"kind": pair[1]}
	if lane_at(pos) >= 0:
		return {"kind": "board", "lane": lane_at(pos), "col": col_at(pos)}
	return {}


## The card being aimed (picked or dragged; -1 = none).
func _active_card() -> int:
	if not _drag.is_empty() and bool(_drag.moved):
		return int(_drag.hand)
	return selected


## The board the screen shows now: the state as it stands, or, while a card is aimed at a legal target or the pointer
## is on a rotate button, the state as it would stand after that action ({state, what} with what = "" | "card" | "rot").
func shown() -> Dictionary:
	var c := _active_card()
	if c >= 0:
		var t := target_at(c, _hover_pos)
		if t != -1:
			var s := state.copy(false)
			if ProtoLaneWheelRules.play(s, cfg, c, t) == "":
				return {"state": s, "what": "card", "target": t}
	for pair in [[ROT_UP_RECT, ProtoLaneWheelRules.UP], [ROT_DOWN_RECT, ProtoLaneWheelRules.DOWN]]:
		if (pair[0] as Rect2).has_point(_hover_pos):
			var s := state.copy(false)
			if ProtoLaneWheelRules.rotate(s, cfg, int(pair[1])) == "":
				return {"state": s, "what": "rot"}
	return {"state": state, "what": ""}


## The words of card `kind`: [title, line, line, line].
func card_words(kind: String) -> Array:
	return CARD_TEXT.get(kind, [kind.to_upper(), "", "", ""])


# ------------------------------------------------------------------------------------------------ drawing
func _text(pos: Vector2, s: String, size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
		width: float = -1.0, is_word: bool = true) -> void:
	if no_words and is_word:
		return
	draw_string(_font, pos, s, align, width, size, col)


## A number or letter: drawn with no_words too.
func _num(pos: Vector2, s: String, size: int, col: Color, width: float = 40.0) -> void:
	draw_string(_font, pos - Vector2(width * 0.5, -size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	var sh := shown()
	var s: ProtoLaneWheelState = sh.state
	var ev := ProtoLaneWheelRules.preview(s, cfg)
	_draw_rows(sh)
	_draw_wheel(s, ev)
	_draw_incoming(s)
	_draw_enemies(s, ev)
	_draw_shots(s, ev)
	_draw_hits(s, ev)
	_draw_hand()
	_draw_panel(s, ev)


func _draw_rows(sh: Dictionary) -> void:
	for l in cfg.lanes:
		var y := row_y(l)
		draw_rect(Rect2(WHEEL_X, y, NEXT_X + NEXT_W - WHEEL_X, ROW_H), C_ROW_A if l % 2 == 0 else C_ROW_B)
	for c in range(cfg.columns + 1):
		var x := GRID_X + c * COL_W
		draw_line(Vector2(x, ROW_TOP), Vector2(x, ROW_TOP + ROW_H * cfg.lanes), C_LINE, 1.0)
	for c in range(1, cfg.columns + 1):
		_num(Vector2(GRID_X + (c - 0.5) * COL_W, ROW_TOP - 14), str(c), 14, C_DIM)
	# The next wave's column: dashed frame, an arrow pointing in.
	var nr := Rect2(NEXT_X, ROW_TOP, NEXT_W, ROW_H * cfg.lanes)
	_dashed_rect(nr, C_DIM, 1.5)
	_text(Vector2(NEXT_X, ROW_TOP - 8), "next", 14, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, NEXT_W)
	# The aimed card's target outlined.
	if String(sh.what) == "card":
		var kind := String(state.hand[_active_card()])
		if kind == "shift":
			var x := GRID_X + (int(sh.target) - 1) * COL_W
			draw_rect(Rect2(x, ROW_TOP, COL_W, ROW_H * cfg.lanes), C_SHIFT, false, 3.0)
		else:
			draw_rect(Rect2(WHEEL_X, row_y(int(sh.target)), NEXT_X + NEXT_W - WHEEL_X, ROW_H), C_SEL, false, 2.0)


func _draw_wheel(s: ProtoLaneWheelState, ev: Array) -> void:
	# The wheel: a column of sockets on a rim, with wrap marks top and bottom (the top lane meets the bottom one).
	var rim := Rect2(WHEEL_X, ROW_TOP - 6, WHEEL_W, ROW_H * cfg.lanes + 12)
	draw_rect(rim, C_WHEEL)
	draw_rect(rim, C_LINE, false, 2.0)
	var mid_x := WHEEL_X + WHEEL_W * 0.5
	for y in [ROW_TOP - 6.0, ROW_TOP + ROW_H * cfg.lanes + 6.0]:
		draw_arc(Vector2(mid_x, y), 16.0, 0.0, TAU, 24, C_DIM, 2.0)
	_wrap_arrow(Vector2(mid_x, ROW_TOP - 6.0), -1)
	_wrap_arrow(Vector2(mid_x, ROW_TOP + ROW_H * cfg.lanes + 6.0), 1)
	var after := _sockets_after(s, ev)
	for l in cfg.lanes:
		var r := socket_rect(l)
		var k: Dictionary = s.sockets[l]
		var kind := String(k.kind)
		if kind == "":
			draw_rect(r, C_EMPTY)
			_dashed_rect(r, C_DIM, 1.5)
		else:
			_slice_art(kind, r)
			# HP dots as they stand after this END TURN (hollow = lost by this END TURN's hit).
			var left: int = int(after[l])
			for i in int(k.hp):
				var p := Vector2(r.position.x + 12 + i * 12, r.end.y - 9)
				if i < left:
					draw_circle(p, PIP_R, Color.WHITE)
				else:
					draw_arc(p, PIP_R, 0.0, TAU, 12, Color.WHITE, 1.5)
		_num(Vector2(r.end.x - 9, r.position.y + 9), str(int(k.wid)), 11, C_DIM, 18)
	# Rotate buttons: up and down chevrons with the energy the next step costs.
	for pair in [[ROT_UP_RECT, ProtoLaneWheelRules.UP], [ROT_DOWN_RECT, ProtoLaneWheelRules.DOWN]]:
		var br: Rect2 = pair[0]
		var dir: int = pair[1]
		var ok := ProtoLaneWheelRules.why_not_rotate(state, cfg, dir) == ""
		var hov := br.has_point(_hover_pos)
		draw_rect(br, C_CARD.lightened(0.15) if hov and ok else C_CARD)
		draw_rect(br, C_SEL if ok else C_LINE, false, 2.0)
		var c := br.get_center()
		var tip := c + Vector2(0, -18 * (-dir))
		var col := C_SEL if ok else C_DIM
		draw_colored_polygon(PackedVector2Array([tip, c + Vector2(-16, 12 * (-dir)), c + Vector2(16, 12 * (-dir))]),
				col)
		var cost := cfg.rotation_cost(state.rot + dir) - cfg.rotation_cost(state.rot)
		if cost > 0:
			draw_circle(c + Vector2(0, 34 * dir), 10, C_ENERGY)
			_num(c + Vector2(0, 34 * dir), str(cost), 13, C_BG, 20)
		_text(Vector2(br.position.x, br.position.y - 4), "Q" if dir < 0 else "E", 12, C_DIM,
				HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	if state.rot != 0:
		_num(Vector2(35, 456), ("+%d" % state.rot) if state.rot > 0 else str(state.rot), 16, C_SEL)


func _wrap_arrow(c: Vector2, side: int) -> void:
	var a := c + Vector2(16, 0)
	draw_colored_polygon(PackedVector2Array([a + Vector2(-5, 0), a + Vector2(5, 0), a + Vector2(0, 7 * side)]), C_DIM)


## HP each socket's slice keeps after this END TURN's hits (index = lane).
func _sockets_after(s: ProtoLaneWheelState, ev: Array) -> Array:
	var out: Array = []
	for k in s.sockets:
		out.append(int(k.hp))
	for e in ev:
		if String(e.type) == "hit" and String(e.kind) != "":
			out[int(e.lane)] = maxi(int(out[int(e.lane)]) - 1, 0)
	return out


func _slice_art(kind: String, r: Rect2) -> void:
	var c := r.get_center()
	match kind:
		"gun":
			draw_rect(Rect2(c - Vector2(20, 18), Vector2(36, 36)), C_GUN)
			draw_rect(Rect2(c + Vector2(14, -6), Vector2(22, 12)), C_GUN.lightened(0.2))
		"shield":
			var pts := PackedVector2Array([c + Vector2(-22, -26), c + Vector2(18, -26), c + Vector2(26, 0),
					c + Vector2(18, 26), c + Vector2(-22, 26)])
			draw_colored_polygon(pts, C_SHIELD)
			draw_line(c + Vector2(10, -20), c + Vector2(10, 20), C_SHIELD.lightened(0.4), 3.0)
	_text(Vector2(r.position.x, r.position.y + 13), kind.to_upper(), 11, Color(0, 0, 0, 0.8))


func _enemy_color(kind: String) -> Color:
	return {"tough": C_TOUGH, "drifter": C_DRIFTER}.get(kind, C_WALKER)


## Where enemy `e` is drawn on `s` (several in one cell share it side by side).
func enemy_pos(s: ProtoLaneWheelState, e: Dictionary) -> Vector2:
	var same: Array = s.enemies.filter(func(x): return int(x.lane) == int(e.lane) and int(x.col) == int(e.col))
	var k := same.find(e)
	var c := cell_center(int(e.lane), int(e.col))
	if same.size() > 1:
		c.x += (k - (same.size() - 1) * 0.5) * (ENEMY_R * 1.6)
	return c


func _enemy_shape(kind: String, c: Vector2, r: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	match kind:
		"tough":
			for i in 6:
				pts.append(c + Vector2.from_angle(TAU * i / 6.0) * r)
		"drifter":
			pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		_:
			if filled:
				draw_circle(c, r, col)
			else:
				_dashed_circle(c, r, col)
			return
	if filled:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		for i in pts.size() - 1:
			if i % 2 == 0:
				draw_line(pts[i], pts[i + 1], col, 1.5)


func _draw_enemies(s: ProtoLaneWheelState, ev: Array) -> void:
	var dmg: Dictionary = {}
	var kills: Dictionary = {}
	var hitters: Dictionary = {}
	var nxt: Dictionary = {}
	for e in ev:
		match String(e.type):
			"fire":
				dmg[int(e.enemy)] = int(dmg.get(int(e.enemy), 0)) + int(e.damage)
				if bool(e.kill):
					kills[int(e.enemy)] = true
			"hit":
				hitters[int(e.enemy)] = true
			"step":
				nxt[int(e.enemy)] = e
	# Ghosts first: where each enemy stands after this END TURN (dashed), with an arrow from now.
	for e in s.enemies:
		if not nxt.has(int(e.id)):
			continue
		var st: Dictionary = nxt[int(e.id)]
		var from := enemy_pos(s, e)
		var to := cell_center(int(st.to_lane), int(st.to_col))
		if absi(int(st.to_lane) - int(st.from_lane)) > 1:
			# Wrapped: the ghost on the other edge, the arrow going off this edge.
			_arrow(from + Vector2(-ENEMY_R, 0), from + Vector2(-COL_W * 0.6, ROW_H * 0.5 * signf(float(int(st.from_lane) - int(st.to_lane)))), C_GHOST, 2.0)
		else:
			_arrow(from + (to - from).normalized() * ENEMY_R, to + (from - to).normalized() * (ENEMY_R * 0.7), C_GHOST, 2.0)
		_enemy_shape(String(e.kind), to, ENEMY_R * 0.7, C_GHOST, false)
	for e in s.enemies:
		var p := enemy_pos(s, e)
		var col := _enemy_color(String(e.kind))
		var dead := kills.has(int(e.id))
		var spent := hitters.has(int(e.id))
		if dead or spent:
			col = col.darkened(0.45)
		_enemy_shape(String(e.kind), p, ENEMY_R, col, true)
		if String(e.kind) == "tough":
			_enemy_shape("tough", p, ENEMY_R + 3, C_BLOCK, false)
		if String(e.kind) == "drifter":
			_arrow(p + Vector2(0, ENEMY_R - 6), p + Vector2(0, ENEMY_R + 12), C_DRIFTER.lightened(0.4), 2.5)
		_num(p, ProtoLaneWheelRules.enemy_label(int(e.id)), 16, Color.WHITE, 30)
		# HP pips: filled = HP left after this END TURN's shots, hollow = HP the shots take.
		var hp := int(e.hp)
		var left := maxi(hp - int(dmg.get(int(e.id), 0)), 0)
		for i in hp:
			var q := p + Vector2((i - (hp - 1) * 0.5) * 10, -ENEMY_R - 8)
			if i < left:
				draw_circle(q, PIP_R, Color.WHITE)
			else:
				draw_arc(q, PIP_R, 0.0, TAU, 12, Color.WHITE, 1.5)
		if dead:
			draw_line(p + Vector2(-14, -14), p + Vector2(14, 14), C_SHOT, 4.0)
			draw_line(p + Vector2(14, -14), p + Vector2(-14, 14), C_SHOT, 4.0)


func _draw_shots(s: ProtoLaneWheelState, ev: Array) -> void:
	for e in ev:
		if String(e.type) != "fire":
			continue
		var target := s.enemy(int(e.enemy))
		if target.is_empty():
			continue
		var from := socket_rect(int(e.lane)).get_center() + Vector2(36, 0)
		var to := enemy_pos(s, target) - Vector2(ENEMY_R + 2, 0)
		draw_line(from, to, C_SHOT, 3.0)
		var m := from.lerp(to, 0.5) + Vector2(0, -12)
		draw_circle(m, 10, C_SHOT)
		_num(m, str(int(e.damage)), 13, C_BG, 20)


func _draw_hits(s: ProtoLaneWheelState, ev: Array) -> void:
	# Several hits on one lane (a drifter met a walker): each box one step lower, so none hides another.
	var per_lane: Dictionary = {}
	for e in ev:
		if String(e.type) != "hit":
			continue
		var k := int(per_lane.get(int(e.lane), 0))
		per_lane[int(e.lane)] = k + 1
		var en := s.enemy(int(e.enemy))
		if en.is_empty():
			continue
		var from := enemy_pos(s, en) - Vector2(ENEMY_R, 0)
		var r := socket_rect(int(e.lane))
		var to := Vector2(r.end.x + 2, r.get_center().y)
		var empty := String(e.kind) == ""
		var col := C_HIT if empty else C_BLOCK
		_arrow(from, to, col, 4.0)
		var m := from.lerp(to, 0.45) + Vector2(0, 16 - 26 * k)
		var box := Rect2(m - Vector2(18, 11), Vector2(36, 22))
		draw_rect(box, col)
		_num(m, "-%d" % (int(e.cost) if empty else 1), 15, C_BG if not empty else Color.WHITE, 36)
		if bool(e.destroyed):
			var c := r.get_center()
			draw_line(c + Vector2(-24, -24), c + Vector2(24, 24), C_HIT, 5.0)
			draw_line(c + Vector2(24, -24), c + Vector2(-24, 24), C_HIT, 5.0)


func _draw_incoming(s: ProtoLaneWheelState) -> void:
	for d in ProtoLaneWheelRules.incoming(s):
		var c := Vector2(NEXT_X + NEXT_W * 0.5, row_y(int(d.lane)) + ROW_H * 0.5)
		_enemy_shape(String(d.kind), c, ENEMY_R * 0.75, _enemy_color(String(d.kind)).darkened(0.1), true)
		_arrow(c + Vector2(-ENEMY_R, 0), c + Vector2(-NEXT_W * 0.5 - 18, 0), C_GHOST, 2.0)


func _draw_hand() -> void:
	for i in state.hand.size():
		var r := card_rect(i)
		var kind := String(state.hand[i])
		var ok := ProtoLaneWheelRules.why_not(state, cfg, i) == ""
		draw_rect(r, C_CARD if ok else C_CARD.darkened(0.4))
		draw_rect(r, C_SEL if i == _active_card() else C_LINE, false, 3.0 if i == _active_card() else 1.5)
		var art := Rect2(r.position + Vector2(40, 30), Vector2(60, 56))
		match kind:
			"gun", "shield":
				_slice_art(kind, art)
				for h in cfg.hp_of(kind):
					draw_circle(Vector2(art.position.x + 6 + h * 12, art.end.y + 6), PIP_R, Color.WHITE)
			"push":
				var c := art.get_center()
				_enemy_shape("walker", c + Vector2(-8, 0), 14, C_WALKER, true)
				_arrow(c + Vector2(8, 0), c + Vector2(34, 0), C_PUSH, 4.0)
			"shift":
				var c := art.get_center()
				_enemy_shape("walker", c + Vector2(0, -12), 13, C_WALKER, true)
				_arrow(c + Vector2(0, 2), c + Vector2(0, 28), C_SHIFT, 4.0)
		draw_circle(r.position + Vector2(18, 18), 12, C_ENERGY)
		_num(r.position + Vector2(18, 18), str(cfg.cost_of(kind)), 15, C_BG, 24)
		_num(r.position + Vector2(r.size.x - 14, 16), str(i + 1), 12, C_DIM, 20)
		var w := card_words(kind)
		_text(r.position + Vector2(36, 24), String(w[0]), 15, C_TEXT)
		for li in range(1, 4):
			_text(r.position + Vector2(6, 104 + (li - 1) * 13), String(w[li]), 11, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT,
					r.size.x - 8)
	var piles := "deck %d | discard %d" % [state.draw_pile.size(), state.discard.size()]
	_text(Vector2(CARD_LEFT, CARD_TOP - 8), piles, 12, C_DIM)


func _draw_panel(s: ProtoLaneWheelState, ev: Array) -> void:
	for pair in [[UNDO_RECT, "Undo (Z)"], [RESTART_RECT, "Restart (R)"], [NEWSEED_RECT, "New seed"],
			[FIGHT_RECT, "Fight 1 (easy)" if fight == "easy" else "Fight 2 (hard)"]]:
		var r: Rect2 = pair[0]
		draw_rect(r, C_CARD)
		draw_rect(r, C_LINE, false, 1.5)
		_text(r.position + Vector2(0, 26), String(pair[1]), 15, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_text(Vector2(1100, 236), "seed %d   turn %d" % [seed, state.turn], 14, C_DIM)
	# HP and energy: a red bar with the number, yellow dots for energy.
	draw_rect(Rect2(1100, 252, 164, 22), C_EMPTY)
	draw_rect(Rect2(1100, 252, 164.0 * clampf(float(state.hp) / cfg.start_hp, 0.0, 1.0), 22), C_HIT.darkened(0.2))
	_num(Vector2(1182, 263), "%d/%d" % [state.hp, cfg.start_hp], 15, Color.WHITE, 120)
	for i in cfg.energy_per_turn:
		var p := Vector2(1110 + i * 24, 296)
		if i < state.energy:
			draw_circle(p, 9, C_ENERGY)
		else:
			draw_arc(p, 9, 0.0, TAU, 16, C_ENERGY, 1.5)
	_num(Vector2(1250, 296), str(state.energy), 18, C_ENERGY, 30)
	# The big number: HP lost at this END TURN (as shown, so a hover shows the result of that action).
	var lost := int(ev.back().hp_lost)
	_text(Vector2(1100, 410), "HP lost this END TURN", 13, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, 164)
	_num(LOST_POS, "-%d" % lost if lost > 0 else "0", 64, C_HIT if lost > 0 else C_TEXT, 164)
	if last_lost >= 0:
		_text(Vector2(1100, 540), "last END TURN: -%d" % last_lost, 13, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, 164)
	if state.outcome != "":
		var col := C_SEL if state.outcome == "won" else C_HIT
		draw_rect(Rect2(GRID_X + 120, 240, 500, 90), Color(0, 0, 0, 0.85))
		_text(Vector2(GRID_X + 120, 296), "YOU %s  (R restarts)" % ("WON" if state.outcome == "won" else "LOST"), 30,
				col, HORIZONTAL_ALIGNMENT_CENTER, 500)
	draw_rect(END_RECT, C_SEL.darkened(0.55))
	draw_rect(END_RECT, C_SEL, false, 2.0)
	_text(END_RECT.position + Vector2(0, 46), "END TURN", 22, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, END_RECT.size.x)
	_text(END_RECT.position + Vector2(0, 72), "(Space)", 13, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, END_RECT.size.x)
	if _note != "":
		_text(Vector2(GRID_X, 716), _note, 13, C_HIT)
	# Hover names: an enemy, a socket.
	var h := hit(_hover_pos)
	if String(h.get("kind", "")) == "board":
		var tip := ""
		for e in s.enemies:
			if enemy_pos(s, e).distance_to(_hover_pos) < ENEMY_R:
				var t := cfg.enemy_type(String(e.kind))
				tip = "%s %s: %d HP, hits for %d%s" % [KIND_TEXT.get(String(e.kind), "Enemy"),
						ProtoLaneWheelRules.enemy_label(int(e.id)), int(e.hp), int(t.hit),
						", moves 1 lane down each step" if int(t.get("drift", 0)) != 0 else ""]
		if socket_rect(int(h.lane)).has_point(_hover_pos):
			var k: Dictionary = s.sockets[int(h.lane)]
			tip = "Socket %d (lane %d): %s" % [int(k.wid), int(h.lane), "empty" if String(k.kind) == "" else
					"%s %d HP" % [String(k.kind).to_upper(), int(k.hp)]]
		if tip != "":
			_text(Vector2(GRID_X, CARD_TOP - 8), tip, 13, C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, NEXT_X + NEXT_W - GRID_X)


func _arrow(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a, b, col, w)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([b, b - d * 10 + n * 6, b - d * 10 - n * 6]), col)


func _dashed_rect(r: Rect2, col: Color, w: float) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(pts[i], pts[i + 1], col, w, 6.0)


func _dashed_circle(c: Vector2, r: float, col: Color) -> void:
	var n := 16
	for i in n:
		if i % 2 == 0:
			draw_arc(c, r, TAU * i / n, TAU * (i + 1) / n, 4, col, 1.5)
