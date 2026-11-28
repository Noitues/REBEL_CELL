class_name ImpactPunch
extends RefCounted
## FX2-C family 11 (impact_punch): a hit lands (attack, hit, health change, HQ damage). Three options, picked by
## `variant` in PATH (FxFamilyOptions); each is an FxEventData played on FxKit's tiers and clock (FxKit's plan, fitted to the budget,
## held to the tier), with the kinds below drawn here and the rest by FxDrawKit.
##   A  FX1b as approved: the wedge winds up and slams into the target (no motion line); flash, glow, spray, bits.
##   B  crunch: a heavier wind-up and the longest hit-stop; a comic impact star bursts at the contact and the target
##      dents (ink crush lines, a bruise) with few pieces: weight over sparkle.
##   C  splat: a short, snappy jab; the strike leaves a paint splat in the damage ink that drips down the target
##      through the settle (spray media), a small glow, no debris.
## Deterministic from ctx.seed (FxKit.h only). Context: FxKit.CTX_KEYS (at, from, poly, src_poly, src_color, budget,
## shake).

const PATH := "res://content/config/fx/families/impact_punch.tres"
const VARIANTS: Array[StringName] = FxFamilyOptions.VARIANTS
## The kinds this family draws itself (FxDrawKit draws the others in its events); all are drawn media, laid on twos.
const KINDS: Array[StringName] = [&"impact_star", &"crush", &"paint_splat"]
## Shape constants (geometry, not tuning). Star: its spikes, inner radius (share), the pop's peak scale and its share of
## the life, the inner white star's scale. Crush: the crush lines' cone (rad) and their share of the life drawing on.
## Splat: the blob's points, its spike share, satellite drops, drips, their run (share of the life) and head size.
const STAR_SPIKES := 9
const STAR_INNER := 0.48
const STAR_PEAK := 1.18
const STAR_POP := 0.18
const STAR_CORE := 0.5
const CRUSH_CONE := 2.2
const CRUSH_ON := 0.3
const SPLAT_POINTS := 20
const SPLAT_SPIKE := 0.55
const SPLAT_DROPS := 7
const SPLAT_DRIPS := 4
const DRIP_RUN := 0.7
const DRIP_HEAD := 0.12
const SPLAT_ON := 0.12

static var _cfg: FxFamilyOptions = null


## The family's options in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The plan of option `v` for `ctx`: FxKit.plan on FxKit's tiers with this event; `variant` names the option. Empty
## when it cannot play.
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


## Plays option `v` on `host` (an FxPlayer child), or null when motion does not play: the caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = config().event_for(v)
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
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
	if not StringName(f["kind"]) in KINDS:
		return
	var u: float = FxKit.drawn_u(p, f, t)[1]
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = f["seed"]
	var at: Vector2 = FxDrawKit.anchor(d, ctx)
	var dir: Vector2 = FxDrawKit.aim(ctx, seed)
	match StringName(f["kind"]):
		&"impact_star":
			impact_star(ci, d, u, seed, at)
		&"crush":
			crush(ci, d, u, seed, int(f["count"]), at, dir, ctx.get("poly", PackedVector2Array()))
		&"paint_splat":
			paint_splat(ci, d, u, seed, at, dir)


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


static func _fade(d: FxEffectData, u: float) -> float:
	return 1.0 if d.fade_share <= 0.0 else clampf((1.0 - u) / d.fade_share, 0.0, 1.0)


## B's impact star: the outline of a comic burst of STAR_SPIKES spikes round `at`, radius `r` (seeded spike lengths
## and turn).
static func star_points(seed: int, at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rot: float = FxKit.h(seed, 1) * TAU
	for k in STAR_SPIKES * 2:
		var ang: float = rot + TAU * float(k) / float(STAR_SPIKES * 2)
		var rr: float = r * (0.8 + 0.45 * FxKit.h(seed, 10 + k)) if k % 2 == 0 else r * STAR_INNER * (0.85 + 0.3 * FxKit.h(seed, 40 + k))
		pts.append(at + Vector2.from_angle(ang) * rr)
	return pts


## B (impact_star): the burst pops big at the contact (STAR_PEAK at STAR_POP of its life), settles to size, holds and
## fades; damage ink with an ink outline and a white-hot core star.
static func impact_star(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2) -> void:
	var s: float = lerpf(0.35, STAR_PEAK, u / STAR_POP) if u < STAR_POP else lerpf(STAR_PEAK, 1.0, minf(1.0, (u - STAR_POP) / STAR_POP))
	var alpha: float = _fade(d, u)
	var outer: PackedVector2Array = star_points(seed, at, d.spread_px * s)
	var ink := PackedVector2Array()
	for q in outer:
		ink.append(at + (q - at) * 1.12)
	ci.draw_colored_polygon(ink, _a(Palette.INK, 0.85 * alpha))
	ci.draw_colored_polygon(outer, _a(d.color, alpha))
	var core := PackedVector2Array()
	for q in outer:
		core.append(at + (q - at) * STAR_CORE)
	ci.draw_colored_polygon(core, _a(d.color_2, alpha))


## B (crush): the target dents: a bruise of the second ink over its wedge and `count` ink crush lines that crack out
## from the contact into it (the cone round the strike, CRUSH_CONE), drawn on over CRUSH_ON of the life, then still.
static func crush(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, at: Vector2, dir: Vector2,
		poly: PackedVector2Array) -> void:
	var alpha: float = _fade(d, u)
	if poly.size() >= 3:
		ci.draw_colored_polygon(poly, _a(d.color_2, 0.35 * alpha))
	var grow: float = clampf(u / CRUSH_ON, 0.0, 1.0)
	for k in count:
		var ang: float = (FxKit.h(seed, k, 1) - 0.5) * CRUSH_CONE
		var v: Vector2 = dir.rotated(ang)
		var ln: float = d.spread_px * (0.45 + 0.55 * FxKit.h(seed, k, 2)) * grow
		var kink: Vector2 = at + v * ln * 0.5 + v.orthogonal() * (FxKit.h(seed, k, 3) - 0.5) * ln * 0.3
		var line := PackedVector2Array([at, kink, at + v * ln])
		var segs: Array = [line] if poly.size() < 3 else Geometry2D.intersect_polyline_with_polygon(line, poly)
		for sg in segs:
			ci.draw_polyline(sg, _a(Palette.INK, alpha), d.size_px * (1.0 - 0.4 * FxKit.h(seed, k, 4)), true)


## C's splat outline round `at` (radius `r`): SPLAT_POINTS points, every third one a spike, stretched along the
## strike `dir`.
static func splat_points(seed: int, at: Vector2, dir: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in SPLAT_POINTS:
		var ang: float = TAU * float(k) / float(SPLAT_POINTS)
		var rr: float = r * (0.7 + 0.3 * FxKit.h(seed, 100 + k))
		if k % 3 == 0:
			rr *= 1.0 + SPLAT_SPIKE * FxKit.h(seed, 130 + k)
		var v: Vector2 = Vector2.from_angle(ang)
		v += dir * v.dot(dir) * 0.35  # flung along the strike
		pts.append(at + v * rr)
	return pts


## C (paint_splat): the damage ink splats on at the contact (SPLAT_ON of its life, expo out), satellite drops thrown
## along the strike, then SPLAT_DRIPS drips run down from its foot through the settle; it holds, then fades.
static func paint_splat(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, dir: Vector2) -> void:
	var on: float = 1.0 - pow(2.0, -10.0 * clampf(u / SPLAT_ON, 0.0, 1.0))
	var alpha: float = _fade(d, u)
	var r: float = d.spread_px * on
	if r <= 0.5:
		return
	var blob: PackedVector2Array = splat_points(seed, at, dir, r)
	ci.draw_colored_polygon(blob, _a(d.color, alpha))
	var hi := PackedVector2Array()
	for q in blob:
		hi.append(at + (q - at) * 0.45 - dir * r * 0.15)
	ci.draw_colored_polygon(hi, _a(d.color_2, 0.55 * alpha))
	for k in SPLAT_DROPS:
		var v: Vector2 = dir.rotated((FxKit.h(seed, k, 20) - 0.5) * 1.6)
		var dist: float = r * (1.25 + 0.9 * FxKit.h(seed, k, 21))
		ci.draw_circle(at + v * dist, d.size_px * (0.4 + 0.8 * FxKit.h(seed, k, 22)) * on, _a(d.color, alpha))
	var run: float = clampf((u - SPLAT_ON) / DRIP_RUN, 0.0, 1.0)
	if run <= 0.0:
		return
	for k in SPLAT_DRIPS:
		var x: float = (FxKit.h(seed, k, 30) - 0.5) * 1.4 * r
		var top: Vector2 = at + Vector2(x, r * 0.55)
		var ln: float = d.spread_px * (0.6 + 0.9 * FxKit.h(seed, k, 31)) * (1.0 - pow(1.0 - run, 2.0))
		var w: float = d.size_px * (0.5 + 0.5 * FxKit.h(seed, k, 32))
		ci.draw_line(top, top + Vector2(0.0, ln), _a(d.color, alpha), w, true)
		ci.draw_circle(top + Vector2(0.0, ln), w * (0.5 + DRIP_HEAD * 4.0), _a(d.color, alpha))
