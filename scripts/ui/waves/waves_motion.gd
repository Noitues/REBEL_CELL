class_name WavesMotion
extends Control
## MO1 (PB-V2-002 M1, M2, M6): the Waves fight's motion. The session already holds the result of a play or an END TURN:
## this only replays it, from the state kept just before `session.act` to the one after, on a copy of the board the
## spinner draws (`WavesSpinner.motion_state`) and with the HUD's numbers held (`WavesHud.hold`) until their hit lands.
## View only: it never changes the session, and every timing is an entry of `content/config/ui_motion.tres` read through
## `Motion` (headless, reduce effects or an entry switched off: the end state at once).
##
## MO3 (PB-V2-004 M1-M3, PB-V2-005 M1-M4): one hit language, read as cause -> target -> effect at half size:
## - the target is MARKED (an outline outside it, `waves_mark_lead`) before the hit leaves or the card lands;
## - the hit's flash HOLDS at full strength (`waves_hit_hold`, >= 0.25 s) before it fades;
## - its number pops ON the target and stays there (`waves_hit_number`), never drifting off it;
## - a kill stays where it was, red and crossed out, then fades (`waves_kill_fade`); a unit spent (fired, landed) fades
##   the same way uncrossed;
## - a block (a Brace laid, a landing absorbed) draws a guard on the slices it covers (`waves_guard`) with its number
##   behind the shield glyph; damage that gets through rings the tower red (`waves_hurt`).
##
## - A card play: a copy of the card flies from its hand slot to its (marked) target and slaps (CardFx), then the effect
##   reads there in that language; Nudge / Spin show the old tower as a ghost with an arrow to where each slice went
##   before the tower turns (`waves_turn_lead`, `waves_turn_ghost`). Short motion answering the player (STYLE_GUIDE 5.5):
##   a press completes it and goes on to what it presses.
## - The END TURN replay, one beat at a time in the log's order (`waves_beat`, compressed to fit `waves_replay_budget`):
##   each gun's shot (its slice pulses, its target marked, the shot, the hit), REPAIR, each landing (the lander marked,
##   its strike on the slice, what was blocked and what got through), the rings step in (the next wave fades in from just
##   outside, `waves_wave_enter`), Scorch, and last the run HP change for the turn at the HUD (`waves_hp_beat`).
##   MotionSkip: a press completes the replay and is consumed (`motion_keeps` keeps the whole fight).
## - A fight's end: the VICTORY / DEFEAT stamp, then the stars one by one.

## The board's shown state changed (the fight redraws its strips and HUD from `strip_state`).
signal shown_changed
## Every motion ended (played out or completed by a press).
signal finished

## The star stamps under the result word: px between two and below the word (layout, not motion).
const STAR_SPACING := 46.0
const STAR_DROP := 52.0
## The bump shake swings this many times across its seconds.
const SHAKE_SWINGS := 2.0
## F3 (PB-V2-004 M3): the fight's floating numbers, px at text 1.0. A tester sees the window at half size on a contact sheet:
## the kit's 30 px number read as tiny; the fight's own numbers are this big (one focal number per beat).
const NUMBER_FONT_PX := 44
## MO3: a slice's guard is drawn at this alpha (its width is `waves_guard`'s amplitude).
const GUARD_ALPHA := 0.95
## MO3: the band of the number at the tower's hub (what got through to run HP; one at a time).
const HUB_BAND := "hub"

var spinner: WavesSpinner
var hud: WavesHud
var hand: WavesHand
var rules: WavesRules
var look: WavesLookData
## What a press during the END TURN replay keeps (the whole fight): it completes the replay and does nothing else.
var keep_root: Node
## The CombatFxLayer the numbers, lines, bursts and stamps play on.
var fx: CombatFxLayer
## True while the END TURN replay plays (presses are consumed); false for a card's short motion.
var replaying: bool = false
## Seconds the last motion was scheduled to take at the current speed (tests and the replay's budget check).
var seconds_total: float = 0.0
## MO3: the last motion's beats as scheduled, in time order: {t (s from its start), kind ("hit", "land", "repair",
## "step", "hp"), id (the unit struck or landing; -1 for none), sector}. Tests read it; nothing else does.
var schedule: Array[Dictionary] = []

var _tween: Tween = null
var _copies: Array[Node] = []
var _after: WavesState = null
var _strip: WavesState = null
var _result: Dictionary = {}
var _result_shown: bool = false
var _land_left: Dictionary = {}
var _shake_age: Dictionary = {}
## MO3: running holds-then-fades, {key, set (Callable(alpha); 0 = gone), amp, hold, fade, age}.
var _fades: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _ready() -> void:
	MotionSkip.register(self)
	fx = CombatFxLayer.new()
	fx.name = "WavesFx"
	add_child(fx)


## Wires the views it moves (call once the fight's views are built).
func setup(p_spinner: WavesSpinner, p_hud: WavesHud, p_hand: WavesHand, p_look: WavesLookData, p_keep: Node) -> void:
	spinner = p_spinner
	hud = p_hud
	hand = p_hand
	look = p_look
	keep_root = p_keep


## A new fight: every motion ends and the last fight's result word goes.
func reset(p_rules: WavesRules) -> void:
	rules = p_rules
	_result = {}
	complete_motion()
	if fx != null:
		fx.clear()
		fx.release_word()


## True while a motion plays.
func playing() -> bool:
	return _tween != null and _tween.is_valid()


## While the END TURN replay plays: the state the strips show (the one before it until the rings step), else null.
func strip_state() -> WavesState:
	return _strip if playing() else null


# ---- MotionSkip -----------------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not playing():
		return
	if replaying:
		MotionSkip.handle(event, self)
	elif MotionSkip.is_press(event) and not MotionSkip.pause_open(self):
		_finish(true)  # a card's short motion: the press completes it and goes on to what it presses (STYLE_GUIDE 5.5)


## MotionSkip: a motion plays.
func motion_running() -> bool:
	return playing()


## MotionSkip: the END TURN replay keeps every press on the fight (a click that ends it never also plays the next turn).
func motion_keeps() -> Array:
	return [keep_root] if replaying and keep_root != null else []


## MotionSkip: the end state at once.
func complete_motion() -> void:
	if playing():
		_finish(true)


func _finish(skipped: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	for n in _copies:
		if is_instance_valid(n):
			n.queue_free()
	_copies.clear()
	if skipped and fx != null:
		fx.clear()
	if not _result.is_empty() and not _result_shown:
		_show_result(true)
	_fades.clear()
	if spinner != null:
		spinner.clear_motion()
	if hud != null:
		Motion.stop(hud.bar_label())
		hud.release()
	if hand != null:
		hand.modulate.a = 1.0
	replaying = false
	_strip = null
	_after = null
	_land_left = {}
	_shake_age = {}
	set_process(false)
	shown_changed.emit()
	finished.emit()


func _process(delta: float) -> void:
	if not playing() or spinner == null:
		set_process(false)
		return
	for f in _fades.duplicate():
		f["age"] = float(f["age"]) + delta
		var age := float(f["age"])
		var hold := float(f["hold"])
		var v := float(f["amp"])
		if age > hold:
			v *= 1.0 - (age - hold) / maxf(float(f["fade"]), CombatFxLayer.MIN_SPAN)
		if v <= 0.0:
			_fades.erase(f)
			(f["set"] as Callable).call(0.0)
		else:
			(f["set"] as Callable).call(v)
	var dur := maxf(Motion.seconds(&"waves_bump_shake"), CombatFxLayer.MIN_SPAN)
	for uid in _shake_age.keys():
		var age := float(_shake_age[uid]) + delta
		if age >= dur:
			_shake_age.erase(uid)
			spinner.unit_shake.erase(uid)
			continue
		_shake_age[uid] = age
		spinner.unit_shake[uid] = Motion.shake_px(&"waves_bump_shake") * sin(age / dur * TAU * SHAKE_SWINGS) * (1.0 - age / dur)
	spinner.queue_redraw()


## MO3: `set` shows `amp` at once, holds it `hold` seconds, then fades it to 0 over `fade` (set(0) = gone). A new fade
## under the same `key` replaces the running one.
func _fade(key: String, setter: Callable, amp: float, hold: float, fade: float) -> void:
	for f in _fades.duplicate():
		if String(f["key"]) == key:
			_fades.erase(f)
	_fades.append({"key": key, "set": setter, "amp": amp, "hold": hold, "fade": fade, "age": 0.0})
	setter.call(amp)
	spinner.queue_redraw()


## A setter for one key of one of the spinner's alpha dictionaries (0 erases it).
static func _dict_setter(d: Dictionary, k: Variant) -> Callable:
	return func(v: float) -> void:
		if v <= 0.0:
			d.erase(k)
		else:
			d[k] = v


func _begin(before: WavesState, after: WavesState, result: Dictionary) -> void:
	complete_motion()
	_after = after
	_result = result
	_result_shown = false
	schedule = []
	spinner.motion_state = before.duplicate_state()
	_tween = create_tween().set_parallel(true)
	set_process(true)


func _at(t: float, c: Callable) -> void:
	_tween.tween_callback(c).set_delay(maxf(t, 0.0))


func _end_at(t: float) -> void:
	seconds_total = maxf(t, 0.0)
	_tween.tween_callback(_finish.bind(false)).set_delay(maxf(t, 0.0))


func _note(t: float, kind: String, id: int = -1, sector: int = -1) -> void:
	schedule.append({"t": t, "kind": kind, "id": id, "sector": sector})


# ---- the hit language (MO3) -----------------------------------------------------------------------------------------

## Seconds a hit takes to read after its impact: the flash's hold, then the longer of its fade and a kill's.
func _hit_tail() -> float:
	return Motion.seconds_live(&"waves_hit_hold") + maxf(Motion.seconds_live(&"waves_hit_flash"), Motion.seconds_live(&"waves_kill_fade"))


## Unit `uid` is marked as the next target for `seconds` in `col` (gone at once after).
func _mark(uid: int, col: Color, seconds: float) -> void:
	if not Motion.live(&"waves_mark_lead") or seconds <= 0.0:
		return
	spinner.mark_color[uid] = col
	_fade("mark:%d" % uid, _dict_setter(spinner.unit_mark, uid), Motion.amplitude(&"waves_mark_lead"), seconds, CombatFxLayer.MIN_SPAN)


## Unit `uid` is struck: its flash holds, then fades.
func _flash_unit(uid: int) -> void:
	if Motion.live(&"waves_hit_flash"):
		_fade("uf:%d" % uid, _dict_setter(spinner.unit_flash, uid), Motion.amplitude(&"waves_hit_hold"),
			Motion.seconds_live(&"waves_hit_hold"), Motion.seconds(&"waves_hit_flash"))


## Tower slice `i` is struck (`held`: a hit, its flash holds) or pulses (REPAIR, a gun firing: a short pulse).
func _flash_slice(i: int, held: bool) -> void:
	if not Motion.live(&"waves_slice_pulse"):
		return
	if held:
		_fade("sf:%d" % i, _dict_setter(spinner.slice_flash, i), Motion.amplitude(&"waves_hit_hold"), Motion.seconds_live(&"waves_hit_hold"),
			Motion.seconds(&"waves_slice_pulse"))
	else:
		_fade("sf:%d" % i, _dict_setter(spinner.slice_flash, i), Motion.amplitude(&"waves_slice_pulse"), 0.0, Motion.seconds(&"waves_slice_pulse"))


## Tower slice `i`'s guard (a Brace laid, a landing blocked): drawn on the bezel, held, then faded.
func _guard(i: int) -> void:
	if not Motion.live(&"waves_guard"):
		return
	spinner.guard_px = Motion.amplitude(&"waves_guard")
	_fade("sg:%d" % i, _dict_setter(spinner.slice_guard, i), GUARD_ALPHA, Motion.seconds_live(&"waves_hit_hold"), Motion.seconds(&"waves_guard"))


## Damage got through to run HP: the red ring round the tower.
func _hurt() -> void:
	if not Motion.live(&"waves_hurt"):
		return
	_fade("hurt", func(v: float) -> void: spinner.tower_hurt = v, Motion.amplitude(&"waves_hurt"), Motion.seconds_live(&"waves_hit_hold"),
		Motion.seconds(&"waves_hurt"))


## Unit `uid` leaves the board where it is drawn now: killed (`crossed`, red, crossed out, held then faded) or spent (in
## `col`, fading at once). Call it while the unit is still on the drawn board.
func _leave(uid: int, crossed: bool, col: Color) -> void:
	if not Motion.live(&"waves_kill_fade"):
		return
	var g := spinner.unit_geom(uid)
	if g.is_empty():
		return
	g["color"] = look.bad if crossed else col
	g["x"] = crossed
	g["a"] = 1.0
	spinner.dying[uid] = g
	var d := spinner.dying
	var setter := func(v: float) -> void:
		if v <= 0.0:
			d.erase(uid)
		elif d.has(uid):
			d[uid]["a"] = v
	_fade("die:%d" % uid, setter, Motion.amplitude(&"waves_kill_fade"), Motion.seconds_live(&"waves_hit_hold") if crossed else 0.0,
		Motion.seconds(&"waves_kill_fade"))


## A hit's number ON its target (`at`, global), big and staying there; `icon` >= 0 puts a slice glyph before it (a block).
## `band`: the target's spot; a new number there replaces the one resting (numbers never pile on one target).
func _number_on(at: Vector2, text: String, color: Color, band: String, icon: int = -1) -> void:
	if at == Vector2.INF:
		return
	fx.number(at, text, color, &"waves_hit_number", Vector2.UP, false, -1.0, roundi(NUMBER_FONT_PX * Settings.text_scale), band, 0.0, icon)


## The bands a number rests in: a unit's, a slice's rim, the hub (run HP got through).
static func _unit_band(uid: int) -> String:
	return "u%d" % uid


static func _slice_band(i: int) -> String:
	return "s%d" % i


## A floating number at the fight's size (NUMBER_FONT_PX) drifting along `dir` (RAM, run HP on the HUD).
func _num(at: Vector2, text: String, color: Color, id: StringName, dir: Vector2 = Vector2.UP) -> void:
	fx.number(at, text, color, id, dir, false, -1.0, roundi(NUMBER_FONT_PX * Settings.text_scale))


# ---- a card play ----------------------------------------------------------------------------------------------------

## Replays card play `a` from `before` to `after` (its `events`): `card` is a copy of its hand button (this node takes it)
## at `from` (global). `result` is {won, stars} when the play ended the fight, else {}.
func card_play(before: WavesState, after: WavesState, a: WavesAction, events: Array[Dictionary], from: Rect2, card: Control,
		result: Dictionary = {}) -> void:
	if spinner == null or rules == null or not Motion.animating():
		if card != null:
			card.free()
		if not result.is_empty():
			_result = result
			_result_shown = false
			_show_result(true)
		return
	_begin(before, after, result)
	var d := rules.card(a.card)
	hud.hold({"ram": before.ram, "hp": before.run_hp})
	var target := _card_target(a, d)
	var t_slap := _fly_card(card, from, target)
	# MO3: the target is marked from the card's launch until it lands
	if d.effect in [WavesCardData.Effect.STRIKE, WavesCardData.Effect.TRIGGER, WavesCardData.Effect.SHOVE, WavesCardData.Effect.PULL]:
		_mark(a.target, look.trigger_path if d.effect == WavesCardData.Effect.TRIGGER else look.accent,
			maxf(t_slap, Motion.seconds_live(&"waves_mark_lead")))
	var cost := d.ram if d != null else 0
	_at(t_slap, _ram_tick.bind(before.ram - cost, -cost))
	var t_end := t_slap
	match d.effect:
		WavesCardData.Effect.TURN:
			_at(t_slap, _show_after)
			var lead := Motion.seconds_live(&"waves_turn_lead")
			var turn := Motion.seconds_live(&"waves_turn")
			var ghost := Motion.seconds_live(&"waves_turn_ghost")
			if turn > 0.0:
				var e := Motion.entry(&"waves_turn")
				_at(t_slap, _start_turn.bind(-float(a.target), lead + turn, ghost))
				_tween.tween_method(_set_tower_turn, -float(a.target), 0.0, turn).set_delay(t_slap + lead).set_ease(e.ease).set_trans(e.trans)
			t_end = t_slap + lead + turn + ghost
		WavesCardData.Effect.TWIST:
			_at(t_slap, _show_after)
			var lean := Motion.seconds_live(&"waves_twist_nudge")
			if lean > 0.0:
				_tween.tween_method(_set_lean.bind(a.target, float(a.direction) * Motion.amplitude(&"waves_twist_nudge")), 0.0, 1.0,
					lean).set_delay(t_slap)
			_at(t_slap, _pulse_point.bind(target, look.target))
			t_end = t_slap + lean
		WavesCardData.Effect.TRIGGER:
			t_end = _trigger(a, events, t_slap)
		_:
			_at(t_slap, _apply_diff.bind(a))
			var slide := Motion.seconds_live(&"waves_unit_slide")
			if slide > 0.0 and (d.effect == WavesCardData.Effect.SHOVE or d.effect == WavesCardData.Effect.PULL):
				_slide_from(t_slap, slide, &"waves_unit_slide")
			if d.effect == WavesCardData.Effect.SCORCH:
				_at(t_slap, func() -> void: fx.stamp(target, "^", look.scorch, Motion.seconds(&"number_float")))
			if d.effect == WavesCardData.Effect.BRACE:
				var slice_at := spinner.slice_point(a.target)
				_at(t_slap, func() -> void:
					fx.word_stamp(slice_at, tr("BRACED"), look.barrier, Motion.seconds_live(&"waves_hit_hold") + Motion.seconds(&"waves_guard"),
						look.tower_r * 2.0))
				t_end = t_slap + Motion.seconds_live(&"waves_hit_hold") + Motion.seconds_live(&"waves_guard")
			_note(t_slap, "effect", a.target)
			t_end = maxf(t_end, t_slap + maxf(slide, _hit_tail()))
	_at(t_end, func() -> void: hud.hold({}))
	_end_at(_result_time(t_end))


## Where the card flies (global): its unit, ring, cell or slice; the hub for a card with no target.
func _card_target(a: WavesAction, d: WavesCardData) -> Vector2:
	var p := Vector2.INF
	match d.effect:
		WavesCardData.Effect.STRIKE, WavesCardData.Effect.TRIGGER, WavesCardData.Effect.SHOVE, WavesCardData.Effect.PULL:
			p = spinner.unit_point(a.target)
		WavesCardData.Effect.TWIST:
			p = spinner.ring_point(a.target)
		WavesCardData.Effect.SCORCH:
			p = spinner.cell_point(a.target, rules.config.rings - 1)
		WavesCardData.Effect.BRACE:
			p = spinner.slice_point(a.target)
	return p if p != Vector2.INF else spinner.hub_point()


## The card's copy flies from `from` to `to` (card_play), slaps (card_stamp, CardFx's squash) and fades
## (waves_card_fade). Returns the seconds until its effect plays (the slap's end).
func _fly_card(card: Control, from: Rect2, to: Vector2) -> float:
	if card == null:
		return 0.0
	if not Motion.live(&"card_play"):
		card.free()
		return 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.focus_mode = Control.FOCUS_NONE
	add_child(card)
	move_child(fx, -1)
	_copies.append(card)
	card.size = from.size
	card.pivot_offset = from.size * 0.5
	card.position = from.position - get_global_rect().position
	var fly := Motion.seconds(&"card_play")
	var fe := Motion.entry(&"card_play")
	var grow := Motion.amplitude(&"card_play")
	var end_pos := to - get_global_rect().position - from.size * 0.5
	_tween.tween_property(card, "position", end_pos, fly).set_ease(fe.ease).set_trans(fe.trans)
	_tween.tween_property(card, "scale", Vector2.ONE * grow, fly * CombatFxLayer.CARD_GROW_SHARE).set_ease(CombatFxLayer.CARD_GROW_EASE)
	var stamp := Motion.seconds_live(&"card_stamp")
	if stamp > 0.0:
		_tween.tween_method(_slap_step.bind(card, grow), 0.0, 1.0, stamp).set_delay(fly)
	var fade := Motion.seconds_live(&"waves_card_fade")
	if fade > 0.0:
		var e := Motion.entry(&"waves_card_fade")
		_tween.tween_property(card, "modulate:a", Motion.amplitude(&"waves_card_fade"), fade).set_delay(fly + stamp).set_ease(e.ease).set_trans(e.trans)
	_at(fly + stamp + fade, func() -> void: card.visible = false)
	return fly + stamp


static func _slap_step(p: float, card: Control, size: float) -> void:
	if is_instance_valid(card):
		card.scale = CardFx.slap_scale(p) * lerpf(size, 1.0, minf(1.0, p / CombatFxLayer.SLAP_SHRINK_SHARE))


## MO3: a Nudge / Spin lands: the tower is drawn at its old angle (`from` sectors off), its ghost and the arrows to each
## slice's new place show (held `hold` s while it waits and turns, then faded over `fade`).
func _start_turn(from: float, hold: float, fade: float) -> void:
	spinner.tower_turn = from
	spinner.tower_ghost = from
	if Motion.live(&"waves_turn_ghost"):
		_fade("ghost", func(v: float) -> void: spinner.ghost_alpha = v, Motion.amplitude(&"waves_turn_ghost"), hold, fade)
	spinner.queue_redraw()


func _set_tower_turn(v: float) -> void:
	spinner.tower_turn = v
	spinner.queue_redraw()


func _set_lean(p: float, ring: int, amount: float) -> void:
	spinner.ring_turn[ring] = amount * sin(PI * p)
	spinner.queue_redraw()


func _set_slide(p: float) -> void:
	spinner.slide_p = p
	spinner.queue_redraw()


## Schedules the slide clock (the slides themselves are set by the callback at `t`).
func _slide_from(t: float, seconds: float, id: StringName) -> void:
	var e := Motion.entry(id)
	_tween.tween_method(_set_slide, 0.0, 1.0, seconds).set_delay(t).set_ease(e.ease).set_trans(e.trans)


## RAM after the play shows on the HUD with its tick (a number by RAM, the bar bumps).
func _ram_tick(ram: int, delta: int) -> void:
	var h := hud.held.duplicate()
	h["ram"] = ram
	hud.hold(h)
	if delta == 0:
		return
	_num(hud.bar_point(WavesHud.PART_RAM), "%+d" % delta, look.accent if delta < 0 else look.good, &"ram_spend_float", Vector2.DOWN)
	Motion.pop(hud.bar_label(), &"sticky_bump")


func _show_after() -> void:
	spinner.motion_state = _after.duplicate_state()
	spinner.queue_redraw()


func _pulse_point(at: Vector2, color: Color) -> void:
	fx.ring(at, look.ring_w * 0.5, color, &"card_slap_ring")


## The board jumps to the result with what changed read out in the hit language: a struck unit's flash holds and its
## number sits on it; a killed one stays crossed out where it was; the moved slide from where they were (`slides`), a
## bump shakes both units; a slice's loss reads on it, a new Brace guards it, run HP drops on the HUD.
func _apply_diff(a: WavesAction) -> void:
	var prev := spinner.motion_state
	var next := _after.duplicate_state()
	var at := {}
	for uid in _unit_ids(prev):
		at[uid] = spinner.unit_point(uid)
	var where_prev := _places(prev)
	var where_next := _places(next)
	var killed: Array = []
	for uid in where_prev:
		if not where_next.has(uid) or (uid == next.adjuster.id and next.adjuster.hp <= 0):
			killed.append(uid)
	IdSort.sort_ids(killed)
	for uid in killed:
		_leave(uid, true, look.bad)  # drawn where it stood (the board is still the old one)
	spinner.motion_state = next
	var slid := {}
	for uid in where_prev:
		var p0: Vector2i = where_prev[uid]
		var u0 := _unit(prev, uid)
		if killed.has(uid):
			if u0 != null and u0.hp > 0:
				_number_on(at[uid], "-%d" % (u0.hp + u0.barrier), look.bad, _unit_band(uid))
				fx.burst(at[uid], look.bad, &"effect_burst")
			continue
		var u1 := _unit(next, uid)
		var lost := (u0.hp + u0.barrier) - (u1.hp + u1.barrier)
		var p1: Vector2i = where_next[uid]
		if p1 != p0 and uid != next.adjuster.id:
			slid[uid] = {"from": Vector2(p0.x, p0.y), "to": Vector2(p1.x, float(p0.y + _shortest(p1.y - p0.y)))}
		if lost > 0:
			_flash_unit(uid)
			_number_on(at[uid], "-%d" % lost, look.accent, _unit_band(uid))
			if a != null and rules.card(a.card).effect == WavesCardData.Effect.SHOVE and p1 == p0 and Motion.live(&"waves_bump_shake"):
				_shake_age[uid] = 0.0
	if not slid.is_empty():
		spinner.slides = slid
		spinner.slide_p = 0.0
	for i in prev.tower.size():
		var lost_s := prev.tower[i].hp - next.tower[i].hp
		if lost_s != 0:
			_flash_slice(i, lost_s > 0)
			_number_on(spinner.slice_point(i, true), "%+d" % -lost_s, look.bad if lost_s > 0 else look.good, _slice_band(i))
		if i < next.brace.size() and next.brace[i] > 0 and (i >= prev.brace.size() or prev.brace[i] == 0):
			_guard(i)
			_flash_slice(i, true)
	if next.run_hp < prev.run_hp:
		_hurt()
		_number_on(spinner.hub_point(), "-%d" % (prev.run_hp - next.run_hp), look.bad, HUB_BAND)
	_run_hp(int(hud.held.get("hp", prev.run_hp)), next.run_hp)
	spinner.queue_redraw()


## A Trigger: the fired unit (marked while the card flies) leaves its ring, spent, and its hit travels inward to what it
## strikes (shots); each struck unit reads at the impact in the hit language. Returns when its motion ends.
func _trigger(a: WavesAction, events: Array[Dictionary], t: float) -> float:
	var src := _find(spinner.motion_state, a.target)
	var src_ring: int = src[0] if not src.is_empty() else rules.config.trigger_ring
	var lines: Array = []
	for e in events:
		var s := int(e.get("sector", 0))
		if e["type"] == "trigger_unit":
			lines.append([spinner.cell_point(s, src_ring), spinner.cell_point(s, int(e["ring"]))])
			_note(t, "hit", int(e["target_id"]), s)
		elif e["type"] == "trigger_tower":
			lines.append([spinner.cell_point(s, src_ring), spinner.bezel_point(s)])
			_note(t, "land", -1, s)
	var src_at := spinner.unit_point(a.target)
	_at(t, func() -> void:
		_leave(a.target, false, look.trigger_path)
		var ms := spinner.motion_state
		var f := _find(ms, a.target)
		if not f.is_empty():
			ms.rings[int(f[0])].remove(a.target)
		if src_at != Vector2.INF:
			fx.burst(src_at, look.trigger_path, &"effect_burst")
		for l in lines:
			fx.hit_line(l[0], l[1], look.trigger_path, "", "", 1.0, &"waves_shot")
		spinner.queue_redraw())
	var impact := t + (CombatFxLayer.impact_seconds(&"waves_shot") if not lines.is_empty() else 0.0)
	_at(impact, _apply_diff.bind(null))
	_at(impact, _refund_tick)
	return impact + _hit_tail()


## A kill's refund shows on RAM as the hit that paid it lands.
func _refund_tick() -> void:
	var shown := int(hud.held.get("ram", _after.ram))
	if shown != _after.ram:
		_ram_tick(_after.ram, _after.ram - shown)


# ---- END TURN -------------------------------------------------------------------------------------------------------

## Replays END TURN from `before` to `after` (the next turn drawn) through its event log `events`, one beat at a time.
## `result` is {won, stars} when it ended the fight, else {}.
func end_turn(before: WavesState, after: WavesState, events: Array[Dictionary], result: Dictionary = {}) -> void:
	if spinner == null or rules == null or not Motion.animating():
		if not result.is_empty():
			_result = result
			_result_shown = false
			_show_result(true)
		return
	_begin(before, after, result)
	replaying = true
	_strip = before
	hud.hold({"ram": before.ram, "hp": before.run_hp, "turn": before.turn, "frozen": true})
	if Motion.live(&"waves_replay_dim"):
		hand.modulate.a = Motion.amplitude(&"waves_replay_dim")
	var fires := _of(events, "fire")
	var repairs := _of(events, "repair")
	var lands := _of(events, "land")
	var scorches := _of(events, "scorch")
	var phase := Motion.seconds_live(&"waves_phase_gap")
	var lead := Motion.seconds_live(&"waves_mark_lead")
	var fly := CombatFxLayer.impact_seconds(&"waves_shot")
	var step := Motion.seconds_live(&"waves_ring_step")
	var scorch_t := Motion.seconds_live(&"waves_hit_hold") if not scorches.is_empty() else 0.0
	var hp_t := Motion.seconds_live(&"waves_hp_beat") if after.run_hp != before.run_hp else 0.0
	# the beat: full length when it fits the budget, else compressed (never under the guns' and landings' floors); a
	# miss (nothing in reach) is no focal hit and takes only the guns' floor
	var gap_fire := Motion.seconds_live(&"waves_fire_gap")
	var misses := 0
	for e in fires:
		if int(e["target_id"]) < 0:
			misses += 1
	var n_beats := fires.size() - misses + repairs.size() + lands.size()
	var groups := int(not fires.is_empty()) + int(not repairs.is_empty()) + int(not lands.is_empty())
	var fixed := groups * phase + step + scorch_t + hp_t + lead + fly + misses * gap_fire
	var beat := Motion.seconds_live(&"waves_beat")
	var budget := Motion.seconds_live(&"waves_replay_budget")
	if n_beats > 0 and budget > 0.0 and fixed + n_beats * beat > budget:
		beat = maxf(0.0, (budget - fixed) / float(n_beats))
	var b_fire := maxf(beat, gap_fire)
	var b_land := maxf(beat, Motion.seconds_live(&"waves_land_gap"))
	var t := 0.0
	# 1. guns fire, in the log's order: the gun's slice pulses, its target is marked, the shot flies, the hit reads
	for e in fires:
		var s := int(e["sector"])
		var tid := int(e["target_id"])
		_at(t, _fire.bind(e, lead))
		_at(t + lead, _shoot.bind(e))
		if tid >= 0:
			_at(t + lead + fly, _hit_unit.bind(tid, int(e["pips"])))
			_note(t + lead + fly, "hit", tid, s)
		t += b_fire if tid >= 0 else gap_fire
	if not fires.is_empty():
		t += phase
	# 2. REPAIR
	for k in repairs.size():
		_at(t + k * b_land + lead, _repair.bind(repairs[k]))
		_note(t + k * b_land + lead, "repair", -1, int(repairs[k]["sector"]))
	if not repairs.is_empty():
		t += repairs.size() * b_land + phase
	# 3. landings (and the lash): the lander is marked, strikes its slice, the slice reads what it blocked and what got
	# through (run HP changes on the HUD at the end)
	_land_left = {}
	for e in lands:
		_land_left[int(e["unit_id"])] = int(_land_left.get(int(e["unit_id"]), 0)) + 1
	for k in lands.size():
		var t0 := t + k * b_land
		_at(t0, _land_mark.bind(lands[k], lead))
		_at(t0 + lead, _land_strike.bind(lands[k]))
		_at(t0 + lead + fly, _land.bind(lands[k]))
		_note(t0 + lead + fly, "land", int(lands[k]["unit_id"]), int(lands[k]["sector"]))
	if not lands.is_empty():
		t += lands.size() * b_land + phase
	# 4-8. Glitch ticks, the rings step in and turn, the next wave enters
	_at(t, _step.bind(before))
	_note(t, "step")
	if step > 0.0:
		_slide_from(t, step, &"waves_ring_step")
	var entering := _entering(before, after)
	var enter := Motion.seconds_live(&"waves_wave_enter")
	if enter > 0.0 and not entering.is_empty():
		_tween.tween_method(_set_enter.bind(entering), 0.0, 1.0, enter).set_delay(t + maxf(0.0, step - enter))
	t += step
	# 7. Scorch burns (on the units' new rings)
	if not scorches.is_empty():
		_at(t, _scorch.bind(scorches))
		t += scorch_t
	# last: the turn's run HP change, at the HUD
	if hp_t > 0.0:
		_at(t, _run_hp_total.bind(after.run_hp))
		_note(t, "hp")
		t += hp_t
	_end_at(_result_time(t))


func _of(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if String(e["type"]) == type:
			out.append(e)
	return out


func _gun_color(kind: StringName) -> Color:
	var sd := rules.slice(kind)
	if sd != null and sd.shots > 1:
		return look.slice_burst
	return look.slice_turret


## A gun is about to fire: its slice pulses (the cause) and its target is marked until the shot (`lead` later) lands.
func _fire(e: Dictionary, lead: float) -> void:
	var tid := int(e["target_id"])
	_flash_slice(WavesGeometry.slice_at(spinner.motion_state, int(e["sector"]), rules), false)
	if tid >= 0 and spinner.unit_point(tid) != Vector2.INF:
		_mark(tid, look.accent, lead + CombatFxLayer.impact_seconds(&"waves_shot"))


## The gun's shot leaves for its target (a miss flies past the last ring).
func _shoot(e: Dictionary) -> void:
	var s := int(e["sector"])
	var tid := int(e["target_id"])
	var to := spinner.unit_point(tid) if tid >= 0 else Vector2.INF
	if to == Vector2.INF:
		to = spinner.cell_point(s, rules.config.rings - 1)
	fx.hit_line(spinner.bezel_point(s), to, _gun_color(StringName(e["slice"])), "", "", 1.0, &"waves_shot")


## A gun's shot lands: `pips` off the unit (its barrier first), its flash and number on it; a kill stays crossed out
## where it was, then leaves the ring.
func _hit_unit(uid: int, pips: int) -> void:
	var ms := spinner.motion_state
	var at := spinner.unit_point(uid)
	var f := _find(ms, uid)
	if f.is_empty():
		return
	var u: WavesUnitState = f[1]
	var b := mini(u.barrier, pips)
	var hp := maxi(0, u.hp - (pips - b))
	if hp <= 0:
		_leave(uid, true, look.bad)  # while it is still drawn where it stood
	u.barrier -= b
	u.hp = hp
	_flash_unit(uid)
	_number_on(at, "-%d" % pips if pips > 0 else "0", look.accent if pips > 0 else look.text, _unit_band(uid))
	if u.hp <= 0:
		fx.burst(at, look.bad, &"effect_burst")
		if uid != ms.adjuster.id:
			ms.rings[int(f[0])].remove(uid)
	spinner.queue_redraw()


func _repair(e: Dictionary) -> void:
	var ms := spinner.motion_state
	var src := WavesGeometry.slice_at(ms, int(e["sector"]), rules)
	var dst := WavesGeometry.slice_at(ms, int(e["target_sector"]), rules)
	_flash_slice(src, false)
	ms.tower[dst].hp += int(e["pips"])
	_flash_slice(dst, true)
	_number_on(spinner.slice_point(dst, true), "+%d" % int(e["pips"]), look.good, _slice_band(dst))
	spinner.queue_redraw()


## A landing is about to strike: its lander is marked until the strike (`lead` later) lands.
func _land_mark(e: Dictionary, lead: float) -> void:
	var uid := int(e["unit_id"])
	if spinner.unit_point(uid) != Vector2.INF:
		_mark(uid, look.accent, lead + CombatFxLayer.impact_seconds(&"waves_shot"))


## The landing's strike flies from its lander to the tower's bezel.
func _land_strike(e: Dictionary) -> void:
	var from := spinner.unit_point(int(e["unit_id"]))
	if from != Vector2.INF:
		fx.hit_line(from, spinner.bezel_point(int(e["sector"])), look.land_arc, "", "", 1.0, &"waves_shot")


## A landing strikes: its slice's flash holds and takes what it takes; what the slice blocked (block, soak, the Brace)
## reads on its guard at the slice's rim behind the shield glyph, what got through in red at the tower's hub (run HP)
## with the tower's hurt ring. The lander leaves ring NOW after its last landing, spent.
func _land(e: Dictionary) -> void:
	var ms := spinner.motion_state
	var s := int(e["sector"])
	var i := WavesGeometry.slice_at(ms, s, rules)
	ms.tower[i].hp = int(e["slice_hp_after"])
	_flash_slice(i, true)
	var through := int(e["to_hp"])
	var absorbed := int(e["hit"]) - through
	if absorbed > 0 or bool(e.get("braced", false)):
		_guard(i)
		_number_on(spinner.bezel_point(s), "%d" % absorbed, look.soak_mark, _slice_band(i), RC.SliceType.DEFRAG)
	if through > 0:
		_number_on(spinner.hub_point(), "-%d" % through, look.bad, HUB_BAND)
		_hurt()
	if int(e.get("thorn", 0)) > 0:
		var tu := _find(ms, int(e["unit_id"]))
		if not tu.is_empty():
			(tu[1] as WavesUnitState).hp -= int(e["thorn"])
			var tp := spinner.unit_point(int(e["unit_id"]))
			_flash_unit(int(e["unit_id"]))
			_number_on(tp, "-%d" % int(e["thorn"]), look.accent, _unit_band(int(e["unit_id"])))
	var uid := int(e["unit_id"])
	_land_left[uid] = int(_land_left.get(uid, 1)) - 1
	if int(_land_left[uid]) <= 0 and uid != ms.adjuster.id:
		_leave(uid, false, look.unit_edge)
		ms.rings[0].remove(uid)
	spinner.queue_redraw()


## The units the step brings onto the board (the next wave): on `after`'s rings and nowhere on `before`'s.
func _entering(before: WavesState, after: WavesState) -> Array:
	var was := _places(before)
	var out: Array = []
	for uid in _places(after):
		if not was.has(uid) and uid != after.adjuster.id:
			out.append(uid)
	IdSort.sort_ids(out)
	return out


func _set_enter(p: float, ids: Array) -> void:
	for uid in ids:
		if p >= 1.0:
			spinner.unit_alpha.erase(uid)
		else:
			spinner.unit_alpha[uid] = p
	spinner.queue_redraw()


## The rings step in: the board becomes the next turn's, each unit sliding from where it stood (the next wave from just
## outside the last ring, fading in); the HUD's TURN and RAM and the strips move on.
func _step(before: WavesState) -> void:
	var where_before := _places(before)
	var next := _after.duplicate_state()
	var slid := {}
	var where_next := _places(next)
	var enter_from := Motion.amplitude(&"waves_wave_enter") if Motion.live(&"waves_wave_enter") else 1.0
	for uid in where_next:
		if uid == next.adjuster.id:
			continue
		var p1: Vector2i = where_next[uid]
		if where_before.has(uid):
			var p0: Vector2i = where_before[uid]
			slid[uid] = {"from": Vector2(p0.x, p0.y), "to": Vector2(p1.x, float(p0.y + _shortest(p1.y - p0.y)))}
		else:
			slid[uid] = {"from": Vector2(float(p1.x) + enter_from, p1.y), "to": Vector2(p1.x, p1.y)}
			if Motion.live(&"waves_wave_enter"):
				spinner.unit_alpha[uid] = 0.0
	spinner.motion_state = next
	if Motion.seconds_live(&"waves_ring_step") > 0.0:
		spinner.slides = slid
		spinner.slide_p = 0.0
	var h := hud.held.duplicate()
	h["turn"] = _after.turn
	h["ram"] = _after.ram
	hud.hold(h)
	_strip = null
	shown_changed.emit()
	spinner.queue_redraw()


func _scorch(events: Array[Dictionary]) -> void:
	for e in events:
		var s := int(e["sector"])
		var at := spinner.cell_point(s, rules.config.rings - 1)
		var hit := -1
		for p in WavesGeometry.board_units(spinner.motion_state):
			var u: WavesUnitState = p[1]
			if String(u.kind) == String(e["kind"]) and WavesGeometry.covers(u, rules).has(s):
				at = spinner.unit_point(u.id)
				hit = u.id
				break
		fx.stamp(at, "^", look.scorch, Motion.seconds(&"number_float"))
		if hit >= 0:
			_flash_unit(hit)
			if bool(e["killed"]):
				_leave(hit, true, look.bad)
		_number_on(at, "-%d" % int(e["pips"]), look.accent, _unit_band(hit) if hit >= 0 else "c%d" % s)
		if bool(e["killed"]):
			fx.burst(at, look.bad, &"effect_burst")


# ---- shared ---------------------------------------------------------------------------------------------------------

## Run HP on the HUD from `from` to `to`: its number pops by RUN HP and the bar bumps.
func _run_hp(from: int, to: int) -> void:
	if from == to:
		return
	var h := hud.held.duplicate()
	h["hp"] = to
	hud.hold(h)
	_num(hud.bar_point(WavesHud.PART_HP), "%+d" % (to - from), look.bad if to < from else look.good, &"waves_hit_number", Vector2.DOWN)
	Motion.pop(hud.bar_label(), &"sticky_bump")


## MO3: the END TURN replay's last beat: the turn's whole run HP change lands on the HUD at once.
func _run_hp_total(to: int) -> void:
	_run_hp(int(hud.held.get("hp", to)), to)


## The time the motion ends after `t`, with the fight's result (stamp, then the stars) when it ended the fight.
func _result_time(t: float) -> float:
	if _result.is_empty():
		return t
	_at(t, _show_result.bind(false))
	var stars := int(_result.get("stars", 0)) if bool(_result.get("won", false)) else 0
	return t + Motion.delay_of(&"victory_stamp") + Motion.seconds_live(&"victory_stamp") \
		+ stars * Motion.seconds_live(&"waves_star_stagger") + Motion.seconds_live(&"waves_result_hold")


## VICTORY / DEFEAT over the wheel (it stays until the next fight), the stars landing under it one by one.
func _show_result(instant: bool) -> void:
	if _result_shown or _result.is_empty() or fx == null or spinner == null:
		return
	_result_shown = true
	var won := bool(_result.get("won", false))
	var at := spinner.hub_point()
	fx.hold_word(at, tr("VICTORY") if won else tr("DEFEAT"), look.good if won else look.bad, -1, instant)
	if not won or instant:
		return
	var stars := int(_result.get("stars", 0))
	var lead := Motion.delay_of(&"victory_stamp") + Motion.seconds_live(&"victory_stamp")
	var stagger := Motion.seconds_live(&"waves_star_stagger")
	for k in stars:
		var p := at + Vector2((float(k) - float(stars - 1) * 0.5) * STAR_SPACING, STAR_DROP)
		fx.stamp(p, "*", look.accent, Motion.seconds(&"waves_result_hold") + stagger * float(stars - k), lead + stagger * float(k))


## {unit id: Vector2i(ring, sector)} of every unit on `st`'s rings.
func _places(st: WavesState) -> Dictionary:
	var out := {}
	for d in st.rings.size():
		for u in st.rings[d].units:
			out[u.id] = Vector2i(d, u.sector)
	if st.has_adjuster and WavesGeometry.adj_alive(st):
		out[st.adjuster.id] = Vector2i(-1, WavesGeometry.adj_sector(st))
	return out


func _unit_ids(st: WavesState) -> Array:
	return _places(st).keys()


func _unit(st: WavesState, uid: int) -> WavesUnitState:
	var f := _find(st, uid)
	return f[1] if not f.is_empty() else null


## [ring (-1 for the Adjuster), unit] for `uid` on `st`, or [].
func _find(st: WavesState, uid: int) -> Array:
	if uid == st.adjuster.id:
		return [-1, st.adjuster] if st.has_adjuster else []
	for d in st.rings.size():
		var u := st.rings[d].find(uid)
		if u != null:
			return [d, u]
	return []


## The shortest signed sector move for `delta` on the wheel.
func _shortest(delta: int) -> int:
	var n := rules.config.sectors
	var half := int(float(n) * 0.5)
	return posmod(delta + half, n) - half
