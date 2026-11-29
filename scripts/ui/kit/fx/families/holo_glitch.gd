class_name HoloGlitch
extends RefCounted
## FX3-C family 10 (holo_glitch): the corp / net invades (take_corp, corp specials, intent reveal, shield_wall, corp
## plate, raid wipes, HQ open, loading out). Holo on paper is the approved break (ANIMATION_PHILOSOPHY: corp things
## move like holograms: clean, linear, stepped glitch frames, scan-lined). The final option is A, the scan wipe
## (VERDICTS "Batch C", an orchestrator blend; B block corruption and C wireframe are history in
## docs/handoff/art_fx1/families/holo_glitch.md): the corp's edge blinks on, a bright scan bar sweeps the piece from
## where the corp reaches in, the corp's scan-lined colour behind it. Borrowed from B: hard-edged blocks flip in the
## corp's colour (never our acid) riding just ahead of the front. Fixes: our vinyl peels off in shreds as the front
## passes; the sweep, blocks and shreds are done by the last `fade_share` of the event, which holds the clean end state
## (the corp's colour and still scan lines); the tear slices show for one step, at the contact. ctx.reveal turns it
## into a wipe out: behind the front nothing is drawn (what is under shows), ahead the old colour (ctx.was_color).
## Steps at twice the drawn rate (FxTierData.drawn_fps). One FxEventData per game event in PATH. Deterministic from
## ctx.seed (FxKit.h only). Context: poly (the piece), at, from (where the corp reaches in from), poly_color (the
## corp's colour), was_color (the colour it replaces; nothing drawn ahead of the front without it), reveal, under_color
## (a lab whose board does not land: the new owner painted under all), budget, shake.
## FX5-2 (designer reel notes round 1, #19 / #85): a corp take comes in from the rim toward the hub (ctx.from: a point
## past the wedge's rim), corp-colour 0 / 1 bits riding the front (a `holo_bits` effect in the event: its count and
## glyph size), and the clean end state is the new owner's own colour (ctx.poly_color: the corp's wedge) with the
## holo lines fading off it, so the corp wedge is what is left underneath.

const PATH := "res://content/config/fx/families/holo_glitch.tres"
## The game events (PATH's order; the first is the default).
const EVENTS: Array[StringName] = [&"take_corp", &"corp_special_flash", &"corp_special_other", &"intent_reveal",
	&"shield_wall", &"corp_plate", &"screen_enter_raid", &"screen_leave_raid", &"hq_open", &"loading_done"]
## The kinds this family draws itself.
const KINDS: Array[StringName] = [&"holo_scan", &"holo_bits"]
## Shape constants (geometry, not tuning). Steps per drawn frame; the scanline pitch (px); the scan bar's width (px)
## and its tear slices; how many cells ahead of the front the blocks ride and the share of them flipped on a step;
## the share of a shred's life it spends peeling up before it flies.
const STEP_MUL := 2.0
const SCAN_PX := 3.0
const BAR_PX := 5.0
const TEAR_SLICES := 3
const BLOCK_BAND := 1.5
const BLOCK_ON := 0.55
const PEEL := 0.3
## How far the holo light leans from the new owner's own colour (ctx.poly_color) to the effect's ink (the corp's glow).
const GLOW_MIX := 0.45
## The bits riding the front (holo_bits): the band they ride in (glyphs ahead of / behind the front), their dark rim
## (px) and the share of them lit on a step.
const BITS_AHEAD := 1.2
const BITS_BEHIND := 0.6
const BITS_RIM := 3
const BITS_ON := 0.75
## The share of the clean end it takes to settle on the owner's own colour (the rest holds it plain).
const SETTLE_SHARE := 0.5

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
	var p: Dictionary = plan(ev, ctx)
	return FxKit.play_plan(e, p, ctx, host, own_input, {"draw": Callable(HoloGlitch, &"draw")})


## The stepped time of `t` in plan `p` (holo moves in steps: drawn_fps x STEP_MUL a second; smooth when 0).
static func step_t(p: Dictionary, t: float) -> float:
	var sf: float = float(p["drawn_fps"]) * STEP_MUL
	return t if sf <= 0.0 else floorf(t * sf) / sf


## The step index of `t` (for seeded per-step glitches).
static func step_i(p: Dictionary, t: float) -> int:
	return floori(t * maxf(1.0, float(p["drawn_fps"]) * STEP_MUL))


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`.
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if StringName(f["kind"]) != &"holo_scan":
		return  # holo_bits is drawn by the scan it rides
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	if ctx.has("under_color"):
		ci.draw_colored_polygon(poly, ctx["under_color"])
	holo_scan(ci, f["data"], p, step_t(p, t), int(f["seed"]), int(f["count"]), ctx, poly)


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


## The way the corp reaches in: from ctx.from to the piece (a seeded one when they meet).
static func reach_dir(ctx: Dictionary, poly: PackedVector2Array, seed: int) -> Vector2:
	var c: Vector2 = _centroid(poly)
	var v: Vector2 = c - Vector2(ctx.get("from", c))
	return v.normalized() if v.length() > 0.5 else Vector2.from_angle(FxKit.h(seed, 1) * TAU)


## True when `poly` can be filled (3+ points and some area: the clips at the front leave slivers).
static func drawable(poly: PackedVector2Array) -> bool:
	if poly.size() < 3:
		return false
	var area: float = 0.0
	for k in poly.size():
		area += poly[k].cross(poly[(k + 1) % poly.size()])
	return absf(area) > 1.0 and not Geometry2D.triangulate_polygon(poly).is_empty()


## The holo's colour for `ctx`: the new owner's own colour (ctx.poly_color) lit by the effect's ink (GLOW_MIX), at
## the ink's alpha (a flash that changes nothing hands back a lighter wash).
static func glow(d: FxEffectData, ctx: Dictionary) -> Color:
	var c: Color = Color(ctx.get("poly_color", d.color)).lerp(d.color, GLOW_MIX)
	c.a = d.color.a
	return c


## How far (0..1) the clean end state has settled at stepped time `ts`: the holo light eases to the new owner's own
## colour (ctx.poly_color) and its lines fade, so the owner's plain colour is what is left.
static func settle_of(d: FxEffectData, p: Dictionary, ts: float) -> float:
	var t0: float = clean_t(d, p)
	return clampf((ts - t0) / maxf(0.001, (float(p["total"]) - t0) * SETTLE_SHARE), 0.0, 1.0)


## When the sweep is done (s): the clean end state holds from here to the event's end (its last `fade_share`).
static func clean_t(d: FxEffectData, p: Dictionary) -> float:
	return float(p["total"]) * (1.0 - clampf(d.fade_share, 0.0, 1.0))


## How far (0..1) the scan has swept the piece at stepped time `ts` (linear, from the middle of the wind-up to
## clean_t).
static func scan_front(d: FxEffectData, p: Dictionary, ts: float) -> float:
	var t0: float = float(p["a"]) * 0.5
	return clampf((ts - t0) / maxf(0.001, clean_t(d, p) - t0), 0.0, 1.0)


## The corp's fill: its colour scan-lined (lines of the second ink every SCAN_PX, offset by the step).
static func holo_fill(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, tint: Color, step: int,
		lines: float = 1.0) -> void:
	if not drawable(poly):
		return
	ci.draw_colored_polygon(poly, _a(tint, lerpf(1.0, 0.9, lines)))
	if lines <= 0.0:
		return
	var r: Rect2 = _bounds(poly)
	var y: float = r.position.y + float(step % int(SCAN_PX))
	while y < r.end.y:
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(r.position.x - 1.0, y),
				Vector2(r.end.x + 1.0, y)]), poly):
			ci.draw_polyline(seg, _a(d.color.lerp(d.color_2, 0.35), 0.6 * tint.a * lines), 1.0)
		y += SCAN_PX


## holo_scan: see the class notes. The front runs along the reach; `count` shreds of our vinyl peel off where it
## passes; blocks of `size_px` ride ahead of it, displaced up to `spread_px`.
static func holo_scan(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, count: int, ctx: Dictionary,
		poly: PackedVector2Array) -> void:
	var settle: float = settle_of(d, p, ts)
	var tint: Color = glow(d, ctx)
	if ctx.has("poly_color"):
		var own: Color = ctx["poly_color"]
		tint = tint.lerp(Color(own, tint.a), settle)
	var dir: Vector2 = reach_dir(ctx, poly, seed)
	var lo: float = INF
	var hi: float = -INF
	for q in poly:
		lo = minf(lo, q.dot(dir))
		hi = maxf(hi, q.dot(dir))
	var fu: float = scan_front(d, p, ts)
	var s_f: float = lerpf(lo - BAR_PX, hi + BAR_PX, fu)
	var front: Vector2 = dir * s_f
	var step: int = step_i(p, minf(ts, clean_t(d, p)))
	var reveal: bool = bool(ctx.get("reveal", false))
	var ahead: PackedVector2Array = FxDrawKit.clip_half(poly, front, -dir)
	var behind: PackedVector2Array = FxDrawKit.clip_half(poly, front, dir)
	if ctx.has("was_color") and drawable(ahead):
		ci.draw_colored_polygon(ahead, ctx["was_color"])
	if not reveal:
		holo_fill(ci, d, behind, tint, step, 1.0 - settle)
	var a: float = p["a"]
	var edge_on: bool = ts >= a * 0.5 or step % 2 == 0  # the corp's edge blinks on through the wind-up
	if fu > 0.0 and fu < 1.0:
		edge_on = FxKit.h(seed, 200, step) > 0.3
		_blocks(ci, d, poly, tint, seed, step, dir, s_f)
		var bar: PackedVector2Array = FxDrawKit.clip_half(behind, front - dir * BAR_PX, -dir)
		if drawable(bar):
			ci.draw_colored_polygon(bar, _a(d.color_2, 0.95))
		if step == step_i(p, a) and not reveal:
			_tear(ci, d, behind, tint, seed, step)
	if edge_on and not reveal and settle < 1.0:
		ci.draw_polyline(_closed(poly), _a(tint.lerp(d.color_2, 0.6), 1.0 - settle), 2.0, true)
	_shreds(ci, d, p, ts, seed, count, ctx, poly, dir, lo, hi)
	if fu > 0.0 and fu < 1.0:
		var bits: Dictionary = FxFamPrims.fx_of(p, &"holo_bits")
		if not bits.is_empty():
			holo_bits(ci, FxFamPrims.data(bits), poly, seed, step, dir, s_f)


## The blocks B lent: the piece's grid of `size_px` cells; those up to BLOCK_BAND cells ahead of the front flip, hard
## edged, in the corp's colour or its shade, each knocked sideways on its step (seeded).
static func _blocks(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, tint: Color, seed: int, step: int,
		dir: Vector2, s_f: float) -> void:
	var cell: float = maxf(2.0, d.size_px)
	var r: Rect2 = _bounds(poly)
	var k: int = 0
	var y: float = r.position.y
	while y < r.end.y:
		var x: float = r.position.x
		while x < r.end.x:
			var m := Vector2(x + cell * 0.5, y + cell * 0.5)
			var ahead: float = m.dot(dir) - s_f
			if ahead >= 0.0 and ahead <= cell * BLOCK_BAND and FxKit.h(seed, k, 400 + step) < BLOCK_ON:
				var dx: float = (FxKit.h(seed, k, 410 + step) - 0.5) * 2.0 * d.spread_px * 0.5
				var col: Color = tint if FxKit.h(seed, k, 440) > 0.5 else tint.darkened(0.35)
				var sq := PackedVector2Array([Vector2(x + dx, y), Vector2(x + dx + cell, y), Vector2(x + dx + cell, y + cell),
					Vector2(x + dx, y + cell)])
				for piece in Geometry2D.intersect_polygons(poly, sq):
					ci.draw_colored_polygon(piece, Color(col, 1.0))
			k += 1
			x += cell
		y += cell


## The tear: TEAR_SLICES slices of what is behind the front shoved sideways (one step only: the contact's).
static func _tear(ci: CanvasItem, d: FxEffectData, behind: PackedVector2Array, tint: Color, seed: int, step: int) -> void:
	if not drawable(behind):
		return
	var r: Rect2 = _bounds(behind)
	for k in TEAR_SLICES:
		var y0: float = r.position.y + r.size.y * FxKit.h(seed, k, 300 + step)
		var hgt: float = maxf(2.0, r.size.y * 0.08 * FxKit.h(seed, k, 330 + step))
		var band := PackedVector2Array([Vector2(r.position.x - 2.0, y0), Vector2(r.end.x + 2.0, y0),
			Vector2(r.end.x + 2.0, y0 + hgt), Vector2(r.position.x - 2.0, y0 + hgt)])
		var dx: float = (FxKit.h(seed, k, 360 + step) - 0.5) * 2.0 * d.spread_px * 0.3
		for piece in Geometry2D.intersect_polygons(behind, band):
			ci.draw_set_transform(Vector2(dx, 0.0), 0.0, Vector2.ONE)
			ci.draw_colored_polygon(piece, _a(tint.lerp(d.color_2, 0.5), 0.9))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The life (0..1; < 0 not born, > 1 gone) of a shred born at `born` at stepped time `ts`: it lives to clean_t.
static func shred_life(d: FxEffectData, p: Dictionary, born: float, ts: float) -> float:
	return (ts - born) / maxf(0.001, clean_t(d, p) - born)


## Our vinyl shreds: each peels up where the front passes it (PEEL of its life, its corner lifting), then is thrown on
## along the reach and falls, gone by clean_t.
static func _shreds(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, count: int, ctx: Dictionary,
		poly: PackedVector2Array, dir: Vector2, lo: float, hi: float) -> void:
	if not ctx.has("was_color"):
		return
	var t0: float = float(p["a"]) * 0.5
	var t1: float = clean_t(d, p)
	for k in count:
		var src: Vector2 = FxDrawKit.point_in(poly, FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var born: float = lerpf(t0, t1, clampf((src.dot(dir) - lo) / maxf(1.0, hi - lo), 0.0, 1.0))
		var lu: float = shred_life(d, p, born, ts)
		if lu < 0.0 or lu >= 1.0:
			continue
		var fly: float = clampf((lu - PEEL) / (1.0 - PEEL), 0.0, 1.0)
		var v: Vector2 = (dir + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.8).normalized()
		var pos: Vector2 = src + v * d.spread_px * (1.0 - pow(1.0 - fly, 3.0)) + Vector2.DOWN * d.spread_px * 0.6 * fly * fly
		var alpha: float = 1.0 - fly * fly
		var sz: float = d.size_px * (0.7 + 0.7 * FxKit.h(seed, k, 7))
		var lift: float = clampf(lu / PEEL, 0.0, 1.0)
		var spin: float = (FxKit.h(seed, k, 8) - 0.5) * (0.4 * lift + TAU * 1.2 * fly)
		var piece := PackedVector2Array([Vector2(-sz, -sz * 0.45), Vector2(sz * 0.9, -sz * 0.3), Vector2(sz * 0.6, sz * 0.5),
			Vector2(-sz * 0.4, sz * 0.4)])
		ci.draw_set_transform(pos, spin, Vector2(1.0, 1.0 - 0.5 * lift * (1.0 - fly)))
		ci.draw_colored_polygon(piece, _a(ctx["was_color"], alpha))
		ci.draw_polyline(_closed(piece), _a(Palette.INK, alpha), 1.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The corp's bits riding the front (holo_bits): `count` 0 / 1 glyphs of `size_px` in the effect's colour (the corp's),
## a dark rim, spread across the front's line inside the piece from BITS_AHEAD glyphs ahead of it to BITS_BEHIND
## behind; each is lit on a seeded share of the steps and flips 0 / 1 on its step (holo: stepped, no easing).
static func holo_bits(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, seed: int, step: int, dir: Vector2,
		s_f: float) -> void:
	var along: Vector2 = dir.orthogonal()
	var lo: float = INF
	var hi: float = -INF
	for q in poly:
		lo = minf(lo, q.dot(along))
		hi = maxf(hi, q.dot(along))
	var f: Font = Palette.mono()
	var px: int = maxi(FxFamCodeBits.GLYPH_MIN_PX, int(d.size_px))
	for k in d.count:
		if FxKit.h(seed, k, 600 + step) > BITS_ON:
			continue
		var w: float = lerpf(lo, hi, (float(k) + FxKit.h(seed, k, 610)) / float(maxi(1, d.count)))
		var dep: float = lerpf(-BITS_BEHIND, BITS_AHEAD, FxKit.h(seed, k, 620 + step)) * px
		var q: Vector2 = dir * (s_f + dep) + along * w
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var g: String = "1" if FxKit.h(seed, k, 630 + step) > 0.5 else "0"
		var o: Vector2 = q + Vector2(-f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, px * 0.36)
		ci.draw_string_outline(f, o, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, BITS_RIM, Palette.INK)
		ci.draw_string(f, o, g, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(d.color, 1.0))
