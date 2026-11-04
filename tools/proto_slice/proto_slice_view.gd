class_name ProtoSliceView
extends Control
## Slice prototype P2 screen (docs/design/proto/SLICE_PROTO.md): one Control that draws the board with flat shapes and
## reads the pointer itself. Every input (mouse, keys, ProtoSliceMoves) goes through `act`, the one path per action.
## Flags (after "--"): --seed=N, --no-words (hide every word; digits stay), --shots=DIR (capture the read-test set, quit),
## --play=DIR (the tester harness: replay a session, save the board, quit).

signal acted(action: Dictionary)

const DEFAULT_SEED := 1

# Layout at 1280x720 (presentation only).
const CENTER := Vector2(640, 290)
const R_CORE := 30.0
const R_TOWER := 92.0
const R_INNER := 184.0
const R_OUTER := 250.0
## INNER drones stand nearer the tower than their ghosts (which stand at the ring's outer edge), so the two never meet.
const R_INNER_DRONE := 138.0
const R_GHOST := 170.0
const GHOST_R := 13.0
const ENEMY_R := 21.0
## Shots and hits run in two lanes either side of a sector's center line (deg), so both read on one INNER drone.
const LANE_DEG := 9.0
## Drones stacked in one sector spread this far apart (deg), never more than STACK_MAX_DEG off the center line.
const STACK_SPREAD_DEG := 13.0
const STACK_MAX_DEG := 18.0
const PIP_R := 5.0
## Lever LIFE: radius of a slice's first lifetime square and the step to the next one (they run outward along the
## slice's counter-clockwise edge).
const LIFE_R := 48.0
const LIFE_STEP := 12.0
const CARD_SIZE := Vector2(150, 146)
const CARD_GAP := 18.0
const CARD_TOP := 562.0
const END_RECT := Rect2(1092, 600, 168, 90)
const UNDO_RECT := Rect2(1092, 20, 168, 44)
const RESTART_RECT := Rect2(1092, 74, 168, 44)
const NEWSEED_RECT := Rect2(1092, 128, 168, 44)
## The fight button (switches fight 1 / fight 2, same seed), under the seed number.
const FIGHT_RECT := Rect2(1092, 206, 168, 44)
const FIGHT_TEXT := {"easy": "Fight 1 (easy)", "hard": "Fight 2 (hard)"}
## Names of the drone kinds (tooltips).
const DRONE_TEXT := {"drone": "Drone", "heavy": "Heavy drone"}
## Pointer travel before a press on a card becomes a drag (px).
const DRAG_START_PX := 10.0

const C_BG := Color("101318")
const C_RING := Color("1b2230")
const C_RING_LINE := Color("2c3648")
const C_GUN := Color("f0a030")
const C_SHIELD := Color("3d8bff")
const C_EMPTY := Color("2a2f3a")
const C_DRONE := Color("d94a6a")
const C_SHOT := Color("ffd54a")
const C_HIT := Color("ff4040")
const C_BLOCK := Color("c8d0dc")
const C_LIT := Color("50f0d0")
const C_TEXT := Color("e8ecf2")
const C_DIM := Color("6b7383")
const C_CARD := Color("232a38")

const CARD_TEXT := {
	"gun": ["GUN", "Shoots all drones in its sector. Destroyed when a drone hits it"],
	"shield": ["SHIELD", "Takes drone hits for you. Survives 1 hit, destroyed by the 2nd"],
}
## The deck | discard counter's hover area.
const DECK_RECT := Rect2(100, 674, 120, 40)

var cfg: ProtoSliceConfig
var state: ProtoSliceState
var seed: int = DEFAULT_SEED
## The fight being played (a ProtoSliceConfig.FIGHTS name; --fight=NAME, the fight button switches).
var fight: String = ProtoSliceConfig.DEFAULT_FIGHT
var no_words: bool = false
## The selected hand index (-1 = none).
var selected: int = -1
## The END TURN preview (ProtoSliceRules.preview of the board as it stands).
var preview: Array = []
## HP lost by the last END TURN (shown beside HP until the next card).
var last_lost: int = -1
var _hover_pos := Vector2(-1, -1)
## {kind: "card", hand, start, moved} while a card is pressed or dragged, else {}.
var _drag: Dictionary = {}
var _note: String = ""
var _font: Font
## END TURN playback: {steps: [{phase, state, events}], t} while it plays, else {}. The live `state` is already the
## resolved one; the playback only draws the steps in between.
var _play: Dictionary = {}
## Tests set this to see the playback in a headless run (it is skipped there otherwise).
var playback_in_headless: bool = false
## While drawing a hovered install: the socket it goes into (-1 = none).
var _ghost_socket: int = -1
## While drawing: the sockets are lit (a card is picked or dragged).
var _lit: bool = false
## While drawing: ProtoSliceRules.next_kills of the board drawn (id -> socket), the drones with a "next" ring.
var _next: Dictionary = {}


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
		ProtoSlicePlay.run.call_deferred(self, play_dir)
	if shots != "":
		ProtoSliceShots.capture.call_deferred(self, shots)


## Picks fight `name` (ProtoSliceConfig.FIGHTS; an unknown name picks the default) and loads its config. Call start()
## after it.
func set_fight(name: String) -> void:
	fight = name if ProtoSliceConfig.FIGHTS.has(name) else ProtoSliceConfig.DEFAULT_FIGHT
	cfg = ProtoSliceConfig.load_fight(fight)


## The fight after the current one in ProtoSliceConfig.FIGHT_ORDER (the fight button's target).
func next_fight() -> String:
	var order := ProtoSliceConfig.FIGHT_ORDER
	return order[(order.find(fight) + 1) % order.size()]


## Starts the fight of `seed_value` (Restart = the same seed again).
func start(seed_value: int) -> void:
	seed = seed_value
	state = ProtoSliceRules.fight_from_seed(cfg, seed)
	selected = -1
	_drag = {}
	last_lost = -1
	_note = ""
	_refresh()


func _refresh() -> void:
	preview = ProtoSliceRules.preview(state, cfg)
	if selected >= state.hand.size():
		selected = -1
	queue_redraw()


# ------------------------------------------------------------------------------------------------ the one input path
## Does one action and returns "" or why it did nothing. {do: "select", hand} / {do: "cancel"} /
## {do: "install", hand, socket} / {do: "end"} / {do: "skip"} / {do: "undo"} / {do: "restart"} / {do: "new_seed"}.
func act(a: Dictionary) -> String:
	var why := ""
	match String(a.get("do", "")):
		"select":
			var i := int(a.hand)
			if i == selected:
				selected = -1
			else:
				why = ProtoSliceRules.why_not(state, cfg, i)
				if why == "":
					selected = i
		"cancel":
			selected = -1
			_drag = {}
		"install":
			why = ProtoSliceRules.install(state, cfg, int(a.hand), int(a.socket))
			if why == "":
				selected = -1
				last_lost = -1
		"end":
			if state.outcome != "":
				why = "The fight is over"
			else:
				var before := state.copy(false)
				var phases: Array = []
				var ev := ProtoSliceRules.end_turn(state, cfg, phases)
				last_lost = int(ev.back().hp_lost)
				selected = -1
				_start_playback(before, phases, ev)
		"skip":
			_play = {}
			set_process(false)
		"undo":
			if not ProtoSliceRules.undo(state):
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


# ------------------------------------------------------------------------------------------------ playback
## True while END TURN plays back.
func playing() -> bool:
	return not _play.is_empty()


## Starts the END TURN playback (none in headless runs or with reduce effects: the board shows the end state at once).
func _start_playback(before: ProtoSliceState, phases: Array, ev: Array) -> void:
	_play = {}
	if (DisplayServer.get_name() == "headless" and not playback_in_headless) or Settings.reduce_effects:
		return
	var steps: Array = []
	var shown := before
	for ph in phases:
		var kind: String = {"fire": "fire", "hit": "hit", "step": "step", "spawn": "spawn"}[ph.phase]
		steps.append({"phase": ph.phase, "state": shown, "events": ev.filter(func(e): return e.type == kind)})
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


# ------------------------------------------------------------------------------------------------ pointer and keys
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
	if String(h.get("kind", "")) == "card":
		_drag = {"kind": "card", "hand": int(h.hand), "start": pos, "moved": false}
	else:
		_drag = {}
		_click(h)


func _on_motion(pos: Vector2) -> void:
	if _drag.is_empty():
		return
	if not _drag.moved and pos.distance_to(_drag.start) >= DRAG_START_PX:
		_drag.moved = true
		var why := ProtoSliceRules.why_not(state, cfg, int(_drag.hand))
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
	var sock := _socket_at(pos)
	if sock < 0:
		act({"do": "cancel"})
	else:
		act({"do": "install", "hand": int(d.hand), "socket": sock})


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
		"socket":
			if selected >= 0:
				act({"do": "install", "hand": selected, "socket": int(h.socket)})
		_:
			if selected >= 0 and h.is_empty():
				act({"do": "cancel"})


## The socket under `pos` (-1 = none).
func _socket_at(pos: Vector2) -> int:
	var h := hit(pos)
	return int(h.socket) if String(h.get("kind", "")) == "socket" else -1


# ------------------------------------------------------------------------------------------------ geometry and hit tests
## Screen angle (radians) of sector `sector`'s center; sector 0 is at the top, numbers run clockwise.
static func sector_angle(sector: float, n: int) -> float:
	return -PI / 2.0 + TAU * sector / n


func _angle_of(pos: Vector2) -> float:
	return (pos - CENTER).angle()


## The middle of socket `i` on screen (where a click installs into it).
func socket_pos(i: int) -> Vector2:
	return CENTER + Vector2.from_angle(sector_angle(i, cfg.sectors)) * ((R_CORE + R_TOWER) / 2.0 + 6)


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
	return R_INNER_DRONE if ring == ProtoSliceState.INNER else (R_INNER + R_OUTER) / 2.0


## Where the ghost of OUTER drone `id` stands after it steps in (the outer edge of INNER, preview), or Vector2.INF (also
## for a drone that steps straight in: it is drawn with a chevron, not a ghost).
func ghost_pos(id: int) -> Vector2:
	var to := -1
	var same: Array = []
	for ev in preview:
		if ev.type == "step" and int(ev.enemy) == id and int(ev.step) != 0:
			to = int(ev.to)
	if to < 0:
		return Vector2.INF
	for ev in preview:
		if ev.type == "step" and int(ev.to) == to:
			same.append([-int(ev.step), int(ev.enemy)])
	same.sort()
	var k := same.map(func(x): return x[1]).find(id)
	return CENTER + Vector2.from_angle(sector_angle(to, cfg.sectors) + _spread(same.size(), k, 1.6)) * R_GHOST


func card_rect(i: int) -> Rect2:
	var n := maxi(state.hand.size(), 1)
	var w := n * CARD_SIZE.x + (n - 1) * CARD_GAP
	return Rect2(Vector2(640 - w / 2.0 + i * (CARD_SIZE.x + CARD_GAP), CARD_TOP), CARD_SIZE)


## Where incoming drone `i` (of ProtoSliceRules.incoming) is marked on screen.
func incoming_pos(i: int) -> Vector2:
	return CENTER + Vector2.from_angle(_incoming_angle(i)) * (R_OUTER + 10)


## The screen angle of incoming drone `i`'s marker: its sector's center, spread apart when two share a sector.
func _incoming_angle(i: int) -> float:
	var inc := ProtoSliceRules.incoming(state)
	var sec := int(inc[i].sector)
	var n := 0
	var k := 0
	for j in inc.size():
		if int(inc[j].sector) == sec:
			if j < i:
				k += 1
			n += 1
	return sector_angle(sec, cfg.sectors) + (deg_to_rad(STACK_SPREAD_DEG) * (k - (n - 1) / 2.0) if n > 1 else 0.0)


## What is under `pos`: {kind: card|end|undo|restart|new_seed|incoming|enemy|ghost|socket|core, ...} or {}.
func hit(pos: Vector2) -> Dictionary:
	if END_RECT.has_point(pos):
		return {"kind": "end"}
	if UNDO_RECT.has_point(pos):
		return {"kind": "undo"}
	if RESTART_RECT.has_point(pos):
		return {"kind": "restart"}
	if NEWSEED_RECT.has_point(pos):
		return {"kind": "new_seed"}
	if FIGHT_RECT.has_point(pos):
		return {"kind": "fight"}
	if DECK_RECT.has_point(pos):
		return {"kind": "deck"}
	for i in state.hand.size():
		if card_rect(i).has_point(pos):
			return {"kind": "card", "hand": i}
	for i in ProtoSliceRules.incoming(state).size():
		if pos.distance_to(incoming_pos(i)) <= 14:
			return {"kind": "incoming", "index": i}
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
	if r <= R_TOWER + 6:
		var sector := posmod(roundi((_angle_of(pos) + PI / 2.0) / (TAU / cfg.sectors)), cfg.sectors)
		return {"kind": "socket", "socket": sector}
	return {}


## The hand index being installed by a drag or a pick (-1 = none).
func _active_card() -> int:
	if not _drag.is_empty() and bool(_drag.moved):
		return int(_drag.hand)
	return selected if selected >= 0 and selected < state.hand.size() else -1


## The install the pointer is over: {hand, socket} with a card picked or dragged and the pointer on a socket ({} = none).
func install_hover() -> Dictionary:
	var hand := _active_card()
	if hand < 0 or _hover_pos.x < 0:
		return {}
	var sock := _socket_at(_hover_pos)
	if sock < 0:
		return {}
	return {"hand": hand, "socket": sock}


## The board after the hovered install, as the rules compute it: {state, preview, lost} ({} = no hover).
func install_result(h: Dictionary) -> Dictionary:
	if h.is_empty():
		return {}
	var after := state.copy(false)
	if ProtoSliceRules.install(after, cfg, int(h.hand), int(h.socket)) != "":
		return {}
	var ev := ProtoSliceRules.preview(after, cfg)
	return {"state": after, "preview": ev, "lost": int(ev.back().hp_lost)}


# ------------------------------------------------------------------------------------------------ drawing
func _draw() -> void:
	var live_state := state
	var live_preview := preview
	var now: Dictionary = _play_now() if playing() else {}
	var hov := {} if playing() else install_hover()
	var ghost := install_result(hov)
	_ghost_socket = -1
	_lit = not playing() and _active_card() >= 0 and state.outcome == ""
	if not now.is_empty():
		# Playback: draw the board as it stood before this step, with only this step's arrows.
		state = now.step.state
		preview = (now.step.events as Array) + [{"type": "summary", "hp_lost": 0}]
	elif not ghost.is_empty():
		# A hovered install: draw the board as it would stand after it (the preview of that board).
		state = ghost.state
		preview = ghost.preview
		_ghost_socket = int(hov.socket)
	_next = {} if not now.is_empty() else ProtoSliceRules.next_kills(state, cfg)
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	_draw_rings()
	_draw_incoming()
	_draw_tower()
	_draw_preview_lines()
	_draw_enemies()
	_draw_preview_badges()
	if not now.is_empty():
		_draw_playback(now)
	else:
		_draw_core()
	state = live_state
	preview = live_preview
	_draw_hud()
	_draw_cards()
	if not ghost.is_empty():
		_word("if installed here: END TURN costs %d HP (now %d)" % [int(ghost.lost), int(preview.back().hp_lost)],
				Vector2(640, 40), 17, C_LIT)
	_draw_outcome()
	_draw_tooltip()
	_ghost_socket = -1


## The playback's extras: the step's HP number in the core, and new drones fading in on OUTER.
func _draw_playback(now: Dictionary) -> void:
	var lost := 0
	for ev in now.step.events:
		if ev.type == "hit":
			lost += int(ev.cost)
	draw_circle(CENTER, R_CORE, Color("0b0d12"))
	if now.step.phase == "hit":
		_num(("-%d" % lost) if lost > 0 else "0", CENTER + Vector2(0, 12), 30, C_HIT if lost > 0 else C_DIM)
	if now.step.phase == "spawn":
		for ev in now.step.events:
			var p := CENTER + Vector2.from_angle(sector_angle(int(ev.sector), cfg.sectors)) * _ring_r(ProtoSliceState.OUTER)
			draw_circle(p, ENEMY_R * float(now.k), Color(C_DRONE, float(now.k)))


## The next wave: one dim marker per incoming drone on the board's edge, in the sector it appears in at END TURN.
func _draw_incoming() -> void:
	var inc := ProtoSliceRules.incoming(state)
	for i in inc.size():
		var d: Dictionary = inc[i]
		var a := _incoming_angle(i)
		var tip := CENTER + Vector2.from_angle(a) * (R_OUTER + 3)
		var dirv := Vector2.from_angle(a)
		var o := dirv.orthogonal()
		var tri := PackedVector2Array([tip, tip + dirv * 18 + o * 13, tip + dirv * 18 - o * 13])
		draw_colored_polygon(tri, C_DRONE.lightened(0.25))
		tri.append(tip)
		var heavy := cfg.drone_hp_of(String(d.get("kind", ProtoSliceConfig.BASE_DRONE))) > cfg.drone_hp
		# A heavy drone's marker carries the same light armor rim as the heavy drone itself.
		draw_polyline(tri, C_BLOCK if heavy else C_TEXT, 4.0 if heavy else 2.0)
		if heavy:
			draw_line(tip + dirv * 24 + o * 13, tip + dirv * 24 - o * 13, C_BLOCK, 3.0)


func _wedge(r0: float, r1: float, a0: float, a1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var seg := 16
	for i in seg + 1:
		pts.append(CENTER + Vector2.from_angle(lerpf(a0, a1, float(i) / seg)) * r1)
	for i in range(seg, -1, -1):
		pts.append(CENTER + Vector2.from_angle(lerpf(a0, a1, float(i) / seg)) * r0)
	draw_colored_polygon(pts, col)


func _wedge_outline(r0: float, r1: float, a0: float, a1: float, col: Color, width: float, dashed: bool) -> void:
	var n := 10
	for i in n:
		if dashed and i % 2 == 1:
			continue
		draw_arc(CENTER, r1, lerpf(a0, a1, float(i) / n), lerpf(a0, a1, float(i + 1) / n), 4, col, width)
		draw_arc(CENTER, r0, lerpf(a0, a1, float(i) / n), lerpf(a0, a1, float(i + 1) / n), 4, col, width)
	if dashed:
		return
	for a in [a0, a1]:
		draw_line(CENTER + Vector2.from_angle(a) * r0, CENTER + Vector2.from_angle(a) * r1, col, width)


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
		var dp := CENTER + Vector2.from_angle(sector_angle(i, cfg.sectors)) * (R_TOWER + 13)
		_num(str(i), dp + Vector2(0, 5), 12, C_DIM)
	_word("INNER", CENTER + Vector2.from_angle(-PI / 3.0) * (R_INNER - 12), 12, C_DIM)
	_word("OUTER", CENTER + Vector2.from_angle(-PI / 3.0) * (R_OUTER - 12), 12, C_DIM)


func _kind_color(kind: String) -> Color:
	match kind:
		"gun":
			return C_GUN
		"shield":
			return C_SHIELD
	return C_EMPTY


## The tower: six sockets. Empty = a dark dashed wedge; GUN = orange with a barrel; SHIELD = blue with a plate. HP pips
## on the outer edge (hollow = HP lost); lit sockets when a card is picked; the hovered install is outlined.
func _draw_tower() -> void:
	var lit := _lit
	var dmg := _slice_damage()
	for sock in cfg.sectors:
		var slot: Dictionary = state.sockets[sock]
		var kind := String(slot.kind)
		var mid := sector_angle(sock, cfg.sectors)
		var a0 := mid - _half() + 0.04
		var a1 := mid + _half() - 0.04
		var p := CENTER + Vector2.from_angle(mid) * ((R_CORE + R_TOWER) / 2.0 + 2)
		if kind == "":
			_wedge(R_CORE + 4, R_TOWER, a0, a1, C_EMPTY.darkened(0.3))
			_wedge_outline(R_CORE + 4, R_TOWER, a0, a1, C_DIM, 2.0, true)
		else:
			_wedge(R_CORE + 4, R_TOWER, a0, a1, _kind_color(kind).darkened(0.35))
			if kind == "gun":
				var tip := CENTER + Vector2.from_angle(mid) * (R_TOWER + 6)
				draw_line(p, tip, C_GUN.lightened(0.3), 7.0)
				# A square hub (a round one read as an extra HP dot).
				draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), C_GUN.darkened(0.1))
			else:
				draw_arc(CENTER, R_TOWER - 8, mid - _half() + 0.12, mid + _half() - 0.12, 20, C_SHIELD.lightened(0.45), 9.0)
			_word("GUN" if kind == "gun" else "SHIELD", CENTER + Vector2.from_angle(mid) * (R_CORE + 16) + Vector2(0, 4), 10, C_TEXT)
			# HP pips across the outer edge: the HP the slice has AFTER this END TURN's hits, like every other number on
			# the board (a hollow pip is HP lost, before or by this END TURN; the hit's "-1" box says which).
			var full := cfg.hp_of(kind)
			var after := maxi(int(slot.hp) - int(dmg.get(sock, 0)), 0)
			for i in full:
				var pa := mid + deg_to_rad(11.0) * (i - (full - 1) / 2.0)
				var pp := CENTER + Vector2.from_angle(pa) * (R_TOWER - 22)
				if i < after:
					draw_circle(pp, PIP_R, C_TEXT)
				else:
					draw_arc(pp, PIP_R, 0, TAU, 16, C_TEXT, 1.5)
			_draw_life(sock, slot, mid, after)
		if lit:
			draw_arc(CENTER, R_TOWER + 2, a0, a1, 20, C_LIT, 4.0)
		if sock == _ghost_socket:
			_wedge_outline(R_CORE + 4, R_TOWER + 2, a0, a1, C_TEXT, 4.0, false)


## Lever LIFE: a slice with a lifetime shows its END TURNs left as yellow squares along one edge, as they stand AFTER
## this END TURN (a hollow square is the END TURN this one uses up). With none left it expires at
## this END TURN: the slice gets a dashed yellow outline and an hourglass (it still takes this END TURN's hit).
func _draw_life(_sock: int, slot: Dictionary, mid: float, hp_after: int) -> void:
	var full := cfg.life_of(String(slot.kind))
	var life := int(slot.get("life", 0))
	if full <= 0 or life <= 0:
		return
	var left := life - 1
	# A column of squares along the slice's counter-clockwise edge, from the core outward.
	var side := mid - _half() + deg_to_rad(9.0)
	for i in full:
		var pp := CENTER + Vector2.from_angle(side) * (LIFE_R + LIFE_STEP * i)
		var r := Rect2(pp - Vector2(4.5, 4.5), Vector2(9, 9))
		if i < left:
			draw_rect(r.grow(1.5), Color.BLACK)
			draw_rect(r, C_SHOT)
		elif i < life:
			draw_rect(r, C_SHOT, false, 2.0)
	if left == 0 and hp_after > 0:
		var a0 := mid - _half() + 0.04
		var a1 := mid + _half() - 0.04
		_wedge_outline(R_CORE + 4, R_TOWER, a0, a1, C_SHOT, 3.0, true)
		_hourglass(CENTER + Vector2.from_angle(mid + deg_to_rad(19.0)) * 60.0, C_SHOT)


## A small hourglass (two triangles tip to tip): "expires at this END TURN".
func _hourglass(c: Vector2, col: Color) -> void:
	var w := 7.0
	var h := 9.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, -h), c + Vector2(w, -h), c]), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, h), c + Vector2(w, h), c]), col)
	draw_line(c + Vector2(-w - 2, -h), c + Vector2(w + 2, -h), Color.BLACK, 2.0)
	draw_line(c + Vector2(-w - 2, h), c + Vector2(w + 2, h), Color.BLACK, 2.0)


## Drones: body, HP dots, HP number, letter. A drone this END TURN's hit uses up is drawn breaking (cracked, its rim
## broken); a drone a gun leaves within one more shot of the same gun gets the dashed "next" ring with a small skull.
func _draw_enemies() -> void:
	var spent := _spent()
	for e in state.enemies:
		var p := enemy_pos(e)
		var id := int(e.id)
		if _next.has(id):
			_dashed_circle(p, ENEMY_R + 7, C_SHOT, 3.0)
			# No skull: the ring plus a chip with the HP it will have after one more shot.
			var chip := Rect2(p + Vector2(ENEMY_R - 2, -ENEMY_R - 6), Vector2(16, 16))
			draw_rect(chip, Color(0, 0, 0, 0.75))
			draw_rect(chip, C_SHOT, false, 1.5)
			_num(str(maxi(int(e.hp) - 1, 0)), chip.get_center() + Vector2(0, 4), 13, C_SHOT)
		var kind := ProtoSliceRules.drone_kind(e)
		var armored := cfg.drone_hp_of(kind) > cfg.drone_hp
		if armored:
			# A heavy drone: an armored hexagon plate behind the body (it has more HP than a gun's two shots).
			var hexa := PackedVector2Array()
			for k in 6:
				hexa.append(p + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * (ENEMY_R + 6))
			draw_colored_polygon(hexa, C_DRONE.darkened(0.55 if spent.has(id) else 0.25))
			hexa.append(hexa[0])
			draw_polyline(hexa, C_BLOCK, 3.0)
		if spent.has(id):
			draw_circle(p, ENEMY_R, C_DRONE.darkened(0.45))
			_dashed_circle(p, ENEMY_R, C_DRONE.lightened(0.4), 2.0)
			# A crack across the top of the body, clear of the HP number.
			var crack := PackedVector2Array([p + Vector2(-ENEMY_R + 2, -9), p + Vector2(-9, -15), p + Vector2(-2, -8),
					p + Vector2(5, -16), p + Vector2(12, -9), p + Vector2(ENEMY_R - 2, -12)])
			draw_polyline(crack, Color.BLACK, 5.0)
			draw_polyline(crack, C_TEXT, 2.0)
		else:
			draw_circle(p, ENEMY_R, C_DRONE)
			draw_arc(p, ENEMY_R, 0, TAU, 32, C_DRONE.lightened(0.4), 2.0)
		var mx := cfg.drone_hp_of(kind)
		for i in mx:
			var px := p + Vector2((i - (mx - 1) / 2.0) * 9.0, -ENEMY_R - (12 if armored else 7))
			draw_circle(px, 3.5, C_TEXT if i < int(e.hp) else C_DIM.darkened(0.3))
		_num(str(int(e.hp)), p + Vector2(0, 6), 18, C_TEXT)
		_word(ProtoSliceRules.drone_label(int(e.id)), p + Vector2(0, ENEMY_R + 14), 14, C_SHOT)


## Lanes either side of drone `e`'s line to the tower: -1 = the shot lane, +1 = the hit lane.
func _lane_angle(e: Dictionary, lane: int) -> float:
	return (enemy_pos(e) - CENTER).angle() + deg_to_rad(LANE_DEG) * lane


## Where a gun's shot at drone `e` leaves the tower: the shot lane, twice as wide for an OUTER drone so the arrow passes
## beside an INNER drone in the same sector.
func _shot_src(e: Dictionary) -> Vector2:
	var lane := -1.0 if int(e.ring) == ProtoSliceState.INNER else -2.0
	return CENTER + Vector2.from_angle((enemy_pos(e) - CENTER).angle() + deg_to_rad(LANE_DEG) * lane) * (R_TOWER + 6)


## Drones this END TURN's hits use up (id -> true): they hit and are gone (drawn breaking).
func _spent() -> Dictionary:
	var out: Dictionary = {}
	var killed := _killed()
	for ev in preview:
		if ev.type == "hit" and not bool(ev.stays) and not killed.has(int(ev.enemy)):
			out[int(ev.enemy)] = true
	return out


## Slice HP this END TURN's hits take, per socket (socket -> HP).
func _slice_damage() -> Dictionary:
	var out: Dictionary = {}
	for ev in preview:
		if ev.type == "hit" and String(ev.kind) != "":
			out[int(ev.socket)] = int(out.get(int(ev.socket), 0)) + int(ev.damage)
	return out


func _killed() -> Dictionary:
	var killed: Dictionary = {}
	for ev in preview:
		if ev.type == "fire" and bool(ev.kill):
			killed[int(ev.enemy)] = true
	return killed


## The preview's lines, under the drones: shots (yellow), hits (red on an empty socket, light grey on a slice), step
## arrows and ghosts.
func _draw_preview_lines() -> void:
	var killed := _killed()
	for ev in preview:
		var e := state.enemy(int(ev.get("enemy", -1)))
		if e.is_empty():
			continue
		var p := enemy_pos(e)
		match String(ev.type):
			"step":
				if int(ev.step) == 0:
					# Straight in: a chevron on the drone's inner side, pointing at the tower (no ghost to clutter INNER).
					var inward := (CENTER - p).normalized()
					var tipc := p + inward * (ENEMY_R + 34)
					var o := inward.orthogonal()
					var colc := C_DRONE.lightened(0.6)
					draw_line(tipc - inward * 12 + o * 13, tipc, colc, 6.0)
					draw_line(tipc - inward * 12 - o * 13, tipc, colc, 6.0)
					continue
				var g := ghost_pos(int(ev.enemy))
				var col := Color(C_DRONE.lightened(0.35), 0.9)
				_dashed_circle(g, GHOST_R, col)
				var r_arc := _ring_r(ProtoSliceState.OUTER) - ENEMY_R - 5
				var a0 := (p - CENTER).angle()
				var a1 := (g - CENTER).angle()
				var da := wrapf(a1 - a0, -PI, PI)
				if absf(da) > 0.05:
					var start := a0 + signf(da) * (ENEMY_R + 2) / _ring_r(ProtoSliceState.OUTER)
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
			"fire":
				var src := _shot_src(e)
				var dst := p + (src - p).normalized() * (ENEMY_R + 1)
				draw_line(src, dst, C_SHOT, 3.0)
				_arrow_head(dst, dst - src, 10, C_SHOT)
			"hit":
				if killed.has(int(ev.enemy)):
					continue
				var on_slice := String(ev.kind) != ""
				var col := C_BLOCK if on_slice else C_HIT
				var dst := CENTER + Vector2.from_angle(_lane_angle(e, 1)) * (R_TOWER + 3)
				var src := p + (dst - p).normalized() * (ENEMY_R + 1)
				var dirv := (dst - src).normalized()
				draw_line(src, dst - dirv * 8, col, 5.0)
				_arrow_head(dst, dirv, 13, col)


## The preview's numbers, over the drones: shot damage (yellow badge), a skull on a drone the guns kill; for a hit on an
## empty socket the HP it costs (red badge), for a hit on a slice the slice HP it takes (light badge) and a red cross on
## the slice when the hit destroys it.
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
				var src := _shot_src(e)
				var dst := p + (src - p).normalized() * (ENEMY_R + 1)
				var lab := src.lerp(dst, 0.5 if int(e.ring) == ProtoSliceState.INNER else 0.72) - out.orthogonal() * 22
				draw_circle(lab, 11, C_BG)
				draw_arc(lab, 11, 0, TAU, 20, C_SHOT, 2.0)
				_num(str(int(ev.damage)), lab + Vector2(0, 5), 15, C_SHOT)
				if bool(ev.kill):
					draw_circle(p, ENEMY_R - 3, Color(0, 0, 0, 0.55))
					_skull(p + Vector2(0, -3))
			"hit":
				if killed.has(int(ev.enemy)):
					continue
				var dst := CENTER + Vector2.from_angle(_lane_angle(e, 1)) * (R_TOWER + 3)
				var src := p + (dst - p).normalized() * (ENEMY_R + 1)
				var lab := src.lerp(dst, 0.5) + out.orthogonal() * 24
				if String(ev.kind) == "":
					draw_circle(lab, 13, C_BG)
					draw_arc(lab, 13, 0, TAU, 20, C_HIT, 2.0)
					_num("-%d" % int(ev.cost), lab + Vector2(0, 6), 16, C_HIT)
				else:
					draw_rect(Rect2(lab - Vector2(13, 11), Vector2(26, 22)), C_BG)
					draw_rect(Rect2(lab - Vector2(13, 11), Vector2(26, 22)), C_BLOCK, false, 2.0)
					_num("-%d" % int(ev.damage), lab + Vector2(0, 6), 15, C_BLOCK)
					if bool(ev.destroyed):
						_cross(socket_pos(int(ev.socket)), 16, C_HIT)


func _draw_core() -> void:
	var lost := int(preview.back().hp_lost) if not preview.is_empty() else 0
	draw_circle(CENTER, R_CORE, Color("0b0d12"))
	draw_arc(CENTER, R_CORE, 0, TAU, 48, C_HIT if lost > 0 else C_DIM, 3.0)
	_num(("-%d" % lost) if lost > 0 else "0", CENTER + Vector2(0, 12), 34, C_HIT if lost > 0 else C_DIM)


func _button(r: Rect2, label: String, on: bool) -> void:
	draw_rect(r, C_CARD)
	draw_rect(r, C_TEXT if on else C_DIM, false, 2.0)
	_word(label, r.get_center() + Vector2(0, 6), 17, C_TEXT if on else C_DIM)


func _draw_hud() -> void:
	var bar := Rect2(24, 24, 260, 26)
	draw_rect(bar, C_CARD)
	var frac := clampf(float(state.hp) / cfg.start_hp, 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color("3fbf6f"))
	draw_rect(bar, C_TEXT, false, 2.0)
	_num("%d / %d" % [maxi(state.hp, 0), cfg.start_hp], bar.get_center() + Vector2(0, 7), 18, C_TEXT)
	_word("HP", Vector2(bar.end.x + 22, bar.get_center().y + 7), 18, C_TEXT)
	if last_lost > 0:
		_num("-%d" % last_lost, Vector2(bar.end.x + 64, bar.get_center().y + 7), 18, C_HIT)
	var waves_left := state.waves.size() - state.next_wave
	_word("Turn %d" % state.turn, Vector2(70, 82), 16, C_DIM)
	for i in state.waves.size():
		var c := Vector2(24 + 12 + i * 22, 108)
		draw_circle(c, 7, C_DRONE if i >= state.next_wave else C_DIM.darkened(0.4))
	_word("waves to come: %d" % waves_left, Vector2(36 + state.waves.size() * 22 + 64, 113), 13, C_DIM)
	for i in cfg.energy_per_turn:
		var c := Vector2(60, CARD_TOP + 30 + i * 32)
		draw_circle(c, 12, Color("ffe066") if i < state.energy else C_CARD)
		draw_arc(c, 12, 0, TAU, 24, Color("ffe066"), 2.0)
	_word("energy", Vector2(60, CARD_TOP + 14), 13, C_DIM)
	_num("%d | %d" % [state.draw_pile.size(), state.discard.size()], Vector2(160, CARD_TOP + 140), 13, C_DIM)
	_word("deck | discard", Vector2(160, CARD_TOP + 122), 12, C_DIM)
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
	_button(FIGHT_RECT, String(FIGHT_TEXT.get(fight, fight)), true)
	if _note != "":
		_word(_note, Vector2(640, CARD_TOP - 14), 15, Color("ffb070"))


func _end_glyph(c: Vector2) -> void:
	var pts := PackedVector2Array([c + Vector2(-12, -16), c + Vector2(-12, 16), c + Vector2(16, 0)])
	draw_colored_polygon(pts, C_TEXT)


func _draw_cards() -> void:
	for i in state.hand.size():
		var r := card_rect(i)
		var kind: String = state.hand[i]
		var dragging: bool = not _drag.is_empty() and bool(_drag.moved) and int(_drag.hand) == i
		if dragging:
			r.position = _hover_pos - r.size / 2.0
		elif i == selected:
			r.position.y -= 14
		var ok := ProtoSliceRules.why_not(state, cfg, i) == ""
		draw_rect(r, C_CARD if ok else C_CARD.darkened(0.4))
		draw_rect(r, C_LIT if i == selected or dragging else (C_TEXT if ok else C_DIM), false, 3.0 if i == selected else 2.0)
		_card_icon(kind, r.position + Vector2(r.size.x / 2.0, 64), ok)
		_word(String(CARD_TEXT[kind][0]), r.position + Vector2(r.size.x / 2.0, 26), 20, C_TEXT if ok else C_DIM)
		draw_circle(r.position + Vector2(18, 18), 11, Color("ffe066"))
		_num(str(cfg.cost_of(kind)), r.position + Vector2(18, 24), 15, C_BG)
		_num(str(i + 1), r.position + Vector2(r.size.x - 14, 22), 13, C_DIM)
		_word_wrapped(String(CARD_TEXT[kind][1]), Rect2(r.position + Vector2(8, 94), Vector2(r.size.x - 16, 44)), 12,
				C_DIM if not ok else C_TEXT)


## A card's picture: a small wedge like the slice it installs, with its HP pips (digits-free, so it reads with no words).
func _card_icon(kind: String, c: Vector2, ok: bool) -> void:
	var col := _kind_color(kind) if ok else C_DIM
	var pts := PackedVector2Array()
	for k in 9:
		pts.append(c + Vector2.from_angle(lerpf(-PI * 0.75, -PI * 0.25, k / 8.0)) * 34 + Vector2(0, 22))
	for k in range(8, -1, -1):
		pts.append(c + Vector2.from_angle(lerpf(-PI * 0.75, -PI * 0.25, k / 8.0)) * 10 + Vector2(0, 22))
	draw_colored_polygon(pts, col.darkened(0.3))
	if kind == "gun":
		draw_line(c + Vector2(0, 2), c + Vector2(0, -18), col.lightened(0.3), 6.0)
	else:
		draw_arc(c + Vector2(0, 22), 28, -PI * 0.72, -PI * 0.28, 12, col.lightened(0.45), 6.0)
	# The slice's HP as the same white pips the tower draws on an installed slice (on the slice art, not a cost).
	var full := cfg.hp_of(kind)
	for i in full:
		var pp := c + Vector2((i - (full - 1) / 2.0) * 14.0, 6)
		draw_circle(pp, PIP_R + 1, Color.BLACK)
		draw_circle(pp, PIP_R, C_TEXT if ok else C_DIM)
	_word("HP", c + Vector2((full - 1) * 7.0 + 22, 11), 11, C_TEXT if ok else C_DIM)


func _draw_outcome() -> void:
	if state.outcome == "":
		return
	var won := state.outcome == "won"
	draw_rect(Rect2(CENTER.x - 210, CENTER.y - 40, 420, 80), Color(0, 0, 0, 0.75))
	_word("WON" if won else "LOST", CENTER + Vector2(0, 8), 34, Color("3fbf6f") if won else C_HIT)
	_word("R restarts, New seed for another", CENTER + Vector2(0, 32), 14, C_TEXT)


func _draw_tooltip() -> void:
	if (not _drag.is_empty() and bool(_drag.moved)) or _hover_pos.x < 0:
		return
	var text := tooltip_at(_hover_pos)
	if text == "":
		return
	var w := minf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16, 1100)
	var p := _hover_pos + Vector2(16, 16)
	p.x = minf(p.x, size.x - w - 4)
	p.y = minf(p.y, size.y - 34)
	draw_rect(Rect2(p, Vector2(w, 26)), Color(0, 0, 0, 0.85))
	draw_string(_font, p + Vector2(8, 18), text, HORIZONTAL_ALIGNMENT_LEFT, w - 12, 15, C_TEXT)


## The hover text at `pos` ("" = none): names the thing and gives its numbers.
func tooltip_at(pos: Vector2) -> String:
	var h := hit(pos)
	match String(h.get("kind", "")):
		"card":
			var kind: String = state.hand[int(h.hand)]
			var why := ProtoSliceRules.why_not(state, cfg, int(h.hand))
			return "%s card, %d energy: %s%s" % [CARD_TEXT[kind][0], cfg.cost_of(kind), CARD_TEXT[kind][1],
					("  (%s)" % why) if why != "" else ""]
		"incoming":
			var d: Dictionary = ProtoSliceRules.incoming(state)[int(h.get("index", 0))]
			var k := String(d.get("kind", ProtoSliceConfig.BASE_DRONE))
			return "Next wave: a %s (%d HP) appears here on OUTER at END TURN" % [String(DRONE_TEXT.get(k, k)).to_lower(),
					cfg.drone_hp_of(k)]
		"end":
			return "END TURN: guns fire, INNER drones hit, OUTER steps in, next wave appears"
		"undo":
			return "Undo the last card this turn"
		"restart":
			return "Restart this fight (seed %d)" % seed
		"new_seed":
			return "A new fight (seed %d)" % (seed + 1)
		"fight":
			return "Playing %s; click to switch to %s (same seed)" % [FIGHT_TEXT.get(fight, fight),
					FIGHT_TEXT.get(next_fight(), next_fight())]
		"deck":
			return ("Deck %d | discard %d: cards left to draw | cards played or discarded. You draw to %d each turn; when "
					+ "the deck runs out the discard is shuffled into it") % [state.draw_pile.size(), state.discard.size(),
					cfg.hand_size]
		"enemy":
			return _enemy_text(int(h.enemy))
		"ghost":
			return "Where this drone stands after it steps in (INNER)"
		"socket":
			return _socket_text(int(h.socket))
		"core":
			return "HP lost this END TURN: %d" % (int(preview.back().hp_lost) if not preview.is_empty() else 0)
	if _active_card() >= 0:
		return "Pick a socket for %s (right click cancels)" % CARD_TEXT[state.hand[_active_card()]][0]
	return ""


func _enemy_text(id: int) -> String:
	var e := state.enemy(id)
	var kind := ProtoSliceRules.drone_kind(e)
	var parts: Array = ["%s %s, %d/%d HP" % [String(DRONE_TEXT.get(kind, kind.capitalize())),
			ProtoSliceRules.drone_label(id), int(e.hp), cfg.drone_hp_of(kind)]]
	if cfg.drone_hit_of(kind) != 1:
		parts.append("hits for %d" % cfg.drone_hit_of(kind))
	if int(e.ring) == ProtoSliceState.OUTER:
		parts.append("OUTER, steps in to sector %d" % posmod(int(e.sector) + int(e.step), cfg.sectors))
	else:
		parts.append("INNER, hits socket %d this END TURN" % int(e.sector))
	for ev in preview:
		if ev.type == "fire" and int(ev.enemy) == id:
			parts.append("gun hits it for %d%s" % [int(ev.damage), " (dies)" if bool(ev.kill) else ""])
		if ev.type == "hit" and int(ev.enemy) == id:
			var spent := "" if bool(ev.stays) else "; the drone is spent by its hit"
			if String(ev.kind) == "":
				parts.append("empty socket: costs you %d HP%s" % [int(ev.cost), spent])
			else:
				parts.append("%s %d->%d HP%s%s" % [CARD_TEXT[String(ev.kind)][0], int(ev.slice_hp),
						maxi(int(ev.slice_hp) - int(ev.damage), 0), ", destroyed" if bool(ev.destroyed) else "", spent])
	if ProtoSliceRules.next_kills(state, cfg).has(id):
		parts.append("this END TURN leaves it one shot from dead, facing the same GUN (ring: next)")
	return ", ".join(parts)


func _socket_text(sock: int) -> String:
	var slot: Dictionary = state.sockets[sock]
	var kind := String(slot.kind)
	var t := ""
	if kind == "":
		t = "Socket %d, empty: a hit here costs %d HP" % [sock, cfg.breach_cost]
	elif kind == "gun":
		t = "Socket %d, GUN %d/%d HP: fires %d at %s in sector %d" % [sock, int(slot.hp), cfg.hp_of(kind),
				cfg.gun_damage, "every drone" if cfg.gun_fires_all else "the nearest drone", sock]
	else:
		t = "Socket %d, SHIELD %d/%d HP: a drone hit takes %d HP of it, not yours" % [sock, int(slot.hp), cfg.hp_of(kind),
				cfg.drone_hit]
	if kind != "" and int(slot.get("life", 0)) > 0:
		var left := int(slot.life) - 1
		t += (", expires at this END TURN (after the hits)" if left == 0
				else ", %d more END TURN%s after this one" % [left, "" if left == 1 else "s"])
	var hand := _active_card()
	if hand >= 0:
		var r := install_result({"hand": hand, "socket": sock})
		var verb := "install" if kind == "" else "replace with"
		t += "  | click: %s %s, END TURN then costs %d HP" % [verb, CARD_TEXT[state.hand[hand]][0], int(r.get("lost", 0))]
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


func _dashed_circle(c: Vector2, r: float, col: Color, width: float = 2.0) -> void:
	var n := 12
	for i in n:
		var a0 := TAU * i / n
		draw_arc(c, r, a0, a0 + TAU / n * 0.55, 6, col, width)


func _cross(c: Vector2, s: float, col: Color) -> void:
	draw_line(c + Vector2(-s, -s), c + Vector2(s, s), Color.BLACK, 8.0)
	draw_line(c + Vector2(-s, s), c + Vector2(s, -s), Color.BLACK, 8.0)
	draw_line(c + Vector2(-s, -s), c + Vector2(s, s), col, 5.0)
	draw_line(c + Vector2(-s, s), c + Vector2(s, -s), col, 5.0)


func _skull(c: Vector2, k: float = 1.0) -> void:
	draw_circle(c, 10 * k, Color.WHITE)
	draw_rect(Rect2(c + Vector2(-6, 5) * k, Vector2(12, 7) * k), Color.WHITE)
	draw_circle(c + Vector2(-4, -1) * k, 3 * k, Color.BLACK)
	draw_circle(c + Vector2(4, -1) * k, 3 * k, Color.BLACK)
	draw_line(c + Vector2(-2, 9) * k, c + Vector2(-2, 12) * k, Color.BLACK, 1.5)
	draw_line(c + Vector2(2, 9) * k, c + Vector2(2, 12) * k, Color.BLACK, 1.5)
