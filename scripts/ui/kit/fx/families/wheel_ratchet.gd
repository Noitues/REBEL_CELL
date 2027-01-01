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
## deferred; BFightPlay's K_SPIN beat reads `spin_off` itself (FX3_c_seams.patch). FX5 (#98): a double activation
## (a pointer makes one of our wedges act twice in one SEND IT) turns nothing: the wedge (ctx.poly) fires visibly
## twice, two pulses in its owner's colour (ctx.poly_color), and the second lands an "x2" stamp (ctx.label, already
## translated; FxStampThunk's print) on it (`double_fire`). One FxEventData per game event in PATH. Deterministic
## from ctx.seed. Context: center, r_out, slot_deg (the wheel), amt (slots, signed), pulses, at, poly, poly_color,
## label, turn, seed, budget, shake.

const PATH := "res://content/config/fx/families/wheel_ratchet.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"spin", &"spin2", &"nudge", &"double_activation"]
## The kinds this family draws itself (it also owns the turn's curve).
const KINDS: Array[StringName] = [&"ratchet_click", &"double_fire"]
## Shape constants (geometry, not tuning). The pawl's gap past the rim and its size (px); the share of a slot's window
## spent hopping; the share of the effect a tick shows; the tick's size (share of the pawl) and its ink edge (px); the
## thunk's drop (its scale as it lands), the share of the effect it takes to land, its ring width (px) and broken arcs.
## FX5 double_fire: the second pulse's start, a pulse's life, its outline's push (px) and fill alpha, the stamp's drop
## (shares of the effect's life; px; scale) and its time to land (share).
const FIRE_2 := 0.4
const FIRE_LIFE := 0.3
const FIRE_PUSH := 10.0
const FIRE_FILL_A := 0.55
const STAMP_DROP := 1.6
const STAMP_LAND := 0.08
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

static var _cfg: FxFamilyData = null


## The family's config in use (PATH on first use).
static func config() -> FxFamilyData:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyData
	return _cfg


## Uses `cfg` instead of the file (a lab or test tunes a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyData) -> void:
	_cfg = cfg


## The pawl's point for `ctx` (just past the rim at the slot edge left of the top pointer, where the edges pass), or
## ctx.at.
static func pawl(ctx: Dictionary) -> Vector2:
	if ctx.has("center"):
		var edge: float = -PI * 0.5 - deg_to_rad(float(ctx.get("slot_deg", 30.0))) * 0.5
		return Vector2(ctx["center"]) + Vector2.from_angle(edge) * (float(ctx.get("r_out", 0.0)) + PAWL_GAP)
	return ctx.get("at", Vector2.ZERO)


## The plan of game event `ev` (EVENTS; empty: the default) for `ctx`: FxKit.plan_event on FxKit's tiers
## (its effects anchored at the pawl).
static func plan(ev: StringName, ctx: Dictionary) -> Dictionary:
	var e: FxEventData = config().event_for(ev)
	if e == null:
		return {}
	return FxKit.plan_event(e, ctx)


## Plays game event `ev` on `host` (an FxPlayer child), or null when motion does not play: the caller shows the end
## state (the wheel on its slot).
static func play(ev: StringName, ctx: Dictionary, host: Control, own_input: bool = false) -> FxPlayer:
	var e: FxEventData = config().event_for(ev)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var c: Dictionary = ctx.duplicate()
	if ev != &"double_activation":
		c["at"] = pawl(ctx)  # FX5: a double activation stays on its wedge
	var p: Dictionary = plan(ev, c)
	return FxKit.play_plan(e, p, c, host, own_input, {"draw": Callable(WheelRatchet, &"draw")})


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
	if StringName(f["kind"]) == &"double_fire":
		var du: float = FxKit.fx_u(p, f, t)
		if du >= 0.0 and du <= 1.0:
			double_fire(ci, f["data"], du, ctx)
		return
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


## The pulses of a double activation at `u` (0..1 of the effect): [[k, 0..1 through pulse k], ...] for the pulses
## alive (pulse 0 at the start, pulse 1 at FIRE_2).
static func pulses_at(u: float) -> Array:
	var out: Array = []
	for k in 2:
		var pu: float = (u - FIRE_2 * k) / FIRE_LIFE
		if pu >= 0.0 and pu <= 1.0:
			out.append([k, pu])
	return out


## double_fire: the wedge flashes white and an outline in its owner's colour (on an ink rim) pushes out from it, twice; with the second the
## "x2" stamp (ctx.ink, else ink) drops onto the wedge's middle (ctx.at, else its centroid) and holds to the end. size_px = the print's
## line, spread_px = its height.
static func double_fire(ci: CanvasItem, d: FxEffectData, u: float, ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	var col: Color = ctx.get("poly_color", d.color_2)
	var c: Vector2 = ctx.get("at", Vector2.ZERO)
	if poly.size() >= 3:
		for pp in pulses_at(u):
			var pu: float = pp[1]
			ci.draw_colored_polygon(poly, _a(Palette.WHITE_HOT, FIRE_FILL_A * (1.0 - pu)))
			var ring: PackedVector2Array = FxFamPrims.inflate(poly, FIRE_PUSH * pu)
			ci.draw_polyline(ring + PackedVector2Array([ring[0]]), _a(Palette.INK, 1.0 - pu), 6.0, true)
			ci.draw_polyline(ring + PackedVector2Array([ring[0]]), _a(col, 1.0 - pu), 3.5, true)
		if not ctx.has("at"):
			c = FxFamPrims.centre(poly)
	if u >= FIRE_2 and String(ctx.get("label", "")) != "":
		var su: float = clampf((u - FIRE_2) / STAMP_LAND, 0.0, 1.0)
		var size: Vector2 = FxStampThunk.frame_size(d, ctx)
		FxStampThunk.print_at(ci, d, ctx, size, c, FxStampThunk.tilt(d, int(ctx.get("seed", 0))), lerpf(STAMP_DROP, 1.0, su),
			ctx.get("ink", Palette.INK), 1.0, 1.0)
