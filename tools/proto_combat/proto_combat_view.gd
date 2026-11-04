class_name ProtoCombatView
extends Control
## Combat prototype P1 screen (docs/design/proto/COMBAT_PROTO.md): one Control that draws the board with flat shapes and
## reads the pointer itself. Every input (mouse, keys, ProtoMoves) goes through `act`, the one path per action.
## Flags (after "--"): --seed=N, --no-words (hide every word; digits stay), --shots=DIR (capture the read-test set, quit).

signal acted(action: Dictionary)

const CONFIG := "res://tools/proto_combat/proto_config.tres"
const DEFAULT_SEED := 1

# Layout at 1280x720 (presentation only).
const CENTER := Vector2(640, 290)
const R_CORE := 30.0
const R_TOWER := 88.0
const R_INNER := 184.0
const R_OUTER := 250.0
## INNER drones stand nearer the tower than their ghosts (which stand at the ring's outer edge), so the two never meet.
const R_INNER_DRONE := 136.0
const R_GHOST := 168.0
const GHOST_R := 13.0
const ENEMY_R := 21.0
## Shots and landings run in two lanes either side of a sector's center line (deg), so both read on one INNER drone.
const LANE_DEG := 9.0
## Drones stacked in one sector spread this far apart (deg), but never more than STACK_MAX_DEG either side of the center
## line, so a drone is always drawn wholly inside its own sector (a sector is 60 deg wide).
const STACK_SPREAD_DEG := 13.0
const STACK_MAX_DEG := 18.0
const CHIP_R := 12.0
const CHIP_DEG := 21.0
const ARROW_BTN_OFFSET := 318.0
const ARROW_BTN_R := 36.0
const CARD_SIZE := Vector2(138, 146)
const CARD_GAP := 16.0
const CARD_TOP := 562.0
const END_RECT := Rect2(1092, 600, 168, 90)
const UNDO_RECT := Rect2(1092, 20, 168, 44)
const RESTART_RECT := Rect2(1092, 74, 168, 44)
const NEWSEED_RECT := Rect2(1092, 128, 168, 44)
## Pointer travel before a press on a card becomes a drag (px), and tower angle before a press becomes a turn (deg).
const DRAG_START_PX := 10.0
const TOWER_CLICK_DEG := 12.0

const C_BG := Color("101318")
const C_RING := Color("1b2230")
const C_RING_LINE := Color("2c3648")
const C_GUN := Color("f0a030")
const C_SHIELD := Color("3d8bff")
const C_BLANK := Color("3a3f4a")
const C_DRONE := Color("d94a6a")
const C_SHOT := Color("ffd54a")
const C_HIT := Color("ff4040")
const C_BLOCK := Color("9aa3b2")
const C_LIT := Color("50f0d0")
const C_TEXT := Color("e8ecf2")
const C_DIM := Color("6b7383")
const C_CARD := Color("232a38")

var cfg: ProtoConfig
var state: ProtoState
var seed: int = DEFAULT_SEED
var no_words: bool = false
## The selected hand index (-1 = none).
var selected: int = -1
## The END TURN preview (ProtoRules.preview of the board as it stands).
var preview: Array = []
## HP lost by the last END TURN (shown beside HP until the next card).
var last_lost: int = -1
var _hover_pos := Vector2(-1, -1)
## {kind: "tower", last_angle, net, stack: Array[int]} or {kind: "card", hand, start, moved} or {}.
var _drag: Dictionary = {}
var _note: String = ""
var _font: Font
## END TURN playback: {steps: [{phase, state, events}], t, end_state} while it plays, else {}. The live `state` is already
## the resolved one; the playback only draws the steps in between.
var _play: Dictionary = {}
## Tests set this to see the playback in a headless run (it is skipped there otherwise).
var playback_in_headless: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_font = ThemeDB.fallback_font
	cfg = load(CONFIG) as ProtoConfig
	var shots := ""
	var play_dir := ""
	var demo := ""
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s == "--no-words":
			no_words = true
		elif s.begins_with("--seed="):
			seed = int(s.trim_prefix("--seed="))
		elif s.begins_with("--shots="):
			shots = s.trim_prefix("--shots=")
		elif s.begins_with("--demo="):
			demo = s.trim_prefix("--demo=")
		elif s.begins_with("--play="):
			play_dir = s.trim_prefix("--play=")
	start(seed)
	grab_focus()
	if play_dir != "":
		ProtoPlay.run.call_deferred(self, play_dir)
	if shots != "":
		ProtoShots.capture.call_deferred(self, shots)
	if demo != "":
		ProtoShots.capture_demo.call_deferred(self, demo)


## Starts the fight of `seed_value` (Restart = the same seed again).
func start(seed_value: int) -> void:
	seed = seed_value
	state = ProtoRules.fight_from_seed(cfg, seed)
	selected = -1
	_drag = {}
	last_lost = -1
	_note = ""
	_refresh()


func _refresh() -> void:
	preview = ProtoRules.preview(state, cfg)
	if selected >= state.hand.size():
		selected = -1
	queue_redraw()


# ------------------------------------------------------------------------------------------------ the one input path
## Does one action and returns "" or why it did nothing. {do: "select", hand} / {do: "cancel"} /
## {do: "play", hand, target} / {do: "turn", dir} / {do: "end"} / {do: "undo"} / {do: "restart"} / {do: "new_seed"}.
func act(a: Dictionary) -> String:
	var why := ""
	match String(a.get("do", "")):
		"select":
			var i := int(a.hand)
			if i == selected:
				selected = -1
			else:
				why = ProtoRules.why_not(state, cfg, i)
				if why == "":
					selected = i
		"cancel":
			selected = -1
			_drag = {}
		"play":
			why = ProtoRules.play(state, cfg, int(a.hand), a.target)
			if why == "":
				selected = -1
				last_lost = -1
		"turn":
			why = ProtoRules.turn_tower(state, cfg, int(a.dir))
			if why == "":
				last_lost = -1
		"end":
			if state.outcome != "":
				why = "The fight is over"
			else:
				var before := state.copy(false)
				var phases: Array = []
				var ev := ProtoRules.end_turn(state, cfg, phases)
				last_lost = int(ev.back().hp_lost)
				selected = -1
				_start_playback(before, phases, ev)
		"skip":
			_play = {}
			set_process(false)
		"undo":
			if not ProtoRules.undo(state):
				why = "Nothing to undo this turn"
			else:
				selected = -1
		"restart":
			start(seed)
		"new_seed":
			start(seed + 1)
		_:
			why = "Unknown action"
	_note = why
	_refresh()
	acted.emit(a)
	return why


# ------------------------------------------------------------------------------------------------ pointer and keys
## True while END TURN plays back.
func playing() -> bool:
	return not _play.is_empty()


## Starts the END TURN playback (none in headless runs or with reduce effects: the board shows the end state at once).
func _start_playback(before: ProtoState, phases: Array, ev: Array) -> void:
	_play = {}
	if (DisplayServer.get_name() == "headless" and not playback_in_headless) or Settings.reduce_effects:
		return
	var steps: Array = []
	var shown := before
	for ph in phases:
		var kinds: Array = {"fire": ["fire"], "land": ["land"], "step": ["step", "wait"], "spawn": ["spawn"]}[ph.phase]
		steps.append({"phase": ph.phase, "state": shown, "events": ev.filter(func(e): return kinds.has(e.type))})
		shown = ph.state
	_play = {"steps": steps, "t": 0.0}
	set_process(true)


func _process(delta: float) -> void:
	if _play.is_empty():
		set_process(false)
		return
	_play.t = float(_play.t) + delta
	var total := 0.0
	for i in (_play.steps as Array).size():
		total += cfg.playback_seconds[mini(i, cfg.playback_seconds.size() - 1)]
	if float(_play.t) >= total:
		act({"do": "skip"})
	queue_redraw()


## The playback step showing now and how far into it (0..1): {step, k} ({} when not playing).
func _play_now() -> Dictionary:
	var t := float(_play.t)
	var steps: Array = _play.steps
	for i in steps.size():
		var d: float = cfg.playback_seconds[mini(i, cfg.playback_seconds.size() - 1)]
		if t < d or i == steps.size() - 1:
			return {"step": steps[i], "k": clampf(t / d, 0.0, 1.0)}
		t -= d
	return {}


func _gui_input(event: InputEvent) -> void:
	if playing():
		# Any press skips the playback to the resolved board.
		if event is InputEventMouseButton and event.pressed:
			act({"do": "skip"})
			accept_event()
		return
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
	if playing():
		act({"do": "skip"})
		get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			act({"do": "select", "hand": k.keycode - KEY_1})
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
	match String(h.get("kind", "")):
		"card":
			_drag = {"kind": "card", "hand": int(h.hand), "start": pos, "moved": false}
		"slice":
			_drag = {"kind": "tower", "last_angle": _angle_of(pos), "net": 0.0, "stack": [], "slice": int(h.slice)}
		_:
			_drag = {}
			_click(h)


func _on_motion(pos: Vector2) -> void:
	if _drag.is_empty():
		return
	if _drag.kind == "card":
		if not _drag.moved and pos.distance_to(_drag.start) >= DRAG_START_PX:
			_drag.moved = true
			if ProtoRules.why_not(state, cfg, int(_drag.hand)) != "":
				_note = ProtoRules.why_not(state, cfg, int(_drag.hand))
				_drag = {}
				return
			selected = int(_drag.hand)
		return
	# Tower drag: every 60 deg of travel (rounded) is one Turn card; travelling back takes it back.
	var a := _angle_of(pos)
	_drag.net = float(_drag.net) + rad_to_deg(wrapf(a - float(_drag.last_angle), -PI, PI))
	_drag.last_angle = a
	var step_deg := 360.0 / cfg.sectors
	var want := roundi(float(_drag.net) / step_deg)
	var stack: Array = _drag.stack
	for guard in cfg.sectors * 2:
		var dir := signi(want - _stack_net(stack))
		if dir == 0:
			break
		if not stack.is_empty() and int(stack.back()) == -dir:
			act({"do": "undo"})
			stack.pop_back()
		elif act({"do": "turn", "dir": dir}) == "":
			stack.append(dir)
		else:
			break


func _stack_net(stack: Array) -> int:
	var n := 0
	for d in stack:
		n += int(d)
	return n


func _on_release(pos: Vector2) -> void:
	var d := _drag
	_drag = {}
	if d.is_empty():
		return
	if d.kind == "card":
		if not d.moved:
			act({"do": "select", "hand": int(d.hand)})
			return
		var t := _target_at(int(d.hand), pos)
		if t.is_empty():
			act({"do": "cancel"})
		else:
			act({"do": "play", "hand": int(d.hand), "target": t})
		return
	# A tower press that did not turn is a click on its slice.
	if (d.stack as Array).is_empty() and absf(float(d.net)) < TOWER_CLICK_DEG:
		_click({"kind": "slice", "slice": int(d.slice)})
	queue_redraw()


## A click on hit `h` (not a card, not a tower drag).
func _click(h: Dictionary) -> void:
	match String(h.get("kind", "")):
		"turn_btn":
			act({"do": "turn", "dir": int(h.dir)})
		"end":
			act({"do": "end"})
		"undo":
			act({"do": "undo"})
		"restart":
			act({"do": "restart"})
		"new_seed":
			act({"do": "new_seed"})
		_:
			if selected >= 0:
				var t := _target_of_hit(selected, h)
				if not t.is_empty():
					act({"do": "play", "hand": selected, "target": t})
				elif h.is_empty():
					act({"do": "cancel"})


## The target card `hand` would take at `pos` ({} = none).
func _target_at(hand: int, pos: Vector2) -> Dictionary:
	return _target_of_hit(hand, hit(pos, hand))


func _target_of_hit(hand: int, h: Dictionary) -> Dictionary:
	if hand < 0 or hand >= state.hand.size():
		return {}
	var kind: String = state.hand[hand]
	var t: Dictionary = {}
	match String(h.get("kind", "")):
		"enemy":
			if kind == "zap":
				t = {"enemy": int(h.enemy)}
		"chip":
			if kind == "shove":
				t = {"enemy": int(h.enemy), "dir": int(h.dir)}
		"slice":
			if kind == "brace":
				t = {"slice": int(h.slice)}
		"turn_btn":
			if kind == "turn":
				t = {"dir": int(h.dir)}
	return t if ProtoRules.targets_for(state, cfg, kind).has(t) else {}


# ------------------------------------------------------------------------------------------------ geometry and hit tests
## Screen angle (radians) of sector `sector`'s center; sector 0 is at the top, numbers run clockwise.
static func sector_angle(sector: float, n: int) -> float:
	return -PI / 2.0 + TAU * sector / n


func _angle_of(pos: Vector2) -> float:
	return (pos - CENTER).angle()


## Where enemy `e` stands on screen (stacked drones in one sector spread apart).
func enemy_pos(e: Dictionary) -> Vector2:
	var same: Array = []
	for o in state.enemies:
		if int(o.ring) == int(e.ring) and int(o.sector) == int(e.sector):
			same.append(int(o.id))
	var k := same.find(int(e.id))
	return CENTER + Vector2.from_angle(sector_angle(int(e.sector), cfg.sectors) + _spread(same.size(), k, 2.0)) * _ring_r(int(e.ring))


## The angle (radians) the k-th of n things sharing a sector sits off its center line: evenly spread, within the sector.
func _spread(n: int, k: int, widen: float) -> float:
	if n < 2:
		return 0.0
	var step := minf(STACK_SPREAD_DEG * widen, 2.0 * STACK_MAX_DEG / (n - 1))
	return deg_to_rad(step) * (k - (n - 1) / 2.0)


func _ring_r(ring: int) -> float:
	return R_INNER_DRONE if ring == ProtoState.INNER else (R_INNER + R_OUTER) / 2.0


## Where the ghost of OUTER drone `id` stands after it steps in (the outer edge of INNER, preview), or Vector2.INF.
## Ghosts sharing a sector spread apart like drones.
func ghost_pos(id: int) -> Vector2:
	var to := -1
	var same: Array = []
	for ev in preview:
		if ev.type == "step" and int(ev.enemy) == id:
			to = int(ev.to)
	if to < 0:
		return Vector2.INF
	for ev in preview:
		if ev.type == "step" and int(ev.to) == to:
			same.append([-int(ev.step), int(ev.enemy)])
	# A drone stepping clockwise arrives from the counter-clockwise side: order by step so arrows never cross.
	same.sort()
	var k := same.map(func(x): return x[1]).find(id)
	return CENTER + Vector2.from_angle(sector_angle(to, cfg.sectors) + _spread(same.size(), k, 1.6)) * R_GHOST


func chip_pos(e: Dictionary, dir: int) -> Vector2:
	var base := enemy_pos(e)
	var a := (base - CENTER).angle() + deg_to_rad(CHIP_DEG) * dir
	return CENTER + Vector2.from_angle(a) * _ring_r(int(e.ring))


func card_rect(i: int) -> Rect2:
	var n := maxi(state.hand.size(), 1)
	var w := n * CARD_SIZE.x + (n - 1) * CARD_GAP
	return Rect2(Vector2(640 - w / 2.0 + i * (CARD_SIZE.x + CARD_GAP), CARD_TOP), CARD_SIZE)


func turn_btn_pos(dir: int) -> Vector2:
	return CENTER + Vector2(ARROW_BTN_OFFSET * dir, 0)


## What is under `pos`: {kind: card|turn_btn|end|undo|restart|new_seed|chip|enemy|ghost|slice|core, ...} or {}.
## `for_hand` >= 0 asks as if that card were selected (shove chips show).
func hit(pos: Vector2, for_hand: int = -2) -> Dictionary:
	var sel := selected if for_hand == -2 else for_hand
	if END_RECT.has_point(pos):
		return {"kind": "end"}
	if UNDO_RECT.has_point(pos):
		return {"kind": "undo"}
	if RESTART_RECT.has_point(pos):
		return {"kind": "restart"}
	if NEWSEED_RECT.has_point(pos):
		return {"kind": "new_seed"}
	for i in state.hand.size():
		if card_rect(i).has_point(pos):
			return {"kind": "card", "hand": i}
	for dir in [-1, 1]:
		if pos.distance_to(turn_btn_pos(dir)) <= ARROW_BTN_R:
			return {"kind": "turn_btn", "dir": dir}
	for i in ProtoRules.incoming(state).size():
		if pos.distance_to(incoming_pos(i)) <= 14:
			return {"kind": "incoming", "index": i}
	if sel >= 0 and sel < state.hand.size() and state.hand[sel] == "shove":
		for e in state.enemies:
			if ProtoRules.why_not_target(state, "shove", int(e.id)) != "":
				continue
			for dir in [-1, 1]:
				if pos.distance_to(chip_pos(e, dir)) <= CHIP_R + 3:
					return {"kind": "chip", "enemy": int(e.id), "dir": dir}
	for e in state.enemies:
		if pos.distance_to(enemy_pos(e)) <= ENEMY_R + 2:
			return {"kind": "enemy", "enemy": int(e.id)}
	for e in state.enemies:
		var g := ghost_pos(int(e.id))
		if g != Vector2.INF and pos.distance_to(g) <= GHOST_R + 2:
			return {"kind": "ghost", "enemy": int(e.id)}
	var r := pos.distance_to(CENTER)
	if r <= R_CORE:
		return {"kind": "core"}
	if r <= R_TOWER + 4:
		var sector := posmod(roundi((_angle_of(pos) + PI / 2.0) / (TAU / cfg.sectors)), cfg.sectors)
		return {"kind": "slice", "slice": ProtoRules.facing_slice(state, cfg, sector)}
	return {}


## Every lit target of the selected card (for drawing): [{kind, ...hit fields}].
func lit_targets() -> Array:
	var out: Array = []
	var hand := int(_drag.hand) if not _drag.is_empty() and _drag.kind == "card" and _drag.moved else selected
	if hand < 0 or hand >= state.hand.size():
		return out
	for t in ProtoRules.targets_for(state, cfg, state.hand[hand]):
		out.append(t)
	return out


# ------------------------------------------------------------------------------------------------ drawing
func _draw() -> void:
	var live_state := state
	var live_preview := preview
	var now: Dictionary = _play_now() if playing() else {}
	if not now.is_empty():
		# Playback: draw the board as it stood before this step, with only this step's arrows.
		state = now.step.state
		preview = (now.step.events as Array) + [{"type": "summary", "hp_lost": 0}]
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	_draw_rings()
	_draw_incoming()
	_draw_tower()
	_draw_preview_lines()
	_draw_enemies()
	_draw_preview_badges()
	_draw_shove_preview()
	_draw_zap_preview()
	if not now.is_empty():
		_draw_playback(now)
	else:
		_draw_core()
	_draw_turn_buttons()
	_draw_hud()
	_draw_cards()
	_draw_outcome()
	_draw_tooltip()
	state = live_state
	preview = live_preview


## The playback's extras: the step's HP number in the core, and new drones fading in on OUTER.
func _draw_playback(now: Dictionary) -> void:
	var lost := 0
	for ev in now.step.events:
		if ev.type == "land":
			lost += int(ev.cost)
	draw_circle(CENTER, R_CORE, Color("0b0d12"))
	if now.step.phase == "land":
		_num(("-%d" % lost) if lost > 0 else "0", CENTER + Vector2(0, 12), 30, C_HIT if lost > 0 else C_TEXT)
	if now.step.phase == "spawn":
		for ev in now.step.events:
			var p := CENTER + Vector2.from_angle(sector_angle(int(ev.sector), cfg.sectors)) * _ring_r(ProtoState.OUTER)
			draw_circle(p, ENEMY_R * float(now.k), Color(C_DRONE, float(now.k)))


## The next wave: one dim marker per incoming drone on the board's edge, in the sector it appears in at END TURN.
func _draw_incoming() -> void:
	for d in ProtoRules.incoming(state):
		var a := sector_angle(int(d.sector), cfg.sectors)
		var tip := CENTER + Vector2.from_angle(a) * (R_OUTER + 3)
		var dirv := Vector2.from_angle(a)
		var o := dirv.orthogonal()
		draw_colored_polygon(PackedVector2Array([tip, tip + dirv * 14 + o * 10, tip + dirv * 14 - o * 10]),
				Color(C_DRONE, 0.45))


## Where incoming drone `i` (of ProtoRules.incoming) is marked on screen.
func incoming_pos(i: int) -> Vector2:
	var d: Dictionary = ProtoRules.incoming(state)[i]
	return CENTER + Vector2.from_angle(sector_angle(int(d.sector), cfg.sectors)) * (R_OUTER + 10)


func _wedge(r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var seg := 16
	for i in seg + 1:
		pts.append(CENTER + Vector2.from_angle(lerpf(a0, a1, float(i) / seg)) * r1)
	for i in range(seg, -1, -1):
		pts.append(CENTER + Vector2.from_angle(lerpf(a0, a1, float(i) / seg)) * r0)
	draw_colored_polygon(pts, col)


func _half() -> float:
	return PI / cfg.sectors


func _draw_rings() -> void:
	draw_circle(CENTER, R_OUTER, C_RING)
	draw_arc(CENTER, R_OUTER, 0, TAU, 96, C_RING_LINE, 2.0)
	draw_arc(CENTER, R_INNER, 0, TAU, 96, C_RING_LINE, 2.0)
	for i in cfg.sectors:
		var a := sector_angle(i, cfg.sectors) - _half()
		draw_line(CENTER + Vector2.from_angle(a) * R_TOWER, CENTER + Vector2.from_angle(a) * R_OUTER, C_RING_LINE, 2.0)
	for i in cfg.sectors:
		var dp := CENTER + Vector2.from_angle(sector_angle(i, cfg.sectors)) * (R_TOWER + 12)
		_num(str(i), dp + Vector2(0, 5), 12, C_DIM)
	_word("INNER", CENTER + Vector2.from_angle(-PI / 3.0) * (R_INNER - 12), 12, C_DIM)
	_word("OUTER", CENTER + Vector2.from_angle(-PI / 3.0) * (R_OUTER - 12), 12, C_DIM)


func _slice_color(slice: int) -> Color:
	match cfg.tower_layout[slice]:
		ProtoRules.GUN:
			return C_GUN
		ProtoRules.SHIELD:
			return C_SHIELD
	return C_BLANK


func _draw_tower() -> void:
	var lit := lit_targets()
	for slice in cfg.sectors:
		var sector := ProtoRules.slice_sector(state, cfg, slice)
		var mid := sector_angle(sector, cfg.sectors)
		var a0 := mid - _half() + 0.03
		var a1 := mid + _half() - 0.03
		_wedge(R_CORE + 4, R_TOWER, a0, a1, _slice_color(slice).darkened(0.25))
		var kind: String = cfg.tower_layout[slice]
		var p := CENTER + Vector2.from_angle(mid) * ((R_CORE + R_TOWER) / 2.0 + 4)
		if kind == ProtoRules.GUN:
			# Barrel pointing out.
			var tip := CENTER + Vector2.from_angle(mid) * (R_TOWER + 6)
			draw_line(p, tip, C_GUN.lightened(0.3), 7.0)
			draw_circle(p, 9, C_GUN.lightened(0.2))
		elif kind == ProtoRules.SHIELD:
			draw_arc(CENTER, R_TOWER - 6, mid - _half() + 0.12, mid + _half() - 0.12, 20, C_SHIELD.lightened(0.4), 7.0)
		if bool(state.braced[slice]):
			draw_arc(CENTER, R_TOWER - 6, mid - _half() + 0.12, mid + _half() - 0.12, 20, C_LIT, 5.0)
			draw_arc(CENTER, R_TOWER + 3, mid - _half() + 0.05, mid + _half() - 0.05, 20, C_LIT, 3.0)
		if lit.has({"slice": slice}):
			draw_arc(CENTER, R_TOWER + 1, a0, a1, 20, C_LIT, 4.0)
		var label := "GUN" if kind == ProtoRules.GUN else ("SHIELD" if kind == ProtoRules.SHIELD else "")
		_word(label, CENTER + Vector2.from_angle(mid) * ((R_CORE + R_TOWER) / 2.0 - 14), 11, C_TEXT)


func _draw_enemies() -> void:
	var lit := lit_targets()
	for e in state.enemies:
		var p := enemy_pos(e)
		draw_circle(p, ENEMY_R, C_DRONE)
		draw_arc(p, ENEMY_R, 0, TAU, 32, C_DRONE.lightened(0.4), 2.0)
		# HP pips across the top, then the number.
		var mx := cfg.drone_hp
		for i in mx:
			var px := p + Vector2((i - (mx - 1) / 2.0) * 9.0, -ENEMY_R - 7)
			draw_circle(px, 3.5, C_TEXT if i < int(e.hp) else C_DIM.darkened(0.3))
		_num(str(int(e.hp)), p + Vector2(0, 6), 18, C_TEXT)
		# The letter sits beside the drone, on the screen side away from the tower (the wait bar and the landing chip use the
		# other sides), so it never lies under a chip or an arrow.
		var lx := 1.0 if p.x - CENTER.x > 4.0 else -1.0
		_word(ProtoRules.drone_label(int(e.id)), p + Vector2(lx * (ENEMY_R + 10), 5), 14, C_SHOT)
		if lit.has({"enemy": int(e.id)}):
			draw_arc(p, ENEMY_R + 5, 0, TAU, 32, C_LIT, 3.0)
		if lit.has({"enemy": int(e.id), "dir": -1}):
			for dir in [-1, 1]:
				var c := chip_pos(e, dir)
				draw_circle(c, CHIP_R, C_LIT.darkened(0.5))
				draw_arc(c, CHIP_R, 0, TAU, 24, C_LIT, 2.0)
				var tang := Vector2.from_angle((c - CENTER).angle() + PI / 2.0 * dir)
				_arrow_head(c + tang * 5, tang, 9, C_LIT)


## Lanes either side of drone `e`'s line to the tower: -1 = the shot lane, +1 = the landing lane.
func _lane_angle(e: Dictionary, lane: int) -> float:
	return (enemy_pos(e) - CENTER).angle() + deg_to_rad(LANE_DEG) * lane


func _killed() -> Dictionary:
	var killed: Dictionary = {}
	for ev in preview:
		if ev.type == "fire" and bool(ev.kill):
			killed[int(ev.enemy)] = true
	return killed


## The preview's lines, under the drones: shots (yellow), landings (red, grey when blocked), step arrows and ghosts.
func _draw_preview_lines() -> void:
	var killed := _killed()
	for ev in preview:
		var e := state.enemy(int(ev.get("enemy", -1)))
		if e.is_empty():
			continue
		var p := enemy_pos(e)
		match String(ev.type):
			"step":
				# The ghost is an outline where the drone will stand; the arrow runs along the OUTER ring to that sector
				# and then a short way in, so it never crosses an INNER drone.
				var g := ghost_pos(int(ev.enemy))
				var col := Color(C_DRONE.lightened(0.35), 0.9)
				_dashed_circle(g, GHOST_R, col)
				var r_arc := _ring_r(ProtoState.OUTER) - ENEMY_R - 5
				var a0 := (p - CENTER).angle()
				var a1 := (g - CENTER).angle()
				var da := wrapf(a1 - a0, -PI, PI)
				if absf(da) > 0.05:
					var start := a0 + signf(da) * (ENEMY_R + 2) / _ring_r(ProtoState.OUTER)
					draw_arc(CENTER, r_arc, start, a0 + da, 16, col, 3.0)
					var corner := CENTER + Vector2.from_angle(a0 + da) * r_arc
					var tip := g + (corner - g).normalized() * (GHOST_R + 2)
					draw_line(corner, tip, col, 3.0)
					_arrow_head(tip, tip - corner, 8, col)
				else:
					var from := p + (g - p).normalized() * (ENEMY_R + 1)
					var tip := g + (p - g).normalized() * (GHOST_R + 2)
					draw_line(from, tip, col, 3.0)
					_arrow_head(tip, tip - from, 8, col)
			"wait":
				# An OUTER drone whose INNER sector is held: it stays put (grey ring and bar across it).
				# The icon sits on the drone's inward side (a bar on a short stub toward the tower), never a word.
				draw_arc(p, ENEMY_R + 4, 0, TAU, 32, C_BLOCK, 3.0)
				# Screen-horizontal, on the side facing the tower, so it never meets the HP pips (above) or the letter (below).
				var bar := p + Vector2(signf(CENTER.x - p.x) if absf(CENTER.x - p.x) > 4.0 else 1.0, 0.0) * (ENEMY_R + 9)
				draw_line(bar - Vector2(0, 8), bar + Vector2(0, 8), C_BLOCK, 5.0)
			"fire":
				var src := CENTER + Vector2.from_angle(_lane_angle(e, -1)) * (R_TOWER + 6)
				var dst := p + (src - p).normalized() * (ENEMY_R + 1)
				draw_line(src, dst, C_SHOT, 3.0)
				_arrow_head(dst, dst - src, 10, C_SHOT)
			"land":
				if killed.has(int(ev.enemy)):
					continue
				var col := C_BLOCK if bool(ev.blocked) else C_HIT
				var dst := CENTER + Vector2.from_angle(_lane_angle(e, 1)) * (R_TOWER + 3)
				var src := p + (dst - p).normalized() * (ENEMY_R + 1)
				var dirv := (dst - src).normalized()
				if bool(ev.blocked):
					draw_line(src, dst, col, 5.0)
					draw_line(dst + dirv.orthogonal() * 11, dst - dirv.orthogonal() * 11, col, 5.0)
				else:
					draw_line(src, dst - dirv * 8, col, 5.0)
					_arrow_head(dst, dirv, 13, col)


## The preview's numbers, over the drones: shot damage (yellow badge on the shot lane side), landing cost (red badge on
## the landing lane side) or BLOCKED, and a skull on a drone the guns kill.
func _draw_preview_badges() -> void:
	var killed := _killed()
	for ev in preview:
		var e := state.enemy(int(ev.get("enemy", -1)))
		if e.is_empty():
			continue
		var p := enemy_pos(e)
		var out := (p - CENTER).normalized()
		match String(ev.type):
			"fire":
				var src := CENTER + Vector2.from_angle(_lane_angle(e, -1)) * (R_TOWER + 6)
				var dst := p + (src - p).normalized() * (ENEMY_R + 1)
				var lab := src.lerp(dst, 0.38) - out.orthogonal() * 24
				draw_circle(lab, 11, C_BG)
				draw_arc(lab, 11, 0, TAU, 20, C_SHOT, 2.0)
				_num(str(int(ev.damage)), lab + Vector2(0, 5), 15, C_SHOT)
				if bool(ev.kill):
					draw_circle(p, ENEMY_R - 3, Color(0, 0, 0, 0.55))
					_skull(p + Vector2(0, -3))
			"wait":
				pass  # the grey bar on the drone (_draw_preview_lines); the words are in the hover tooltip
			"land":
				if killed.has(int(ev.enemy)):
					continue
				var dst := CENTER + Vector2.from_angle(_lane_angle(e, 1)) * (R_TOWER + 3)
				var src := p + (dst - p).normalized() * (ENEMY_R + 1)
				var lab := src.lerp(dst, 0.7) + out.orthogonal() * 36
				if not (bool(ev.blocked) and int(ev.cost) == 0):
					draw_circle(lab, 13, C_BG)
					draw_arc(lab, 13, 0, TAU, 20, C_HIT, 2.0)
					_num("-%d" % int(ev.cost), lab + Vector2(0, 6), 16, C_HIT)


## The shove chip under the pointer while a Shove card is selected ({} = none).
func shove_hover() -> Dictionary:
	if _hover_pos.x < 0 or selected < 0 or selected >= state.hand.size() or state.hand[selected] != "shove":
		return {}
	var h := hit(_hover_pos)
	return h if String(h.get("kind", "")) == "chip" else {}


## What the hovered Shove would do, as the rules compute it: {sector (where the drone stands after), bump (the drone it
## hits, {} = none), slice (the slice that then faces its sector), land ({cost, blocked} of its landing, {} = it is gone or
## still OUTER), lost (END TURN's HP cost after the shove)}.
func shove_result(h: Dictionary) -> Dictionary:
	var e := state.enemy(int(h.enemy))
	var dest := posmod(int(e.sector) + int(h.dir), cfg.sectors)
	var other := ProtoRules.occupant(state, int(e.ring), dest, int(e.id))
	var after := state.copy(false)
	ProtoRules.play(after, cfg, selected, {"enemy": int(h.enemy), "dir": int(h.dir)})
	var ev := ProtoRules.preview(after, cfg)
	var land: Dictionary = {}
	for x in ev:
		if x.type == "land" and int(x.enemy) == int(e.id):
			land = x
	var sector := int(e.sector) if not other.is_empty() else dest
	return {"sector": sector, "bump": other, "slice": ProtoRules.facing_slice(state, cfg, sector), "land": land,
			"lost": int(ev.back().hp_lost)}


## Shove preview: the bump damage on both drones, or where the drone will stand; the slice it will then face with the
## cost of that landing; and what END TURN costs after the shove.
func _draw_shove_preview() -> void:
	var h := shove_hover()
	if h.is_empty():
		return
	var e := state.enemy(int(h.enemy))
	var r := shove_result(h)
	if (r.bump as Dictionary).is_empty():
		var gp := CENTER + Vector2.from_angle(sector_angle(int(r.sector), cfg.sectors)) * _ring_r(int(e.ring))
		_dashed_circle(gp, ENEMY_R + 2, C_LIT)
		_word(ProtoRules.drone_label(int(e.id)), gp + Vector2(0, 5), 14, C_LIT)
	else:
		for d in [e, r.bump]:
			var dp := enemy_pos(d)
			var lab := dp + Vector2(0, -ENEMY_R - 22)
			draw_circle(lab, 13, C_BG)
			draw_arc(lab, 13, 0, TAU, 20, C_HIT, 2.0)
			_num("-%d" % cfg.shove_bump_damage, lab + Vector2(0, 6), 16, C_HIT)
			if int(d.hp) <= cfg.shove_bump_damage:
				_skull(dp + Vector2(0, -3))
	var mid := sector_angle(int(r.sector), cfg.sectors)
	draw_arc(CENTER, R_TOWER + 4, mid - _half() + 0.05, mid + _half() - 0.05, 20, C_LIT, 6.0)
	var lp := CENTER + Vector2.from_angle(mid) * ((R_CORE + R_TOWER) / 2.0 + 4)
	var land: Dictionary = r.land
	var txt := "gone"
	var col := C_LIT
	if not land.is_empty():
		txt = ("-%d" % int(land.cost)) if int(land.cost) > 0 else "0"
		col = C_HIT if int(land.cost) > 0 else C_BLOCK
	draw_circle(lp, 14, C_BG)
	draw_arc(lp, 14, 0, TAU, 20, col, 2.0)
	_num(txt, lp + Vector2(0, 6), 16, col)
	_word("after this shove, END TURN costs %d HP" % int(r.lost), Vector2(640, 40), 17, C_LIT)


## With a Zap selected, hovering a drone shows its HP after this END TURN's gun fire, and whether the Zap then kills it.
func _draw_zap_preview() -> void:
	if _hover_pos.x < 0 or selected < 0 or selected >= state.hand.size() or state.hand[selected] != "zap":
		return
	var h := hit(_hover_pos)
	if String(h.get("kind", "")) not in ["enemy", "ghost"]:
		return
	var e := state.enemy(int(h.enemy))
	if e.is_empty():
		return
	var gun := 0
	for ev in preview:
		if ev.type == "fire" and int(ev.enemy) == int(e.id):
			gun += int(ev.damage)
	var left := int(e.hp) - gun
	var p := enemy_pos(e)
	var lab := p + (p - CENTER).normalized().orthogonal() * (ENEMY_R + 34)
	var dead := left <= cfg.zap_damage
	draw_circle(lab, 15, C_BG)
	draw_arc(lab, 15, 0, TAU, 24, C_LIT, 2.0)
	_num("%d" % maxi(left, 0), lab + Vector2(0, 6), 18, C_LIT)
	_word("after guns" if gun > 0 else "no gun on it", lab + Vector2(0, -22), 12, C_LIT)
	if dead:
		_skull(p + Vector2(0, -3))


func _draw_core() -> void:
	var lost := int(preview.back().hp_lost) if not preview.is_empty() else 0
	draw_circle(CENTER, R_CORE, Color("0b0d12"))
	draw_arc(CENTER, R_CORE, 0, TAU, 48, C_HIT if lost > 0 else C_DIM, 3.0)
	_num(("-%d" % lost) if lost > 0 else "0", CENTER + Vector2(0, 3), 28, C_HIT if lost > 0 else C_TEXT)
	# The second, small number: drones left on INNER after this END TURN (what carries over).
	var stay := int(preview.back().get("inner_left", 0)) if not preview.is_empty() else 0
	draw_circle(CENTER + Vector2(-9, 17), 5, C_DRONE)
	draw_arc(CENTER + Vector2(-9, 17), 5, 0, TAU, 16, C_DRONE.lightened(0.4), 1.5)
	_num("%d" % stay, CENTER + Vector2(7, 22), 14, C_TEXT)


func _draw_turn_buttons() -> void:
	var has_turn := state.outcome == ""
	var lit := lit_targets()
	for dir in [-1, 1]:
		var p := turn_btn_pos(dir)
		var col := C_LIT if lit.has({"dir": dir}) else (C_TEXT if has_turn else C_DIM)
		draw_circle(p, ARROW_BTN_R, C_CARD)
		draw_arc(p, ARROW_BTN_R, 0, TAU, 40, col, 3.0)
		# A curved arrow: counter-clockwise on the left button, clockwise on the right.
		var a0 := -PI * 0.75
		var a1 := PI * 0.25
		var r := ARROW_BTN_R * 0.55
		draw_arc(p, r, a0, a1, 24, col, 4.0)
		var end_a := a1 if dir == 1 else a0
		var tip := p + Vector2.from_angle(end_a) * r
		var tang := Vector2.from_angle(end_a + PI / 2.0 * dir)
		_arrow_head(tip + tang * 4, tang, 10, col)
		if has_turn:
			var cost := ProtoRules.turn_cost(state, cfg)
			var can := cost <= state.energy
			var word := ("turn %s: free" % ("ccw" if dir < 0 else "cw")) if cost == 0 else \
					("turn %s: %d energy" % ["ccw" if dir < 0 else "cw", cost])
			_word(word, p + Vector2(0, ARROW_BTN_R + 18), 14, (C_LIT if cost == 0 else (C_SHOT if can else C_DIM)))
			if cost > 0:
				draw_circle(p + Vector2(ARROW_BTN_R * 0.8, -ARROW_BTN_R * 0.8), 10, Color("ffe066") if can else C_DIM)
				_num(str(cost), p + Vector2(ARROW_BTN_R * 0.8, -ARROW_BTN_R * 0.8 + 5), 14, C_BG)


func _button(r: Rect2, label: String, on: bool) -> void:
	draw_rect(r, C_CARD)
	draw_rect(r, C_TEXT if on else C_DIM, false, 2.0)
	_word(label, r.get_center() + Vector2(0, 6), 17, C_TEXT if on else C_DIM)


func _draw_hud() -> void:
	# HP bar top left.
	var bar := Rect2(24, 24, 260, 26)
	draw_rect(bar, C_CARD)
	var frac := clampf(float(state.hp) / cfg.start_hp, 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("3fbf6f"))
	draw_rect(bar, C_TEXT, false, 2.0)
	_num("%d / %d" % [maxi(state.hp, 0), cfg.start_hp], bar.get_center() + Vector2(0, 7), 18, C_TEXT)
	_word("HP", Vector2(bar.end.x + 22, bar.get_center().y + 7), 18, C_TEXT)
	if last_lost > 0:
		_num("-%d" % last_lost, Vector2(bar.end.x + 64, bar.get_center().y + 7), 18, C_HIT)
	# Turn and waves.
	var waves_left := state.waves.size() - state.next_wave
	_word("Turn %d" % state.turn, Vector2(70, 82), 16, C_DIM)
	for i in state.waves.size():
		var c := Vector2(24 + 12 + i * 22, 108)
		draw_circle(c, 7, C_DRONE if i >= state.next_wave else C_DIM.darkened(0.4))
	_word("waves to come: %d" % waves_left, Vector2(36 + state.waves.size() * 22 + 64, 113), 13, C_DIM)
	# Energy pips left of the cards.
	for i in cfg.energy_per_turn:
		var c := Vector2(60, CARD_TOP + 30 + i * 32)
		draw_circle(c, 12, Color("ffe066") if i < state.energy else C_CARD)
		draw_arc(c, 12, 0, TAU, 24, Color("ffe066"), 2.0)
	_word("energy", Vector2(60, CARD_TOP + 14), 13, C_DIM)
	_num("%d | %d" % [state.draw_pile.size(), state.discard.size()], Vector2(150, CARD_TOP + 140), 13, C_DIM)
	_word("deck | discard", Vector2(150, CARD_TOP + 122), 12, C_DIM)
	# Buttons.
	_button(UNDO_RECT, "Undo (Z)", not state.undo_stack.is_empty())
	_button(RESTART_RECT, "Restart (R)", true)
	_button(NEWSEED_RECT, "New seed", true)
	var can_end := state.outcome == ""
	draw_rect(END_RECT, Color("3a1f24") if can_end else C_CARD)
	draw_rect(END_RECT, C_HIT if can_end else C_DIM, false, 3.0)
	_word("END TURN", END_RECT.get_center() + Vector2(0, 2), 22, C_TEXT)
	_word("(Space)", END_RECT.get_center() + Vector2(0, 26), 13, C_DIM)
	if no_words:
		_end_glyph(END_RECT.get_center())
	_word("seed %d" % seed, Vector2(1176, 196), 13, C_DIM)
	if _note != "":
		_word(_note, Vector2(640, CARD_TOP - 14), 15, Color("ffb070"))


func _end_glyph(c: Vector2) -> void:
	# A play triangle so the END TURN button reads without words.
	var pts := PackedVector2Array([c + Vector2(-12, -16), c + Vector2(-12, 16), c + Vector2(16, 0)])
	draw_colored_polygon(pts, C_TEXT)


const CARD_TEXT := {
	"turn": ["Turn", "Turn the tower one slice left or right"],
	"zap": ["Zap", "2 damage to one drone"],
	"shove": ["Shove", "Move an INNER drone 1 sector. Into a drone: both take 2"],
	"brace": ["Brace", "The slice you pick blocks like a SHIELD this turn"],
}


func _draw_cards() -> void:
	for i in state.hand.size():
		var r := card_rect(i)
		var kind: String = state.hand[i]
		var dragging: bool = not _drag.is_empty() and _drag.kind == "card" and _drag.moved and int(_drag.hand) == i
		if dragging:
			r.position = _hover_pos - r.size / 2.0
		elif i == selected:
			r.position.y -= 14
		var ok := ProtoRules.why_not(state, cfg, i) == ""
		draw_rect(r, C_CARD if ok else C_CARD.darkened(0.4))
		draw_rect(r, C_LIT if i == selected or dragging else (C_TEXT if ok else C_DIM), false, 3.0 if i == selected else 2.0)
		_card_icon(kind, r.position + Vector2(r.size.x / 2.0, 62), ok)
		_word(String(CARD_TEXT[kind][0]), r.position + Vector2(r.size.x / 2.0, 26), 20, C_TEXT if ok else C_DIM)
		# Cost pip and the hotkey.
		draw_circle(r.position + Vector2(18, 18), 11, Color("ffe066"))
		_num(str(cfg.cost_of(kind)), r.position + Vector2(18, 24), 15, C_BG)
		_num(str(i + 1), r.position + Vector2(r.size.x - 14, r.size.y - 10), 13, C_DIM)
		_word_wrapped(String(CARD_TEXT[kind][1]), Rect2(r.position + Vector2(8, 96), Vector2(r.size.x - 16, 40)), 11,
				C_DIM if not ok else C_TEXT)


func _card_icon(kind: String, c: Vector2, ok: bool) -> void:
	var col := C_TEXT if ok else C_DIM
	match kind:
		"turn":
			draw_arc(c, 16, -PI * 0.9, PI * 0.4, 24, col, 4.0)
			_arrow_head(c + Vector2.from_angle(PI * 0.4) * 16, Vector2.from_angle(PI * 0.9), 9, col)
		"zap":
			draw_colored_polygon(PackedVector2Array([c + Vector2(4, -20), c + Vector2(-10, 3), c + Vector2(0, 3),
					c + Vector2(-4, 20), c + Vector2(10, -3), c + Vector2(0, -3)]), Color("ffe066") if ok else col)
		"shove":
			draw_line(c + Vector2(-18, 0), c + Vector2(12, 0), col, 4.0)
			_arrow_head(c + Vector2(16, 0), Vector2.RIGHT, 10, col)
			draw_circle(c + Vector2(-20, 0), 6, C_DRONE)
		"brace":
			draw_arc(c + Vector2(0, 10), 20, -PI * 0.85, -PI * 0.15, 20, C_LIT if ok else col, 6.0)


func _draw_outcome() -> void:
	if state.outcome == "":
		return
	var won := state.outcome == "won"
	draw_rect(Rect2(CENTER.x - 210, CENTER.y - 40, 420, 80), Color(0, 0, 0, 0.75))
	_word("WON" if won else "LOST", CENTER + Vector2(0, 8), 34, Color("3fbf6f") if won else C_HIT)
	_word("R restarts, New seed for another", CENTER + Vector2(0, 32), 14, C_TEXT)


func _draw_tooltip() -> void:
	if not _drag.is_empty() or _hover_pos.x < 0:
		return
	var text := tooltip_at(_hover_pos)
	if text == "":
		return
	var w := minf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16, 360)
	var lines := ceili(_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 15).y / 18.0)
	var h := lines * 18.0 + 10.0
	var p := _hover_pos + Vector2(16, 16)
	p.x = minf(p.x, size.x - w - 4)
	p.y = minf(p.y, size.y - h - 4)
	draw_rect(Rect2(p, Vector2(w, h)), Color(0, 0, 0, 0.85))
	draw_multiline_string(_font, p + Vector2(8, 20), text, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 15, -1, C_TEXT)


## The hover text at `pos` ("" = none): names the thing and gives its numbers.
func tooltip_at(pos: Vector2) -> String:
	var h := hit(pos)
	match String(h.get("kind", "")):
		"card":
			var kind: String = state.hand[int(h.hand)]
			var why := ProtoRules.why_not(state, cfg, int(h.hand))
			return "%s, %d energy: %s%s" % [CARD_TEXT[kind][0], cfg.cost_of(kind), CARD_TEXT[kind][1],
					("  (%s)" % why) if why != "" else ""]
		"turn_btn":
			var tcost := ProtoRules.turn_cost(state, cfg)
			return "Turn the tower one slice %s (%s; Undo takes it back)" % ["counter-clockwise" if int(h.dir) < 0 else "clockwise",
					"free, the one free step of this turn" if tcost == 0 else "costs %d energy" % tcost]
		"incoming":
			var d: Dictionary = ProtoRules.incoming(state)[int(h.index)]
			return "Next wave: a drone appears here on OUTER at END TURN (it will step %s)" % \
					["in", "in and clockwise", "in and counter-clockwise"][[0, 1, -1].find(int(d.step))]
		"end":
			return "END TURN: guns fire, INNER drones hit (and stay), OUTER steps in if its INNER sector is free, next wave appears"
		"undo":
			return "Undo the last card this turn"
		"restart":
			return "Restart this fight (seed %d)" % seed
		"new_seed":
			return "A new fight (seed %d)" % (seed + 1)
		"chip":
			var e := state.enemy(int(h.enemy))
			var dest := posmod(int(e.sector) + int(h.dir), cfg.sectors)
			var other := ProtoRules.occupant(state, int(e.ring), dest, int(e.id))
			var sr := shove_result(h) if selected >= 0 and selected < state.hand.size() and state.hand[selected] == "shove" else {}
			var after_txt := "" if sr.is_empty() else "; END TURN would then cost %d HP" % int(sr.lost)
			return "Shove this drone %s%s%s" % ["counter-clockwise" if int(h.dir) < 0 else "clockwise",
					"" if other.is_empty() else ": it hits the drone there, both take %d" % cfg.shove_bump_damage, after_txt]
		"enemy":
			return _enemy_text(int(h.enemy))
		"ghost":
			return "Where this drone stands after it steps in (INNER)"
		"slice":
			return _slice_text(int(h.slice))
		"core":
			var hl := int(preview.back().hp_lost) if not preview.is_empty() else 0
			var il := int(preview.back().get("inner_left", 0)) if not preview.is_empty() else 0
			return "Big number: HP lost this END TURN (%d). Small number with the drone dot: drones still on the INNER ring after it (%d), they hit again next turn" % [hl, il]
	if selected >= 0 and selected < state.hand.size():
		return "Pick a lit target for %s (right click cancels)" % CARD_TEXT[state.hand[selected]][0]
	return ""


func _enemy_text(id: int) -> String:
	var e := state.enemy(id)
	var parts: Array = ["Drone %d/%d HP, hits %d" % [int(e.hp), cfg.drone_hp, cfg.drone_hit]]
	if int(e.ring) == ProtoState.OUTER:
		parts.append("OUTER, steps %s" % ["in", "in and clockwise", "in and counter-clockwise"][[0, 1, -1].find(int(e.step))])
	else:
		parts.append("INNER, hits this END TURN and stays until killed")
	for ev in preview:
		if ev.type == "fire" and int(ev.enemy) == id:
			parts.append("gun hits it for %d%s" % [int(ev.damage), " (dies)" if bool(ev.kill) else ""])
		if ev.type == "wait" and int(ev.enemy) == id:
			parts.append("waits: inner sector %d is held" % int(ev.to))
		if ev.type == "land" and int(ev.enemy) == id:
			if bool(ev.blocked):
				parts.append("BLOCKED" if int(ev.cost) == 0 else "BLOCKED, but still costs %d HP" % int(ev.cost))
			else:
				parts.append("costs %d HP" % int(ev.cost))
	if selected >= 0 and selected < state.hand.size():
		var kind: String = state.hand[selected]
		if not ["zap", "shove"].has(kind):
			parts.append("not a target for %s" % CARD_TEXT[kind][0])
		elif ProtoRules.why_not_target(state, kind, id) != "":
			parts.append(ProtoRules.why_not_target(state, kind, id))
	return ", ".join(parts)


func _slice_text(slice: int) -> String:
	var kind: String = cfg.tower_layout[slice]
	var t := ""
	match kind:
		ProtoRules.GUN:
			t = "GUN: fires %d at the nearest drone in its sector (a braced GUN still fires)" % cfg.gun_damage
		ProtoRules.SHIELD:
			t = "SHIELD: blocks the drone facing it" if cfg.shield_chip == 0 else \
					"SHIELD: a drone landing on it only costs %d HP" % cfg.shield_chip
		_:
			t = "Blank: a drone landing here costs %d HP" % cfg.drone_hit
	if bool(state.braced[slice]):
		t += " (braced: blocks this turn)"
	if selected >= 0 and selected < state.hand.size() and state.hand[selected] == "brace":
		t += "  click to brace"
	else:
		t += "  drag to turn the tower"
	return t


# ------------------------------------------------------------------------------------------------ draw helpers
func _word(text: String, center_baseline: Vector2, font_size: int, col: Color) -> void:
	if no_words or text == "":
		return
	_text(text, center_baseline, font_size, col)


func _num(text: String, center_baseline: Vector2, font_size: int, col: Color) -> void:
	_text(text, center_baseline, font_size, col)


func _text(text: String, center_baseline: Vector2, font_size: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, center_baseline - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _word_wrapped(text: String, r: Rect2, font_size: int, col: Color) -> void:
	if no_words:
		return
	draw_multiline_string(_font, r.position + Vector2(0, font_size), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			font_size, 3, col)


func _arrow_head(tip: Vector2, dirv: Vector2, s: float, col: Color) -> void:
	var d := dirv.normalized()
	var o := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip, tip - d * s + o * s * 0.6, tip - d * s - o * s * 0.6]), col)


func _dashed_circle(c: Vector2, r: float, col: Color) -> void:
	var n := 12
	for i in n:
		var a0 := TAU * i / n
		draw_arc(c, r, a0, a0 + TAU / n * 0.55, 6, col, 2.0)


func _skull(c: Vector2) -> void:
	draw_circle(c, 10, Color.WHITE)
	draw_rect(Rect2(c + Vector2(-6, 5), Vector2(12, 7)), Color.WHITE)
	draw_circle(c + Vector2(-4, -1), 3, Color.BLACK)
	draw_circle(c + Vector2(4, -1), 3, Color.BLACK)
	draw_line(c + Vector2(-2, 9), c + Vector2(-2, 12), Color.BLACK, 1.5)
	draw_line(c + Vector2(2, 9), c + Vector2(2, 12), Color.BLACK, 1.5)
