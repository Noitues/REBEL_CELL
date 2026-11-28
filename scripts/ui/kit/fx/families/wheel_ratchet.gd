class_name WheelRatchet
extends RefCounted
## FX3-C family 12 (wheel_ratchet): the wheel turns (the END TURN spin, spin2, a NUDGE, a double activation). The final
## option is A, the per-slot hop (VERDICTS "Batch C", an orchestrator blend; B freewheel and C wind-up are history in
## docs/handoff/art_fx1/families/wheel_ratchet.md): the wheel hops slot by slot (a fast step, a short stop) and the
## pawl kicks at each tooth. Fixes: each slot shows a visible hard-edged pawl tick (cut off whole, no fade); the last
## slot lands exactly on the pawl at the end of the impact (<= 300 ms; no wind-back, no overshoot, no tally); C's ink
## thunk marks the final landing only (a stamp ring of `spread_px` round the pawl, thunked down at land_t and held whole
## to the end: drawn on the real clock, because an ink_stamp on twos in an 80 ms settle never shows). The family owns the turn's curve
## (`spin_off`: how many slots the wheel has turned at a time; the wheel stays smooth at full frame rate) and draws the
## pawl and its ticks; ctx.turn (Callable(off)) is called with the curve each frame (the fight view's set_spin_off),
## deferred; BFightPlay's K_SPIN beat reads `spin_off` itself (FX3_c_seams.patch). A double activation turns nothing:
## the pawl ticks ctx.pulses times at the wedge. One FxEventData per game event in PATH. Deterministic from ctx.seed.
## Context: center, r_out, slot_deg (the wheel), amt (slots, signed), pulses, at, turn, seed, budget, shake.

const PATH := "res://content/config/fx/families/wheel_ratchet.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"spin", &"spin2", &"nudge", &"double_activation"]
## The kinds this family draws itself (it also owns the turn's curve).
const KINDS: Array[StringName] = [&"ratchet_click"]
## Shape constants (geometry, not tuning). The pawl's gap past the rim and its size (px); the share of a slot's window
## spent hopping; the share of the effect a tick shows; the tick's size (share of the pawl) and its ink edge (px); the
## thunk's drop (its scale as it lands), the share of the effect it takes to land, its ring width (px) and broken arcs.
const PAWL_GAP := 10.0
const PAWL_PX := 9.0
const HOP_SHARE := 0.6
const TICK_SHARE := 0.16
const TICK_SIZE := 1.4
const EDGE_PX := 1.5
const THUNK_DROP := 1.5
const THUNK_SHARE := 0.08
const THUNK_PX := 3.0
const THUNK_ARCS := 10

static var _cfg: FxFamilyOptions = null


## The family's config in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test tunes a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The pawl's point for `ctx` (just past the rim at the slot edge left of the top pointer, where the edges pass), or
## ctx.at.
static func pawl(ctx: Dictionary) -> Vector2:
	if ctx.has("center"):
		var edge: float = -PI * 0.5 - deg_to_rad(float(ctx.get("slot_deg", 30.0))) * 0.5
		return Vector2(ctx["center"]) + Vector2.from_angle(edge) * (float(ctx.get("r_out", 0.0)) + PAWL_GAP)
	return ctx.get("at", Vector2.ZERO)


## The plan of game event `ev` (EVENTS; empty: the default) for `ctx`: FxKit.plan on FxKit's tiers with this event
## (its effects anchored at the pawl).
static func plan(ev: StringName, ctx: Dictionary) -> Dictionary:
	var e: FxEventData = config().event_for(ev)
	if e == null:
		return {}
	var base: FxConfigData = FxKit.config()
	var tmp := FxConfigData.new()
	tmp.tiers = base.tiers
	tmp.grain = base.grain
	tmp.grain_px = base.grain_px
	tmp.layer_z = base.layer_z
	var evs: Array[FxEventData] = [e]
	tmp.events = evs
	FxKit.use_config(tmp)
	var p: Dictionary = FxKit.plan(e.id, ctx)
	FxKit.use_config(base)
	return p


## Plays game event `ev` on `host` (an FxPlayer child), or null when motion does not play: the caller shows the end
## state (the wheel on its slot).
static func play(ev: StringName, ctx: Dictionary, host: Control, own_input: bool = false) -> FxPlayer:
	var e: FxEventData = config().event_for(ev)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var c: Dictionary = ctx.duplicate()
	c["at"] = pawl(ctx)
	var p: Dictionary = plan(ev, c)
	if p.is_empty():
		return null
	var fp := FxPlayer.new()
	fp.own_input = own_input
	fp.name = "Fx_%s" % String(e.id)
	host.add_child(fp)
	fp.start(p, c)
	fp.draw.connect(draw_own.bind(fp))
	return fp


## Draws this family's own kinds of `fp`'s plan at its time (on `fp`) and turns the wheel to the curve.
static func draw_own(fp: FxPlayer) -> void:
	if not fp.motion_running():
		return
	for f in fp.plan.get("fx", []):
		draw(fp, fp.plan, f, fp.t, fp.ctx)


## The time (s) the last slot lands on the pawl in plan `p`: the end of the impact.
static func land_t(p: Dictionary) -> float:
	return float(p["a"]) + float(p["h"]) + float(p["i"])


## How many slots the wheel has turned at real time `t` of plan `p` for a spin of `amt` slots (signed; 0 at the start,
## exactly `amt` from land_t on): through the wind-up and impact it hops tooth by tooth, each tooth a fast expo step
## over HOP_SHARE of its window, then a stop.
static func spin_off(p: Dictionary, t: float, amt: float) -> float:
	if p.is_empty() or is_zero_approx(amt):
		return amt
	var move: float = maxf(0.001, land_t(p))
	if t >= move:
		return amt
	var n: float = absf(amt)
	var teeth: int = maxi(1, ceili(n))
	var win: float = move / float(teeth)
	var j: int = mini(teeth - 1, floori(maxf(0.0, t) / win))
	var lu: float = clampf((t - j * win) / (win * HOP_SHARE), 0.0, 1.0)
	return signf(amt) * minf(n, float(j) + (1.0 - pow(2.0, -10.0 * lu)))


## The times (s) the pawl ticks in plan `p`: a turn of `amt` ticks as each slot edge passes it (|spin_off| crosses
## k + 0.5, scanned at `steps` points); a turn of none ticks `pulses` times, evenly through the move.
static func ticks(p: Dictionary, amt: float, pulses: int = 0, steps: int = 120) -> Array[float]:
	var out: Array[float] = []
	var move: float = land_t(p)
	if is_zero_approx(amt):
		for k in pulses:
			out.append(move * float(k) / float(maxi(1, pulses)))
		return out
	var next: float = 0.5
	for s in steps + 1:
		var t: float = move * float(s) / float(steps)
		while absf(spin_off(p, t, amt)) >= next and next < absf(amt):
			out.append(t)
			next += 1.0
	return out


## Draws effect `f` of plan `p` at real time `t` on `ci` (and sends the curve to ctx.turn).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if StringName(f["kind"]) != &"ratchet_click":
		return
	var amt: float = float(ctx.get("amt", 0.0))
	var turn: Variant = ctx.get("turn")
	if turn is Callable and (turn as Callable).is_valid() and not is_zero_approx(amt):
		(turn as Callable).call_deferred(spin_off(p, t, amt))
	var d: FxEffectData = f["data"]
	var at: Vector2 = pawl(ctx)
	var tk: Array[float] = ticks(p, amt, int(ctx.get("pulses", 0)))
	var kick: float = 0.0
	var dir: float = signf(amt) if not is_zero_approx(amt) else 1.0
	for tt in tk:
		if t >= tt:
			kick = exp(-(t - tt) * 30.0)
	_pawl(ci, d, at, kick * 0.6 * dir)
	var land: float = land_t(p)
	if not is_zero_approx(amt) and d.spread_px > 0.0 and t >= land:
		_thunk(ci, d, at, int(f["seed"]), clampf((t - land) / maxf(0.001, float(f["dur"]) * THUNK_SHARE), 0.0, 1.0))
	var show: float = float(f["dur"]) * TICK_SHARE
	for tt in tk:
		if t >= tt and t < tt + show:
			_tick(ci, d, at, dir)


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


## The pawl: a tooth of the first ink with an ink edge, tilted `kick` (rad) as a slot edge knocks it.
static func _pawl(ci: CanvasItem, d: FxEffectData, at: Vector2, kick: float) -> void:
	var tooth := PackedVector2Array([Vector2(-PAWL_PX * 0.6, -PAWL_PX), Vector2(PAWL_PX * 0.6, -PAWL_PX), Vector2(0.0, PAWL_PX * 0.4)])
	ci.draw_set_transform(at, kick, Vector2.ONE)
	ci.draw_colored_polygon(tooth, d.color)
	ci.draw_polyline(tooth + PackedVector2Array([tooth[0]]), Palette.INK, 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## C's thunk at the pawl: a stamp ring of the first ink (radius `spread_px`, broken where the stamp missed, seeded)
## under an ink ring, dropping from THUNK_DROP to its size as `down` runs 0..1, then held whole.
static func _thunk(ci: CanvasItem, d: FxEffectData, at: Vector2, seed: int, down: float) -> void:
	var r: float = d.spread_px * lerpf(THUNK_DROP, 1.0, 1.0 - pow(1.0 - down, 3.0))
	for k in THUNK_ARCS:
		if FxKit.h(seed, k, 90) < 0.2:
			continue
		var a0: float = TAU * float(k) / THUNK_ARCS
		var a1: float = a0 + TAU / THUNK_ARCS * (0.7 + 0.3 * FxKit.h(seed, k, 91))
		ci.draw_arc(at, r, a0, a1, 6, Palette.INK, THUNK_PX + 2.0, true)
		ci.draw_arc(at, r, a0, a1, 6, d.color, THUNK_PX, true)


## A pawl tick: a hard-edged notch of the second ink with an ink edge under the pawl, leaning the way the wheel turns
## (`dir`), shown whole and cut off whole.
static func _tick(ci: CanvasItem, d: FxEffectData, at: Vector2, dir: float) -> void:
	var s: float = PAWL_PX * TICK_SIZE
	var base: Vector2 = at + Vector2(0.0, PAWL_GAP * 0.5)
	var notch := PackedVector2Array([base + Vector2(-s, 0.0), base + Vector2(s, 0.0), base + Vector2(s * 0.5 * dir, s)])
	ci.draw_colored_polygon(notch, d.color_2)
	ci.draw_polyline(notch + PackedVector2Array([notch[0]]), Palette.INK, EDGE_PX, true)
	ci.draw_line(at + Vector2(-d.size_px, PAWL_GAP), at + Vector2(d.size_px, PAWL_GAP), Palette.INK, 3.0)
