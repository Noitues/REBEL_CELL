class_name FxDrawKit
extends RefCounted
## ART-FX1 (FX1a): the zine effect set, drawn on any CanvasItem (FxPlayer). Each effect is a pure function of its
## plan entry (FxKit.plan: kind, data, seed, count), its progress `u` and the context (FxKit.CTX_KEYS): the same seed
## draws the same frame. Drawn media (DRAWN: spray, grease pen, ink) step "on twos" (FxKit.drawn_u) and boil a little
## per drawn frame; bodies (a lunging wedge, a sticker) move smoothly on the body clock. Stickers stay paper (never
## holo); danger is magenta / orange; no new red.

const KINDS: Array[StringName] = [&"spray_burst", &"pen_slash", &"scribble", &"sticker_slap", &"sticker_peel",
	&"bits_shatter", &"ink_stamp", &"paper_tear", &"glow_pop", &"lunge", &"poly_flash"]
## The drawn media: they step on twos and boil.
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


## Draws effect `f` of plan `p` at real time `t` on `ci` (nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var frame: int = 0
	var u: float = FxKit.fx_u(p, f, t)
	if kind in DRAWN:
		var du: Array = FxKit.drawn_u(p, f, t)
		frame = du[0]
		u = du[1]
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = f["seed"]
	var boil: float = float(p["boil_px"]) if kind in DRAWN else 0.0
	match kind:
		&"spray_burst":
			spray_burst(ci, d, u, seed, int(f["count"]), anchor(d, ctx), aim(ctx, seed), frame, boil)
		&"pen_slash":
			pen_slash(ci, d, u, seed, ctx, frame, boil)
		&"scribble":
			scribble(ci, d, u, seed, anchor(d, ctx), frame, boil)
		&"sticker_slap":
			sticker_slap(ci, d, p, t, u, ctx)
		&"sticker_peel":
			sticker_peel(ci, d, u, seed, anchor(d, ctx), size_of(d, ctx), aim(ctx, seed))
		&"bits_shatter":
			bits_shatter(ci, d, u, seed, int(f["count"]), anchor(d, ctx), aim(ctx, seed))
		&"ink_stamp":
			ink_stamp(ci, d, u, seed, anchor(d, ctx), frame, boil)
		&"paper_tear":
			paper_tear(ci, d, u, seed, anchor(d, ctx), size_of(d, ctx), aim(ctx, seed))
		&"glow_pop":
			glow_pop(ci, d, u, anchor(d, ctx))
		&"lunge":
			lunge(ci, d, p, t, ctx)
		&"poly_flash":
			poly_flash(ci, d, u, ctx)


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


static func _boil(seed: int, k: int, frame: int, boil: float) -> Vector2:
	if boil <= 0.0:
		return Vector2.ZERO
	return Vector2(FxKit.h(seed, k, frame * 2) - 0.5, FxKit.h(seed, k, frame * 2 + 1) - 0.5) * boil * 2.0


## Spray burst: `count` drops thrown from `at` in a cone round `dir` (they streak while fast, then sit as speckle),
## over a soft halo of the second ink the zine grain breaks into overspray.
static func spray_burst(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, at: Vector2, dir: Vector2,
		frame: int, boil: float) -> void:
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
		var pos: Vector2 = at + v * dist * e + _boil(seed, k, frame, boil)
		var sz: float = d.size_px * (0.35 + 0.9 * FxKit.h(seed, k, 2)) * (1.0 - 0.4 * u)
		var speed: float = 1.0 - e
		if speed > 0.15:
			ci.draw_line(pos - v * dist * 0.3 * speed, pos, _a(d.color, fade), sz * 0.8)
		ci.draw_circle(pos, sz * 0.5, _a(d.color, fade))


## Grease-pen slash: a wax stroke (two passes and its dark under-shadow) drawn on fast, held, then wiped from its tail.
## Anchor `path`: from the source to the target; otherwise across `at`, square to the strike, `spread_px` long.
static func pen_slash(ci: CanvasItem, d: FxEffectData, u: float, seed: int, ctx: Dictionary, frame: int,
		boil: float) -> void:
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
			pts.append(a.lerp(b, s) + off + (b - a).orthogonal().normalized() * wob + _boil(seed, n + 40 * pass_i, frame, boil))
		if pts.size() < 2:
			continue
		var w: float = d.size_px * (1.0 - 0.45 * float(pass_i))
		var sh := PackedVector2Array()
		for q in pts:
			sh.append(q + Vector2(1.5, 2.0))
		ci.draw_polyline(sh, d.color_2, w + 1.0, true)
		ci.draw_polyline(pts, d.color, w, true)


## Grease-pen scribble: `count` loops round `at` (radius `spread_px`), drawn on, then gone.
static func scribble(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, frame: int, boil: float) -> void:
	var head: float = clampf(u / DRAW_ON, 0.0, 1.0)
	var fade: float = _fade(u)
	var steps: int = maxi(2, floori(SCRIBBLE_STEPS * maxi(1, d.count) * head))
	var pts := PackedVector2Array()
	var a0: float = FxKit.h(seed, 0) * TAU
	for n in steps:
		var ang: float = a0 + float(n) / SCRIBBLE_STEPS * TAU
		var r: float = d.spread_px * (0.8 + 0.35 * FxKit.h(seed, n / 6, 1))
		pts.append(at + Vector2(cos(ang) * r, sin(ang) * r * 0.82) + _boil(seed, n, frame, boil))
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
	var alpha: float = _fade(u)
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
static func ink_stamp(ci: CanvasItem, d: FxEffectData, u: float, seed: int, at: Vector2, frame: int, boil: float) -> void:
	var down: float = clampf(u / THUNK, 0.0, 1.0)
	var sc: float = lerpf(1.5, 1.0, _out3(down))
	var alpha: float = clampf(down * 2.0, 0.0, 1.0) * _fade(u)
	var r: float = d.spread_px * sc
	var c: Vector2 = at + _boil(seed, 0, frame, boil)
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
