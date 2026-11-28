class_name ImpactPunch
extends RefCounted
## FX3-C family 11 (impact_punch): a hit lands (attack, hit, health change, HQ damage). The final option is A, the FX1b
## slam the designer approved (VERDICTS "Batch C"; B crunch and C splat are history in
## docs/handoff/art_fx1/families/impact_punch.md): the source winds up and slams into the target (no motion line),
## the target flashes, magenta spray and bits fly. Fixes: the impact burst is a hard-edged ink / sticker shape
## (`ink_burst`: a die-cut burst in the damage ink, laid on twos, cut off whole), not a soft glow, and sits on the near
## side of the contact, off the number; the pink wash is gone by ~400 ms so the wedge's colour and number show. One
## FxEventData per game event in PATH, played on FxKit's tiers and clock. Deterministic from ctx.seed (FxKit.h only).
## Context: FxKit.CTX_KEYS (at, from, poly, src_poly, src_color, budget, shake).

const PATH := "res://content/config/fx/families/impact_punch.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"attack", &"hit", &"health_change", &"hq_damage"]
## The kinds this family draws itself (FxDrawKit draws the others in its events).
const KINDS: Array[StringName] = [&"ink_burst"]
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

static var _cfg: FxFamilyOptions = null


## The family's config in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test tunes a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The plan of game event `ev` (EVENTS; empty: the default) for `ctx`: FxKit.plan on FxKit's tiers with this event.
## Empty when it cannot play.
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
## state.
static func play(ev: StringName, ctx: Dictionary, host: Control, own_input: bool = false) -> FxPlayer:
	var e: FxEventData = config().event_for(ev)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ev, ctx)
	if p.is_empty():
		return null
	var fp := FxPlayer.new()
	fp.own_input = own_input
	fp.name = "Fx_%s" % String(e.id)
	host.add_child(fp)
	fp.start(p, ctx)
	fp.draw.connect(draw_own.bind(fp))
	return fp


## Draws this family's own kinds of `fp`'s plan at its time (on `fp`, after FxDrawKit's).
static func draw_own(fp: FxPlayer) -> void:
	if not fp.motion_running():
		return
	for f in fp.plan.get("fx", []):
		draw(fp, fp.plan, f, fp.t, fp.ctx)


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`: laid on twos (FxKit.drawn_u).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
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
