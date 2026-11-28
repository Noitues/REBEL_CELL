class_name GlassShatter
extends RefCounted
## FX3-C family 9 (glass_shatter): a protection breaks (shatter plank / seal / wall, block_break). The final option is
## A, the FX1b split the designer approved (VERDICTS "Batch C"; B shear and C star burst are history in
## docs/handoff/art_fx1/families/glass_shatter.md), with the critics' fixes: the cover and its crack read a frame
## sooner, the halves are gone by the effect's `fade_share` of the split (~170 ms after the contact), the bits are
## tiny and gone by the event's end. The corp's cover (ctx.holo) is glass in its colour (clean, scan-lined, stepped);
## ours is never glassy: a tape-and-paper cover that tears along the crack (white fibre, ink edge) into paper halves
## and ink bits. One FxEventData per game event in PATH, played on FxKit's tiers and clock (its plan, fitted to the
## budget, held to the tier). Deterministic from ctx.seed (FxKit.h only). Context: FxKit.CTX_KEYS (poly, at, from,
## holo, poly_color, budget, shake).

const PATH := "res://content/config/fx/families/glass_shatter.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"shatter_plank", &"shatter_seal", &"shatter_wall", &"block_break"]
## The kinds this family draws itself (FxDrawKit draws the others in its events).
const KINDS: Array[StringName] = [&"glass_split"]
## Shape constants (geometry, not tuning): the share of the wind-up the cover takes to frost on (FxDrawKit's was 0.8)
## and how much of the wind-up before the contact the crack shows (a frame sooner); the bits' birth window and life
## (shares of the split: born as the halves start to go, dead by its end); the torn edge's fibre and ink widths (px)
## and the tape cover's sheen.
const FROST_IN := 0.5
const CRACK_LEAD := 0.25
const BIT_BORN0 := 0.04
const BIT_BORN_SPAN := 0.4
const BIT_LIFE := 0.55
const FIBRE_PX := 3.5
const EDGE_PX := 1.2
const TAPE_SHEEN := 0.25

static var _cfg: FxFamilyOptions = null


## The family's config in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test tunes a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The plan of game event `ev` (EVENTS; empty: the default) for `ctx`: FxKit.plan on FxKit's tiers with this event
## (budget, caps and clock as FxKit's). Empty when it cannot play.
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


## Plays game event `ev` on `host` (an FxPlayer child), or null when motion does not play (reduce effects, headless,
## the budget entry off): the caller shows the end state. MotionSkip as FxKit.play.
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


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`.
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if StringName(f["kind"]) != &"glass_split":
		return
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	glass_split(ci, f["data"], p, t, int(f["seed"]), int(f["count"]), ctx)


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


static func _closed(poly: PackedVector2Array) -> PackedVector2Array:
	return poly + PackedVector2Array([poly[0]])


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


static func _centroid(poly: PackedVector2Array) -> Vector2:
	var m: Vector2 = Vector2.ZERO
	for q in poly:
		m += q
	return m / maxf(1.0, float(poly.size()))


## The split's progress at real time `t` (0 at the end of the hit-stop, 1 at the end of the event).
static func split_u(p: Dictionary, t: float) -> float:
	var a: float = p["a"]
	var hh: float = p["h"]
	return clampf((t - a - hh) / maxf(0.001, float(p["total"]) - a - hh), 0.0, 1.0)


## The cover's strength at real time `t`: frosting on over FROST_IN of the wind-up, whole through the hit-stop, the
## halves gone by `d.fade_share` of the split.
static func cover_alpha(d: FxEffectData, p: Dictionary, t: float) -> float:
	var a: float = p["a"]
	if t < a + float(p["h"]):
		var g: float = clampf(t / maxf(0.001, a * FROST_IN), 0.0, 1.0)
		return 1.0 - pow(1.0 - g, 3.0)
	return 1.0 - smoothstep(0.0, maxf(0.01, d.fade_share), split_u(p, t))


## True once the crack shows (CRACK_LEAD of the wind-up before the contact).
static func crack_on(p: Dictionary, t: float) -> bool:
	return t >= float(p["a"]) * (1.0 - CRACK_LEAD)


## The life (0..1; < 0 not born, > 1 gone) of bit `k` of `seed` at split progress `ru`, born nearer the crack first
## (`near` 0..1 its distance from it).
static func bit_life(seed: int, k: int, near: float, ru: float) -> float:
	var born: float = BIT_BORN0 + BIT_BORN_SPAN * (0.55 * near + 0.45 * FxKit.h(seed, k, 5))
	return (ru - born) / BIT_LIFE


## glass_split: see the class notes. The crack runs through ctx.at square to the strike (tilted up to `cone_deg`);
## the halves part `spread_px`, turn and (paper) fall; `count` bits of `size_px`.
static func glass_split(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, count: int,
		ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var a: float = p["a"]
	var hh: float = p["h"]
	var fps: float = p["drawn_fps"]
	var holo: bool = bool(ctx.get("holo", false))
	var tint: Color = ctx.get("poly_color", d.color) if holo else d.color
	var span: float = maxf(1.0, _bounds(poly).size.length())
	var c: Vector2 = ctx.get("at", _centroid(poly))
	if not Geometry2D.is_point_in_polygon(c, poly):
		c = _centroid(poly)
	var cut: Vector2 = FxDrawKit.aim(ctx, seed).orthogonal().rotated((FxKit.h(seed, 3) - 0.5) * deg_to_rad(d.cone_deg))
	var n: Vector2 = cut.orthogonal()
	var crack: PackedVector2Array = FxDrawKit.crack_line(seed, c, cut, span)
	var alpha: float = cover_alpha(d, p, t)
	if t < a + hh:
		var g: float = clampf(t / maxf(0.001, a * FROST_IN), 0.0, 1.0)
		if holo:
			FxDrawKit._glass(ci, d, poly, tint, true, seed, alpha, g, t, fps, c, span)
			if crack_on(p, t):
				FxDrawKit._draw_crack(ci, d, poly, crack, seed, c, cut, span)
		else:
			_tape(ci, poly, alpha)
			if crack_on(p, t):
				for ln in Geometry2D.intersect_polyline_with_polygon(crack, poly):
					_torn(ci, ln, 1.0)
		return
	var ru: float = split_u(p, t)
	var halves: Array = FxDrawKit.split_halves(poly, crack, n, span)
	if alpha > 0.0:
		var edges: Array = Geometry2D.intersect_polyline_with_polygon(crack, poly)
		for side in 2:
			ci.draw_set_transform_matrix(FxDrawKit.half_xf(d, halves[side], side, n, ru, holo))
			for piece in halves[side]:
				if holo:
					FxDrawKit._glass(ci, d, piece, tint, true, seed, alpha, 1.0, t, fps, c, span)
				else:
					_tape(ci, piece, alpha)
			if not holo:
				for ln in edges:
					_torn(ci, ln, alpha)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_bits(ci, d, halves, seed, count, n, c, span, ru, t, fps, holo, tint)


## Our cover over `poly`: translucent masking tape with an ink edge and a matte paper sheen inside it.
static func _tape(ci: CanvasItem, poly: PackedVector2Array, alpha: float) -> void:
	if alpha <= 0.0 or poly.size() < 3:
		return
	ci.draw_colored_polygon(poly, _a(Palette.TAPE, alpha))
	for inner in Geometry2D.offset_polygon(poly, -3.0):
		if inner.size() >= 3:
			ci.draw_colored_polygon(inner, _a(Palette.PAPER, TAPE_SHEEN * alpha))
	ci.draw_polyline(_closed(poly), _a(Palette.INK, 0.8 * alpha), EDGE_PX, true)


## A torn paper edge along `ln`: white fibre under a thin ink line.
static func _torn(ci: CanvasItem, ln: PackedVector2Array, alpha: float) -> void:
	ci.draw_polyline(ln, _a(Palette.PAPER, alpha), FIBRE_PX, true)
	ci.draw_polyline(ln, _a(Palette.INK, alpha), EDGE_PX, true)


## The bits the halves leave: each born inside its half (nearer the crack first), carried off with it, then flying
## out; holo shards in the corp's colour float and flicker on the pixel grid; ours are ink dots and a few paper flecks,
## falling.
static func _bits(ci: CanvasItem, d: FxEffectData, halves: Array, seed: int, count: int, n: Vector2, c: Vector2,
		span: float, ru: float, t: float, fps: float, holo: bool, tint: Color) -> void:
	var biggest: Array[PackedVector2Array] = []
	for side in 2:
		var big := PackedVector2Array()
		for piece in halves[side]:
			if (piece as PackedVector2Array).size() > big.size():
				big = piece
		biggest.append(big)
	for k in count:
		var side: int = k % 2
		if biggest[side].size() < 3:
			continue
		var src: Vector2 = FxDrawKit.point_in(biggest[side], FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var near: float = clampf(absf((src - c).dot(n)) / (span * 0.5), 0.0, 1.0)
		var lu: float = bit_life(seed, k, near, ru)
		if lu < 0.0 or lu > 1.0:
			continue
		var p0: Vector2 = FxDrawKit.half_xf(d, halves[side], side, n, ru - lu * BIT_LIFE, holo) * src
		var sgn: float = 1.0 if side == 0 else -1.0
		var v: Vector2 = (n * sgn + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.9).normalized()
		var drift: Vector2 = Vector2.UP * d.spread_px * 0.25 * lu if holo else Vector2.DOWN * d.spread_px * 0.7 * lu * lu
		var pos: Vector2 = p0 + v * d.spread_px * 0.7 * (1.0 - pow(1.0 - lu, 3.0)) + drift
		if holo and fps > 0.0:
			pos = pos.snapped(Vector2(2.0, 2.0))
		var fade: float = 1.0 - lu * lu
		var sz: float = d.size_px * (0.6 + 0.8 * FxKit.h(seed, k, 7)) * (1.0 - 0.5 * lu)
		if holo:
			var on: float = 1.0 if fps <= 0.0 or FxKit.h(seed, k, 60 + floori(t * fps * 2.0)) > 0.25 else 0.35
			var col: Color = tint.lerp(d.color_2, 0.35)
			if k % 4 == 0:
				ci.draw_line(pos - Vector2(sz, 0.0), pos + Vector2(sz, 0.0), _a(col, fade * on), 1.0)
				continue
			var tri := PackedVector2Array([pos + Vector2(-sz, -sz * 0.4), pos + Vector2(sz * 0.8, -sz * 0.6),
				pos + Vector2(-sz * 0.1, sz * 0.7)])
			ci.draw_colored_polygon(tri, _a(col, 0.8 * fade * on))
		elif k % 3 == 0:
			var spin: float = (FxKit.h(seed, k, 8) - 0.5) * TAU * 1.5 * lu
			var fleck := PackedVector2Array([Vector2(-sz, -sz * 0.5), Vector2(sz, -sz * 0.2), Vector2(-sz * 0.2, sz * 0.7)])
			ci.draw_set_transform(pos, spin, Vector2.ONE)
			ci.draw_colored_polygon(fleck, _a(Palette.PAPER, fade))
			ci.draw_polyline(_closed(fleck), _a(Palette.INK, fade), 1.0, true)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			ci.draw_circle(pos, sz * 0.5, _a(Palette.INK, fade))
