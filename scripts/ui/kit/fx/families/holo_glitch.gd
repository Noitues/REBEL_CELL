class_name HoloGlitch
extends RefCounted
## FX2-C family 10 (holo_glitch): the corp / net invades (take_corp, corp specials, intent reveal, shield_wall, corp
## plate, raid wipes). Holo on paper is the approved break (ANIMATION_PHILOSOPHY: corp things move like holograms:
## clean, linear, stepped glitch frames, scan-lined). Three options, picked by `variant` in PATH; each is an
## FxEventData played on FxKit's tiers and clock, its kinds drawn here.
##   A  scan wipe: the corp's edge blinks on, then a bright scan bar sweeps the wedge from where the corp reaches in;
##      behind it the corp's scan-lined colour, slices tearing sideways for a step; our vinyl flicks off as shreds.
##   B  block corruption: the wedge breaks into pixel blocks that flip to the corp's colour one by one (each through a
##      displaced, wrong-coloured frame), the rows tear through the hit-stop, then snap clean.
##   C  wireframe projection: beams reach from the corp's source to the wedge, its wireframe draws on (clean lines),
##      the fill pops in white then scan-lined colour at the contact, and our vinyl peels off in shreds.
## Steps at twice the drawn rate (FxTierData.drawn_fps: 24 a second). Deterministic from ctx.seed (FxKit.h only).
## Context: poly (the wedge), at, from (where the corp reaches in from), poly_color (the corp's colour), was_color (the
## colour it replaces; nothing drawn over the wedge without it), under_color (a lab whose board does not land: the new
## owner painted under all), budget, shake.

const PATH := "res://content/config/fx/families/holo_glitch.tres"
const VARIANTS: Array[StringName] = FxFamilyOptions.VARIANTS
## The kinds this family draws itself.
const KINDS: Array[StringName] = [&"holo_scan", &"holo_blocks", &"holo_wire"]
## Shape constants (geometry, not tuning). Steps per drawn frame; the scanline pitch (px); the scan bar's width (px)
## and its tear slices; the share of the wind-up the edge blinks / the beams take; the wire's inner contours (shares);
## the steps a flipping block shows wrong; the overlay's fade (share of the event's end).
const STEP_MUL := 2.0
const SCAN_PX := 3.0
const BAR_PX := 5.0
const TEAR_SLICES := 3
const WIRE_CONTOURS: Array[float] = [0.66, 0.33]
const WRONG_STEPS := 2
const BEAMS := 4
## How far the holo light leans from the new owner's own colour (ctx.poly_color) to the effect's ink (the corp's glow).
const GLOW_MIX := 0.45

static var _cfg: FxFamilyOptions = null


## The family's options in use (PATH on first use).
static func config() -> FxFamilyOptions:
	if _cfg == null:
		_cfg = load(PATH) as FxFamilyOptions
	return _cfg


## Uses `cfg` instead of the file (a lab or test picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: FxFamilyOptions) -> void:
	_cfg = cfg


## The plan of option `v` for `ctx`: FxKit.plan on FxKit's tiers with this event; `variant` names the option.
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


## Draws this family's own kinds of `fp`'s plan at its time (on `fp`).
static func draw_own(fp: FxPlayer) -> void:
	if not fp.motion_running():
		return
	for f in fp.plan.get("fx", []):
		draw(fp, fp.plan, f, fp.t, fp.ctx)


## The stepped time of `t` in plan `p` (holo moves in steps: drawn_fps x STEP_MUL a second; smooth when 0).
static func step_t(p: Dictionary, t: float) -> float:
	var sf: float = float(p["drawn_fps"]) * STEP_MUL
	return t if sf <= 0.0 else floorf(t * sf) / sf


## The step index of `t` (for seeded per-step glitches).
static func step_i(p: Dictionary, t: float) -> int:
	return floori(t * maxf(1.0, float(p["drawn_fps"]) * STEP_MUL))


## Draws effect `f` (one of KINDS) of plan `p` at real time `t` on `ci`.
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	if not StringName(f["kind"]) in KINDS:
		return
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var d: FxEffectData = f["data"]
	if ctx.has("under_color"):
		ci.draw_colored_polygon(poly, ctx["under_color"])
	var ts: float = step_t(p, t)
	match StringName(f["kind"]):
		&"holo_scan":
			holo_scan(ci, d, p, ts, int(f["seed"]), int(f["count"]), ctx, poly)
		&"holo_blocks":
			holo_blocks(ci, d, p, ts, int(f["seed"]), ctx, poly)
		&"holo_wire":
			holo_wire(ci, d, p, ts, int(f["seed"]), int(f["count"]), ctx, poly)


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


## The way the corp reaches in: from ctx.from to the wedge (a seeded one when they meet).
static func reach_dir(ctx: Dictionary, poly: PackedVector2Array, seed: int) -> Vector2:
	var c: Vector2 = _centroid(poly)
	var v: Vector2 = c - Vector2(ctx.get("from", c))
	return v.normalized() if v.length() > 0.5 else Vector2.from_angle(FxKit.h(seed, 1) * TAU)


## The overlay's strength at stepped time `ts`: whole until the last `fade_share` of the event, then gone by its end
## (the real wedge under it is the new owner's by then).
static func hold_alpha(d: FxEffectData, p: Dictionary, ts: float) -> float:
	var total: float = p["total"]
	var f0: float = total * (1.0 - d.fade_share)
	return 1.0 if ts <= f0 else clampf((total - ts) / maxf(0.001, total - f0), 0.0, 1.0)


## The corp's fill: its colour scan-lined (lines of the second ink every SCAN_PX, offset by the step).
static func holo_fill(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, tint: Color, alpha: float, step: int) -> void:
	if poly.size() < 3 or alpha <= 0.0:
		return
	ci.draw_colored_polygon(poly, _a(tint, 0.9 * alpha))
	var r: Rect2 = _bounds(poly)
	var y: float = r.position.y + float(step % int(SCAN_PX))
	while y < r.end.y:
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(r.position.x - 1.0, y),
				Vector2(r.end.x + 1.0, y)]), poly):
			ci.draw_polyline(seg, _a(d.color.lerp(d.color_2, 0.35), 0.6 * alpha), 1.0)
		y += SCAN_PX


## A vinyl shred `k` of the old owner's colour at `pos`, `lu` into its life (paper: it turns and its ink edge shows).
static func shred(ci: CanvasItem, d: FxEffectData, pos: Vector2, k: int, seed: int, lu: float, col: Color) -> void:
	var alpha: float = 1.0 - lu * lu
	var sz: float = d.size_px * (0.7 + 0.7 * FxKit.h(seed, k, 7))
	var spin: float = (FxKit.h(seed, k, 8) - 0.5) * TAU * 1.2 * lu
	var piece := PackedVector2Array([Vector2(-sz, -sz * 0.45), Vector2(sz * 0.9, -sz * 0.3), Vector2(sz * 0.6, sz * 0.5),
		Vector2(-sz * 0.4, sz * 0.4)])
	ci.draw_set_transform(pos, spin, Vector2.ONE)
	ci.draw_colored_polygon(piece, _a(col, alpha))
	ci.draw_polyline(_closed(piece), _a(Palette.INK, alpha), 1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A's front at stepped time `ts`: how far (0..1) the scan has swept the wedge (linear, from the middle of the wind-up
## to the end of the impact).
static func scan_front(p: Dictionary, ts: float) -> float:
	var a: float = p["a"]
	var t0: float = a * 0.5
	var t1: float = a + float(p["h"]) + float(p["i"])
	return clampf((ts - t0) / maxf(0.001, t1 - t0), 0.0, 1.0)


## A (holo_scan): see the class notes. The front runs along the reach; `count` shreds tear off where it passes.
static func holo_scan(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, count: int, ctx: Dictionary,
		poly: PackedVector2Array) -> void:
	var tint: Color = glow(d, ctx)
	var dir: Vector2 = reach_dir(ctx, poly, seed)
	var lo: float = INF
	var hi: float = -INF
	for q in poly:
		lo = minf(lo, q.dot(dir))
		hi = maxf(hi, q.dot(dir))
	var fu: float = scan_front(p, ts)
	var s_f: float = lerpf(lo - BAR_PX, hi + BAR_PX, fu)
	var front: Vector2 = dir * s_f
	var step: int = step_i(p, ts)
	var hold: float = hold_alpha(d, p, ts)
	var ahead: PackedVector2Array = FxDrawKit.clip_half(poly, front, -dir)
	var behind: PackedVector2Array = FxDrawKit.clip_half(poly, front, dir)
	if ctx.has("was_color") and ahead.size() >= 3:
		ci.draw_colored_polygon(ahead, ctx["was_color"])
	holo_fill(ci, d, behind, tint, hold, step)
	var a: float = p["a"]
	# the corp's edge blinks on through the wind-up, flickers in the sweep, then holds
	var edge_on: bool = ts >= a * 0.5 or step % 2 == 0
	if fu > 0.0 and fu < 1.0:
		edge_on = FxKit.h(seed, 200, step) > 0.3
		# the bar, and slices of what is behind it torn sideways for this step
		var bar: PackedVector2Array = FxDrawKit.clip_half(FxDrawKit.clip_half(poly, front, dir), front - dir * BAR_PX, -dir)
		if bar.size() >= 3:
			ci.draw_colored_polygon(bar, _a(d.color_2, 0.95))
		var r: Rect2 = _bounds(poly)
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
	if edge_on:
		ci.draw_polyline(_closed(poly), _a(tint.lerp(d.color_2, 0.6), hold), 2.0, true)
	_shreds_at_front(ci, d, p, ts, seed, count, ctx, poly, dir, lo, hi, step)


## The shreds A tears off: born where the front passes them, thrown on along the reach and falling.
static func _shreds_at_front(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, count: int,
		ctx: Dictionary, poly: PackedVector2Array, dir: Vector2, lo: float, hi: float, _step: int) -> void:
	if not ctx.has("was_color"):
		return
	var a: float = p["a"]
	var t0: float = a * 0.5
	var t1: float = a + float(p["h"]) + float(p["i"])
	var life: float = maxf(0.05, float(p["total"]) - t1)
	for k in count:
		var src: Vector2 = FxDrawKit.point_in(poly, FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var born: float = lerpf(t0, t1, clampf((src.dot(dir) - lo) / maxf(1.0, hi - lo), 0.0, 1.0))
		var lu: float = (ts - born) / life
		if lu < 0.0 or lu > 1.0:
			continue
		var v: Vector2 = (dir + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.8).normalized()
		var pos: Vector2 = src + v * d.spread_px * (1.0 - pow(1.0 - lu, 3.0)) + Vector2.DOWN * d.spread_px * 0.6 * lu * lu
		shred(ci, d, pos, k, seed, lu, ctx["was_color"])


## B's blocks: the wedge cut into a grid of `size_px` cells, each [pieces, centre].
static func blocks(poly: PackedVector2Array, cell: float) -> Array:
	var out: Array = []
	var r: Rect2 = _bounds(poly)
	var c: float = maxf(2.0, cell)
	var y: float = r.position.y
	while y < r.end.y:
		var x: float = r.position.x
		while x < r.end.x:
			var sq := PackedVector2Array([Vector2(x, y), Vector2(x + c, y), Vector2(x + c, y + c), Vector2(x, y + c)])
			var pieces: Array = Geometry2D.intersect_polygons(poly, sq)
			if not pieces.is_empty():
				out.append([pieces, Vector2(x + c * 0.5, y + c * 0.5)])
			x += c
		y += c
	return out


## When block `k` (centre `m`) flips to the corp (s): nearer where it reaches in first, seeded, all by the contact.
static func flip_time(p: Dictionary, seed: int, k: int, m: Vector2, dir: Vector2, lo: float, hi: float) -> float:
	var near: float = clampf((m.dot(dir) - lo) / maxf(1.0, hi - lo), 0.0, 1.0)
	return float(p["a"]) * (0.1 + 0.85 * (0.55 * near + 0.45 * FxKit.h(seed, k, 400)))


## B (holo_blocks): see the class notes.
static func holo_blocks(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, ctx: Dictionary,
		poly: PackedVector2Array) -> void:
	var tint: Color = glow(d, ctx)
	var dir: Vector2 = reach_dir(ctx, poly, seed)
	var lo: float = INF
	var hi: float = -INF
	for q in poly:
		lo = minf(lo, q.dot(dir))
		hi = maxf(hi, q.dot(dir))
	var a: float = p["a"]
	var hh: float = p["h"]
	var step: int = step_i(p, ts)
	var sdt: float = 1.0 / maxf(1.0, float(p["drawn_fps"]) * STEP_MUL)
	var hold: float = hold_alpha(d, p, ts)
	var tearing: bool = ts >= a and ts < a + hh + float(p["i"]) * 0.5
	var cells: Array = blocks(poly, d.size_px)
	for k in cells.size():
		var m: Vector2 = cells[k][1]
		var tf: float = flip_time(p, seed, k, m, dir, lo, hi)
		var off := Vector2.ZERO
		var col: Color = tint
		var alpha: float = hold
		if ts < tf:
			if not ctx.has("was_color"):
				continue
			col = ctx["was_color"]
			alpha = 1.0
		elif ts < tf + sdt * WRONG_STEPS:
			off = Vector2((FxKit.h(seed, k, 410 + step) - 0.5) * 2.0 * d.spread_px, 0.0)
			col = d.color_2 if FxKit.h(seed, k, 440) > 0.5 else tint.lerp(d.color_2, 0.4)
			alpha = 1.0
		if tearing:
			var row: int = floori(m.y / maxf(2.0, d.size_px))
			off.x += (FxKit.h(seed, row, 470 + step) - 0.5) * d.spread_px * 0.6
		ci.draw_set_transform(off, 0.0, Vector2.ONE)
		for piece in cells[k][0]:
			ci.draw_colored_polygon(piece, _a(col, alpha))
			if ts >= tf:
				ci.draw_polyline(_closed(piece), _a(tint.lerp(d.color_2, 0.6), 0.35 * alpha), 1.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if ts >= a:
		var flash: float = 1.0 if ts < a + hh else hold
		ci.draw_polyline(_closed(poly), _a(d.color_2 if ts < a + hh else tint.lerp(d.color_2, 0.6), flash), 2.0, true)


## C's beam targets: the wedge's BEAMS extreme points (along and across the reach).
static func beam_ends(poly: PackedVector2Array, dir: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for axis in [dir, -dir, dir.orthogonal(), -dir.orthogonal()]:
		var best: Vector2 = poly[0]
		for q in poly:
			if q.dot(axis) > best.dot(axis):
				best = q
		out.append(best)
	return out


## The first `share` (0..1) of the closed outline `poly` by length.
static func partial_outline(poly: PackedVector2Array, share: float) -> PackedVector2Array:
	var ring: PackedVector2Array = _closed(poly)
	var total: float = 0.0
	for k in ring.size() - 1:
		total += ring[k].distance_to(ring[k + 1])
	var left: float = total * clampf(share, 0.0, 1.0)
	var out := PackedVector2Array([ring[0]])
	for k in ring.size() - 1:
		var seg: float = ring[k].distance_to(ring[k + 1])
		if seg >= left:
			out.append(ring[k].lerp(ring[k + 1], left / maxf(0.001, seg)))
			break
		out.append(ring[k + 1])
		left -= seg
	return out


## C (holo_wire): see the class notes. `count` vinyl shreds peel off after the contact.
static func holo_wire(ci: CanvasItem, d: FxEffectData, p: Dictionary, ts: float, seed: int, count: int, ctx: Dictionary,
		poly: PackedVector2Array) -> void:
	var tint: Color = glow(d, ctx)
	var line_col: Color = tint.lerp(d.color_2, 0.5)
	var dir: Vector2 = reach_dir(ctx, poly, seed)
	var src: Vector2 = ctx.get("from", _centroid(poly) - dir * d.spread_px)
	var a: float = p["a"]
	var hh: float = p["h"]
	var step: int = step_i(p, ts)
	var hold: float = hold_alpha(d, p, ts)
	var c: Vector2 = _centroid(poly)
	if ts < a:
		if ctx.has("was_color"):
			ci.draw_colored_polygon(poly, ctx["was_color"])
		var g: float = clampf(ts / maxf(0.001, a * 0.6), 0.0, 1.0)
		var flick: float = 1.0 if FxKit.h(seed, 500, step) > 0.2 else 0.3
		for e in beam_ends(poly, dir):
			ci.draw_line(src, src.lerp(e, g), _a(line_col, 0.8 * flick), 1.5, true)
		var w: float = clampf((ts - a * 0.3) / maxf(0.001, a * 0.7), 0.0, 1.0)
		if w > 0.0:
			ci.draw_polyline(partial_outline(poly, w), _a(line_col, flick), 2.0, true)
			for share in WIRE_CONTOURS:
				var ring := PackedVector2Array()
				for q in poly:
					ring.append(c + (q - c) * share)
				ci.draw_polyline(partial_outline(ring, w), _a(line_col, 0.6 * flick), 1.0, true)
		return
	if ts < a + hh:
		ci.draw_colored_polygon(poly, d.color_2)
		return
	var off: bool = FxKit.h(seed, 520, step) < 0.18 and hold >= 1.0  # a stepped drop-out, now and then
	holo_fill(ci, d, poly, tint, 0.35 * hold if off else hold, step)
	ci.draw_polyline(_closed(poly), _a(line_col, hold), 2.0, true)
	if not ctx.has("was_color"):
		return
	var life: float = maxf(0.05, float(p["total"]) - a - hh)
	for k in count:
		var s: Vector2 = FxDrawKit.point_in(poly, FxKit.h(seed, k, 1), FxKit.h(seed, k, 2), FxKit.h(seed, k, 3))
		var born: float = a + hh + life * 0.3 * FxKit.h(seed, k, 4)
		var lu: float = (ts - born) / (life * 0.7)
		if lu < 0.0 or lu > 1.0:
			continue
		var v: Vector2 = ((s - c).normalized() + Vector2.from_angle(FxKit.h(seed, k, 6) * TAU) * 0.5).normalized()
		var pos: Vector2 = s + v * d.spread_px * (1.0 - pow(1.0 - lu, 3.0)) + Vector2.DOWN * d.spread_px * 0.7 * lu * lu
		shred(ci, d, pos, k, seed, lu, ctx["was_color"])


## The holo's colour for `ctx`: the new owner's own colour (ctx.poly_color) lit by the effect's ink (GLOW_MIX).
static func glow(d: FxEffectData, ctx: Dictionary) -> Color:
	return Color(ctx.get("poly_color", d.color)).lerp(d.color, GLOW_MIX)
