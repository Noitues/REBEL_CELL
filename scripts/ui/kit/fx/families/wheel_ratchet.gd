class_name WheelRatchet
extends RefCounted
## FX2-C family 12 (wheel_ratchet): the wheel turns (the END TURN spin, spin2, a NUDGE, a double activation). Three
## options, picked by `variant` in PATH; each is an FxEventData played on FxKit's tiers and clock. The option owns the
## turn's curve (`spin_off`: how many slots the wheel has turned at a time; the wheel stays smooth at full frame rate)
## and draws the pawl and its marks; ctx.turn (Callable(off)) is called with the curve each frame (the fight view's
## set_spin_off), deferred.
##   A  ratchet click: the wheel hops slot by slot (a fast step, a short stop), the pawl kicks at each tooth and a white
##      tick flashes at the rim; the last tooth springs a little past and back.
##   B  freewheel and catch: the wheel runs up smoothly and coasts past, then the pawl catches it hard: a dead stop, an
##      ink clack at the pawl and a damped spring back onto the slot.
##   C  wind-up and fling: the wheel winds back against the pawl, holds, then flings forward and lands dead on the slot
##      (no overshoot) with a thunk; a pen tally beside the pawl counts the slots it turned (held still once drawn).
## Deterministic from ctx.seed. Context: center, r_out (the wheel), amt (slots, signed), turn, seed, budget, shake.

const PATH := "res://content/config/fx/families/wheel_ratchet.tres"
const VARIANTS: Array[StringName] = FxFamilyOptions.VARIANTS
## The kinds this family draws itself (one per option: it also owns the turn's curve).
const KINDS: Array[StringName] = [&"ratchet_click", &"ratchet_catch", &"ratchet_fling"]
## Shape constants (geometry, not tuning). The pawl's gap past the rim and its size (px); A's share of a slot's window
## spent hopping; C's tally marks' spacing (deg along the rim) and length (px); the clack's strokes.
const PAWL_GAP := 10.0
const PAWL_PX := 9.0
const HOP_SHARE := 0.6
const TALLY_DEG := 4.0
const TALLY_PX := 14.0
const CLACK_STROKES := 6
## B and C: the share of the impact the wheel holds still (caught by the pawl / wound against it; a Beat has no
## hit-stop).
const HOLD_SHARE := 0.4

static var _cfg: FxFamilyOptions = null


## The family's options in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The pawl's point for `ctx` (just past the rim at the slot edge left of the top pointer, where the edges pass), or ctx.at.
static func pawl(ctx: Dictionary) -> Vector2:
	if ctx.has("center"):
		var edge: float = -PI * 0.5 - deg_to_rad(float(ctx.get("slot_deg", 30.0))) * 0.5  # the slot edge left of the top pointer
		return Vector2(ctx["center"]) + Vector2.from_angle(edge) * (float(ctx.get("r_out", 0.0)) + PAWL_GAP)
	return ctx.get("at", Vector2.ZERO)


## The plan of option `v` for `ctx`: FxKit.plan on FxKit's tiers with this event; `variant` names the option.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var e: FxEventData = config().event_for(v)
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
	if not p.is_empty():
		p["variant"] = config().variant_of(e)
	return p


## Plays option `v` on `host` (an FxPlayer child), or null when motion does not play: the caller shows the end state
## (the wheel on its slot).
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = config().event_for(v)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var c: Dictionary = ctx.duplicate()
	c["at"] = pawl(ctx)
	var p: Dictionary = plan(c, v)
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


## The effect of plan `p` that owns the curve (its first of KINDS), or {}.
static func curve_fx(p: Dictionary) -> Dictionary:
	for f in p.get("fx", []):
		if StringName(f["kind"]) in KINDS:
			return f
	return {}


## How many slots the wheel has turned at real time `t` of plan `p` for a spin of `amt` slots (signed; `amt` at the
## end, 0 at the start): the option's curve (see the class notes). The effect's `spread_px` is A's overshoot / B's
## coast past / C's wind back, in slots x 100.
static func spin_off(p: Dictionary, t: float, amt: float) -> float:
	var f: Dictionary = curve_fx(p)
	if f.is_empty() or is_zero_approx(amt):
		return amt
	var d: FxEffectData = f["data"]
	var total: float = p["total"]
	if t >= total:
		return amt
	var n: float = absf(amt)
	var sgn: float = signf(amt)
	var a: float = p["a"]
	var hh: float = p["h"]
	var i: float = p["i"]
	var extra: float = d.spread_px / 100.0
	match StringName(f["kind"]):
		&"ratchet_click":
			var move: float = maxf(0.001, a + hh + i)
			if t < move:
				var teeth: int = maxi(1, ceili(n))
				var win: float = move / float(teeth)
				var j: int = mini(teeth - 1, floori(t / win))
				var lu: float = clampf((t - j * win) / (win * HOP_SHARE), 0.0, 1.0)
				return sgn * minf(n, float(j) + (1.0 - pow(2.0, -10.0 * lu)))
			var su: float = (t - move) / maxf(0.001, total - move)
			return sgn * (n + extra * sin(PI * su) * (1.0 - su))
		&"ratchet_catch":
			if t < a:
				var u: float = t / maxf(0.001, a)
				return sgn * (n + extra) * u * u
			if t < a + hh + i * HOLD_SHARE:
				return sgn * (n + extra)
			var h2: float = a + hh + i * HOLD_SHARE
			var su2: float = (t - h2) / maxf(0.001, total - h2)
			return sgn * (n + extra * cos(TAU * 1.25 * su2) * exp(-4.0 * su2) * (1.0 - su2))
		&"ratchet_fling":
			if t < a:
				var w: float = 0.5 - 0.5 * cos(PI * clampf(t / maxf(0.001, a), 0.0, 1.0))
				return -sgn * extra * w
			if t < a + hh + i * HOLD_SHARE:
				return -sgn * extra
			var h3: float = a + hh + i * HOLD_SHARE
			var fu: float = (t - h3) / maxf(0.001, total - h3)
			return sgn * lerpf(-extra, n, 1.0 - pow(2.0, -9.0 * fu)) if fu < 1.0 else amt
	return amt


## The times (s) the slot edges pass the pawl for a spin of `amt` in plan `p`: when |spin_off| first crosses k + 0.5,
## for k up to the slots turned (scanned at `steps` points).
static func ticks(p: Dictionary, amt: float, steps: int = 120) -> Array[float]:
	var out: Array[float] = []
	var total: float = p["total"]
	var next: float = 0.5
	for s in steps + 1:
		var t: float = total * float(s) / float(steps)
		while absf(spin_off(p, t, amt)) >= next and next < absf(amt):
			out.append(t)
			next += 1.0
	return out


## Draws effect `f` of plan `p` at real time `t` on `ci` (and sends the curve to ctx.turn).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if not StringName(f["kind"]) in KINDS:
		return
	var amt: float = float(ctx.get("amt", 0.0))
	var off: float = spin_off(p, t, amt)
	var turn: Variant = ctx.get("turn")
	if turn is Callable and (turn as Callable).is_valid():
		(turn as Callable).call_deferred(off)
	var d: FxEffectData = f["data"]
	var at: Vector2 = pawl(ctx)
	var tk: Array[float] = ticks(p, amt)
	var kick: float = 0.0
	for tt in tk:
		if t >= tt:
			kick = exp(-(t - tt) * 30.0)
	match StringName(f["kind"]):
		&"ratchet_click":
			_pawl(ci, d, at, kick * 0.6 * signf(amt))
			for tt in tk:
				var lu: float = (t - tt) / maxf(0.001, float(f["dur"]) * 0.18)
				if lu >= 0.0 and lu <= 1.0:
					ci.draw_line(at + Vector2(-d.size_px, PAWL_GAP), at + Vector2(d.size_px, PAWL_GAP), _a(d.color_2, 1.0 - lu), 3.0)
		&"ratchet_catch":
			var a: float = p["a"]
			_pawl(ci, d, at, (0.9 if t >= a and t < a + float(p["h"]) + float(p["i"]) * HOLD_SHARE else 0.0) * signf(amt))
			var cu: float = (t - a) / maxf(0.001, float(f["dur"]) * 0.45)
			if cu >= 0.0 and cu <= 1.0:
				_clack(ci, d, cu, int(f["seed"]), at, float(p["drawn_fps"]))
		&"ratchet_fling":
			var a2: float = p["a"]
			_pawl(ci, d, at, (-0.5 * signf(amt) * clampf(t / maxf(0.001, a2), 0.0, 1.0)) if t < a2 + float(p["h"]) else kick * 0.4 * signf(amt))
			_tally(ci, d, p, t, int(f["seed"]), at, tk)


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


## The pawl at the slot edge left of the top pointer: a tooth of the first ink with an ink edge, tilted `kick` (rad) as a slot edge knocks it.
static func _pawl(ci: CanvasItem, d: FxEffectData, at: Vector2, kick: float) -> void:
	var tooth := PackedVector2Array([Vector2(-PAWL_PX * 0.6, -PAWL_PX), Vector2(PAWL_PX * 0.6, -PAWL_PX), Vector2(0.0, PAWL_PX * 0.4)])
	ci.draw_set_transform(at, kick, Vector2.ONE)
	ci.draw_colored_polygon(tooth, d.color)
	ci.draw_polyline(tooth + PackedVector2Array([tooth[0]]), Palette.INK, 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## B's clack at the pawl: CLACK_STROKES short ink strokes bursting round it, laid on twos (`fps`), gone by `u` = 1.
static func _clack(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, fps: float) -> void:
	var uu: float = u if fps <= 0.0 else floorf(u * 6.0) / 6.0
	var alpha: float = 1.0 - uu
	for k in CLACK_STROKES:
		var v: Vector2 = Vector2.from_angle(PI + PI * (float(k) + 0.5) / float(CLACK_STROKES) + (FxKit.h(seed, k) - 0.5) * 0.3)
		var r0: float = PAWL_PX * (1.1 + 0.6 * uu)
		var r1: float = r0 + d.size_px * (1.0 + FxKit.h(seed, k, 2)) * (1.0 - uu * 0.5)
		ci.draw_line(at + v * r0, at + v * r1, _a(d.color, alpha), 2.5, true)


## C's tally: one pen stroke beside the pawl per slot passed (laid as its edge passes, a seeded wobble, held still); the
## marks run in rows of five.
static func _tally(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, at: Vector2, tk: Array[float]) -> void:
	var fps: float = p["drawn_fps"]
	var draw_s: float = 1.0 / maxf(1.0, fps) * 2.0  # two drawn frames to lay a stroke
	for k in tk.size():
		var lu: float = (t - tk[k]) / draw_s
		if lu < 0.0:
			continue
		if fps > 0.0:
			lu = floorf(minf(1.0, lu) * 2.0) / 2.0
		lu = maxf(lu, 0.5)
		var x: float = -(PAWL_PX * 1.6 + float(k % 5) * TALLY_DEG * 1.5)  # away from the top pointer
		var base: Vector2 = at + Vector2(x, -TALLY_PX * 0.5)
		var top: Vector2 = base + Vector2((FxKit.h(seed, k, 1) - 0.5) * 3.0, -TALLY_PX)
		var mid: Vector2 = base.lerp(top, 0.5) + Vector2((FxKit.h(seed, k, 2) - 0.5) * 2.0, 0.0)
		var line := PackedVector2Array([base, mid, mid.lerp(top, minf(1.0, (lu - 0.5) * 2.0 + 0.001))]) if lu < 1.0 else PackedVector2Array([base, mid, top])
		ci.draw_polyline(line, d.color, d.size_px, true)
