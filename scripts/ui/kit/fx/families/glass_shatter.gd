class_name GlassShatter
extends RefCounted
## FX2-C family 9 (glass_shatter): protection breaks (shatter plank / seal / wall, block_break). Three options, picked by
## `variant` in PATH (FxFamilyOptions); each is an FxEventData played on FxKit's tiers and clock (the plan is FxKit's own, fitted to the
## event's budget and held to its tier), with the kinds below drawn here and the rest by FxDrawKit.
##   A  FX1b as approved: the whole wedge frosts to glass, cracks across, the halves part and dissolve into bits.
##   B  shear: the same glass and crack, a glint runs the crack through the hit-stop, then the halves slide apart along
##      it like a cut pane and crumble from the crack outward (bits fall for ours, drift up stepped for the corp's).
##   C  star: the glass cracks in a star from the contact, the pane bursts into wedge shards that fly out turning (their
##      sheen glints as they turn) and dissolve into bits at their edges.
## Deterministic from ctx.seed (FxKit.h only). Context: FxKit.CTX_KEYS (poly, at, from, holo, poly_color, budget, shake).

const PATH := "res://content/config/fx/families/glass_shatter.tres"
const VARIANTS: Array[StringName] = FxFamilyOptions.VARIANTS
## The kinds this family draws itself (FxDrawKit draws the others in its events).
const KINDS: Array[StringName] = [&"glass_shear", &"glass_star"]
## Shape constants (geometry, not tuning). Shear: the share of the hit-stop the glint takes to run the crack, its
## length (share of the crack), the bits' birth window and life (shares of the split). Star: the rays' angular jitter
## (share of a sector), how far the ray tips reach past the wedge (share of its size), the web ring radii (shares of
## the size), the shards' fade window (shares of the split) and their bits' birth window and life.
const GLINT_LEN := 0.22
const SHEAR_BORN_SPAN := 0.55
const SHEAR_LIFE := 0.42
const SHEAR_APART := 0.25
const STAR_JITTER := 0.35
const STAR_REACH := 1.5
const WEB_RINGS: Array[float] = [0.12, 0.24]
const SHARD_FADE0 := 0.35
const SHARD_FADE1 := 0.8
const STAR_BORN0 := 0.3
const STAR_BORN_SPAN := 0.4
const STAR_LIFE := 0.4

static var _cfg: FxFamilyOptions = null


## The family's options in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The plan of option `v` for `ctx`: FxKit.plan on FxKit's tiers with this event (budget, caps and clock as FxKit's);
## `variant` names the option. Empty when it cannot play.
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


## Plays option `v` on `host` (an FxPlayer child), or null when motion does not play (reduce effects, headless, the
## budget entry off): the caller shows the end state. MotionSkip as FxKit.play.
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


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`.
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	match StringName(f["kind"]):
		&"glass_shear":
			glass_shear(ci, f["data"], p, t, int(f["seed"]), int(f["count"]), ctx)
		&"glass_star":
			glass_star(ci, f["data"], p, t, int(f["seed"]), int(f["count"]), ctx)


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


## The glass's frame of `ctx` for seed `seed`: [poly, centre (the contact, inside the wedge), cut (along the crack),
## n (across it), span (the wedge's size), holo, tint]. Empty when there is no wedge.
static func frame(d: FxEffectData, ctx: Dictionary, seed: int) -> Array:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return []
	var holo: bool = bool(ctx.get("holo", false))
	var c: Vector2 = ctx.get("at", _centroid(poly))
	if not Geometry2D.is_point_in_polygon(c, poly):
		c = _centroid(poly)
	var cut: Vector2 = FxDrawKit.aim(ctx, seed).orthogonal().rotated((FxKit.h(seed, 3) - 0.5) * deg_to_rad(d.cone_deg))
	return [poly, c, cut, cut.orthogonal(), maxf(1.0, _bounds(poly).size.length()), holo,
		ctx.get("poly_color", d.color) if holo else d.color]


## The wind-up of B and C (as A's): the glass frosts on over the anticipation and holds through the hit-stop.
static func _frost(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, fr: Array) -> void:
	var a: float = p["a"]
	var g: float = clampf(t / maxf(0.001, a * FxDrawKit.GLASS_IN), 0.0, 1.0)
	FxDrawKit._glass(ci, d, fr[0], fr[6], fr[5], seed, 1.0 - pow(1.0 - g, 3.0), g, t, float(p["drawn_fps"]), fr[1], fr[4])


## The split's progress at real time `t` (0 at the end of the hit-stop, 1 at the end of the event).
static func split_u(p: Dictionary, t: float) -> float:
	var a: float = p["a"]
	var hh: float = p["h"]
	return clampf((t - a - hh) / maxf(0.001, float(p["total"]) - a - hh), 0.0, 1.0)


## B, the shear of half `side` `ru` into the split: it slides along the crack (`cut`, the halves opposite ways, expo
## out) by `spread_px`, parts a little across it and, paper, drops.
static func shear_xf(d: FxEffectData, side: int, cut: Vector2, n: Vector2, ru: float, holo: bool) -> Transform2D:
	var sgn: float = 1.0 if side == 0 else -1.0
	var e: float = 1.0 - pow(2.0, -10.0 * ru)
	var fall: Vector2 = Vector2.ZERO if holo else Vector2.DOWN * d.spread_px * 0.4 * ru * ru
	return Transform2D(0.0, cut * sgn * d.spread_px * e + n * sgn * d.spread_px * SHEAR_APART * e + fall)


## B (glass_shear): A's glass and crack; through the hit-stop a glint runs the crack end to end; then the halves shear
## apart along it and crumble from the crack outward into `count` bits.
static func glass_shear(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, count: int,
		ctx: Dictionary) -> void:
	var fr: Array = frame(d, ctx, seed)
	if fr.is_empty():
		return
	var poly: PackedVector2Array = fr[0]
	var c: Vector2 = fr[1]
	var cut: Vector2 = fr[2]
	var n: Vector2 = fr[3]
	var span: float = fr[4]
	var holo: bool = fr[5]
	var tint: Color = fr[6]
	var a: float = p["a"]
	var hh: float = p["h"]
	var fps: float = p["drawn_fps"]
	var crack: PackedVector2Array = FxDrawKit.crack_line(seed, c, cut, span)
	var lines: Array = Geometry2D.intersect_polyline_with_polygon(crack, poly)
	if t < a + hh:
		_frost(ci, d, p, t, seed, fr)
		if t >= a:
			for ln in lines:
				ci.draw_polyline(ln, _a(Palette.INK, 0.7), 3.0, true)
				ci.draw_polyline(ln, d.color_2, 1.4, true)
			# the glint: a bright run along the crack, end to end through the hit-stop
			var g: float = clampf((t - a) / maxf(0.001, hh), 0.0, 1.0)
			var s0: float = lerpf(-1.0 - GLINT_LEN, 1.0, g)
			var run := PackedVector2Array([c + cut * s0 * span, c + cut * (s0 + GLINT_LEN) * span])
			for seg in Geometry2D.intersect_polyline_with_polygon(run, poly):
				ci.draw_polyline(seg, d.color_2, 4.0, true)
		return
	var ru: float = split_u(p, t)
	var halves: Array = FxDrawKit.split_halves(poly, crack, n, span)
	var fade: float = 1.0 - smoothstep(0.1, 0.7, ru)
	for side in 2:
		ci.draw_set_transform_matrix(shear_xf(d, side, cut, n, ru, holo))
		for piece in halves[side]:
			# crumbling from the crack: the edge nearest it goes first
			var keep: PackedVector2Array = piece
			var eat: float = span * 0.5 * smoothstep(0.05, 0.9, ru)
			var line_c: Vector2 = c + n * (1.0 if side == 0 else -1.0) * eat
			var cl: PackedVector2Array = FxDrawKit.clip_half(keep, line_c, n * (-1.0 if side == 0 else 1.0))
			if cl.size() >= 3:
				FxDrawKit._glass(ci, d, cl, tint, holo, seed, fade, 1.0, t, fps, c, span)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	shear_bits(ci, d, halves, seed, count, c, cut, n, span, ru, t, fps, holo, tint)


## B's bits: born along the crack first and further out later, carried by their half's shear, then paper falls and
## turns, holo drifts up and flickers.
static func shear_bits(ci: CanvasItem, d: FxEffectData, halves: Array, seed: int, count: int, c: Vector2, cut: Vector2,
		n: Vector2, span: float, ru: float, t: float, fps: float, holo: bool, tint: Color) -> void:
	for k in count:
		var side: int = k % 2
		var big := PackedVector2Array()
		for piece in halves[side]:
			if (piece as PackedVector2Array).size() > big.size():
				big = piece
		if big.size() < 3:
			continue
		var src: Vector2 = FxDrawKit.point_in(big, FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var near: float = clampf(absf((src - c).dot(n)) / (span * 0.5), 0.0, 1.0)
		var born: float = 0.02 + SHEAR_BORN_SPAN * near
		var lu: float = (ru - born) / SHEAR_LIFE
		if lu < 0.0 or lu > 1.0:
			continue
		var sgn: float = 1.0 if side == 0 else -1.0
		var p0: Vector2 = shear_xf(d, side, cut, n, born, holo) * src
		var v: Vector2 = (n * sgn * 0.6 + cut * sgn * 0.5 + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.5).normalized()
		var drift: Vector2 = Vector2.UP * d.spread_px * 0.35 * lu if holo else Vector2.DOWN * d.spread_px * 0.9 * lu * lu
		var pos: Vector2 = p0 + v * d.spread_px * 0.5 * (1.0 - pow(1.0 - lu, 3.0)) + drift
		if holo and fps > 0.0:
			pos = pos.snapped(Vector2(2.0, 2.0))  # holo bits step on the pixel grid
		_bit(ci, d, pos, k, seed, lu, t, fps, holo, tint)


## One bit `k` at `pos`, `lu` into its life: holo a flickering corp-colour shard or a scan dash; paper a turning shard or
## an ink dot.
static func _bit(ci: CanvasItem, d: FxEffectData, pos: Vector2, k: int, seed: int, lu: float, t: float, fps: float,
		holo: bool, tint: Color) -> void:
	var alpha: float = 1.0 - lu * lu
	var sz: float = d.size_px * (0.6 + 0.8 * FxKit.h(seed, k, 7)) * (1.0 - 0.5 * lu)
	if holo:
		var on: float = 1.0 if fps <= 0.0 or FxKit.h(seed, k, 60 + floori(t * fps * 2.0)) > 0.25 else 0.35
		var col: Color = tint.lerp(d.color_2, 0.35)
		if k % 4 == 0:
			ci.draw_line(pos - Vector2(sz, 0.0), pos + Vector2(sz, 0.0), _a(col, alpha * on), 1.0)
			return
		var tri := PackedVector2Array([pos + Vector2(-sz, -sz * 0.4), pos + Vector2(sz * 0.8, -sz * 0.6),
			pos + Vector2(-sz * 0.1, sz * 0.7)])
		ci.draw_colored_polygon(tri, _a(col, 0.8 * alpha * on))
		ci.draw_polyline(_closed(tri), _a(d.color_2, 0.7 * alpha * on), 1.0, true)
	elif k % 3 == 0:
		ci.draw_circle(pos, sz * 0.35, _a(Palette.INK, alpha))
	else:
		var spin: float = (FxKit.h(seed, k, 8) - 0.5) * TAU * 1.5 * lu
		var shard := PackedVector2Array([Vector2(-sz, -sz * 0.5), Vector2(sz, -sz * 0.2), Vector2(-sz * 0.2, sz * 0.7)])
		ci.draw_set_transform(pos, spin, Vector2.ONE)
		ci.draw_colored_polygon(shard, _a(Palette.PAPER, alpha))
		ci.draw_polyline(_closed(shard), _a(Palette.INK, alpha), 1.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## C's rays from the contact `c`: `rays` directions round it, the first along the strike's cut, each jittered by
## STAR_JITTER of a sector (seeded).
static func star_rays(seed: int, cut: Vector2, rays: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var step: float = TAU / float(maxi(3, rays))
	for k in maxi(3, rays):
		out.append(cut.rotated(step * (float(k) + (FxKit.h(seed, 70 + k) - 0.5) * STAR_JITTER)))
	return out


## C's shards: `poly` cut into the sectors between consecutive rays from `c` (each sector < 180 deg). Returns an Array
## of [pieces (Array of polygons), bisector (unit)]; sectors that miss the wedge are left out.
static func star_shards(poly: PackedVector2Array, c: Vector2, rays: Array[Vector2], span: float) -> Array:
	var out: Array = []
	var far: float = span * STAR_REACH
	for k in rays.size():
		var r0: Vector2 = rays[k]
		var r1: Vector2 = rays[(k + 1) % rays.size()]
		var mid: Vector2 = (r0 + r1).normalized() if (r0 + r1).length() > 0.001 else r0.orthogonal()
		var sector := PackedVector2Array([c, c + r0 * far, c + mid * far * 1.5, c + r1 * far])
		var pieces: Array = Geometry2D.intersect_polygons(poly, sector)
		if not pieces.is_empty():
			out.append([pieces, mid])
	return out


## C (glass_star): A's glass; at the contact a star of `count` / 8 rays (at least 5) and a broken web crack it from the
## contact; then the shards between the rays fly out from it (`spread_px`), turning (up to `cone_deg`), their sheen
## glinting as they turn, and dissolve from their edges into the rest of `count` as bits.
static func glass_star(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, count: int,
		ctx: Dictionary) -> void:
	var fr: Array = frame(d, ctx, seed)
	if fr.is_empty():
		return
	var poly: PackedVector2Array = fr[0]
	var c: Vector2 = fr[1]
	var span: float = fr[4]
	var holo: bool = fr[5]
	var tint: Color = fr[6]
	var a: float = p["a"]
	var hh: float = p["h"]
	var fps: float = p["drawn_fps"]
	var rays: Array[Vector2] = star_rays(seed, fr[2], maxi(5, count / 8))
	if t < a + hh:
		_frost(ci, d, p, t, seed, fr)
		if t >= a:
			var lines: Array = []
			for r in rays:
				lines.append_array(Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([c, c + r * span]), poly))
			for k in WEB_RINGS.size():
				var ring := PackedVector2Array()
				for r in rays:
					ring.append(c + r * span * WEB_RINGS[k] * (0.8 + 0.4 * FxKit.h(seed, 80 + k, ring.size())))
				ring.append(ring[0])
				lines.append_array(Geometry2D.intersect_polyline_with_polygon(ring, poly))
			for ln in lines:
				ci.draw_polyline(ln, _a(Palette.INK, 0.7), 3.0, true)
			for ln in lines:
				ci.draw_polyline(ln, d.color_2, 1.3, true)
			ci.draw_circle(c, d.size_px * 1.2, d.color_2)
		return
	var ru: float = split_u(p, t)
	var shards: Array = star_shards(poly, c, rays, span)
	var fade: float = 1.0 - smoothstep(SHARD_FADE0, SHARD_FADE1, ru)
	var e: float = 1.0 - pow(1.0 - ru, 3.0)
	for k in shards.size():
		var xf: Transform2D = shard_xf(d, shards[k], k, seed, c, ru, holo)
		var turn: float = xf.get_rotation()
		ci.draw_set_transform_matrix(xf)
		for piece in shards[k][0]:
			FxDrawKit._glass(ci, d, piece, tint, holo, seed + k, fade, 1.0, t, fps, c, span)
			# the sheen glints as the shard turns through the light
			var glint: float = absf(sin(turn * 3.0)) * fade
			ci.draw_colored_polygon(piece, _a(d.color_2, 0.45 * glint))
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if e <= 0.0:
		return
	for k in count:
		if shards.is_empty():
			break
		var sh: Array = shards[k % shards.size()]
		var big := PackedVector2Array()
		for piece in sh[0]:
			if (piece as PackedVector2Array).size() > big.size():
				big = piece
		var born: float = STAR_BORN0 + STAR_BORN_SPAN * FxKit.h(seed, k, 5)
		var lu: float = (ru - born) / STAR_LIFE
		if lu < 0.0 or lu > 1.0 or big.size() < 3:
			continue
		var src: Vector2 = FxDrawKit.point_in(big, FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var p0: Vector2 = shard_xf(d, sh, k % shards.size(), seed, c, born, holo) * src
		var dir: Vector2 = (Vector2(sh[1]) + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.6).normalized()
		var drift: Vector2 = Vector2.UP * d.spread_px * 0.2 * lu if holo else Vector2.DOWN * d.spread_px * 0.6 * lu * lu
		_bit(ci, d, p0 + dir * d.spread_px * 0.4 * (1.0 - pow(1.0 - lu, 3.0)) + drift, k, seed, lu, t, fps, holo, tint)


## Where shard `sh` (k of the star) sits `ru` into the split: blown out from the contact along its bisector (expo
## out, `spread_px`, a seeded share more or less), turning about its centre (up to `cone_deg`); paper falls after.
static func shard_xf(d: FxEffectData, sh: Array, k: int, seed: int, c: Vector2, ru: float, holo: bool) -> Transform2D:
	var m: Vector2 = Vector2.ZERO
	var nn: int = 0
	for piece in sh[0]:
		m += _centroid(piece)
		nn += 1
	m /= maxf(1.0, float(nn))
	var e: float = 1.0 - pow(2.0, -8.0 * ru)
	var out: Vector2 = Vector2(sh[1]) * d.spread_px * (0.7 + 0.6 * FxKit.h(seed, 90 + k)) * e
	var fall: Vector2 = Vector2.ZERO if holo else Vector2.DOWN * d.spread_px * 0.5 * ru * ru
	var rot: float = (FxKit.h(seed, 95 + k) - 0.5) * 2.0 * deg_to_rad(d.cone_deg) * e
	return Transform2D(rot, m + out + fall) * Transform2D(0.0, -m)
