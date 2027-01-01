class_name FxFamPenDrawOn
extends RefCounted
## FX3-B family 5, pen_draw_on (ART-FX3): a grease pen draws a mark on and it holds still. Final option: the wax
## china-marker (FX2-B option A; felt-marker b and ballpoint c are gone, see docs/handoff/art_fx1/families/pen_draw_on.md).
## One thick waxy pass per stroke that arrives fast and slows, tapers, grains (broken coverage, dry patches, a short
## drag-skip at the start of a stroke), crumbles at its edge and holds still once drawn (laid on twos, seeded, no boil).
## The geometry of an event is its effect's `anchor` (content/config/fx/families/pen_draw_on.tres):
##   path     a route: ctx.path, else a bowed line ctx.from -> ctx.at (FX5 #46: on the wheel, ctx.center given, it
##            runs radially: straight along the spoke through ctx.at, from ctx.r_in to ctx.r_out round the hub);
##            `count` > 0 breaks it into that many dashes;
##            `cone_deg` > 0 flicks an arrowhead of that wing angle at its end
##   poly     a ring / outline / frame round ctx.poly pushed out (else a circle round ctx.at); `cone_deg` overshoots
##            the start while it draws on (FX4: the tail is hidden in the held mark, VERDICTS)
##   oval     FX5 (#48, #9): an oval round ctx.poly that holds most of it (its long axis along the wedge's spoke from
##            ctx.center, else its box's), `cone_deg` overshoot as `poly`; RETAKEN is this oval in green
##   x        an X on ctx.at (radius ctx.r, else 2.6 x size): two strokes (FX2-B's X, in wax)
##   strike   one straight stroke ctx.from -> ctx.at
##   hatch    `count` parallel diagonal strokes filling a circle of radius ctx.r round ctx.at
##   cells    ctx.polys (an Array of polygons) outlined one after another (else ctx.poly)
## Events: route, threat_route, ring, outline, x_mark, strike, chain_link, reach_hatch, legal_cells, frame_select,
## ink_over_pencil, retaken (FX5 #9: the green grease-pen oval round a wedge we took back). ctx.ink overrides the
## ink (the owner's colour). See each event's row in the config.

const PATH := "res://content/config/fx/families/pen_draw_on.tres"
const FAMILY := "pen_draw_on"
const EVENTS: Array[StringName] = [&"route", &"threat_route", &"ring", &"outline", &"x_mark", &"strike", &"chain_link",
	&"reach_hatch", &"legal_cells", &"frame_select", &"ink_over_pencil", &"retaken"]
const VARIANTS: Array[StringName] = [&"A"]
## Shape constants (geometry): a route's bow (share of its length), a ring's offset off its poly (px), the share of a
## route a wax arrowhead takes, an X's arm (x size), a hatch's reach (x its circle) and fallback radius (x size), a
## dash's length (share of its slot), the point of a stroke the drag-skips, a dry patch's share and alpha.
const ROUTE_BOW := 0.16
const RING_OFF := 7.0
const HEAD_SHARE := 0.2
const X_ARM := 2.6
const HATCH_R := 3.0
const DASH_SHARE := 0.62
const SKIP_AT := 2
const DRY_SHARE := 0.22
const DRY_ALPHA := 0.55
## A broken-coverage gap: a point where the wax missed the paper (share of points).
const GAP_SHARE := 0.07
## FX5 oval: its radii over the piece's half extents (along / across its axis) and its points.
const OVAL_ALONG := 0.62
const OVAL_ACROSS := 0.66
const OVAL_POINTS := 40

static var _data: FxFamilyData = null


## The family's config (loaded on first use).
static func data() -> FxFamilyData:
	if _data == null:
		_data = load(PATH) as FxFamilyData
	return _data


## Uses `d` instead of the file (a lab or test; null goes back to the file).
static func use_data(d: FxFamilyData) -> void:
	_data = d


## The event id of `event` (FX4: one option per event, the final one).
static func id_of(event: StringName, _v: StringName = &"") -> StringName:
	return data().id_of(event)


## Option `v` (empty: the chosen variant) of `event`, or null.
static func option(event: StringName, _v: StringName = &"") -> FxEventData:
	return data().event_for(event)


## The plan of `event` in option `v` (empty: the chosen one) for `ctx` (FxKit timing; empty when unknown).
static func plan(event: StringName, ctx: Dictionary = {}, v: StringName = &"") -> Dictionary:
	var p: Dictionary = FxFamPrims.plan_of(option(event, v), ctx)
	if not p.is_empty():
		p["event"] = event
		p["variant"] = v if v != &"" else data().variant
	return p


## Plays `event` on `host`, or null when motion does not play (the caller shows the drawn mark at once).
static func play(event: StringName, ctx: Dictionary, host: Control, v: StringName = &"", own_input: bool = false) -> FxPlayer:
	return FxKit.play_plan(option(event, v), plan(event, ctx, v), ctx, host, own_input, {"frame": Callable(FxFamPenDrawOn, &"frame")})


## The primitives of plan `p` at real time `t` (past the end: the mark as it holds).
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		var u: float = FxFamPrims.drawn(p, f, t)
		if u < 0.0:
			continue
		_wax(out, f, minf(u, 1.0), ctx, u >= 1.0)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


## A route's line before the wobble: ctx.path, else ctx.from -> ctx.at bowed.
static func route_line(f: Dictionary, ctx: Dictionary) -> PackedVector2Array:
	var seed: int = int(f["seed"])
	if ctx.has("path"):
		return ctx["path"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var from: Vector2 = ctx.get("from", at)
	if ctx.has("center"):
		# FX5 (#46): on the wheel a route runs radially, hub side to rim, along the spoke through `at`
		var hub: Vector2 = ctx["center"]
		var dir: Vector2 = (at - hub).normalized() if at.distance_to(hub) > 0.5 else Vector2.UP
		var r0: float = float(ctx.get("r_in", from.distance_to(hub)))
		var r1: float = float(ctx.get("r_out", at.distance_to(hub)))
		var spoke := PackedVector2Array()
		for i in 17:
			spoke.append(hub + dir * lerpf(r0, r1, float(i) / 16.0))
		return spoke
	var side: float = 1.0 if FxKit.h(seed, 2) > 0.5 else -1.0
	var mid: Vector2 = (from + at) * 0.5 + (at - from).orthogonal() * ROUTE_BOW * side
	var out := PackedVector2Array()
	for i in 17:
		var s: float = float(i) / 16.0
		out.append(from.lerp(mid, s).lerp(mid.lerp(at, s), s))
	return out


## A ring round `poly` (pushed out RING_OFF, started at a seeded corner), else a circle of `r` round `at`; the start
## overshot by `over_deg` (the tail goes outward; `strokes` drops it once the mark holds).
static func ring_line(f: Dictionary, poly: PackedVector2Array, at: Vector2, r: float, over_deg: float, wob: float) -> PackedVector2Array:
	var seed: int = int(f["seed"])
	var line := PackedVector2Array()
	if poly.size() < 3:
		line = FxFamPrims.arc(at, maxf(8.0, r), FxKit.h(seed, 1) * TAU, TAU)
	else:
		var ring: PackedVector2Array = FxFamPrims.inflate(poly, RING_OFF)
		var k0: int = floori(FxKit.h(seed, 1) * ring.size())
		for i in ring.size() + 1:
			line.append(ring[(k0 + i) % ring.size()])
	var path: PackedVector2Array = FxFamPrims.wobble(line, seed, wob)
	if over_deg > 0.0:
		var over: PackedVector2Array = FxFamPrims.partial(path, over_deg / 360.0)
		var cc: Vector2 = FxFamPrims.centre(path)
		for i in range(1, over.size()):
			path.append(over[i] + (over[i] - cc).normalized() * float(i) * 0.6)
	return path


## FX5 (#48): an oval round `poly` holding most of it: centred on its centroid, its long axis along the spoke from
## `hub` (when given; else the box's x), radii OVAL_ALONG / OVAL_ACROSS of the piece's extents along / across it;
## started at a seeded angle; overshot by `over_deg` while it draws on.
static func oval_line(f: Dictionary, poly: PackedVector2Array, hub: Vector2, over_deg: float, wob: float) -> PackedVector2Array:
	var seed: int = int(f["seed"])
	var c: Vector2 = FxFamPrims.centre(poly)
	var ax: Vector2 = (c - hub).normalized() if hub.is_finite() and c.distance_to(hub) > 0.5 else Vector2.RIGHT
	var side: Vector2 = ax.orthogonal()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in poly:
		var v := Vector2((q - c).dot(ax), (q - c).dot(side))
		lo = lo.min(v)
		hi = hi.max(v)
	var ra: float = (hi.x - lo.x) * OVAL_ALONG
	var rc: float = (hi.y - lo.y) * OVAL_ACROSS
	var mid: Vector2 = c + ax * (hi.x + lo.x) * 0.5 + side * (hi.y + lo.y) * 0.5
	var a0: float = FxKit.h(seed, 1) * TAU
	var n: int = OVAL_POINTS + int(OVAL_POINTS * over_deg / 360.0)
	var line := PackedVector2Array()
	for i in n + 1:
		var a: float = a0 + TAU * float(i) / OVAL_POINTS
		var grow: float = 1.0 + maxf(0.0, float(i - OVAL_POINTS)) * 0.012
		line.append(mid + (ax * cos(a) * ra + side * sin(a) * rc) * grow)
	return FxFamPrims.wobble(line, seed, wob)


## The strokes of effect `f` (each wobbled; drawn one after another).
## `held`: the mark is whole and holds still (a ring's overshoot tail is hidden).
static func strokes(f: Dictionary, ctx: Dictionary, held: bool = false) -> Array[PackedVector2Array]:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var out: Array[PackedVector2Array] = []
	match d.anchor:
		&"oval":
			var op: PackedVector2Array = ctx.get("poly", PackedVector2Array())
			if op.size() < 3:
				out.append(ring_line(f, op, at, d.spread_px * 6.0, 0.0 if held else d.cone_deg, d.spread_px))
			else:
				out.append(oval_line(f, op, ctx.get("center", Vector2.INF), 0.0 if held else d.cone_deg, d.spread_px))
		&"poly":
			out.append(ring_line(f, ctx.get("poly", PackedVector2Array()), at, d.spread_px * 6.0, 0.0 if held else d.cone_deg, d.spread_px))
		&"x":
			var r: float = ctx.get("r", d.size_px * X_ARM)
			out.append(FxFamPrims.wobble(PackedVector2Array([at + Vector2(-r, -r), at + Vector2(r, r)]), seed + 91, 1.0))
			out.append(FxFamPrims.wobble(PackedVector2Array([at + Vector2(r, -r), at + Vector2(-r, r)]), seed + 93, 1.0))
		&"strike":
			var from: Vector2 = ctx.get("from", at - Vector2(40.0, 0.0))
			out.append(FxFamPrims.wobble(PackedVector2Array([from, at]), seed, d.spread_px * 0.5))
		&"hatch":
			var n: int = maxi(2, int(f["count"]))
			var rr: float = ctx.get("r", d.size_px * HATCH_R)
			var dir := Vector2(1.0, -1.0).normalized()
			var perp := Vector2(1.0, 1.0).normalized()
			for k in n:
				var o: float = (float(k) + 0.5) / n * 2.0 - 1.0
				var half: float = rr * sqrt(maxf(0.0, 1.0 - o * o))
				var c0: Vector2 = at + perp * o * rr
				var pair: Array = [c0 - dir * half, c0 + dir * half]
				if k % 2 == 1:
					pair.reverse()
				out.append(FxFamPrims.wobble(PackedVector2Array(pair), seed + k * 7, d.spread_px * 0.5))
		&"cells":
			var polys: Array = ctx.get("polys", [])
			if polys.is_empty() and ctx.has("poly"):
				polys = [ctx["poly"]]
			for k in polys.size():
				out.append(FxFamPrims.wobble(FxFamPrims.closed(FxFamPrims.inflate(polys[k], 2.0)), seed + k * 17, d.spread_px, k))
		_:
			var line: PackedVector2Array = route_line(f, ctx)
			var n2: int = int(f["count"])
			if n2 > 0:
				for k in n2:
					out.append(FxFamPrims.wobble(FxFamPrims.sub(line, float(k) / n2, (float(k) + DASH_SHARE) / n2), seed + k * 5, d.spread_px, k))
			else:
				out.append(FxFamPrims.wobble(line, seed, d.spread_px))
	return out


## The wax: each stroke arrives fast and slows (its own share of the drawn time), the last of a route flicks its
## arrowhead (the last HEAD_SHARE of the time).
static func _wax(out: Array[Dictionary], f: Dictionary, u: float, ctx: Dictionary, held: bool = false) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var c: Color = _ink(d, ctx)
	var w: float = d.size_px
	var st: Array[PackedVector2Array] = strokes(f, ctx, held)
	var head: bool = d.anchor == &"path" and d.cone_deg > 0.0 and int(f["count"]) == 0
	var body_u: float = minf(1.0, u / (1.0 - HEAD_SHARE)) if head else u
	for k in st.size():
		var lu: float = clampf(body_u * st.size() - k, 0.0, 1.0)
		if lu <= 0.0:
			continue
		var pts: PackedVector2Array = FxFamPrims.partial(st[k], 1.0 - pow(1.0 - lu, 2.0))
		_stroke(out, pts, c, w, st[k].size(), seed, k, d)
	if head and u > 1.0 - HEAD_SHARE and not st.is_empty():
		var path: PackedVector2Array = st[st.size() - 1]
		if path.size() >= 4:
			var hu: float = (u - (1.0 - HEAD_SHARE)) / HEAD_SHARE
			var e: Vector2 = path[path.size() - 1]
			var dir: Vector2 = (e - path[path.size() - 4]).normalized()
			var len: float = w * 3.2
			var wing: float = deg_to_rad(d.cone_deg)
			var hd := PackedVector2Array([e - dir.rotated(wing) * len, e, e - dir.rotated(-wing) * len])
			out.append_array(FxFamPrims.taper(FxFamPrims.partial(FxFamPrims.wobble(hd, seed + 1, d.spread_px * 0.3), hu), c, w * 1.1, w * 0.6, 0))


## One wax stroke over `pts` (`n_total` points when whole): an under-shadow, a tapering body with grain (dry patches,
## small gaps where the wax missed, a short skip just after the start of a long stroke), flecks off its edge and pale
## specks in it. Everything keys off the point's index, so the part drawn never changes.
static func _stroke(out: Array[Dictionary], pts: PackedVector2Array, c: Color, w: float, n_total: int, seed: int, k: int, d: FxEffectData) -> void:
	if pts.size() < 2:
		return
	var sh := PackedVector2Array()
	for v in pts:
		sh.append(v + Vector2(1.5, 2.0))
	out.append(FxFamPrims.line(sh, d.color_2, w))
	var span: float = maxf(1.0, n_total - 1)
	var long: bool = n_total > 6
	for i in range(1, pts.size()):
		if long and i == SKIP_AT:
			continue
		var hh: float = FxKit.h(seed, i, 30 + k)
		var last: bool = i >= n_total - 2
		if long and not last and hh < GAP_SHARE:
			continue
		var cc: Color = FxFamPrims.fade(c, DRY_ALPHA) if FxKit.h(seed, i, 40 + k) < DRY_SHARE else c
		var wi: float = lerpf(w * 1.2, w * 0.7, minf(1.0, float(i) / span))
		out.append(FxFamPrims.line(PackedVector2Array([pts[i - 1], pts[i]]), cc, wi))
		out.append(FxFamPrims.circle(pts[i], wi * 0.5, cc))
	for i in range(1, pts.size() - 1):
		var n: Vector2 = (pts[i + 1] - pts[i - 1]).orthogonal().normalized()
		if FxKit.h(seed, i, 7 + k) > 0.6:
			var side: float = 1.0 if FxKit.h(seed, i, 8) > 0.5 else -1.0
			out.append(FxFamPrims.circle(pts[i] + n * side * (w * 0.55 + FxKit.h(seed, i, 9) * 2.0), 0.7 + FxKit.h(seed, i, 10) * 0.8, FxFamPrims.fade(c, 0.8)))
		if FxKit.h(seed, i, 11 + k) > 0.7:
			out.append(FxFamPrims.circle(pts[i] + n * (FxKit.h(seed, i, 12) - 0.5) * w * 0.5, 0.9, FxFamPrims.fade(c.lightened(0.55), 0.9)))
