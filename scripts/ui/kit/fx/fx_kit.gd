class_name FxKit
extends RefCounted
## ART-FX1 (FX1a): the combat effects language. One entry per event (`play(event_id, ctx, host)`); the timings,
## easing, hit-stop, shake and effects come from content/config/fx/fx_combat.tres (FxConfigData), capped by the event's
## weight tier (FxTierData) and fitted into the step it plays in (its `budget_motion` seconds, or the seconds the
## caller gives): an effect never lengthens a SEND IT step or a card play. Everything is pure and seeded from the
## event (`ctx.seed`): the same seed plays the same show, frame for frame; no RNG is drawn.
##
## The plan (`plan`) is a Dictionary: id, seed, tier, k (the fit factor), the phase lengths a / h / i / s (s: the
## anticipation, the hit-stop, the impact, the settle), total (real seconds), shake (peak px), hz, decay, shake_end
## (s after the impact), end (real seconds the player lives: total + the overlap tail, FX1b), drawn_fps, windup, reach, strike, knock, the body easings, and fx: one entry per
## effect {kind, data (FxEffectData), seed, clock, t0, dur, count}. Clocks: FxEffectData.Clock.BODY runs on `body_t`
## (frozen by the hit-stop), FREE on real time.

## The context keys a caller may give (all host-local px): seed (int), at (the impact point), from (the source),
## poly (the target's outline), src_poly (the body that lunges), src_color, size (a sticker's size), label (a sticker's
## word, already translated), paint (Callable(ci, at, tilt_deg, lift_px): the owner's real sticker), budget (s; else
## the event's budget_motion seconds), shake (a CanvasItem the shake moves, or an Array of them). FX1b: to (where a
## card's code bits stream: the target wedge or the hub), holo (bool: the target is the corp's, its glass goes holo),
## poly_color (the target's own colour).
const CTX_KEYS: Array[String] = ["seed", "at", "from", "poly", "src_poly", "src_color", "size", "label", "budget", "shake",
	"paint", "to", "holo", "poly_color"]
## The events FX1a ships.
const ATTACK := &"fx_attack"
const HIT := &"fx_hit"
const SHIELD := &"fx_shield"
const SHATTER := &"fx_shatter"
const CARD_PLAY := &"fx_card_play"
const MS := 1000.0

static var _cfg: FxConfigData = null


## The effects language in use (loaded from FxConfigData.PATH on first use).
static func config() -> FxConfigData:
	if _cfg == null:
		_cfg = load(FxConfigData.PATH) as FxConfigData
	return _cfg


## Uses `cfg` instead of the file (a lab tunes a duplicate, never the loaded resource); null goes back to the file.
static func use_config(cfg: FxConfigData) -> void:
	_cfg = cfg


## The ids of every event, in the config's order.
static func events() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in config().events:
		out.append(e.id)
	return out


## The event's budget now (s): its budget_motion's seconds at the current speed (Motion.seconds).
static func budget_s(id: StringName) -> float:
	return budget_of(config().event(id))


## FX4: event `e`'s budget now (s): its budget_motion's seconds at the current speed (0 when null or unknown).
static func budget_of(e: FxEventData) -> float:
	return Motion.seconds(e.budget_motion) if e != null and Motion.has(e.budget_motion) else 0.0


## The seed of `ctx` (0 when none).
static func seed_of(ctx: Dictionary) -> int:
	return int(ctx.get("seed", 0))


## A hash 0..1 of (seed, a, b): the kit's only source of variation (deterministic, no RNG).
static func h(seed: int, a: int, b: int = 0) -> float:
	return float(hash(Vector3i(seed, a, b)) & 0xFFFF) / 65535.0


## The plan of event `id` for `ctx` (see the class notes): the phases capped by the tier, then scaled to fit the
## budget (ctx.budget, else budget_s) and the tier's longest; effects scheduled on their clocks. Empty when the
## event is unknown or has no time to play.
static func plan(id: StringName, ctx: Dictionary = {}) -> Dictionary:
	return plan_event(config().event(id), ctx)


## FX4 core hook: the plan of event resource `e` (any FxEventData: the kit's own or an effect family's, read-only) for
## `ctx`, on the kit's tiers. Same rules as `plan`; `ctx.beats` (int, default 1) lets an event that is two beats in a
## row (a notebook's slide then flip) run to that many times its tier's longest. Empty when null or no time to play.
static func plan_event(e: FxEventData, ctx: Dictionary = {}) -> Dictionary:
	if e == null:
		return {}
	var id: StringName = e.id
	var tier: FxTierData = config().tier(e.tier)
	var hs_ms: float = e.hitstop_ms
	var shake: float = e.shake_px
	var max_ms: float = INF
	var debris: int = 1 << 20
	var shake_end: float = INF
	var fps: float = 0.0
	if tier != null:
		hs_ms = minf(hs_ms, tier.hitstop_cap_ms())
		shake = minf(shake, tier.shake_cap_px())
		max_ms = tier.length_cap_ms() * maxi(1, int(ctx.get("beats", 1)))
		debris = tier.debris_max
		shake_end = tier.shake_settle_ms / MS
		fps = tier.drawn_fps
	var natural: float = (e.anticipation_ms + hs_ms + e.impact_ms + e.settle_ms) / MS
	var budget: float = float(ctx.get("budget", budget_of(e)))
	if natural <= 0.0 or budget <= 0.0:
		return {}
	var k: float = minf(1.0, minf(budget, max_ms / MS) / natural)
	var a: float = e.anticipation_ms / MS * k
	var hh: float = hs_ms / MS * k
	var i: float = e.impact_ms / MS * k
	var s: float = e.settle_ms / MS * k
	var seed: int = hash([seed_of(ctx), String(id)])
	var tail: float = 0.0
	if e.overlap_motion != &"" and Motion.has(e.overlap_motion):
		tail = budget * maxf(0.0, Motion.amplitude(e.overlap_motion))
	var p: Dictionary = {"id": id, "seed": seed, "tier": e.tier, "k": k, "a": a, "h": hh, "i": i, "s": s,
		"total": a + hh + i + s, "end": a + hh + i + s + tail, "shake": shake if Motion.camera_moves_allowed() else 0.0, "hz": e.shake_hz,
		"decay": e.shake_decay, "shake_end": minf(shake_end, hh + i + s), "drawn_fps": fps,
		"windup": e.windup_px, "reach": e.reach_px, "strike": e.strike_share, "knock": e.knock,
		"eases": [[e.anticipation_trans, e.anticipation_ease], [e.impact_trans, e.impact_ease], [e.settle_trans, e.settle_ease]],
		"fx": []}
	var fx: Array[Dictionary] = []
	for n in e.effects.size():
		var d: FxEffectData = e.effects[n]
		var body: bool = d.clock == FxEffectData.Clock.BODY
		var bases: Array = [0.0, a, a + i] if body else [0.0, a, a + hh + i]
		var lens: Array = [a, i, s]
		var end: float = (a + i + s) if body else (a + hh + i + s + tail)
		var t0: float = float(bases[d.phase]) + float(lens[d.phase]) * clampf(d.start, 0.0, 1.0)
		var dur: float = minf(d.length_ms / MS * k, maxf(0.0, end - t0))
		fx.append({"kind": d.kind, "data": d, "seed": hash([seed, n]), "clock": d.clock, "t0": t0, "dur": dur,
			"count": mini(d.count, debris)})
	p["fx"] = fx
	return p


## The body clock at real time `t`: real time until the contact, held through the hit-stop, then behind by it.
static func body_t(p: Dictionary, t: float) -> float:
	var a: float = p["a"]
	var hh: float = p["h"]
	if t < a:
		return maxf(0.0, t)
	if t < a + hh:
		return a
	return minf(t - hh, a + float(p["i"]) + float(p["s"]))


## True while real time `t` is inside the hit-stop.
static func in_hitstop(p: Dictionary, t: float) -> bool:
	return t >= float(p["a"]) and t < float(p["a"]) + float(p["h"])


## Effect `f`'s progress at real time `t`: < 0 before it starts, 0..1 while it plays, > 1 after.
static func fx_u(p: Dictionary, f: Dictionary, t: float) -> float:
	var c: float = body_t(p, t) if int(f["clock"]) == FxEffectData.Clock.BODY else t
	var dur: float = float(f["dur"])
	if dur <= 0.0:
		return -1.0 if c < float(f["t0"]) else 2.0
	return (c - float(f["t0"])) / dur


## The drawn frame of effect `f` at real time `t` (drawn things step "on twos": `drawn_fps`), and its progress at
## that frame. Returns [frame, u].
static func drawn_u(p: Dictionary, f: Dictionary, t: float) -> Array:
	var u: float = fx_u(p, f, t)
	var fps: float = float(p["drawn_fps"])
	var dur: float = float(f["dur"])
	if fps <= 0.0 or dur <= 0.0 or u < 0.0 or u > 1.0:
		return [0, u]
	var frame: int = floori(u * dur * fps)
	return [frame, minf(1.0, float(frame) / (dur * fps) + 1.0 / (dur * fps))]


## The body's phase at real time `t` and its eased progress in it: [phase, u] (FxEffectData.Phase).
static func body_pose(p: Dictionary, t: float) -> Array:
	var b: float = body_t(p, t)
	var a: float = p["a"]
	var i: float = p["i"]
	var s: float = p["s"]
	var ph: int = FxEffectData.Phase.ANTICIPATION
	var u: float = 1.0
	if b < a:
		u = b / a
	elif b < a + i or s <= 0.0:
		ph = FxEffectData.Phase.IMPACT
		u = (b - a) / i if i > 0.0 else 1.0
	else:
		ph = FxEffectData.Phase.SETTLE
		u = (b - a - i) / s
	return [ph, clampf(u, 0.0, 1.0)]


## `u` 0..1 eased with phase `ph`'s easing (overshoots allowed: a back-out settle springs past its end).
static func ease_phase(p: Dictionary, ph: int, u: float) -> float:
	var te: Array = p["eases"][ph]
	return Tween.interpolate_value(0.0, 1.0, clampf(u, 0.0, 1.0), 1.0, int(te[0]), int(te[1]))


## How far the body sits along its strike at real time `t` (px, + toward the target): it winds back (`windup`) through
## the first part of the anticipation, strikes to `reach` at the contact, holds through the hit-stop, is pushed on
## `knock` px through the impact and springs home in the settle.
static func body_offset(p: Dictionary, t: float) -> float:
	var pose: Array = body_pose(p, t)
	var w: float = -float(p["windup"])
	var r: float = p["reach"]
	var kn: float = p["knock"]
	match int(pose[0]):
		FxEffectData.Phase.ANTICIPATION:
			var st: float = clampf(float(p["strike"]), 0.0, 1.0)
			var u: float = pose[1]
			if u < 1.0 - st:
				return lerpf(0.0, w, ease_phase(p, 1, u / maxf(0.001, 1.0 - st)))
			return lerpf(w, r, ease_phase(p, 0, (u - (1.0 - st)) / maxf(0.001, st)))
		FxEffectData.Phase.IMPACT:
			return lerpf(r, r + kn, ease_phase(p, 1, pose[1]))
	return lerpf(r + kn, 0.0, ease_phase(p, 2, pose[1]))


## The screen shake at real time `t` (px): nothing before the contact, then two seeded sines at `hz` under an
## exponential decay that is cut to zero by `shake_end` (the tier's settle time); held to the tier's peak.
static func shake_at(p: Dictionary, t: float) -> Vector2:
	var amp: float = p["shake"]
	var tau: float = t - float(p["a"])
	var end: float = p["shake_end"]
	if amp <= 0.0 or tau < 0.0 or tau >= end:
		return Vector2.ZERO
	var seed: int = p["seed"]
	var w: float = TAU * float(p["hz"])
	var env: float = amp * exp(-float(p["decay"]) * tau) * (1.0 - tau / end)
	return Vector2(sin(w * tau + h(seed, 1) * TAU), sin(w * tau * 1.3 + h(seed, 2) * TAU)) * env


## Plays event `id` on `host` (an FxPlayer child, full rect over it), or returns null when motion does not play
## (reduce effects, headless, the budget entry switched off, an unknown event): the caller shows the end state.
## `own_input`: the player takes the skip press itself (no other MotionSkip helper runs beside it).
static func play(id: StringName, ctx: Dictionary, host: Control, own_input: bool = false) -> FxPlayer:
	return play_event(config().event(id), ctx, host, own_input)


## FX4 core hook: plays event resource `e` (FxKit's or a family's) on `host` as `play` does. A family hands its own
## drawing in through `hooks` (FxPlayer's family-kind play hook, every key optional): `draw` Callable(ci, plan, f, t,
## ctx) for the effects whose kind FxDrawKit does not know; `frame` Callable(plan, t, ctx) -> FxFamPrims primitives,
## drawn each frame; `pose` Callable(plan, t, ctx) -> {offset, scale} for ctx.press (a pressed control). Null when
## motion does not play: the caller shows the end state.
static func play_event(e: FxEventData, ctx: Dictionary, host: Control, own_input: bool = false, hooks: Dictionary = {}) -> FxPlayer:
	if e == null or host == null or not Motion.live(e.budget_motion):
		return null
	return play_plan(e, plan_event(e, ctx), ctx, host, own_input, hooks)


## FX4: plays plan `p` of event `e` (a family's plan_event with its own keys added) on `host` as `play_event` does;
## null when the plan is empty.
static func play_plan(e: FxEventData, p: Dictionary, ctx: Dictionary, host: Control, own_input: bool = false,
		hooks: Dictionary = {}) -> FxPlayer:
	if e == null or host == null or p.is_empty() or not Motion.live(e.budget_motion):
		return null
	var fp := FxPlayer.new()
	fp.own_input = own_input
	fp.opt = e
	fp.draw_fn = hooks.get("draw", Callable())
	fp.frame_fn = hooks.get("frame", Callable())
	fp.pose_fn = hooks.get("pose", Callable())
	fp.name = "Fx_%s" % String(e.id)
	host.add_child(fp)
	fp.start(p, ctx)
	return fp
