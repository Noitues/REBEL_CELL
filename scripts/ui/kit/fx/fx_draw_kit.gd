class_name FxDrawKit
extends RefCounted
## ART-FX1 (FX1a): the zine effect set, drawn on any CanvasItem (FxPlayer). Each effect is a pure function of its
## plan entry (FxKit.plan: kind, data, seed, count), its progress `u` and the context (FxKit.CTX_KEYS): the same seed
## draws the same frame. Drawn media (DRAWN: spray, grease pen, ink) are laid "on twos" (FxKit.drawn_u) with an
## imperfect, seeded line that holds still once drawn (FX1b: no boil, designer 2026-11-28); bodies (a lunging wedge,
## a sticker) move smoothly on the body clock. Stickers stay paper (never holo); danger is magenta / orange; no new
## red. Corp things (a corp wall's glass) go holo: clean, scan-lined, stepped glitch frames.

const KINDS: Array[StringName] = [&"spray_burst", &"pen_slash", &"scribble", &"sticker_slap", &"sticker_peel",
	&"bits_shatter", &"ink_stamp", &"paper_tear", &"glow_pop", &"lunge", &"poly_flash", &"glass_shatter", &"code_bits"]
## The drawn media: they are laid on twos, then hold still.
const DRAWN: Array[StringName] = [&"spray_burst", &"pen_slash", &"scribble", &"ink_stamp"]
## The inks the zine grain breaks into speckle (FxPlayer draws them on its grained child).
const GRAINED: Array[StringName] = [&"spray_burst", &"glow_pop"]
## Shape constants (not tuning: the geometry each effect is made of).
const PEN_SEGMENTS := 14
const SCRIBBLE_STEPS := 40
const STAMP_ARCS := 14
const TEAR_TEETH := 9
const GLOW_RINGS := 4
const CIRCLE_SEGMENTS := 24
## The share of an effect's life spent drawing on (pen) / thunking down (stamp) / fading out at its end.
const DRAW_ON := 0.45
const THUNK := 0.25
const FADE := 0.35
## FX1b glass shatter: the share of the wind-up the glass takes to frost on; the crack's points, how far its teeth jut
## (share of the wedge's size) and its branches; the holo scanline pitch (px); the halves' fade (from / to, share of
## the split) and the bits' birth window and life (shares of the split).
const GLASS_IN := 0.8
const CRACK_POINTS := 9
const CRACK_JAG := 0.05
const CRACK_BRANCHES := 3
const SCAN_PX := 4.0
const SPLIT_FADE0 := 0.12
const SPLIT_FADE1 := 0.62
const BIT_BORN0 := 0.06
const BIT_BORN_SPAN := 0.5
const BIT_LIFE := 0.44
## FX1b code bits: the share of their life the cells take to pop on over the sticker, the window they leave in (front
## first) and each glyph's flight (shares of the life: on + leave + flight = 1).
const CODE_ON := 0.15
const CODE_LEAVE := 0.3
const CODE_FLIGHT := 0.55


## Draws effect `f` of plan `p` at real time `t` on `ci` (nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.fx_u(p, f, t)
	if kind in DRAWN:
		u = FxKit.drawn_u(p, f, t)[1]
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = f["seed"]
	match kind:
		&"spray_burst":
			spray_burst(ci, d, u, seed, int(f["count"]), anchor(d, ctx), aim(ctx, seed))
		&"pen_slash":
			pen_slash(ci, d, u, seed, ctx)
		&"scribble":
			scribble(ci, d, u, seed, anchor(d, ctx))
		&"sticker_slap":
			sticker_slap(ci, d, p, t, u, ctx)
		&"sticker_peel":
			sticker_peel(ci, d, u, seed, anchor(d, ctx), size_of(d, ctx), aim(ctx, seed))
		&"bits_shatter":
			bits_shatter(ci, d, u, seed, int(f["count"]), anchor(d, ctx), aim(ctx, seed))
		&"ink_stamp":
			ink_stamp(ci, d, u, seed, anchor(d, ctx))
		&"paper_tear":
			paper_tear(ci, d, u, seed, anchor(d, ctx), size_of(d, ctx), aim(ctx, seed))
		&"glow_pop":
			glow_pop(ci, d, u, anchor(d, ctx))
		&"lunge":
			lunge(ci, d, p, t, ctx)
		&"poly_flash":
			poly_flash(ci, d, u, ctx)
		&"glass_shatter":
			glass_shatter(ci, d, p, t, seed, int(f["count"]), ctx)
		&"code_bits":
			code_bits(ci, d, p, t, u, seed, int(f["count"]), ctx)


## The point effect `d` sits at in `ctx`.
static func anchor(d: FxEffectData, ctx: Dictionary) -> Vector2:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	if d.anchor == &"from":
		return ctx.get("from", at)
	return at


## The strike's direction (from -> at), or a seeded one when there is no source.
static func aim(ctx: Dictionary, seed: int) -> Vector2:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var from: Vector2 = ctx.get("from", at)
	if from.distance_to(at) > 1.0:
		return (at - from).normalized()
	return Vector2.from_angle(FxKit.h(seed, 7) * TAU)


## A sticker's size: ctx.size, else a 1.6 : 1 tag `size_px` tall.
static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", Vector2(d.size_px * 1.6, d.size_px))


static func _fade(u: float) -> float:
	return clampf((1.0 - u) / FADE, 0.0, 1.0)


static func _out3(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


## Spray burst: `count` drops thrown from `at` in a cone round `dir` (they streak while fast, then sit as speckle),
## over a soft halo of the second ink the zine grain breaks into overspray.
static func spray_burst(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, at: Vector2, dir: Vector2) -> void:
	var fade: float = _fade(u)
	var e: float = _out3(u)
	var cone: float = deg_to_rad(d.cone_deg)
	var mid: Vector2 = at + dir * d.spread_px * 0.25 * e
	for r in GLOW_RINGS:
		var rr: float = d.spread_px * (0.25 + 0.5 * e) * (1.0 - float(r) / GLOW_RINGS)
		ci.draw_circle(mid, rr, _a(d.color_2, 0.18 * fade))
	for k in count:
		var ang: float = dir.angle() + (FxKit.h(seed, k) - 0.5) * cone
		var dist: float = d.spread_px * (0.35 + 0.65 * FxKit.h(seed, k, 1))
		var v: Vector2 = Vector2.from_angle(ang)
		var pos: Vector2 = at + v * dist * e
		var sz: float = d.size_px * (0.35 + 0.9 * FxKit.h(seed, k, 2)) * (1.0 - 0.4 * u)
		var speed: float = 1.0 - e
		if speed > 0.15:
			ci.draw_line(pos - v * dist * 0.3 * speed, pos, _a(d.color, fade), sz * 0.8)
		ci.draw_circle(pos, sz * 0.5, _a(d.color, fade))


## Grease-pen slash: a wax stroke (two passes and its dark under-shadow) drawn on fast, held, then wiped from its tail.
## Anchor `path`: from the source to the target; otherwise across `at`, square to the strike, `spread_px` long.
static func pen_slash(ci: CanvasItem, d: FxEffectData, u: float, seed: int, ctx: Dictionary) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var dir: Vector2 = aim(ctx, seed)
	var a: Vector2
	var b: Vector2
	if d.anchor == &"path":
		a = ctx.get("from", at)
		b = at - dir * d.size_px * 2.0
	else:
		var across: Vector2 = dir.orthogonal().rotated((FxKit.h(seed, 3) - 0.5) * deg_to_rad(d.cone_deg))
		a = at - across * d.spread_px * 0.5
		b = at + across * d.spread_px * 0.5
	var head: float = clampf(u / DRAW_ON, 0.0, 1.0)
	var tail: float = clampf((u - (1.0 - FADE)) / FADE, 0.0, 1.0)
	if head <= tail:
		return
	for pass_i in 2:
		var off: Vector2 = (b - a).orthogonal().normalized() * d.size_px * 0.6 * float(pass_i)
		var pts := PackedVector2Array()
		var n0: int = floori(tail * PEN_SEGMENTS)
		var n1: int = ceili(head * PEN_SEGMENTS)
		for n in range(n0, n1 + 1):
			var s: float = clampf(float(n) / PEN_SEGMENTS, tail, head)
			var wob: float = (FxKit.h(seed, n, pass_i) - 0.5) * d.size_px * 0.5
			pts.append(a.lerp(b, s) + off + (b - a).orthogonal().normalized() * wob)
		if pts.size() < 2:
			continue
		var w: float = d.size_px * (1.0 - 0.45 * float(pass_i))
		var sh := PackedVector2Array()
		for q in pts:
			sh.append(q + Vector2(1.5, 2.0))
		ci.draw_polyline(sh, d.color_2, w + 1.0, true)
		ci.draw_polyline(pts, d.color, w, true)


## Grease-pen scribble: `count` loops round `at` (radius `spread_px`), drawn on, then gone.
static func scribble(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2) -> void:
	var head: float = clampf(u / DRAW_ON, 0.0, 1.0)
	var fade: float = _fade(u)
	var steps: int = maxi(2, floori(SCRIBBLE_STEPS * maxi(1, d.count) * head))
	var pts := PackedVector2Array()
	var a0: float = FxKit.h(seed, 0) * TAU
	for n in steps:
		var ang: float = a0 + float(n) / SCRIBBLE_STEPS * TAU
		var r: float = d.spread_px * (0.8 + 0.35 * FxKit.h(seed, n / 6, 1))
		pts.append(at + Vector2(cos(ang) * r, sin(ang) * r * 0.82))
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(q + Vector2(1.5, 2.0))
	ci.draw_polyline(sh, _a(d.color_2, fade), d.size_px + 1.0, true)
	ci.draw_polyline(pts, _a(d.color, fade), d.size_px, true)


## Sticker slap (the body clock): lifted off its source and tilted through the wind-up, flung to `at`, squashed flat
## on contact (held through the hit-stop), springs to rest; a paper tag with its white die-cut, its ink word and a
## shadow that shrinks as it lands. Fades out over the end of its own life (the real sticker lies under it). With
## ctx.paint (Callable(ci, at, tilt_deg, lift_px)) the owner's real sticker is drawn instead of the paper tag.
static func sticker_slap(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var from: Vector2 = ctx.get("from", at)
	var pose: Array = FxKit.body_pose(p, t)
	var seed: int = p["seed"]
	var lift: float = p["reach"]
	var squash: float = p["knock"]
	var st: float = clampf(float(p["strike"]), 0.0, 1.0)
	var tilt0: float = deg_to_rad(d.cone_deg) * (1.0 if FxKit.h(seed, 5) > 0.5 else -1.0)
	var pos: Vector2 = at
	var sc: Vector2 = Vector2.ONE
	var rot: float = 0.0
	var height: float = 0.0
	match int(pose[0]):
		FxEffectData.Phase.ANTICIPATION:
			var w: float = pose[1]
			if w < 1.0 - st:
				var lu: float = FxKit.ease_phase(p, 1, w / maxf(0.001, 1.0 - st))
				pos = from
				height = lu
				sc = Vector2.ONE * (1.0 + lift * lu)
				rot = tilt0 * lu
			else:
				var su: float = FxKit.ease_phase(p, 0, (w - (1.0 - st)) / maxf(0.001, st))
				pos = from.lerp(at, su)
				height = 1.0 - su
				sc = Vector2.ONE * (1.0 + lift * (1.0 - su))
				rot = tilt0 * (1.0 - su)
		FxEffectData.Phase.IMPACT:
			var iu: float = FxKit.ease_phase(p, 1, pose[1])
			sc = Vector2(1.0 + squash * (1.0 - iu), 1.0 - squash * (1.0 - iu))
		FxEffectData.Phase.SETTLE:
			var su2: float = FxKit.ease_phase(p, 2, pose[1])
			rot = tilt0 * 0.08 * (1.0 - su2)
	if FxKit.in_hitstop(p, t):
		sc = Vector2(1.0 + squash, 1.0 - squash)
	var alpha: float = clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0
	var paint: Variant = ctx.get("paint")
	if paint is Callable and (paint as Callable).is_valid():
		# the real sticker (its owner draws it: it sets its own transform, so it turns and lifts but does not squash);
		# gone as the fade starts (the board already shows the result)
		if alpha >= 1.0:
			(paint as Callable).call(ci, pos, rad_to_deg(rot), height * d.size_px * 0.3)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var size: Vector2 = size_of(d, ctx)
	var die: float = d.spread_px
	ci.draw_set_transform(pos + Vector2(3.0, 4.0) + Vector2(6.0, 10.0) * height, rot, sc)
	ci.draw_rect(Rect2(-size * 0.5 - Vector2.ONE * die, size + Vector2.ONE * die * 2.0), _a(Palette.PENCIL_SHADOW, 0.6 * alpha))
	ci.draw_set_transform(pos, rot, sc)
	ci.draw_rect(Rect2(-size * 0.5 - Vector2.ONE * die, size + Vector2.ONE * die * 2.0), _a(d.color_2, alpha))
	ci.draw_rect(Rect2(-size * 0.5, size), _a(d.color, alpha))
	ci.draw_rect(Rect2(-size * 0.5, size), _a(Palette.INK, alpha), false, 2.0)
	var label: String = ctx.get("label", "")
	if label != "":
		var f: Font = Palette.mono()
		var px: int = int(size.y * 0.5)
		var w2: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(f, Vector2(-w2 * 0.5, px * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The rect `size` round the origin as a polygon.
static func _rect_poly(size: Vector2) -> PackedVector2Array:
	var hs: Vector2 = size * 0.5
	return PackedVector2Array([Vector2(-hs.x, -hs.y), Vector2(hs.x, -hs.y), Vector2(hs.x, hs.y), Vector2(-hs.x, hs.y)])


## `poly` cut to the side of the line through `c` (normal `n`) where dot(p - c, n) <= 0.
static func clip_half(poly: PackedVector2Array, c: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in poly.size():
		var a: Vector2 = poly[k]
		var b: Vector2 = poly[(k + 1) % poly.size()]
		var da: float = (a - c).dot(n)
		var db: float = (b - c).dot(n)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0) != (db < 0.0) and absf(da - db) > 0.0001:
			out.append(a.lerp(b, da / (da - db)))
	return out


## Sticker peel: a corner lifts and folds back (its paper back shows) along a fold that runs across the tag; past
## the half the whole tag comes away, turning, and is gone.
static func sticker_peel(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, size: Vector2,
		dir: Vector2) -> void:
	var corner: Vector2 = size * 0.5 * Vector2(1.0 if FxKit.h(seed, 1) > 0.5 else -1.0, -1.0)
	var n: Vector2 = corner.normalized()
	var fold: float = clampf(u / 0.6, 0.0, 1.0)
	var off: float = clampf((u - 0.6) / 0.4, 0.0, 1.0)
	var c: Vector2 = corner.lerp(-corner * 0.2, _out3(fold))
	var body := clip_half(_rect_poly(size), c, n)
	var flap_src := clip_half(_rect_poly(size), c, -n)
	var flap := PackedVector2Array()
	for q in flap_src:
		flap.append(q - n * 2.0 * (q - c).dot(n))
	var pos: Vector2 = at + (dir + Vector2.UP) * d.spread_px * off * off
	var rot: float = deg_to_rad(d.cone_deg) * off
	var alpha: float = 1.0 - off
	ci.draw_set_transform(pos, rot, Vector2.ONE)
	if body.size() >= 3:
		ci.draw_colored_polygon(body, _a(d.color, alpha))
		ci.draw_polyline(body + PackedVector2Array([body[0]]), _a(Palette.INK, alpha), 2.0, true)
	if flap.size() >= 3:
		ci.draw_colored_polygon(flap, _a(d.color_2, alpha))
		ci.draw_polyline(flap + PackedVector2Array([flap[0]]), _a(Palette.INK, alpha), 1.5, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Bits shatter: `count` pieces (half 0/1 bits, half paper shards) burst from `at` in the cone round `dir`, tumble,
## fall and fade.
static func bits_shatter(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, at: Vector2,
		dir: Vector2) -> void:
	var e: float = _out3(u)
	var fade: float = _fade(u)
	var cone: float = deg_to_rad(d.cone_deg)
	var f: Font = Palette.mono()
	for k in count:
		var v: Vector2 = Vector2.from_angle(dir.angle() + (FxKit.h(seed, k) - 0.5) * cone)
		var dist: float = d.spread_px * (0.45 + 0.55 * FxKit.h(seed, k, 1))
		var pos: Vector2 = at + v * dist * e + Vector2(0.0, d.spread_px * 0.5 * u * u)
		var col: Color = d.color if k % 2 == 0 else d.color_2
		var sz: float = d.size_px * (0.6 + 0.8 * FxKit.h(seed, k, 2))
		if k % 3 == 0:
			var g: String = "1" if FxKit.h(seed, k, 3) > 0.5 else "0"
			var px: int = int(sz * 2.0)
			ci.draw_string_outline(f, pos, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, _a(Palette.NIGHT_STREET, fade))
			ci.draw_string(f, pos, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(col, fade))
		else:
			var spin: float = (FxKit.h(seed, k, 4) - 0.5) * TAU * 2.0 * u
			var tri := PackedVector2Array([Vector2(-sz, -sz * 0.5), Vector2(sz, -sz * 0.2), Vector2(-sz * 0.2, sz * 0.7)])
			ci.draw_set_transform(pos, spin, Vector2.ONE)
			ci.draw_colored_polygon(tri, _a(col, fade))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ink stamp: a rubber-stamp ring (radius `spread_px`, `size_px` thick) thunks down from big, the ink broken where
## the stamp missed (`count` gaps), holds, and fades.
static func ink_stamp(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2) -> void:
	var down: float = clampf(u / THUNK, 0.0, 1.0)
	var sc: float = lerpf(1.5, 1.0, _out3(down))
	var alpha: float = clampf(down * 2.0, 0.0, 1.0) * _fade(u)
	var r: float = d.spread_px * sc
	var c: Vector2 = at
	for k in STAMP_ARCS:
		if FxKit.h(seed, k) < float(d.count) / STAMP_ARCS:
			continue
		var a0: float = float(k) / STAMP_ARCS * TAU
		var a1: float = a0 + TAU / STAMP_ARCS * (0.75 + 0.25 * FxKit.h(seed, k, 1))
		ci.draw_arc(c, r, a0, a1, 6, _a(d.color, alpha), d.size_px, true)
		ci.draw_arc(c, r * 0.72, a0, a1, 6, _a(d.color, alpha * 0.8), d.size_px * 0.5, true)
	for k in 4:
		var v: Vector2 = Vector2.from_angle(FxKit.h(seed, 9) * TAU + k * TAU / 4.0)
		ci.draw_line(c + v * r * 0.2, c + v * r * 0.5, _a(d.color, alpha), d.size_px * 0.6, true)


## Paper tear: a paper tag at `at` rips in two along a jagged line square to the strike; the halves part, turn and
## fall, their torn edges white with fibre.
static func paper_tear(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, size: Vector2,
		dir: Vector2) -> void:
	var e: float = _out3(u)
	var fade: float = _fade(u)
	var edge := PackedVector2Array()
	for n in TEAR_TEETH + 1:
		var y: float = lerpf(-size.y * 0.6, size.y * 0.6, float(n) / TEAR_TEETH)
		edge.append(Vector2((FxKit.h(seed, n) - 0.5) * size.x * 0.18, y))
	for side in 2:
		var sgn: float = -1.0 if side == 0 else 1.0
		# the half: its two outer corners, then the jagged edge between them
		var poly := PackedVector2Array()
		if side == 0:
			poly = PackedVector2Array([Vector2(-size.x * 0.5, -size.y * 0.5)])
			for q in edge:
				poly.append(Vector2(q.x, clampf(q.y, -size.y * 0.5, size.y * 0.5)))
			poly.append(Vector2(-size.x * 0.5, size.y * 0.5))
		else:
			poly = PackedVector2Array([Vector2(size.x * 0.5, size.y * 0.5)])
			for n in range(edge.size() - 1, -1, -1):
				poly.append(Vector2(edge[n].x, clampf(edge[n].y, -size.y * 0.5, size.y * 0.5)))
			poly.append(Vector2(size.x * 0.5, -size.y * 0.5))
		var push: Vector2 = Vector2(sgn, 0.0).rotated(dir.angle() - PI * 0.5) * d.spread_px * e
		var pos: Vector2 = at + push + Vector2(0.0, d.spread_px * 0.6 * u * u)
		var rot: float = dir.angle() - PI * 0.5 + sgn * deg_to_rad(d.cone_deg) * e
		ci.draw_set_transform(pos, rot, Vector2.ONE)
		ci.draw_colored_polygon(poly, _a(d.color, fade))
		var fibre := PackedVector2Array()
		for q in edge:
			fibre.append(Vector2(q.x, clampf(q.y, -size.y * 0.5, size.y * 0.5)))
		ci.draw_polyline(fibre, _a(d.color_2, fade), d.size_px, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Glow pop: a hot core that blooms out to `spread_px` in a few soft rings and a bright rim, gone by the end.
static func glow_pop(ci: CanvasItem, d: FxEffectData, u: float, at: Vector2) -> void:
	var e: float = _out3(u)
	var fade: float = pow(1.0 - u, 2.0)
	var r: float = lerpf(d.size_px, d.spread_px, e)
	for k in GLOW_RINGS:
		ci.draw_circle(at, r * (1.0 - float(k) / GLOW_RINGS * 0.7), _a(d.color, 0.16 * fade))
	ci.draw_circle(at, d.size_px * (1.0 - e), _a(d.color_2, fade))
	ci.draw_arc(at, r, 0.0, TAU, CIRCLE_SEGMENTS, _a(d.color_2, fade), maxf(1.0, d.size_px * 0.3 * (1.0 - e)), true)


## Lunge (the body clock): the source (ctx.src_poly) leaves a dark socket and strikes along from -> at: wound back,
## flung to the contact, held through the hit-stop, pushed on, sprung home; it turns `cone_deg` toward the strike.
static func lunge(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> void:
	var src: PackedVector2Array = ctx.get("src_poly", PackedVector2Array())
	if src.size() < 3:
		return
	var off: float = FxKit.body_offset(p, t)
	var dir: Vector2 = aim(ctx, int(p["seed"]))
	var mid: Vector2 = Vector2.ZERO
	for q in src:
		mid += q
	mid /= src.size()
	var reach: float = maxf(1.0, float(p["reach"]))
	var turn: float = deg_to_rad(d.cone_deg) * clampf(off / reach, -1.0, 1.0)
	turn *= signf(dir.cross(mid - Vector2(ctx.get("at", mid))) + 0.0001) * -1.0
	ci.draw_colored_polygon(src, d.color_2)
	var moved := PackedVector2Array()
	for q in src:
		moved.append(mid + (q - mid).rotated(turn) + dir * off)
	var shadow := PackedVector2Array()
	for q in moved:
		shadow.append(q + Vector2(4.0, 6.0))
	ci.draw_colored_polygon(shadow, Palette.PENCIL_SHADOW)
	ci.draw_colored_polygon(moved, ctx.get("src_color", d.color))
	ci.draw_polyline(moved + PackedVector2Array([moved[0]]), Palette.INK, 2.0, true)


## Poly flash: the target (ctx.poly) goes white-hot (second ink) at the contact, then its damage ink, then clears.
static func poly_flash(ci: CanvasItem, d: FxEffectData, u: float, ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var col: Color = d.color_2.lerp(d.color, clampf(u / 0.3, 0.0, 1.0))
	var alpha: float = pow(1.0 - u, 1.5)
	ci.draw_colored_polygon(poly, _a(col, alpha))
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), _a(d.color_2, alpha), d.size_px, true)


static func _centroid(poly: PackedVector2Array) -> Vector2:
	var m: Vector2 = Vector2.ZERO
	for q in poly:
		m += q
	return m / maxf(1.0, float(poly.size()))


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


static func _closed(poly: PackedVector2Array) -> PackedVector2Array:
	return poly + PackedVector2Array([poly[0]])


## The crack of a glass shatter: a jagged line through `c` along `cut`, `span` each way (its teeth seeded).
static func crack_line(seed: int, c: Vector2, cut: Vector2, span: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n: Vector2 = cut.orthogonal()
	for k in CRACK_POINTS:
		var s: float = lerpf(-1.0, 1.0, float(k) / (CRACK_POINTS - 1))
		var jag: float = 0.0 if k == 0 or k == CRACK_POINTS - 1 else (FxKit.h(seed, 20 + k) - 0.5) * 2.0 * CRACK_JAG
		pts.append(c + cut * s * span + n * jag * span)
	return pts


## The two halves of `poly` either side of the crack `crack` (normal `n`, `span` past it): [the n side, the other],
## each an Array of polygons.
static func split_halves(poly: PackedVector2Array, crack: PackedVector2Array, n: Vector2, span: float) -> Array:
	var side := crack.duplicate()
	side.append(crack[crack.size() - 1] + n * span * 2.0)
	side.append(crack[0] + n * span * 2.0)
	return [Geometry2D.intersect_polygons(poly, side), Geometry2D.clip_polygons(poly, side)]


## The glass layer over `poly`: a tint (the corp's own colour when holo, else the glass ink), two sheen bands that
## sweep on (`sweep` 0..1) and hold, a bright edge with an inner rim; holo adds scanlines and a stepped flicker.
static func _glass(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, tint: Color, holo: bool, seed: int,
		alpha: float, sweep: float, t: float, fps: float, c: Vector2, span: float) -> void:
	if alpha <= 0.0 or poly.size() < 3:
		return
	var flick: float = 1.0
	if holo and fps > 0.0:
		flick = 0.8 + 0.2 * FxKit.h(seed, 30, floori(t * fps * 2.0))
	ci.draw_colored_polygon(poly, _a(tint, 0.34 * alpha * flick))
	var b: Vector2 = Vector2.from_angle(deg_to_rad(-60.0 + 25.0 * FxKit.h(seed, 8)))
	var along: Vector2 = b.orthogonal()
	var at0: float = lerpf(-0.75, 0.12, _out3(sweep)) * span
	for band in 2:
		var w: float = span * (0.16 if band == 0 else 0.07)
		var mid: Vector2 = c + b * (at0 + span * 0.2 * float(band))
		var strip := PackedVector2Array([mid - b * w * 0.5 - along * span, mid + b * w * 0.5 - along * span,
			mid + b * w * 0.5 + along * span, mid - b * w * 0.5 + along * span])
		for piece in Geometry2D.intersect_polygons(poly, strip):
			ci.draw_colored_polygon(piece, _a(d.color_2, (0.42 if band == 0 else 0.26) * alpha))
	if holo:
		var r: Rect2 = _bounds(poly)
		var y: float = r.position.y + fposmod(float(seed & 3), SCAN_PX)
		while y < r.end.y:
			var line := PackedVector2Array([Vector2(r.position.x - 1.0, y), Vector2(r.end.x + 1.0, y)])
			for seg in Geometry2D.intersect_polyline_with_polygon(line, poly):
				ci.draw_polyline(seg, _a(tint.lerp(d.color_2, 0.5), 0.32 * alpha * flick), 1.0)
			y += SCAN_PX
	ci.draw_polyline(_closed(poly), _a(d.color_2, 0.95 * alpha), 2.0, true)
	for rim in Geometry2D.offset_polygon(poly, -3.0):
		if rim.size() >= 3:
			ci.draw_polyline(_closed(rim), _a(d.color_2, 0.35 * alpha), 1.0, true)


## Glass shatter (FX1b, real time over the whole event): the whole target (ctx.poly: the wedge) frosts over with a
## glass layer through the wind-up (tint, sheen sweeping on, a bright edge); at the contact it cracks along a jagged,
## seeded line through ctx.at, square to the strike (tilted up to `cone_deg`); from the impact its two halves part
## (`spread_px`), turn and dissolve quickly into `count` bits of `size_px`: holo shards in the corp's colour (ctx.holo:
## a corp wall or seal; clean, scan-lined, a stepped flicker, they float) or paper and ink (ours: they fall).
static func glass_shatter(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, seed: int, count: int,
		ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var a: float = p["a"]
	var hh: float = p["h"]
	var fps: float = p["drawn_fps"]
	var rest: float = maxf(0.001, float(p["total"]) - a - hh)
	var holo: bool = bool(ctx.get("holo", false))
	var tint: Color = ctx.get("poly_color", d.color) if holo else d.color
	var span: float = maxf(1.0, _bounds(poly).size.length())
	var c: Vector2 = ctx.get("at", _centroid(poly))
	if not Geometry2D.is_point_in_polygon(c, poly):
		c = _centroid(poly)
	var cut: Vector2 = aim(ctx, seed).orthogonal().rotated((FxKit.h(seed, 3) - 0.5) * deg_to_rad(d.cone_deg))
	var n: Vector2 = cut.orthogonal()
	var crack: PackedVector2Array = crack_line(seed, c, cut, span)
	if t < a + hh:
		var g: float = clampf(t / maxf(0.001, a * GLASS_IN), 0.0, 1.0)
		_glass(ci, d, poly, tint, holo, seed, _out3(g), g, t, fps, c, span)
		if t >= a:
			_draw_crack(ci, d, poly, crack, seed, c, cut, span)
		return
	var ru: float = clampf((t - a - hh) / rest, 0.0, 1.0)
	var fade: float = 1.0 - smoothstep(SPLIT_FADE0, SPLIT_FADE1, ru)
	var halves: Array = split_halves(poly, crack, n, span)
	for side in 2:
		ci.draw_set_transform_matrix(half_xf(d, halves[side], side, n, ru, holo))
		for piece in halves[side]:
			_glass(ci, d, piece, tint, holo, seed, fade, 1.0, t, fps, c, span)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_glass_bits(ci, d, halves, seed, count, n, c, span, ru, t, fps, holo, tint)


## Where half `side` (its pieces) sits `ru` into the split: pushed off the crack along its side of `n`, turned; paper
## falls, holo does not.
static func half_xf(d: FxEffectData, pieces: Array, side: int, n: Vector2, ru: float, holo: bool) -> Transform2D:
	if pieces.is_empty():
		return Transform2D.IDENTITY
	var m: Vector2 = Vector2.ZERO
	for piece in pieces:
		m += _centroid(piece)
	m /= float(pieces.size())
	var sgn: float = 1.0 if side == 0 else -1.0
	var e: float = _out3(ru)
	var fall: Vector2 = Vector2.ZERO if holo else Vector2.DOWN * d.spread_px * 0.5 * ru * ru
	var rot: float = sgn * deg_to_rad(d.cone_deg) * 0.5 * e
	return Transform2D(rot, m + n * sgn * d.spread_px * e + fall) * Transform2D(0.0, -m)


static func _draw_crack(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, crack: PackedVector2Array, seed: int,
		c: Vector2, cut: Vector2, span: float) -> void:
	var lines: Array = Geometry2D.intersect_polyline_with_polygon(crack, poly)
	for k in CRACK_BRANCHES:
		var v: Vector2 = cut.rotated(PI * 0.5 + (FxKit.h(seed, 40 + k) - 0.5) * PI * 0.9) * (1.0 if k % 2 == 0 else -1.0)
		var mid: Vector2 = c + cut * (FxKit.h(seed, 44 + k) - 0.5) * span * 0.6
		var br := PackedVector2Array([mid, mid + v * span * (0.08 + 0.1 * FxKit.h(seed, 48 + k))])
		lines.append_array(Geometry2D.intersect_polyline_with_polygon(br, poly))
	for ln in lines:
		ci.draw_polyline(ln, _a(Palette.INK, 0.7), 3.5, true)
	for ln in lines:
		ci.draw_polyline(ln, d.color_2, 1.6, true)


## A point inside `poly`, picked by area from its triangles by three hashes (0..1).
static func point_in(poly: PackedVector2Array, h1: float, h2: float, h3: float) -> Vector2:
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tri.size() < 3:
		return _centroid(poly)
	var acc: Array[float] = []
	var sum: float = 0.0
	for k in range(0, tri.size(), 3):
		sum += absf((poly[tri[k + 1]] - poly[tri[k]]).cross(poly[tri[k + 2]] - poly[tri[k]])) * 0.5
		acc.append(sum)
	var pick: int = 0
	while pick < acc.size() - 1 and acc[pick] < h1 * sum:
		pick += 1
	var u: float = h2
	var v: float = h3
	if u + v > 1.0:
		u = 1.0 - u
		v = 1.0 - v
	var p0: Vector2 = poly[tri[pick * 3]]
	return p0 + (poly[tri[pick * 3 + 1]] - p0) * u + (poly[tri[pick * 3 + 2]] - p0) * v


## The bits the halves dissolve into: each born inside its half (nearer the crack first), carried off with it, then
## flying out, holo floating and flickering, paper and ink falling and turning.
static func _glass_bits(ci: CanvasItem, d: FxEffectData, halves: Array, seed: int, count: int, n: Vector2, c: Vector2,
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
		var src: Vector2 = point_in(biggest[side], FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var near: float = clampf(absf((src - c).dot(n)) / (span * 0.5), 0.0, 1.0)
		var born: float = BIT_BORN0 + BIT_BORN_SPAN * (0.55 * near + 0.45 * FxKit.h(seed, k, 5))
		var lu: float = (ru - born) / BIT_LIFE
		if lu < 0.0 or lu > 1.0:
			continue
		var p0: Vector2 = half_xf(d, halves[side], side, n, born, holo) * src
		var sgn: float = 1.0 if side == 0 else -1.0
		var v: Vector2 = (n * sgn + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.9).normalized()
		var drift: Vector2 = Vector2.UP * d.spread_px * 0.25 * lu if holo else Vector2.DOWN * d.spread_px * 0.7 * lu * lu
		var pos: Vector2 = p0 + v * d.spread_px * 0.7 * _out3(lu) + drift
		var alpha: float = 1.0 - lu * lu
		var sz: float = d.size_px * (0.6 + 0.8 * FxKit.h(seed, k, 7)) * (1.0 - 0.5 * lu)
		if holo:
			var on: float = 1.0 if fps <= 0.0 or FxKit.h(seed, k, 60 + floori(t * fps * 2.0)) > 0.25 else 0.35
			var col: Color = tint.lerp(d.color_2, 0.35)
			if k % 4 == 0:
				ci.draw_line(pos - Vector2(sz, 0.0), pos + Vector2(sz, 0.0), _a(col, alpha * on), 1.0)
				continue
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


## The cell `k` of a code-bits grid over a sticker of `size` at `at`: its centre, and when it pops on and leaves
## (shares of the effect's life; the side facing `to` leaves first). Returns [centre, on, leave].
static func code_cell(seed: int, k: int, cols: int, rows: int, at: Vector2, size: Vector2, to: Vector2) -> Array:
	var cell: Vector2 = size / Vector2(cols, rows)
	var p0: Vector2 = at - size * 0.5 + cell * (Vector2(k % cols, k / cols) + Vector2(0.5, 0.5))
	var dirv: Vector2 = (to - at).normalized() if to.distance_to(at) > 1.0 else Vector2.UP
	var front: float = clampf((p0 - at).dot(dirv) / maxf(1.0, size.length() * 0.5), -1.0, 1.0)
	var on: float = CODE_ON * FxKit.h(seed, k, 1)
	var leave: float = CODE_ON + CODE_LEAVE * (0.65 * (1.0 - front) * 0.5 + 0.35 * FxKit.h(seed, k, 2))
	return [p0, on, leave]


## The grid a code-bits effect of `count` cells lays over a sticker of `size`: [cols, rows].
static func code_grid(count: int, size: Vector2) -> Array:
	var cols: int = maxi(1, roundi(sqrt(float(count) * size.x / maxf(1.0, size.y))))
	return [cols, maxi(1, ceili(float(count) / cols))]


## Code bits (FX1b, the card play): the slapped sticker (ctx.at, ctx.size) decompiles: a grid of `count` cells in
## the cell's colour pops on over it; each cell, the side facing the target first, flips to a 0 / 1 glyph that
## streams on a bowed path (`spread_px`) to where the program acts (ctx.to: the target wedge or the hub), easing in as
## it leaves and out as it lands (it is seen to arrive, then winks out), flickering 0 / 1 on the drawn frame rate and shrinking as it arrives. The bits are the code the hacker
## runs.
static func code_bits(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, u: float, seed: int, count: int,
		ctx: Dictionary) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var to: Vector2 = ctx.get("to", at)
	var size: Vector2 = size_of(d, ctx)
	if count <= 0 or size.x <= 0.0 or size.y <= 0.0:
		return
	var grid: Array = code_grid(count, size)
	var cols: int = grid[0]
	var rows: int = grid[1]
	var cell: Vector2 = size / Vector2(cols, rows)
	var fps: float = p["drawn_fps"]
	var f: Font = Palette.mono()
	var gap: float = maxf(1.0, cell.x * 0.12)
	var tick: int = floori(t * fps) if fps > 0.0 else 0
	for k in mini(count, cols * rows):
		var cc: Array = code_cell(seed, k, cols, rows, at, size, to)
		var p0: Vector2 = cc[0]
		if u < float(cc[1]):
			continue
		var glyph: String = "1" if FxKit.h(seed, k, 50 + tick) > 0.5 else "0"
		if u < float(cc[2]):
			ci.draw_rect(Rect2(p0 - cell * 0.5 + Vector2(gap, gap) * 0.5, cell - Vector2(gap, gap)), _a(d.color, 0.92))
			var gpx: int = maxi(6, int(minf(cell.x, cell.y) * 0.8))
			ci.draw_string(f, p0 + Vector2(-gpx * 0.3, gpx * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gpx, _a(d.color_2, 0.9))
			continue
		var fu: float = (u - float(cc[2])) / CODE_FLIGHT
		if fu > 1.0:
			continue
		var eu: float = fu * fu * (3.0 - 2.0 * fu)
		var perp: Vector2 = (to - p0).orthogonal().normalized() if to.distance_to(p0) > 1.0 else Vector2.RIGHT
		var ctrl: Vector2 = (p0 + to) * 0.5 + perp * (FxKit.h(seed, k, 3) - 0.5) * 2.0 * d.spread_px
		var dest: Vector2 = to + Vector2(FxKit.h(seed, k, 4) - 0.5, FxKit.h(seed, k, 5) - 0.5) * d.size_px * 2.0
		var pos: Vector2 = p0.lerp(ctrl, eu).lerp(ctrl.lerp(dest, eu), eu)
		var px: int = maxi(6, int(d.size_px * (1.0 - 0.4 * eu)))
		var alpha: float = 1.0 - smoothstep(0.9, 1.0, fu)
		var off: Vector2 = Vector2(-px * 0.3, px * 0.35)
		ci.draw_string_outline(f, pos + off, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, _a(Palette.NIGHT_STREET, alpha))
		ci.draw_string(f, pos + off, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(d.color, alpha))
