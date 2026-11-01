class_name WavesMotion
extends Control
## MO1 (PB-V2-002 M1, M2, M6): the Waves fight's motion. The session already holds the result of a play or an END TURN:
## this only replays it, from the state kept just before `session.act` to the one after, on a copy of the board the
## spinner draws (`WavesSpinner.motion_state`) and with the HUD's numbers held (`WavesHud.hold`) until their hit lands.
## View only: it never changes the session, and every timing is an entry of `content/config/ui_motion.tres` read through
## `Motion` (headless, reduce effects or an entry switched off: the end state at once).
##
## - A card play: a copy of the card flies from its hand slot to its target and slaps (CardFx), then the effect reads
##   there: hit flashes, number pops and kill bursts (CombatFxLayer), the tower turning (Nudge / Spin), the ring leaning
##   its extra turn (Twist), units sliding (Shove / Pull, a bump shakes both), the Trigger's hit lines inward, RAM's tick.
##   Short motion answering the player (STYLE_GUIDE 5.5): a press completes it and goes on to what it presses.
## - The END TURN replay, in the log's order: guns fire (a hit line from the slice to the struck unit, its number),
##   REPAIR pulses, landings hit their slices (absorbed vs through, run HP drops on the HUD), Glitch ticks, the rings step
##   in (units slide to their new ring and sector, the next wave in from outside), Scorch burns. MotionSkip: a press
##   completes the replay and is consumed (`motion_keeps` keeps the whole fight); the next press works normally.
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
## A miss (a gun with nothing in reach) draws its shot to the outside of the last ring.
const MISS_GLYPH := ""
## F3 (PB-V2-004 M3): the fight's floating numbers, px at text 1.0. A tester sees the window at half size on a contact sheet:
## the kit's 30 px number read as tiny; the fight's own numbers are this big (one focal number per beat).
const NUMBER_FONT_PX := 44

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

var _tween: Tween = null
var _copies: Array[Node] = []
var _after: WavesState = null
var _strip: WavesState = null
var _result: Dictionary = {}
var _result_shown: bool = false
var _land_left: Dictionary = {}
var _shake_age: Dictionary = {}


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
	_decay(spinner.unit_flash, &"waves_hit_flash", delta)
	_decay(spinner.slice_flash, &"waves_slice_pulse", delta)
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


func _decay(d: Dictionary, id: StringName, delta: float) -> void:
	var rate := Motion.amplitude(id) / maxf(Motion.seconds(id), CombatFxLayer.MIN_SPAN)
	for k in d.keys():
		var v := float(d[k]) - rate * delta
		if v <= 0.0:
			d.erase(k)
		else:
			d[k] = v


func _begin(before: WavesState, after: WavesState, result: Dictionary) -> void:
	complete_motion()
	_after = after
	_result = result
	_result_shown = false
	spinner.motion_state = before.duplicate_state()
	_tween = create_tween().set_parallel(true)
	set_process(true)


func _at(t: float, c: Callable) -> void:
	_tween.tween_callback(c).set_delay(maxf(t, 0.0))


func _end_at(t: float) -> void:
	seconds_total = maxf(t, 0.0)
	_tween.tween_callback(_finish.bind(false)).set_delay(maxf(t, 0.0))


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
	var cost := d.ram if d != null else 0
	_at(t_slap, _ram_tick.bind(before.ram - cost, -cost))
	var t_end := t_slap
	match d.effect:
		WavesCardData.Effect.TURN:
			_at(t_slap, _show_after)
			var turn := Motion.seconds_live(&"waves_turn")
			if turn > 0.0:
				var e := Motion.entry(&"waves_turn")
				_at(t_slap, func() -> void: spinner.tower_turn = -float(a.target))
				_tween.tween_method(_set_tower_turn, -float(a.target), 0.0, turn).set_delay(t_slap).set_ease(e.ease).set_trans(e.trans)
			t_end = t_slap + turn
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
				_at(t_slap, func() -> void: _pulse_slice(a.target))
			t_end = t_slap + maxf(slide, Motion.seconds_live(&"waves_hit_flash"))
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


## A floating number at the fight's size (NUMBER_FONT_PX).
func _num(at: Vector2, text: String, color: Color, id: StringName, dir: Vector2 = Vector2.UP) -> void:
	fx.number(at, text, color, id, dir, false, -1.0, roundi(NUMBER_FONT_PX * Settings.text_scale))


func _show_after() -> void:
	spinner.motion_state = _after.duplicate_state()
	spinner.queue_redraw()


func _pulse_point(at: Vector2, color: Color) -> void:
	fx.ring(at, look.ring_w * 0.5, color, &"card_slap_ring")


## The board jumps to the result with what changed read out: units hit flash and pop their number, the killed burst
## where they were, the moved slide from where they were (`slides`), a bump shakes both units; slices and run HP too.
func _apply_diff(a: WavesAction) -> void:
	var prev := spinner.motion_state
	var next := _after.duplicate_state()
	var at := {}
	for uid in _unit_ids(prev):
		at[uid] = spinner.unit_point(uid)
	var where_prev := _places(prev)
	spinner.motion_state = next
	var where_next := _places(next)
	var slid := {}
	for uid in where_prev:
		var p0: Vector2i = where_prev[uid]
		var u0 := _unit(prev, uid)
		if not where_next.has(uid) or (uid == next.adjuster.id and next.adjuster.hp <= 0):
			if u0 != null and u0.hp > 0:
				_pop_number(at[uid], u0.hp + u0.barrier, true)
			continue
		var u1 := _unit(next, uid)
		var lost := (u0.hp + u0.barrier) - (u1.hp + u1.barrier)
		var p1: Vector2i = where_next[uid]
		if p1 != p0 and uid != next.adjuster.id:
			slid[uid] = {"from": Vector2(p0.x, p0.y), "to": Vector2(p1.x, float(p0.y + _shortest(p1.y - p0.y)))}
		if lost > 0:
			if Motion.live(&"waves_hit_flash"):
				spinner.unit_flash[uid] = Motion.amplitude(&"waves_hit_flash")
			_pop_number(at[uid], lost, false)
			if a != null and rules.card(a.card).effect == WavesCardData.Effect.SHOVE and p1 == p0 and Motion.live(&"waves_bump_shake"):
				_shake_age[uid] = 0.0
	if not slid.is_empty():
		spinner.slides = slid
		spinner.slide_p = 0.0
	for i in prev.tower.size():
		var lost_s := prev.tower[i].hp - next.tower[i].hp
		if lost_s != 0:
			_pulse_slice(i)
			_num(spinner.slice_point(i), "%+d" % -lost_s, look.bad if lost_s > 0 else look.good, &"number_float")
	_run_hp(int(hud.held.get("hp", prev.run_hp)), next.run_hp)
	spinner.queue_redraw()


## A Trigger: the unit leaves its ring at the slap and its hit travels inward to what it strikes (hit lines); the hits
## read at their impact. Returns when its motion ends.
func _trigger(a: WavesAction, events: Array[Dictionary], t: float) -> float:
	var src := _find(spinner.motion_state, a.target)
	var src_ring: int = src[0] if not src.is_empty() else rules.config.trigger_ring
	var lines: Array = []
	for e in events:
		var s := int(e.get("sector", 0))
		if e["type"] == "trigger_unit":
			lines.append([spinner.cell_point(s, src_ring), spinner.cell_point(s, int(e["ring"])), str(int(e["pips"]))])
		elif e["type"] == "trigger_tower":
			lines.append([spinner.cell_point(s, src_ring), spinner.bezel_point(s), str(int(e["hit"]))])
	var src_at := spinner.unit_point(a.target)
	_at(t, func() -> void:
		var ms := spinner.motion_state
		var f := _find(ms, a.target)
		if not f.is_empty():
			ms.rings[int(f[0])].remove(a.target)
		if src_at != Vector2.INF:
			fx.burst(src_at, look.trigger_path, &"effect_burst")
		for l in lines:
			fx.hit_line(l[0], l[1], look.trigger_path, l[2])
		spinner.queue_redraw())
	var impact := t + (CombatFxLayer.impact_seconds() if not lines.is_empty() else 0.0)
	_at(impact, _apply_diff.bind(null))
	_at(impact, _refund_tick)
	return impact + Motion.seconds_live(&"waves_hit_flash")


## A kill's refund shows on RAM as the hit that paid it lands.
func _refund_tick() -> void:
	var shown := int(hud.held.get("ram", _after.ram))
	if shown != _after.ram:
		_ram_tick(_after.ram, _after.ram - shown)


# ---- END TURN -------------------------------------------------------------------------------------------------------

## Replays END TURN from `before` to `after` (the next turn drawn) through its event log `events`. `result` is {won,
## stars} when it ended the fight, else {}.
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
	var t := 0.0
	var phase := Motion.seconds_live(&"waves_phase_gap")
	var impact := CombatFxLayer.impact_seconds()
	# 1. guns fire, in the log's order
	var fires := _of(events, "fire")
	var gap := Motion.seconds_live(&"waves_fire_gap")
	for k in fires.size():
		var e: Dictionary = fires[k]
		var s := int(e["sector"])
		var tid := int(e["target_id"])
		var to := spinner.unit_point(tid) if tid >= 0 else Vector2.INF
		if to == Vector2.INF:
			to = spinner.cell_point(s, rules.config.rings - 1)
		var from := spinner.bezel_point(s)
		var col := _gun_color(StringName(e["slice"]))
		var label := str(int(e["pips"])) if tid >= 0 else MISS_GLYPH
		_at(t + k * gap, func() -> void: fx.hit_line(from, to, col, label))
		if tid >= 0:
			_at(t + k * gap + impact, _hit_unit.bind(tid, int(e["pips"])))
	if not fires.is_empty():
		t += (fires.size() - 1) * gap + impact + phase
	# 2. REPAIR
	var lgap := Motion.seconds_live(&"waves_land_gap")
	var repairs := _of(events, "repair")
	for k in repairs.size():
		_at(t + k * lgap, _repair.bind(repairs[k]))
	if not repairs.is_empty():
		t += repairs.size() * lgap + phase
	# 3. landings (and the lash)
	var lands := _of(events, "land")
	_land_left = {}
	for e in lands:
		_land_left[int(e["unit_id"])] = int(_land_left.get(int(e["unit_id"]), 0)) + 1
	for k in lands.size():
		_at(t + k * lgap, _land.bind(lands[k]))
	if not lands.is_empty():
		t += lands.size() * lgap + phase
	# 4-8. Glitch ticks, the rings step in and turn, the next wave enters
	_at(t, _step.bind(before))
	var step := Motion.seconds_live(&"waves_ring_step")
	if step > 0.0:
		_slide_from(t, step, &"waves_ring_step")
	t += step
	# 7. Scorch burns (on the units' new rings)
	var scorches := _of(events, "scorch")
	if not scorches.is_empty():
		_at(t, _scorch.bind(scorches))
		t += Motion.seconds_live(&"waves_hit_flash")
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


## A gun's shot lands: `pips` off the unit (its barrier first), its flash and number; a kill bursts and leaves the ring.
func _hit_unit(uid: int, pips: int) -> void:
	var ms := spinner.motion_state
	var at := spinner.unit_point(uid)
	var f := _find(ms, uid)
	if f.is_empty():
		return
	var u: WavesUnitState = f[1]
	var b := mini(u.barrier, pips)
	u.barrier -= b
	u.hp = maxi(0, u.hp - (pips - b))
	if Motion.live(&"waves_hit_flash"):
		spinner.unit_flash[uid] = Motion.amplitude(&"waves_hit_flash")
	if at != Vector2.INF:
		_pop_number(at, pips, u.hp <= 0)
	if u.hp <= 0 and uid != ms.adjuster.id:
		ms.rings[int(f[0])].remove(uid)
	spinner.queue_redraw()


func _repair(e: Dictionary) -> void:
	var ms := spinner.motion_state
	var src := WavesGeometry.slice_at(ms, int(e["sector"]), rules)
	var dst := WavesGeometry.slice_at(ms, int(e["target_sector"]), rules)
	_pulse_slice(src)
	ms.tower[dst].hp += int(e["pips"])
	_pulse_slice(dst)
	_num(spinner.slice_point(dst), "+%d" % int(e["pips"]), look.good, &"heal_number")
	spinner.queue_redraw()


## A landing: its slice flashes and takes what it takes; what the slice absorbed (block, soak, the Brace) pops apart
## from what got through, which drops run HP on the HUD. The lander leaves ring NOW after its last landing.
func _land(e: Dictionary) -> void:
	var ms := spinner.motion_state
	var s := int(e["sector"])
	var i := WavesGeometry.slice_at(ms, s, rules)
	ms.tower[i].hp = int(e["slice_hp_after"])
	_pulse_slice(i)
	var at := spinner.bezel_point(s)
	var through := int(e["to_hp"])
	var absorbed := int(e["hit"]) - through
	if absorbed > 0:
		_num(at, "%d" % absorbed, look.soak_mark, &"block_number", Vector2(-1.0, -1.0).normalized())
	if through > 0:
		_num(at, "-%d" % through, look.bad, &"number_float", Vector2(1.0, -1.0).normalized())
	if int(e.get("thorn", 0)) > 0:
		var tu := _find(ms, int(e["unit_id"]))
		if not tu.is_empty():
			(tu[1] as WavesUnitState).hp -= int(e["thorn"])
			var tp := spinner.unit_point(int(e["unit_id"]))
			if tp != Vector2.INF:
				_pop_number(tp, int(e["thorn"]), false)
	_run_hp(int(hud.held.get("hp", ms.run_hp)), int(hud.held.get("hp", ms.run_hp)) - through)
	var uid := int(e["unit_id"])
	_land_left[uid] = int(_land_left.get(uid, 1)) - 1
	if int(_land_left[uid]) <= 0 and uid != ms.adjuster.id:
		ms.rings[0].remove(uid)
	spinner.queue_redraw()


## The rings step in: the board becomes the next turn's, each unit sliding from where it stood (the next wave from
## outside the last ring); the HUD's TURN and RAM and the strips move on.
func _step(before: WavesState) -> void:
	var where_before := _places(before)
	var next := _after.duplicate_state()
	var slid := {}
	var where_next := _places(next)
	for uid in where_next:
		if uid == next.adjuster.id:
			continue
		var p1: Vector2i = where_next[uid]
		if where_before.has(uid):
			var p0: Vector2i = where_before[uid]
			slid[uid] = {"from": Vector2(p0.x, p0.y), "to": Vector2(p1.x, float(p0.y + _shortest(p1.y - p0.y)))}
		else:
			slid[uid] = {"from": Vector2(rules.config.rings, p1.y), "to": Vector2(p1.x, p1.y)}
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
		for p in WavesGeometry.board_units(spinner.motion_state):
			var u: WavesUnitState = p[1]
			if String(u.kind) == String(e["kind"]) and WavesGeometry.covers(u, rules).has(s):
				at = spinner.unit_point(u.id)
				if Motion.live(&"waves_hit_flash"):
					spinner.unit_flash[u.id] = Motion.amplitude(&"waves_hit_flash")
				break
		fx.stamp(at, "^", look.scorch, Motion.seconds(&"number_float"))
		_pop_number(at, int(e["pips"]), bool(e["killed"]))


# ---- shared ---------------------------------------------------------------------------------------------------------

## Tower slice `i` pulses (REPAIR, a landing, a Brace): it fades in _process.
func _pulse_slice(i: int) -> void:
	if Motion.live(&"waves_slice_pulse"):
		spinner.slice_flash[i] = Motion.amplitude(&"waves_slice_pulse")


## A unit's number where it was struck ("-2"); `killed` bursts it.
func _pop_number(at: Vector2, pips: int, killed: bool) -> void:
	if at == Vector2.INF:
		return
	_num(at, "-%d" % pips if pips > 0 else "0", look.accent if pips > 0 else look.text_dim, &"number_float")
	if killed:
		fx.burst(at, look.unit_edge, &"effect_burst")


## Run HP on the HUD from `from` to `to`: its number pops by RUN HP and the bar bumps.
func _run_hp(from: int, to: int) -> void:
	if from == to:
		return
	var h := hud.held.duplicate()
	h["hp"] = to
	hud.hold(h)
	_num(hud.bar_point(WavesHud.PART_HP), "%+d" % (to - from), look.bad if to < from else look.good, &"number_float", Vector2.DOWN)
	Motion.pop(hud.bar_label(), &"sticky_bump")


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
