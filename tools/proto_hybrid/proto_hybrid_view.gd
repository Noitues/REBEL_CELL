class_name ProtoHybridView
extends Control
## Hybrid prototype P4 screen (docs/design/proto/HYBRID_PROTO.md): one Control that draws the board with flat shapes
## (placeholder look) and reads the pointer itself. Our wheel stands on the LEFT; enemies come from the RIGHT; P2's slice
## and buff cards in the hand. Every input (mouse, keys, ProtoHybridMoves) goes through `act`, the one path per action.
## Flags (after "--"): --seed=N, --fight=easy|hard, --deck=main|guns|shields|tempo, --consistency=swap|keep,
## --no-words (hide every word; digits and enemy letters stay), --shots=DIR (capture the shot set, quit),
## --play=DIR (the tester harness: replay a session, save the board, quit).

signal acted(action: Dictionary)

const DEFAULT_SEED := 1
## target_at's "no legal target here" (-1 is the target of a buff with no pick).
const NONE := -99

# Layout at 1280x720 (presentation only).
const ROW_TOP := 36.0
const ROW_H := 80.0
const WHEEL_X := 70.0
const WHEEL_W := 92.0
const SOCKET_PAD := 6.0
const GRID_X := 190.0
const COL_W := 122.0
const NEXT_W := 92.0
const ENEMY_R := 21.0
const ROT_UP_RECT := Rect2(6, 176, 58, 110)
const ROT_DOWN_RECT := Rect2(6, 306, 58, 110)
const CARD_SIZE := Vector2(130, 140)
const CARD_GAP := 10.0
const CARD_TOP := 568.0
const CARD_LEFT := 190.0
const UNDO_RECT := Rect2(1100, 12, 164, 36)
const RESTART_RECT := Rect2(1100, 54, 164, 36)
const NEWSEED_RECT := Rect2(1100, 96, 164, 36)
const FIGHT_RECT := Rect2(1100, 138, 164, 36)
const DECK_RECT := Rect2(1100, 180, 164, 36)
const CONS_TOGGLE_RECT := Rect2(1100, 222, 164, 36)
const CONS_RECT := Rect2(1100, 540, 164, 56)
const END_RECT := Rect2(1100, 606, 164, 96)
const LOST_POS := Vector2(1182, 450)
const DRAG_START_PX := 10.0
const PIP_R := 4.5

const C_BG := Color("101318")
const C_ROW_A := Color("161c26")
const C_ROW_B := Color("1a2130")
const C_LINE := Color("2c3648")
const C_WHEEL := Color("252d3d")
const C_GUN := Color("f0a030")
const C_SHIELD := Color("3d8bff")
const C_SWEEP := Color("f0e08a")
const C_REPEL := Color("a070ff")
const C_DECOY := Color("40d0c0")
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
const C_ENERGY := Color("ffd54a")
const C_AMP := Color("ff5fb0")
const C_EXTEND := Color("ffe040")
const C_HARDEN := Color("50e070")
const C_MIRROR := Color("9fd8ff")
const C_LIFE := Color("ffd54a")

const CARD_TEXT := {
	"gun": ["GUN", "Shoots the nearest", "enemy in its lane,", "1 a turn."],
	"shield": ["SHIELD", "Takes the hits of", "enemies reaching", "its socket."],
	"sweep": ["SWEEP", "Shoots the nearest", "enemy of the two", "lanes beside it."],
	"repel": ["REPEL", "Holds its lane's", "front enemy back", "1 column. No damage."],
	"decoy": ["DECOY", "Absorbs every hit", "on its socket this", "END TURN, then goes."],
	"amp": ["AMP", "2 lanes: slices", "there do double", "this END TURN."],
	"extend": ["EXTEND", "3 lanes: slices", "there stay 1 turn", "longer."],
	"harden": ["HARDEN", "+1 HP on every", "slice this END TURN.", "Hits take it first."],
	"mirror": ["MIRROR", "Copies a slice to", "the opposite lane", "this END TURN."],
	"charge": ["CHARGE", "+1 energy now.", "", ""],
	"draw": ["DRAW", "Draw 2 cards now.", "", ""],
}
const KIND_TEXT := {"walker": "Walker", "tough": "Tough", "drifter": "Drifter"}

var cfg: ProtoHybridConfig
var state: ProtoHybridState
var seed: int = DEFAULT_SEED
var fight: String = ProtoHybridConfig.DEFAULT_FIGHT
## Fight 2's deck ("" = the fight's default).
var deck: String = ""
## The consistency move picked on screen ("" = the fight's own).
var consistency: String = ""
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
		elif s.begins_with("--deck="):
			deck = s.trim_prefix("--deck=")
			fight = "hard"
		elif s.begins_with("--consistency="):
			consistency = s.trim_prefix("--consistency=")
		elif s.begins_with("--seed="):
			seed = int(s.trim_prefix("--seed="))
		elif s.begins_with("--shots="):
			shots = s.trim_prefix("--shots=")
		elif s.begins_with("--play="):
			play_dir = s.trim_prefix("--play=")
	set_fight(fight, deck, consistency)
	start(seed)
	grab_focus()
	if play_dir != "":
		ProtoHybridPlay.run.call_deferred(self, play_dir)
	if shots != "":
		ProtoHybridShots.capture.call_deferred(self, shots)


## Picks fight `name` (an unknown name picks the default), deck `deck_name` and consistency move `cons` ("" = the
## fight's own) and loads its config. Call start() after it.
func set_fight(name: String, deck_name: String = "", cons: String = "") -> void:
	fight = name if ProtoHybridConfig.FIGHTS.has(name) else ProtoHybridConfig.DEFAULT_FIGHT
	consistency = cons
	cfg = ProtoHybridConfig.load_fight(fight, deck_name, cons)
	deck = deck_name if cfg.decks.has(deck_name) else cfg.default_deck


## The fight after the current one (the Fight button's target).
func next_fight() -> String:
	var order := ProtoHybridConfig.FIGHT_ORDER
	return order[(order.find(fight) + 1) % order.size()]


## The deck after the current one (the Deck button's target; on fight 1 it is fight 2's first deck).
func next_deck() -> String:
	var hard_cfg := ProtoHybridConfig.load_fight("hard")
	var order := hard_cfg.deck_order
	if order.is_empty():
		return ""
	if fight != "hard":
		return order[0]
	return order[(order.find(deck) + 1) % order.size()]


## The consistency move after the current one (the hand-move toggle: swap <-> keep).
func next_consistency() -> String:
	return "keep" if cfg.consistency == "swap" else "swap"


## Starts the fight of `seed_value` (Restart = the same seed again).
func start(seed_value: int) -> void:
	seed = seed_value
	state = ProtoHybridRules.fight_from_seed(cfg, seed)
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
## {do: "play", hand, target} / {do: "rotate", dir} / {do: "cons", hand} (swap it or toggle its keep mark) /
## {do: "end"} / {do: "undo"} / {do: "restart"} / {do: "new_seed"} / {do: "fight"} / {do: "deck"} /
## {do: "consistency"} (the hand-move toggle; restarts the seed).
func act(a: Dictionary) -> String:
	var why := ""
	match String(a.get("do", "")):
		"select":
			var i := int(a.hand)
			if i == selected:
				selected = -1
			elif i >= 0 and i < state.hand.size():
				# A card you can't afford can still be picked to swap or keep it.
				why = ProtoHybridRules.why_not(state, cfg, i)
				if why == "" or ProtoHybridRules.why_not_consistency(state, cfg, i) == "":
					selected = i
					why = ""
			else:
				why = "No such card"
		"cancel":
			selected = -1
			_drag = {}
		"play":
			why = ProtoHybridRules.play(state, cfg, int(a.hand), int(a.target))
			if why == "":
				selected = -1
		"rotate":
			why = ProtoHybridRules.rotate(state, cfg, int(a.dir))
		"cons":
			var i := int(a.get("hand", selected))
			why = ProtoHybridRules.apply_consistency(state, cfg, {"do": cfg.consistency, "hand_index": i})
			if why == "":
				selected = -1
		"end":
			if state.outcome != "":
				why = "The fight is over"
			else:
				var ev := ProtoHybridRules.end_turn(state, cfg)
				last_lost = int(ev.back().hp_lost)
				selected = -1
		"undo":
			if not ProtoHybridRules.undo(state):
				why = "Nothing to undo this turn"
			else:
				selected = -1
		"restart":
			start(seed)
		"new_seed":
			start(seed + 1)
		"fight":
			set_fight(String(a.get("name", next_fight())), deck if fight == "easy" else "", consistency)
			start(seed)
		"deck":
			set_fight("hard", String(a.get("name", next_deck())), consistency)
			start(seed)
		"consistency":
			set_fight(fight, deck, String(a.get("name", next_consistency())))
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
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			act({"do": "select", "hand": k.keycode - KEY_1})
		KEY_Q, KEY_UP:
			act({"do": "rotate", "dir": ProtoHybridRules.UP})
		KEY_E, KEY_DOWN:
			act({"do": "rotate", "dir": ProtoHybridRules.DOWN})
		KEY_S:
			if selected >= 0:
				act({"do": "cons", "hand": selected})
			else:
				_note = "Pick a card first (1-5), then S"
				queue_redraw()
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
		var i := int(_drag.hand)
		if ProtoHybridRules.why_not(state, cfg, i) != "" and ProtoHybridRules.why_not_consistency(state, cfg, i) != "":
			_note = ProtoHybridRules.why_not(state, cfg, i)
			_drag = {}
			return
		selected = i


func _on_release(pos: Vector2) -> void:
	var d := _drag
	_drag = {}
	if d.is_empty():
		return
	if not d.moved:
		act({"do": "select", "hand": int(d.hand)})
		return
	if CONS_RECT.has_point(pos):
		act({"do": "cons", "hand": int(d.hand)})
		return
	var t := target_at(int(d.hand), pos)
	if t == NONE:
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
		"deck":
			act({"do": "deck"})
		"cons_toggle":
			act({"do": "consistency"})
		"cons":
			if selected >= 0:
				act({"do": "cons", "hand": selected})
			else:
				_note = "Pick a card, then click here (or drag it here)"
				queue_redraw()
		"rot_up":
			act({"do": "rotate", "dir": ProtoHybridRules.UP})
		"rot_down":
			act({"do": "rotate", "dir": ProtoHybridRules.DOWN})
		"board":
			if selected >= 0:
				var t := target_at(selected, _hover_pos)
				if t != NONE:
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


## The x of the dashed "next" column (right of the last column).
func next_x() -> float:
	return GRID_X + COL_W * cfg.columns + 10.0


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
func lane_at(pos: Vector2) -> int:
	if pos.x < WHEEL_X or pos.x >= next_x() + NEXT_W or pos.y < ROW_TOP or pos.y >= ROW_TOP + ROW_H * cfg.lanes:
		return -1
	return int((pos.y - ROW_TOP) / ROW_H)


## The target card `hand` would be played on with the pointer at `pos` (NONE = none, or not playable): a lane for a slice
## and for AMP / EXTEND / MIRROR (the lane its area starts at), -1 anywhere on the board for HARDEN / CHARGE / DRAW.
func target_at(hand: int, pos: Vector2) -> int:
	if hand < 0 or hand >= state.hand.size():
		return NONE
	if ProtoHybridRules.why_not(state, cfg, hand) != "":
		return NONE
	var kind := String(state.hand[hand])
	var l := lane_at(pos)
	if l < 0:
		return NONE
	var ts := ProtoHybridRules.targets_for(cfg, kind)
	if ts == [-1]:
		return -1
	return l if ts.has(l) else NONE


## What is under `pos`: {kind: "card", hand} / "end" / "undo" / "restart" / "new_seed" / "fight" / "deck" /
## "cons_toggle" / "cons" (the swap / keep spot) / "rot_up" / "rot_down" / "board" (with lane) / {} (nothing).
func hit(pos: Vector2) -> Dictionary:
	for i in state.hand.size():
		if card_rect(i).has_point(pos):
			return {"kind": "card", "hand": i}
	var rects := [[END_RECT, "end"], [UNDO_RECT, "undo"], [RESTART_RECT, "restart"], [NEWSEED_RECT, "new_seed"],
			[FIGHT_RECT, "fight"], [DECK_RECT, "deck"], [CONS_TOGGLE_RECT, "cons_toggle"], [ROT_UP_RECT, "rot_up"],
			[ROT_DOWN_RECT, "rot_down"]]
	if cfg.consistency != "none":
		rects.append([CONS_RECT, "cons"])
	for pair in rects:
		if (pair[0] as Rect2).has_point(pos):
			return {"kind": pair[1]}
	if lane_at(pos) >= 0:
		return {"kind": "board", "lane": lane_at(pos)}
	return {}


## The card being aimed (picked or dragged; -1 = none).
func _active_card() -> int:
	if not _drag.is_empty() and bool(_drag.moved):
		return int(_drag.hand)
	return selected


## The board the screen shows now: the state as it stands, or, while a card is aimed at a legal target or the pointer
## is on a rotate button, the state as it would stand after that action ({state, what: "" | "card" | "rot", target}).
func shown() -> Dictionary:
	var c := _active_card()
	if c >= 0:
		var t := target_at(c, _hover_pos)
		if t != NONE:
			var s := state.copy(false)
			if ProtoHybridRules.play(s, cfg, c, t) == "":
				return {"state": s, "what": "card", "target": t, "kind": String(state.hand[c])}
	for pair in [[ROT_UP_RECT, ProtoHybridRules.UP], [ROT_DOWN_RECT, ProtoHybridRules.DOWN]]:
		if (pair[0] as Rect2).has_point(_hover_pos):
			var s := state.copy(false)
			if ProtoHybridRules.rotate(s, cfg, int(pair[1])) == "":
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
	var s: ProtoHybridState = sh.state
	var ev := ProtoHybridRules.preview(s, cfg)
	var fxs := ProtoHybridRules.buff_effects(s, cfg)
	_draw_rows(sh, s)
	_draw_wheel(s, ev, fxs)
	_draw_incoming(s)
	_draw_enemies(s, ev)
	_draw_shots(s, ev)
	_draw_pushes(s, ev)
	_draw_hits(s, ev)
	_draw_hand()
	_draw_panel(s, ev)


## The color of buff `kind`.
static func buff_color(kind: String) -> Color:
	return {"amp": C_AMP, "extend": C_EXTEND, "harden": C_HARDEN, "mirror": C_MIRROR}.get(kind, C_SEL)


func _draw_rows(sh: Dictionary, s: ProtoHybridState) -> void:
	var nx := next_x()
	for l in cfg.lanes:
		var y := row_y(l)
		draw_rect(Rect2(WHEEL_X, y, nx + NEXT_W - WHEEL_X, ROW_H), C_ROW_A if l % 2 == 0 else C_ROW_B)
		# The lane's own number, fixed (the wheel's socket numbers turn with it).
		_num(Vector2(GRID_X - 12, y + 12), str(l), 12, C_DIM, 20)
	for c in range(cfg.columns + 1):
		var x := GRID_X + c * COL_W
		draw_line(Vector2(x, ROW_TOP), Vector2(x, ROW_TOP + ROW_H * cfg.lanes), C_LINE, 1.0)
	for c in range(1, cfg.columns + 1):
		_num(Vector2(GRID_X + (c - 0.5) * COL_W, ROW_TOP - 14), str(c), 14, C_DIM)
	var nr := Rect2(nx, ROW_TOP, NEXT_W, ROW_H * cfg.lanes)
	_dashed_rect(nr, C_DIM, 1.5)
	_text(Vector2(nx, ROW_TOP - 8), "next", 14, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, NEXT_W)
	# This turn's buffs: a colored band on each lane they cover, just right of the wheel (one band per buff).
	var bands: Dictionary = {}
	for b in s.buffs:
		for l in ProtoHybridRules.buff_lanes(cfg, b):
			var k := int(bands.get(l, 0))
			bands[l] = k + 1
			draw_rect(Rect2(WHEEL_X + WHEEL_W + 2 + k * 7, row_y(l) + 4, 5, ROW_H - 8), buff_color(String(b.kind)))
		if String(b.kind) == "mirror":
			var a := socket_rect(int(b.lane)).get_center()
			var m := socket_rect(ProtoHybridRules.mirror_lane(cfg, int(b.lane))).get_center()
			draw_dashed_line(a + Vector2(-40, 0), m + Vector2(-40, 0), C_MIRROR, 2.5, 6.0)
			_arrow(m + Vector2(-40, (a.y - m.y) * 0.05), m + Vector2(-34, 0), C_MIRROR, 2.5)
	# The aimed card's target: its lane or its area outlined.
	if String(sh.what) == "card":
		var kind := String(sh.kind)
		var lanes: Array = [int(sh.target)]
		if cfg.is_buff(kind):
			lanes = ProtoHybridRules.buff_lanes(cfg, {"kind": kind, "lane": int(sh.target)})
		for l in lanes:
			draw_rect(Rect2(WHEEL_X, row_y(l), nx + NEXT_W - WHEEL_X, ROW_H), buff_color(kind) if cfg.is_buff(kind)
					else C_SEL, false, 2.0)


func _draw_wheel(s: ProtoHybridState, ev: Array, fxs: Array) -> void:
	var rim := Rect2(WHEEL_X, ROW_TOP - 6, WHEEL_W, ROW_H * cfg.lanes + 12)
	draw_rect(rim, C_WHEEL)
	draw_rect(rim, C_LINE, false, 2.0)
	var mid_x := WHEEL_X + WHEEL_W * 0.5
	for y in [ROW_TOP - 6.0, ROW_TOP + ROW_H * cfg.lanes + 6.0]:
		draw_arc(Vector2(mid_x, y), 16.0, 0.0, TAU, 24, C_DIM, 2.0)
	var after := _sockets_after(s, ev)
	var gone := _expiring(ev)
	for l in cfg.lanes:
		var r := socket_rect(l)
		var k: Dictionary = s.sockets[l]
		var fx: Dictionary = fxs[l]
		var kind := String(k.kind)
		if int(fx.mirror_from) >= 0:
			# A MIRROR copy stands here this END TURN (faint).
			_slice_art(String(fx.kind), r, 0.45)
		elif kind == "":
			draw_rect(r, C_EMPTY)
			_dashed_rect(r, C_DIM, 1.5)
		else:
			_slice_art(kind, r, 1.0)
			# HP dots as they stand after this END TURN (hollow = lost by this END TURN's hit); an infinity for a DECOY.
			if kind == "decoy":
				_infinity(Vector2(r.position.x + 22, r.end.y - 10), Color.WHITE)
			else:
				var left: int = int(after[l])
				for i in int(k.hp):
					var p := Vector2(r.position.x + 10 + i * 11, r.end.y - 8)
					if i < left:
						draw_circle(p, PIP_R, Color.WHITE)
					else:
						draw_arc(p, PIP_R, 0.0, TAU, 12, Color.WHITE, 1.5)
				# This END TURN's buff HP: dots in the buff's color after the slice's own.
				var bonus := int(fx.bonus) if not ProtoHybridConfig.SHOOTERS.has(kind) else int(fx.hardens) * cfg.harden_hp
				for i in bonus:
					var p := Vector2(r.position.x + 10 + (int(k.hp) + i) * 11, r.end.y - 8)
					draw_circle(p, PIP_R - 0.5, C_AMP if int(fx.amps) > 0 else C_HARDEN)
			# Lifetime: one yellow square per END TURN it still works (after EXTEND); the expiry mark on its last one.
			var life := int(k.life) + int(fx.extend)
			for i in life:
				draw_rect(Rect2(r.end.x - 10 - i * 9, r.end.y - 13, 7, 7), C_LIFE if i < int(k.life) else
						C_LIFE.lightened(0.5))
			if gone.has(l):
				_dashed_rect(r.grow(2), C_LIFE, 2.0)
			if int(fx.amps) > 0 and ProtoHybridConfig.SHOOTERS.has(kind):
				_num(Vector2(r.end.x - 12, r.position.y + 22), "x%d" % int(fx.amp), 12, C_AMP, 24)
		_num(Vector2(r.end.x - 8, r.position.y + 8), str(int(k.wid)), 10, C_DIM, 16)
	# Rotate buttons: up and down chevrons, with the energy the next step costs (words: "free" / "1 energy").
	for pair in [[ROT_UP_RECT, ProtoHybridRules.UP], [ROT_DOWN_RECT, ProtoHybridRules.DOWN]]:
		var br: Rect2 = pair[0]
		var dir: int = pair[1]
		var ok := ProtoHybridRules.why_not_rotate(state, cfg, dir) == ""
		var hov := br.has_point(_hover_pos)
		draw_rect(br, C_CARD.lightened(0.15) if hov and ok else C_CARD)
		draw_rect(br, C_SEL if ok else C_LINE, false, 2.0)
		var c := br.get_center() + Vector2(0, -10 * dir)
		var tip := c + Vector2(0, -16 * (-dir))
		var col := C_SEL if ok else C_DIM
		draw_colored_polygon(PackedVector2Array([tip, c + Vector2(-16, 12 * (-dir)), c + Vector2(16, 12 * (-dir))]),
				col)
		var cost := ProtoHybridRules.step_cost(state, cfg, dir)
		var lp := c + Vector2(0, 34 * dir)
		if cost > 0:
			draw_circle(lp, 10, C_ENERGY)
			_num(lp, str(cost), 13, C_BG, 20)
		elif cost == 0:
			_text(lp + Vector2(-29, 5), "free", 13, C_SEL, HORIZONTAL_ALIGNMENT_CENTER, 58)
		else:
			_text(lp + Vector2(-29, 5), "+%d" % -cost, 13, C_ENERGY, HORIZONTAL_ALIGNMENT_CENTER, 58)
		_text(Vector2(br.position.x, br.position.y - 4), "Q" if dir < 0 else "E", 12, C_DIM,
				HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
	if state.rot != 0:
		_num(Vector2(35, 452), ("+%d" % state.rot) if state.rot > 0 else str(state.rot), 16, C_SEL)


## HP each socket's slice keeps after this END TURN's hits (index = lane; its own HP, the buff HP taken first).
func _sockets_after(s: ProtoHybridState, ev: Array) -> Array:
	var out: Array = []
	for k in s.sockets:
		out.append(int(k.hp))
	var fxs := ProtoHybridRules.buff_effects(s, cfg)
	var bonus: Array = []
	for fx in fxs:
		bonus.append(int(fx.bonus))
	for e in ev:
		if String(e.type) == "hit" and String(e.kind) != "" and not bool(e.absorbed):
			var l := int(e.lane)
			var take := int(e.damage)
			var from_bonus := mini(take, int(bonus[l]))
			bonus[l] = int(bonus[l]) - from_bonus
			out[l] = maxi(int(out[l]) - (take - from_bonus), 0)
	return out


## Lanes whose slice goes at this END TURN (lifetime run out, a DECOY, a copy): lane -> true.
func _expiring(ev: Array) -> Dictionary:
	var out: Dictionary = {}
	for e in ev:
		if String(e.type) == "expire":
			out[int(e.lane)] = true
	return out


## The color of slice `kind`.
static func slice_color(kind: String) -> Color:
	return {"gun": C_GUN, "shield": C_SHIELD, "sweep": C_SWEEP, "repel": C_REPEL, "decoy": C_DECOY}.get(kind, C_DIM)


func _slice_art(kind: String, r: Rect2, alpha: float, label: bool = true) -> void:
	var c := r.get_center() + Vector2(-4, -4)
	var col := slice_color(kind)
	col.a = alpha
	match kind:
		"gun":
			draw_rect(Rect2(c - Vector2(18, 16), Vector2(32, 32)), col)
			draw_rect(Rect2(c + Vector2(12, -5), Vector2(20, 10)), col.lightened(0.2))
		"shield":
			var pts := PackedVector2Array([c + Vector2(-20, -24), c + Vector2(16, -24), c + Vector2(24, 0),
					c + Vector2(16, 24), c + Vector2(-20, 24)])
			draw_colored_polygon(pts, col)
		"sweep":
			draw_rect(Rect2(c - Vector2(16, 14), Vector2(32, 28)), col)
			draw_rect(Rect2(c + Vector2(-5, -28), Vector2(10, 14)), col.lightened(0.2))
			draw_rect(Rect2(c + Vector2(-5, 14), Vector2(10, 14)), col.lightened(0.2))
		"repel":
			draw_circle(c, 20, col)
			_arrow(c + Vector2(-6, 0), c + Vector2(30, 0), Color(0.1, 0.05, 0.2, alpha), 4.0)
		"decoy":
			var pts := PackedVector2Array([c + Vector2(0, -24), c + Vector2(22, 0), c + Vector2(0, 24),
					c + Vector2(-22, 0)])
			draw_colored_polygon(pts, col)
	if not label:
		return
	var tc := Color(0, 0, 0, 0.85 * alpha)
	_text(Vector2(r.position.x + 2, r.position.y + 12), kind.to_upper(), 10, tc)


func _infinity(c: Vector2, col: Color) -> void:
	draw_arc(c + Vector2(-5, 0), 5, 0.0, TAU, 14, col, 2.0)
	draw_arc(c + Vector2(5, 0), 5, 0.0, TAU, 14, col, 2.0)


func _enemy_color(kind: String) -> Color:
	return {"tough": C_TOUGH, "drifter": C_DRIFTER}.get(kind, C_WALKER)


## Where enemy `e` is drawn on `s` (several in one cell share it side by side, the first by id on the left).
func enemy_pos(s: ProtoHybridState, e: Dictionary) -> Vector2:
	var same: Array = s.enemies.filter(func(x): return int(x.lane) == int(e.lane) and int(x.col) == int(e.col))
	var k := same.find(e)
	var c := cell_center(int(e.lane), int(e.col))
	if same.size() > 1:
		c.x += (k - (same.size() - 1) * 0.5) * (ENEMY_R * 1.9)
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


func _draw_enemies(s: ProtoHybridState, ev: Array) -> void:
	var dmg: Dictionary = {}
	var kills: Dictionary = {}
	var shot: Dictionary = {}
	var hitters: Dictionary = {}
	var nxt: Dictionary = {}
	for e in ev:
		match String(e.type):
			"fire":
				dmg[int(e.enemy)] = int(dmg.get(int(e.enemy), 0)) + int(e.damage)
				shot[int(e.enemy)] = true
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
			_arrow(from + Vector2(-ENEMY_R, 0), from + Vector2(-COL_W * 0.6, ROW_H * 0.5 * signf(float(int(st.from_lane)
					- int(st.to_lane)))), C_GHOST, 2.0)
		elif to.distance_to(from) > ENEMY_R * 1.8:
			_arrow(from + (to - from).normalized() * ENEMY_R, to + (from - to).normalized() * (ENEMY_R * 0.7), C_GHOST,
					2.0)
		_enemy_shape(String(e.kind), to, ENEMY_R * 0.7, C_GHOST, false)
	for e in s.enemies:
		var p := enemy_pos(s, e)
		var col := _enemy_color(String(e.kind))
		var dead := kills.has(int(e.id))
		var spent := hitters.has(int(e.id))
		if dead or spent:
			col = col.darkened(0.45)
		# The enemy a shot aims at wears a yellow ring (so of two stacked enemies the target is plain to see).
		if shot.has(int(e.id)):
			draw_arc(p, ENEMY_R + 5, 0.0, TAU, 28, C_SHOT, 2.5)
		_enemy_shape(String(e.kind), p, ENEMY_R, col, true)
		if String(e.kind) == "tough":
			_enemy_shape("tough", p, ENEMY_R + 3, C_BLOCK, false)
		if String(e.kind) == "drifter":
			_arrow(p + Vector2(0, ENEMY_R - 6), p + Vector2(0, ENEMY_R + 12), C_DRIFTER.lightened(0.4), 2.5)
		_num(p, ProtoHybridRules.enemy_label(int(e.id)), 16, Color.WHITE, 30)
		var hp := int(e.hp)
		var left := maxi(hp - int(dmg.get(int(e.id), 0)), 0)
		for i in hp:
			var q := p + Vector2((i - (hp - 1) * 0.5) * 10, -ENEMY_R - 9)
			if i < left:
				draw_circle(q, PIP_R, Color.WHITE)
			else:
				draw_arc(q, PIP_R, 0.0, TAU, 12, Color.WHITE, 1.5)
		if dead:
			draw_line(p + Vector2(-14, -14), p + Vector2(14, 14), C_SHOT, 4.0)
			draw_line(p + Vector2(14, -14), p + Vector2(-14, 14), C_SHOT, 4.0)


func _draw_shots(s: ProtoHybridState, ev: Array) -> void:
	var per_target: Dictionary = {}
	for e in ev:
		if String(e.type) != "fire":
			continue
		var target := s.enemy(int(e.enemy))
		if target.is_empty():
			continue
		var k := int(per_target.get(int(e.enemy), 0))
		per_target[int(e.enemy)] = k + 1
		var sr := socket_rect(int(e.lane))
		var from := sr.get_center() + Vector2(34, 0)
		if int(e.at_lane) != int(e.lane):
			# A SWEEP's shot leaves from the socket's top or bottom edge.
			from = Vector2(sr.end.x, sr.position.y + 6 if _lane_above(int(e.lane), int(e.at_lane)) else sr.end.y - 6)
		var to := enemy_pos(s, target) - Vector2(ENEMY_R + 4, 0)
		if int(e.at_lane) != int(e.lane) and absi(int(e.at_lane) - int(e.lane)) > 1:
			# A SWEEP shot across the wrap: drawn to the board's edge, then from the other edge.
			to = enemy_pos(s, target) - Vector2(ENEMY_R + 4, 0)
			from = Vector2(sr.end.x, row_y(int(e.at_lane)) + (ROW_H if int(e.at_lane) == 0 else 0.0))
		draw_line(from, to, C_SHOT, 3.0)
		var m := from.lerp(to, 0.5) + Vector2(0, -12 + 18 * k)
		draw_circle(m, 10, C_SHOT)
		_num(m, str(int(e.damage)), 13, C_BG, 20)


func _lane_above(lane: int, at: int) -> bool:
	return posmod(at - lane, cfg.lanes) == cfg.lanes - 1


func _draw_pushes(s: ProtoHybridState, ev: Array) -> void:
	for e in ev:
		if String(e.type) != "push":
			continue
		var en := s.enemy(int(e.enemy))
		if en.is_empty():
			continue
		var p := enemy_pos(s, en)
		_arrow(p + Vector2(ENEMY_R, 6), p + Vector2(ENEMY_R + 30, 6), C_REPEL.lightened(0.3), 4.0)


func _draw_hits(s: ProtoHybridState, ev: Array) -> void:
	# Several hits on one lane: each box one step lower, so none hides another.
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
		var m := from.lerp(to, 0.45) + Vector2(0, 16 - 24 * k)
		var box := Rect2(m - Vector2(18, 11), Vector2(36, 22))
		draw_rect(box, col)
		if bool(e.absorbed):
			_infinity(m, C_BG)
		else:
			_num(m, "-%d" % (int(e.cost) if empty else int(e.damage)), 15, C_BG if not empty else Color.WHITE, 36)
		if bool(e.destroyed):
			var c := r.get_center()
			draw_line(c + Vector2(-22, -22), c + Vector2(22, 22), C_HIT, 5.0)
			draw_line(c + Vector2(22, -22), c + Vector2(-22, 22), C_HIT, 5.0)


func _draw_incoming(s: ProtoHybridState) -> void:
	var nx := next_x()
	for d in ProtoHybridRules.incoming(s):
		var c := Vector2(nx + NEXT_W * 0.5, row_y(int(d.lane)) + ROW_H * 0.5)
		_enemy_shape(String(d.kind), c, ENEMY_R * 0.75, _enemy_color(String(d.kind)).darkened(0.1), true)
		_arrow(c + Vector2(-ENEMY_R, 0), c + Vector2(-NEXT_W * 0.5 - 18, 0), C_GHOST, 2.0)


func _draw_hand() -> void:
	for i in state.hand.size():
		var r := card_rect(i)
		var kind := String(state.hand[i])
		var ok := ProtoHybridRules.why_not(state, cfg, i) == ""
		draw_rect(r, C_CARD if ok else C_CARD.darkened(0.4))
		var col := buff_color(kind) if cfg.is_buff(kind) else slice_color(kind)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), col)
		draw_rect(r, C_SEL if i == _active_card() else C_LINE, false, 3.0 if i == _active_card() else 1.5)
		var art := Rect2(r.position + Vector2(36, 30), Vector2(58, 54))
		if cfg.is_buff(kind):
			var c := art.get_center()
			match kind:
				"amp":
					_num(c, "x%d" % cfg.amp_mult, 28, C_AMP, 60)
				"extend":
					for j in 3:
						draw_rect(Rect2(c + Vector2(-16 + j * 12, -6), Vector2(9, 9)), C_EXTEND)
				"harden":
					draw_arc(c, 20, 0.0, TAU, 24, C_HARDEN, 4.0)
				"mirror":
					draw_dashed_line(c + Vector2(-20, -16), c + Vector2(-20, 16), C_MIRROR, 3.0, 5.0)
					_arrow(c + Vector2(-14, 0), c + Vector2(20, 0), C_MIRROR, 3.0)
				"charge":
					draw_circle(c, 16, C_ENERGY)
					_num(c, "+%d" % cfg.charge_energy, 15, C_BG, 30)
				"draw":
					draw_rect(Rect2(c - Vector2(14, 18), Vector2(22, 30)), C_TEXT)
					draw_rect(Rect2(c - Vector2(6, 12), Vector2(22, 30)), C_TEXT.darkened(0.3))
		else:
			_slice_art(kind, art, 1.0, false)
			if kind == "decoy":
				_infinity(Vector2(art.position.x + 8, art.end.y + 6), Color.WHITE)
			else:
				for h in cfg.hp_of(kind):
					draw_circle(Vector2(art.position.x + 6 + h * 11, art.end.y + 6), PIP_R, Color.WHITE)
			var life := 1 if kind == "decoy" else cfg.slice_life
			for j in life:
				draw_rect(Rect2(art.end.x - 6 - j * 9, art.end.y + 2, 7, 7), C_LIFE)
		draw_circle(r.position + Vector2(16, 20), 12, C_ENERGY)
		_num(r.position + Vector2(16, 20), str(cfg.cost_of(kind)), 15, C_BG, 24)
		_num(r.position + Vector2(r.size.x - 12, 18), str(i + 1), 12, C_DIM, 20)
		var w := card_words(kind)
		_text(r.position + Vector2(32, 26), String(w[0]), 14, C_TEXT)
		for li in range(1, 4):
			_text(r.position + Vector2(5, 102 + (li - 1) * 12), String(w[li]), 10, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT,
					r.size.x - 6)
		if state.keep.has(kind) and ProtoHybridRules.kept_cards(state).has(kind) and state.hand.find(kind) == i:
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 18), Vector2(r.size.x, 18)), C_SEL)
			_text(r.position + Vector2(0, r.size.y - 4), "STAYS NEXT TURN", 11, C_BG, HORIZONTAL_ALIGNMENT_CENTER,
					r.size.x)
	var piles := "deck %d | discard %d" % [state.draw_pile.size(), state.discard.size()]
	_text(Vector2(CARD_LEFT, CARD_TOP - 8), piles, 12, C_DIM)


func _draw_panel(s: ProtoHybridState, ev: Array) -> void:
	var fight_name := "Fight 1 (easy)" if fight == "easy" else "Fight 2 (hard)"
	var deck_name := ("Deck: %s, %d HP" % [deck, cfg.start_hp]) if fight == "hard" and deck != "" else "Deck: fight 2"
	var cons_name := "Hand move: %s" % cfg.consistency
	for pair in [[UNDO_RECT, "Undo (Z)"], [RESTART_RECT, "Restart (R)"], [NEWSEED_RECT, "New seed"],
			[FIGHT_RECT, fight_name], [DECK_RECT, deck_name], [CONS_TOGGLE_RECT, cons_name]]:
		var r: Rect2 = pair[0]
		draw_rect(r, C_CARD)
		draw_rect(r, C_LINE, false, 1.5)
		_text(r.position + Vector2(0, 24), String(pair[1]), 14, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_text(Vector2(1100, 280), "seed %d   turn %d" % [seed, state.turn], 14, C_DIM)
	draw_rect(Rect2(1100, 290, 164, 22), C_EMPTY)
	draw_rect(Rect2(1100, 290, 164.0 * clampf(float(state.hp) / cfg.start_hp, 0.0, 1.0), 22), C_HIT.darkened(0.2))
	_num(Vector2(1182, 301), "%d/%d" % [state.hp, cfg.start_hp], 15, Color.WHITE, 120)
	for i in cfg.energy_per_turn:
		var p := Vector2(1110 + i * 24, 332)
		if i < state.energy:
			draw_circle(p, 9, C_ENERGY)
		else:
			draw_arc(p, 9, 0.0, TAU, 16, C_ENERGY, 1.5)
	_num(Vector2(1250, 332), str(state.energy), 18, C_ENERGY, 30)
	_text(Vector2(1180, 338), "energy", 12, C_DIM)
	var lost := int(ev.back().hp_lost)
	_text(Vector2(1100, 392), "HP lost this END TURN", 13, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, 164)
	_num(LOST_POS, "-%d" % lost if lost > 0 else "0", 64, C_HIT if lost > 0 else C_TEXT, 164)
	if last_lost >= 0:
		_text(Vector2(1100, 512), "last END TURN: -%d" % last_lost, 13, C_DIM, HORIZONTAL_ALIGNMENT_CENTER, 164)
	# The swap / keep spot above END TURN: the dot is filled while the move is open.
	if cfg.consistency != "none":
		var open := cfg.consistency == "keep" or state.swaps < cfg.swaps_per_turn
		var hov := CONS_RECT.has_point(_hover_pos) and _active_card() >= 0
		draw_rect(CONS_RECT, C_CARD.lightened(0.15) if hov else C_CARD)
		draw_rect(CONS_RECT, C_SEL if open else C_LINE, false, 2.0)
		var c := CONS_RECT.position + Vector2(26, 28)
		draw_arc(c, 13, 0.3, PI - 0.3, 10, C_SEL if open else C_DIM, 3.0)
		draw_arc(c, 13, PI + 0.3, TAU - 0.3, 10, C_SEL if open else C_DIM, 3.0)
		if open:
			draw_circle(c, 5, C_SEL)
		else:
			draw_arc(c, 5, 0.0, TAU, 10, C_DIM, 1.5)
		var words := "SWAP (S)" if cfg.consistency == "swap" else "KEEP 1 (S)"
		_text(CONS_RECT.position + Vector2(44, 24), words, 15, C_TEXT)
		_text(CONS_RECT.position + Vector2(44, 42), "free, once a turn" if cfg.consistency == "swap" else
				"stays in hand", 11, C_DIM)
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
	_draw_tip(s)


## The hover name of what is under the pointer: an enemy, a socket, a rotate button, a card.
func _draw_tip(s: ProtoHybridState) -> void:
	var h := hit(_hover_pos)
	var tip := ""
	match String(h.get("kind", "")):
		"board":
			for e in s.enemies:
				if enemy_pos(s, e).distance_to(_hover_pos) < ENEMY_R:
					var t := cfg.enemy_type(String(e.kind))
					tip = "%s %s: %d HP, hits for %d%s" % [KIND_TEXT.get(String(e.kind), "Enemy"),
							ProtoHybridRules.enemy_label(int(e.id)), int(e.hp), int(t.hit),
							", moves 1 lane down each step" if int(t.get("drift", 0)) != 0 else ""]
			if socket_rect(int(h.lane)).has_point(_hover_pos):
				var k: Dictionary = s.sockets[int(h.lane)]
				tip = "Socket %d (lane %d): %s" % [int(k.wid), int(h.lane), "empty" if String(k.kind) == "" else
						"%s %d HP, works %d more END TURN%s" % [String(k.kind).to_upper(), int(k.hp), int(k.life),
						"" if int(k.life) == 1 else "s"]]
		"rot_up", "rot_down":
			var dir := ProtoHybridRules.UP if String(h.kind) == "rot_up" else ProtoHybridRules.DOWN
			var cost := ProtoHybridRules.step_cost(state, cfg, dir)
			tip = "Turn the wheel one step %s: every slice moves one lane (%s)" % ["up" if dir < 0 else "down",
					"free" if cost == 0 else ("costs %d energy" % cost if cost > 0 else "gives back %d energy" % -cost)]
		"card":
			var why := ProtoHybridRules.why_not(state, cfg, int(h.hand))
			tip = why if why != "" else "Pick it, then a lane (or drag it there)"
		"cons":
			tip = ("Drop a card here: discard it, draw the next" if cfg.consistency == "swap" else
					"Drop a card here: it stays in hand for next turn")
	if tip != "":
		_text(Vector2(GRID_X, CARD_TOP - 8), tip, 13, C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, next_x() + NEXT_W - GRID_X)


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
