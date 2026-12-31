class_name ImpactPunch
extends RefCounted
## FX3-C family 11 (impact_punch): a hit lands (attack, hit, health change, HQ damage). The final option is A, the FX1b
## slam the designer approved (VERDICTS "Batch C"; B crunch and C splat are history in
## docs/handoff/art_fx1/families/impact_punch.md): the source winds up and slams into the target (no motion line),
## the target flashes, magenta spray and bits fly. Fixes: the impact burst is a hard-edged ink / sticker shape
## (`ink_burst`: a die-cut burst in the damage ink, laid on twos, cut off whole), not a soft glow, and sits on the near
## side of the contact, off the number; the pink wash is gone by ~400 ms so the wedge's colour and number show. One
## FxEventData per game event in PATH, played on FxKit's tiers and clock. Deterministic from ctx.seed (FxKit.h only).
## FX5 round 1: the attack is `orbit_ram` (#1): the attacking wedge is picked up off the wheel (it lifts, its shadow
## drops away, a dark socket stays behind), swings round the hub along the wheel to its target and rams into it, then
## springs home; the die-cut burst and the ink spray sit ON the target's number (#81, #82: ctx.num_at).
## Context: FxKit.CTX_KEYS (at, from, poly, src_poly, src_color, budget, shake) and center (the hub), num_at (the
## target's number).

const PATH := "res://content/config/fx/families/impact_punch.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"attack", &"hit", &"health_change", &"hq_damage"]
## The kinds this family draws itself (FxDrawKit draws the others in its events).
const KINDS: Array[StringName] = [&"ink_burst", &"orbit_ram"]
## Shape constants (geometry, not tuning): the burst's spikes and inner radius (share), its pop (peak scale and the
## share of its life it takes to settle), how far back along the strike it sits (share of its radius) and its die-cut
## and ink edges (px).
const SPIKES := 8
const INNER := 0.5
const POP_PEAK := 1.25
const POP_SHARE := 0.25
const BACK := 0.9
const DIECUT_PX := 3.0
const EDGE_PX := 1.5
## orbit_ram (geometry): how far the rammer runs on into its target at the contact (share of a wedge's angle), the
## most it winds back (share of a wedge's angle), the share of the wind-up it takes to lift, its lifted scale and the
## shadow's drop when up (px).
const RAM_INTO := 0.3
const WINDUP_MAX := 0.35
const LIFT_SHARE := 0.4
const LIFT_SCALE := 0.1
const LIFT_SHADOW := Vector2(8.0, 14.0)
const RIM_PX := 3.0

static var _cfg: FxFamilyData = null


## The family's config in use (PATH on first use).
static func config() -> FxFamilyData:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyData
	return _cfg


## Uses `cfg` instead of the file (a lab or test tunes a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyData) -> void:
	_cfg = cfg


## The plan of game event `ev` (EVENTS; empty: the default) for `ctx`: FxKit.plan_event on FxKit's tiers.
## Empty when it cannot play.
static func plan(ev: StringName, ctx: Dictionary) -> Dictionary:
	var e: FxEventData = config().event_for(ev)
	if e == null:
		return {}
	return FxKit.plan_event(e, ctx)


## Plays game event `ev` on `host` (an FxPlayer child), or null when motion does not play: the caller shows the end
## state.
static func play(ev: StringName, ctx: Dictionary, host: Control, own_input: bool = false) -> FxPlayer:
	var e: FxEventData = config().event_for(ev)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var c: Dictionary = on_number(ctx)
	var p: Dictionary = plan(ev, c)
	return FxKit.play_plan(e, p, c, host, own_input, {"draw": Callable(ImpactPunch, &"draw")})


## FX5 (#81, #82): `ctx` with the impact point moved onto the target's number (ctx.num_at) when it has one.
static func on_number(ctx: Dictionary) -> Dictionary:
	if not ctx.has("num_at"):
		return ctx
	var c: Dictionary = ctx.duplicate()
	c["at"] = ctx["num_at"]
	return c


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`: laid on twos (FxKit.drawn_u).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if StringName(f["kind"]) == &"orbit_ram":
		if FxKit.fx_u(p, f, t) >= 0.0 and FxKit.fx_u(p, f, t) <= 1.0:
			orbit_ram(ci, f["data"], p, t, ctx)
		return
	if StringName(f["kind"]) != &"ink_burst":
		return
	var u: float = FxKit.drawn_u(p, f, t)[1]
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = f["seed"]
	ink_burst(ci, d, u, seed, burst_at(d, ctx, seed))


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


## Where the burst sits: BACK of its radius back along the strike from the anchor (the near side of the contact, off
## the target's number); on the anchor when nothing strikes.
static func burst_at(d: FxEffectData, ctx: Dictionary, seed: int) -> Vector2:
	var at: Vector2 = FxDrawKit.anchor(d, ctx)
	if ctx.has("num_at"):
		return at  # FX5: on the number
	if not ctx.has("from") or Vector2(ctx["from"]).distance_to(at) < 0.5:
		return at
	return at - FxDrawKit.aim(ctx, seed) * d.spread_px * BACK


## The burst's outline round `at`, radius `r`: SPIKES seeded spikes, seeded turn.
static func burst_points(seed: int, at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rot: float = FxKit.h(seed, 1) * TAU
	for k in SPIKES * 2:
		var ang: float = rot + TAU * float(k) / float(SPIKES * 2)
		var rr: float = r * (0.8 + 0.4 * FxKit.h(seed, 10 + k)) if k % 2 == 0 else r * INNER * (0.85 + 0.3 * FxKit.h(seed, 40 + k))
		pts.append(at + Vector2.from_angle(ang) * rr)
	return pts


## The burst's scale at `u`: popped big at the contact (POP_PEAK), settled to 1 by POP_SHARE of its life.
static func burst_scale(u: float) -> float:
	return lerpf(POP_PEAK, 1.0, clampf(u / POP_SHARE, 0.0, 1.0))


## ink_burst: a die-cut sticker burst (white die-cut, the damage ink, an ink edge) of radius `spread_px` at `at`,
## popped on at the contact and held whole; it is cut off at the end of its life (no fade: a hard edge).
static func ink_burst(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2) -> void:
	var pts: PackedVector2Array = burst_points(seed, at, d.spread_px * burst_scale(u))
	var cut := PackedVector2Array()
	for q in pts:
		cut.append(at + (q - at) * (1.0 + DIECUT_PX / maxf(1.0, d.spread_px)))
	ci.draw_colored_polygon(cut, d.color_2)
	ci.draw_colored_polygon(pts, d.color)
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Palette.INK, EDGE_PX, true)


## The angle (rad) the rammer has swung round the hub at real time `t`: the strike (FxKit.body_offset over `reach`)
## mapped onto the arc from its own slot to RAM_INTO of a wedge inside its target's; the wind-up is capped at
## WINDUP_MAX of a wedge, the knock runs on in wedges.
static func ram_angle(p: Dictionary, t: float, ctx: Dictionary) -> float:
	var hub: Vector2 = ctx.get("center", Vector2.ZERO)
	var src: PackedVector2Array = ctx.get("src_poly", PackedVector2Array())
	var dst: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if src.size() < 3 or dst.size() < 3:
		return 0.0
	var a0: float = (_centroid(src) - hub).angle()
	var delta: float = wrapf((_centroid(dst) - hub).angle() - a0, -PI, PI)
	var slot: float = wedge_angle(src, hub)
	var dir: float = signf(delta) if absf(delta) > 0.0001 else 1.0
	var span: float = delta - dir * slot * (1.0 - RAM_INTO)
	if signf(span) != dir:
		span = dir * slot * RAM_INTO
	var s: float = FxKit.body_offset(p, t) / maxf(1.0, float(p["reach"]))
	if s < 0.0:
		return dir * maxf(s, -1.0) * slot * WINDUP_MAX
	if s > 1.0:
		return span + dir * (s - 1.0) * slot
	return span * s


## A wedge's angular width (rad) seen from `hub`.
static func wedge_angle(poly: PackedVector2Array, hub: Vector2) -> float:
	var c: float = (_centroid(poly) - hub).angle()
	var lo: float = 0.0
	var hi: float = 0.0
	for q in poly:
		var a: float = wrapf((q - hub).angle() - c, -PI, PI)
		lo = minf(lo, a)
		hi = maxf(hi, a)
	return hi - lo


## How far the rammer is off the paper (0..1) at real time `t`: up through the first LIFT_SHARE of the wind-up, held
## up through the swing and the impact, set back down through the settle.
static func ram_lift(p: Dictionary, t: float) -> float:
	var pose: Array = FxKit.body_pose(p, t)
	match int(pose[0]):
		FxEffectData.Phase.ANTICIPATION:
			return 1.0 - pow(1.0 - clampf(float(pose[1]) / LIFT_SHARE, 0.0, 1.0), 3.0)
		FxEffectData.Phase.SETTLE:
			return 1.0 - FxKit.ease_phase(p, 2, pose[1])
	return 1.0


## orbit_ram (the body clock): the source wedge (ctx.src_poly) leaves its dark socket (color_2), lifted (scale, the
## shadow dropping away) and turned round the hub (ctx.center) by ram_angle into its target (ctx.poly), in its own
## colour (ctx.src_color) with an edge of the impact ink (color) on an ink rim.
static func orbit_ram(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> void:
	var src: PackedVector2Array = ctx.get("src_poly", PackedVector2Array())
	if src.size() < 3:
		return
	var hub: Vector2 = ctx.get("center", Vector2.ZERO)
	var ang: float = ram_angle(p, t, ctx)
	var lift: float = ram_lift(p, t)
	var mid: Vector2 = _centroid(src)
	var moved_mid: Vector2 = hub + (mid - hub).rotated(ang)
	var sc: float = 1.0 + LIFT_SCALE * lift
	ci.draw_colored_polygon(src, d.color_2)
	var moved := PackedVector2Array()
	for q in src:
		moved.append(moved_mid + (hub + (q - hub).rotated(ang) - moved_mid) * sc)
	var shadow := PackedVector2Array()
	for q in moved:
		shadow.append(q + Vector2(3.0, 4.0) + LIFT_SHADOW * lift)
	ci.draw_colored_polygon(shadow, _a(Palette.PENCIL_SHADOW, 0.6 + 0.25 * (1.0 - lift)))
	ci.draw_colored_polygon(moved, ctx.get("src_color", d.color))
	# its edge in the impact ink over an ink rim: a dark corp wedge still reads in the air over the dark wheel
	ci.draw_polyline(moved + PackedVector2Array([moved[0]]), Palette.INK, RIM_PX + 2.0, true)
	ci.draw_polyline(moved + PackedVector2Array([moved[0]]), d.color, RIM_PX, true)


static func _centroid(poly: PackedVector2Array) -> Vector2:
	var m: Vector2 = Vector2.ZERO
	for q in poly:
		m += q
	return m / maxf(1.0, float(poly.size()))
