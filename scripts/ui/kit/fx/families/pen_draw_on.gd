class_name FxFamPenDrawOn
extends RefCounted
## FX2-B family 5, pen_draw_on (ART-FX2): a grease pen draws a mark on and it holds still (routes, outlines, rings, X
## marks, strikes, chain links...). Three options, chosen by `variant` (content/config/fx/families/pen_draw_on.tres):
##   a  wax china-marker: one thick waxy pass that arrives fast and slows, tapers, crumbles at its edge, overshoots
##      its own start on a ring and ends a route in a flicked arrowhead.
##   b  felt marker, lifted: constant-width strokes with pen lifts between them (dash, pause, dash), ink pooling where
##      the nib rested and a soft bleed; a route ends in an X on the target, a ring in a flick.
##   c  ballpoint build-up: thin rough passes that firm up into the final line (each pass truer than the last), then
##      hatch ticks at the end.
## Every option is laid on twos (the tier's drawn fps) with a seeded imperfect line and holds still once drawn (no
## boil). Events: `route` (anchor path: ctx.path, else a bowed line from ctx.from to ctx.at) and `ring` (anchor poly:
## ctx.poly pushed out, else a circle round ctx.at). ctx.ink overrides the ink (the owner's colour).

const PATH := "res://content/config/fx/families/pen_draw_on.tres"
const FAMILY := "pen_draw_on"
const EVENTS: Array[StringName] = [&"route", &"ring"]
const VARIANTS: Array[StringName] = [&"a", &"b", &"c"]
## Shape constants (geometry): a route's bow (share of its length), a ring's offset off its poly (px), the share of a
## route a wax arrowhead / marker X / ballpoint hatch takes at its end, the arrowhead's wing angle (rad), the marker's
## pause between strokes (share of a stroke), the ballpoint's pass window and stagger (shares of the life).
const ROUTE_BOW := 0.16
const RING_OFF := 7.0
const HEAD_SHARE := 0.2
const WING_RAD := 0.5
const LIFT_SHARE := 0.35
const PASS_LEN := 0.44
const PASS_STEP := 0.28

static var _data: FxFamilyData = null


## The family's config (loaded on first use).
static func data() -> FxFamilyData:
	if _data == null:
		_data = load(PATH) as FxFamilyData
	return _data


## Uses `d` instead of the file (a lab or test; null goes back to the file).
static func use_data(d: FxFamilyData) -> void:
	_data = d


## The option id of `event` in `v`.
static func id_of(event: StringName, v: StringName) -> StringName:
	return StringName("fx_%s_%s_%s" % [FAMILY, event, v])


## Option `v` (empty: the chosen variant) of `event`, or null.
static func option(event: StringName, v: StringName = &"") -> FxEventData:
	return data().option(FAMILY, event, v)


## The plan of `event` in option `v` (empty: the chosen one) for `ctx` (FxKit timing; empty when unknown).
static func plan(event: StringName, ctx: Dictionary = {}, v: StringName = &"") -> Dictionary:
	var p: Dictionary = FxFamPrims.plan_of(option(event, v), ctx)
	if not p.is_empty():
		p["event"] = event
		p["variant"] = v if v != &"" else data().variant
	return p


## Plays `event` on `host`, or null when motion does not play (the caller shows the drawn mark at once).
static func play(event: StringName, ctx: Dictionary, host: Control, v: StringName = &"", own_input: bool = false) -> FxFamPlayer:
	if not FxFamPrims.live(option(event, v)):
		return null
	var p: Dictionary = plan(event, ctx, v)
	if p.is_empty():
		return null
	var fp := FxFamPlayer.new()
	fp.own_input = own_input
	fp.name = "Fx_%s" % String(p["id"])
	host.add_child(fp)
	fp.start(p, ctx, func(pp: Dictionary, tt: float, cc: Dictionary) -> Array: return frame(pp, tt, cc))
	return fp


## The primitives of plan `p` at real time `t` (past the end: the mark as it holds).
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		var u: float = FxFamPrims.drawn(p, f, t)
		if u < 0.0:
			continue
		u = minf(u, 1.0)
		match StringName(f["kind"]):
			&"pen_wax":
				_wax(out, f, u, ctx)
			&"pen_marker":
				_marker(out, f, u, ctx)
			&"pen_ballpoint":
				_ballpoint(out, f, u, ctx)
	return out


## The mark's line before the wobble: the route (ctx.path, else from -> at bowed) or the ring (ctx.poly pushed out,
## started at a seeded corner, else a circle of `spread_px` x 6 round ctx.at).
static func base(f: Dictionary, ctx: Dictionary) -> PackedVector2Array:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	if d.anchor == &"poly":
		var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
		if poly.size() < 3:
			return FxFamPrims.arc(at, maxf(8.0, d.spread_px * 6.0), FxKit.h(seed, 1) * TAU, TAU)
		var ring: PackedVector2Array = FxFamPrims.inflate(poly, RING_OFF)
		var k0: int = floori(FxKit.h(seed, 1) * ring.size())
		var out := PackedVector2Array()
		for i in ring.size() + 1:
			out.append(ring[(k0 + i) % ring.size()])
		return out
	if ctx.has("path"):
		return ctx["path"]
	var from: Vector2 = ctx.get("from", at)
	var side: float = 1.0 if FxKit.h(seed, 2) > 0.5 else -1.0
	var mid: Vector2 = (from + at) * 0.5 + (at - from).orthogonal() * ROUTE_BOW * side
	var out2 := PackedVector2Array()
	for i in 17:
		var s: float = float(i) / 16.0
		out2.append(from.lerp(mid, s).lerp(mid.lerp(at, s), s))
	return out2


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


## a: wax china-marker. One thick pass on an arrive curve (fast, then slowing), its width tapering by its place on
## the line, an under-shadow, wax flecks off its edge and pale specks in it; a ring overshoots its start by
## `cone_deg`; a route's last HEAD_SHARE flicks an arrowhead.
static func _wax(out: Array[Dictionary], f: Dictionary, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var c: Color = _ink(d, ctx)
	var w: float = d.size_px
	var path: PackedVector2Array = FxFamPrims.wobble(base(f, ctx), seed, d.spread_px)
	var ring: bool = d.anchor == &"poly"
	if ring:
		var over: PackedVector2Array = FxFamPrims.partial(path, d.cone_deg / 360.0)
		var cc: Vector2 = FxFamPrims.centre(path)
		for i in range(1, over.size()):
			path.append(over[i] + (over[i] - cc).normalized() * float(i) * 0.6)
	var uu: float = 1.0 - pow(1.0 - u, 2.0)
	var body_u: float = uu if ring else minf(1.0, uu / (1.0 - HEAD_SHARE))
	var pts: PackedVector2Array = FxFamPrims.partial(path, body_u)
	if pts.size() >= 2:
		var sh := PackedVector2Array()
		for v in pts:
			sh.append(v + Vector2(1.5, 2.0))
		out.append(FxFamPrims.line(sh, d.color_2, w))
		out.append_array(FxFamPrims.taper(pts, c, w * 1.2, w * 0.7, path.size()))
		for i in range(1, pts.size() - 1):
			var n: Vector2 = (pts[i + 1] - pts[i - 1]).orthogonal().normalized()
			if FxKit.h(seed, i, 7) > 0.6:
				var side: float = 1.0 if FxKit.h(seed, i, 8) > 0.5 else -1.0
				out.append(FxFamPrims.circle(pts[i] + n * side * (w * 0.55 + FxKit.h(seed, i, 9) * 2.0), 0.7 + FxKit.h(seed, i, 10) * 0.8,
					FxFamPrims.fade(c, 0.8)))
			if FxKit.h(seed, i, 11) > 0.7:
				out.append(FxFamPrims.circle(pts[i] + n * (FxKit.h(seed, i, 12) - 0.5) * w * 0.5, 0.9, FxFamPrims.fade(c.lightened(0.55), 0.9)))
	if not ring and uu > 1.0 - HEAD_SHARE and path.size() >= 4:
		var hu: float = (uu - (1.0 - HEAD_SHARE)) / HEAD_SHARE
		var e: Vector2 = path[path.size() - 1]
		var dir: Vector2 = (e - path[path.size() - 4]).normalized()
		var len: float = w * 3.2
		var head := PackedVector2Array([e - dir.rotated(WING_RAD) * len, e, e - dir.rotated(-WING_RAD) * len])
		var hp: PackedVector2Array = FxFamPrims.partial(FxFamPrims.wobble(head, seed + 1, d.spread_px * 0.3), hu)
		out.append_array(FxFamPrims.taper(hp, c, w * 1.1, w * 0.6, 0))


## b: felt marker, lifted. `count` strokes of the line, each laid at an even speed, a pen lift (LIFT_SHARE) between
## them; a soft bleed under each, ink pools where the nib went down and came up; a route ends in an X (two more
## strokes) on its target, a ring in a short flick out.
static func _marker(out: Array[Dictionary], f: Dictionary, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var c: Color = _ink(d, ctx)
	var w: float = d.size_px
	var ring: bool = d.anchor == &"poly"
	var line: PackedVector2Array = base(f, ctx)
	var n: int = maxi(1, d.count)
	var extra: int = 1 if ring else 2
	var slots: float = float(n + extra) + LIFT_SHARE * float(n + extra - 1)
	var strokes: Array[PackedVector2Array] = []
	for k in n:
		var piece: PackedVector2Array = FxFamPrims.sub(line, float(k) / n, float(k + 1) / n)
		strokes.append(FxFamPrims.wobble(piece, seed + k * 31, d.spread_px, k))
	var e: Vector2 = line[line.size() - 1]
	var dir: Vector2 = (e - line[maxi(0, line.size() - 3)]).normalized()
	if ring:
		var flick := PackedVector2Array([e, e + dir.rotated(0.9) * w * 4.0])
		strokes.append(FxFamPrims.wobble(flick, seed + 97, 1.0))
	else:
		var r: float = w * 2.6
		strokes.append(FxFamPrims.wobble(PackedVector2Array([e + Vector2(-r, -r), e + Vector2(r, r)]), seed + 91, 1.0))
		strokes.append(FxFamPrims.wobble(PackedVector2Array([e + Vector2(r, -r), e + Vector2(-r, r)]), seed + 93, 1.0))
	for k in strokes.size():
		var s0: float = float(k) * (1.0 + LIFT_SHARE) / slots
		var lu: float = clampf((u - s0) / (1.0 / slots), 0.0, 1.0)
		if lu <= 0.0:
			continue
		var pts: PackedVector2Array = FxFamPrims.partial(strokes[k], lu)
		if pts.size() < 2:
			continue
		out.append(FxFamPrims.line(pts, FxFamPrims.fade(c, 0.22), w * 2.2))
		out.append(FxFamPrims.line(pts, FxFamPrims.fade(c, 0.92), w))
		out.append(FxFamPrims.circle(pts[0], w * 0.72, d.color_2))
		if lu >= 1.0:
			out.append(FxFamPrims.circle(pts[pts.size() - 1], w * 0.62, d.color_2))


## c: ballpoint build-up. `count` thin rough passes, each later and truer than the last (wobble `spread_px` easing to
## a fifth), the early ones in the second ink, the last in the ink at `size_px`; three hatch ticks at the end.
static func _ballpoint(out: Array[Dictionary], f: Dictionary, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var c: Color = _ink(d, ctx)
	var line: PackedVector2Array = base(f, ctx)
	var n: int = maxi(1, d.count)
	var step: float = (1.0 - PASS_LEN) / maxf(1.0, n - 1)
	for k in n:
		var lu: float = clampf((u - step * k) / PASS_LEN, 0.0, 1.0)
		if lu <= 0.0:
			continue
		var last: bool = k == n - 1
		var amp: float = d.spread_px * lerpf(1.0, 0.2, float(k) / maxf(1.0, n - 1))
		var pts: PackedVector2Array = FxFamPrims.partial(FxFamPrims.wobble(line, seed + k * 13, amp, k), 1.0 - pow(1.0 - lu, 2.0))
		out.append(FxFamPrims.line(pts, c if last else FxFamPrims.fade(d.color_2, 0.7), d.size_px if last else maxf(1.0, d.size_px * 0.45)))
	var hu: float = clampf((u - (1.0 - HEAD_SHARE * 0.5)) / (HEAD_SHARE * 0.5), 0.0, 1.0)
	if hu > 0.0 and line.size() >= 3:
		var e: Vector2 = line[line.size() - 1]
		var dir: Vector2 = (e - line[line.size() - 3]).normalized()
		var nrm: Vector2 = dir.orthogonal()
		var len: float = d.size_px * 4.0
		for k in 3:
			var ku: float = clampf(hu * 3.0 - k, 0.0, 1.0)
			if ku <= 0.0:
				continue
			var o: Vector2 = e - dir * (float(k) - 1.0) * d.size_px * 2.2
			var tick := PackedVector2Array([o - nrm.rotated(0.35) * len, o + nrm.rotated(0.35) * len])
			out.append(FxFamPrims.line(FxFamPrims.partial(tick, ku), c, maxf(1.0, d.size_px * 0.8)))
