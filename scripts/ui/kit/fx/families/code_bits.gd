class_name FxFamCodeBits
extends RefCounted
## FX3-B family 6, code_bits (ART-FX3): a program manifests as 0 / 1 bits. Final option: decompile and sink (FX2-B
## option A; see docs/handoff/art_fx1/families/code_bits.md).
## FX5-2 (designer reel notes round 1, #57-#62, #19 / #59): the bits are glyphs IN the owner's colour on nothing (a
## thin dark rim so they read on our acid): never a coloured box with black text, never a circle. The sticker holds
## whole until its glyphs have all popped over it, then it is gone and the glyphs (one small size) hang a beat,
## flicker and sink on a short bowed path into the target, shrinking as they land; a target wedge's outline pulses
## once (no ring round a point).
## Events (content/config/fx/families/code_bits.tres): `card_play` (sticker slap on the target, then the bits),
## `gain_ram`, `take_us` (rising water: owner-colour bits are the water line rising from the hub until the wedge is
## filled), `reward_bits`, `room_bits`, `credits_flight`, `dissolve` (FX5: any slapped sticker already in place
## dissolves into bits: SEND IT on the wheel core, a HUD "+N" sticker). Public call for other families:
##   FxFamCodeBits.play(&"dissolve", ctx, host) -> FxPlayer   (null: motion off, show the end state)
## ctx: at (the sticker's centre), size (the sticker), paint (Callable(ci, pos, tilt_deg, lift): the real sticker) or
## label (+ sticker_color: a drawn die-cut label sticker), to (where the bits go), poly (a target wedge: they land in
## it), ink (the bits' colour: the owner's; else the effect's). take_us: poly (the wedge), hub (the wheel's centre;
## else from / at), ink (the owner's colour), budget.

const PATH := "res://content/config/fx/families/code_bits.tres"
const FAMILY := "code_bits"
const EVENTS: Array[StringName] = [&"card_play", &"gain_ram", &"take_us", &"reward_bits", &"room_bits", &"credits_flight",
	&"dissolve"]
const VARIANTS: Array[StringName] = [&"A"]
## Shape constants (shares of the bits' life): pop-on window, leave window, flight, the outline pulse's start. A
## gain's source block (shares of size_px). The glyph's share of its cell, the die-cut edge round a cell (px).
const A_ON := 0.15
const A_LEAVE := 0.3
const A_FLIGHT := 0.55
const A_PULSE := 0.7
const GAIN_BLOCK := Vector2(3.0, 2.0)
const GLYPH_SHARE := 0.9
const DIE_PX := 2.0
## The dark rim round a glyph (px): it reads on our acid wedges too.
const OUTLINE_PX := 3
## FX4: the smallest glyph (px): a bit in a small cell still reads at real size. FX5 (#58: too big): 10.
const GLYPH_MIN_PX := 10
## How small a landing glyph ends (share of its size) as it sinks in (FX5: no wink circle).
const LAND_SCALE := 0.35
## Rising water (take_us): the share of the effect the level rises in (then the line of bits fades on the full wedge),
## the rows of bits riding the line and how far above it the spray row bobs (shares of a glyph), the arc segments of
## the level's disc, the glyphs per row (from `count`), the level's wave (shares of a glyph).
const W_RISE := 0.8
const W_SPRAY := 1.1
## FX5 round 2 (R1-code_bits/take_us): rows of bits (the line is row 0) floating above the surface, each higher row
## sparser; a floating bit drifts up `W_FLOAT` glyphs over `W_DRIFT` cycles of the effect, fading in and out of the cycle.
const W_ROWS := 4
const W_FLOAT := 2.2
const W_DRIFT := 2.5
const W_SEGMENTS := 48
const W_WAVE := 0.25
## The water's alpha: the wedge's own lettering still shows through it until the board lands.
const W_ALPHA := 0.82
## A drawn label sticker (the HUD "+N"): its die-cut white edge (px), corner cut (share of its height), the lettering's
## share of its height.
const DIE_EDGE_PX := 3.0
const CORNER_CUT := 0.22
const LABEL_SHARE := 0.62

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


## Plays `event` on `host`, or null when motion does not play (the caller shows the end state).
static func play(event: StringName, ctx: Dictionary, host: Control, v: StringName = &"", own_input: bool = false) -> FxPlayer:
	return FxKit.play_plan(option(event, v), plan(event, ctx, v), ctx, host, own_input, hooks())


## The FxPlayer hooks of this family (a lab or another family playing these kinds sets the same).
static func hooks() -> Dictionary:
	return {"frame": Callable(FxFamCodeBits, &"frame"), "draw": Callable(FxFamCodeBits, &"draw")}


## Draws what sits under the glyphs (FxPlayer's draw hook, before the frame's primitives): the sticker while its bits
## pop over it (bits_sink), the risen water (bits_water).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxFamPrims.smooth(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	if kind == &"bits_sink" and u < A_ON:
		under_sticker(ci, FxFamPrims.data(f), ctx)
	elif kind == &"bits_water":
		_water_fill(ci, FxFamPrims.data(f), u, ctx)


## The sticker the bits come out of, whole: ctx.paint (the real one), else a drawn label sticker (ctx.label).
static func under_sticker(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, sc: float = 1.0) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var paint: Variant = ctx.get("paint")
	if paint is Callable and (paint as Callable).is_valid():
		(paint as Callable).call(ci, at, 0.0, 0.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif String(ctx.get("label", "")) != "":
		label_sticker(ci, at, size_of(d, ctx), ctx["label"], ctx.get("sticker_color", _ink(d, ctx)), 0.0, sc)


## A die-cut label sticker (the HUD "+N"): a white die-cut edge, cut corners, `fill` vinyl, `label` in ink.
static func label_sticker(ci: CanvasItem, at: Vector2, size: Vector2, label: String, fill: Color, rot: float = 0.0,
		sc: float = 1.0, alpha: float = 1.0) -> void:
	ci.draw_set_transform(at, rot, Vector2(sc, sc))
	var edge: PackedVector2Array = die_cut(size + Vector2.ONE * DIE_EDGE_PX * 2.0)
	ci.draw_colored_polygon(edge, FxFamPrims.fade(Palette.WHITE_HOT, alpha))
	ci.draw_colored_polygon(die_cut(size), FxFamPrims.fade(fill, alpha))
	var f: Font = Palette.mono()
	var px: int = maxi(GLYPH_MIN_PX, int(size.y * LABEL_SHARE))
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, FxFamPrims.fade(Palette.INK, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A sticker's die-cut outline round the origin: `size` with its corners cut (CORNER_CUT of its height).
static func die_cut(size: Vector2) -> PackedVector2Array:
	var h: Vector2 = size * 0.5
	var c: float = minf(h.x, h.y) * 2.0 * CORNER_CUT
	return PackedVector2Array([Vector2(-h.x + c, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, -h.y + c), Vector2(h.x, h.y - c),
		Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y), Vector2(-h.x, h.y - c), Vector2(-h.x, -h.y + c)])


## The primitives of plan `p` at real time `t`.
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		var kind: StringName = f["kind"]
		if kind in FxDrawKit.KINDS:
			if FxKit.fx_u(p, f, t) >= 0.0 and FxKit.fx_u(p, f, t) <= 1.0:
				out.append(FxFamPrims.fxkit(p, f, t, ctx))
			continue
		var u: float = FxFamPrims.smooth(p, f, t)
		if u < 0.0 or u > 1.0:
			continue
		if kind == &"bits_sink":
			sink(out, p, f, t, u, ctx)
		elif kind == &"bits_water":
			_water_line(out, p, f, t, u, ctx)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


## The sticker the bits come out of: ctx.size, else a gain's small block.
static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", GAIN_BLOCK * d.size_px)


## Where bit `k` lands: a seeded point inside ctx.poly (the target wedge), else on a ring round ctx.to.
static func dest(seed: int, k: int, d: FxEffectData, ctx: Dictionary) -> Vector2:
	var to: Vector2 = ctx.get("to", ctx.get("at", Vector2.ZERO))
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() >= 3:
		return FxDrawKit.point_in(poly, FxKit.h(seed, k, 21), FxKit.h(seed, k, 22), FxKit.h(seed, k, 23))
	return to + Vector2.from_angle(FxKit.h(seed, k, 21) * TAU) * d.spread_px * (0.25 + 0.35 * FxKit.h(seed, k, 22))


## The glyph of bit `k` on the drawn frame of real time `t` (it flickers 0 / 1 at the tier's drawn fps).
static func glyph(p: Dictionary, seed: int, k: int, t: float) -> String:
	var fps: float = float(p.get("drawn_fps", 0.0))
	var tick: int = floori(t * fps) if fps > 0.0 else 0
	return "1" if FxKit.h(seed, k, 50 + tick) > 0.5 else "0"


## The one glyph size of an effect: `size_px`, held inside a cell.
static func glyph_px(d: FxEffectData, cell: Vector2) -> int:
	return maxi(GLYPH_MIN_PX, int(minf(d.size_px, minf(cell.x, cell.y) * GLYPH_SHARE)))


## Decompile and sink (FX5: glyphs only). Each cell's glyph pops over the sticker (the draw hook holds the sticker
## whole until all have popped), hangs flickering, then sinks on a bowed path to its spot in the target and shrinks
## there to LAND_SCALE as it fades. A target wedge's outline pulses once. Public: number_pop's HUD stickers draw it.
static func sink(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var to: Vector2 = ctx.get("to", at)
	var c: Color = _ink(d, ctx)
	var size: Vector2 = size_of(d, ctx)
	var count: int = int(f["count"])
	var grid: Array = FxDrawKit.code_grid(count, size)
	var cols: int = grid[0]
	var rows: int = grid[1]
	var cell: Vector2 = size / Vector2(cols, rows)
	var gpx: int = glyph_px(d, cell)
	for k in mini(count, cols * rows):
		var cc: Array = FxDrawKit.code_cell(seed, k, cols, rows, at, size, to)
		var p0: Vector2 = cc[0]
		var on: float = float(cc[1]) * A_ON / FxDrawKit.CODE_ON
		var leave: float = A_ON + float(cc[2]) / (FxDrawKit.CODE_ON + FxDrawKit.CODE_LEAVE) * A_LEAVE
		if u < on:
			continue
		var g: String = glyph(p, seed, k, t)
		if u < leave:
			out.append(FxFamPrims.text(p0, g, gpx, c, 0.0, 1.0, d.color_2, OUTLINE_PX))
			continue
		var fu: float = (u - leave) / A_FLIGHT
		if fu > 1.0:
			continue
		var dst: Vector2 = dest(seed, k, d, ctx)
		var eu: float = fu * fu * (3.0 - 2.0 * fu)
		var perp: Vector2 = (dst - p0).orthogonal().normalized() if dst.distance_to(p0) > 1.0 else Vector2.RIGHT
		var ctrl: Vector2 = (p0 + dst) * 0.5 + perp * (FxKit.h(seed, k, 3) - 0.5) * d.spread_px * 0.6
		var pos: Vector2 = p0.lerp(ctrl, eu).lerp(ctrl.lerp(dst, eu), eu)
		var land: float = clampf((fu - 0.75) / 0.25, 0.0, 1.0)
		out.append(FxFamPrims.text(pos, g, gpx, FxFamPrims.fade(c, 1.0 - land * 0.8), 0.0, lerpf(1.0, LAND_SCALE, land),
			FxFamPrims.fade(d.color_2, 1.0 - land), OUTLINE_PX, true))
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if u > A_PULSE and poly.size() >= 3:
		var pu: float = (u - A_PULSE) / (1.0 - A_PULSE)
		out.append(FxFamPrims.line(FxFamPrims.closed(FxFamPrims.inflate(poly, 2.0 + 4.0 * pu)), FxFamPrims.fade(c, 1.0 - pu), 3.0))


## The water's centre: ctx.hub, else from, else at.
static func hub_of(ctx: Dictionary) -> Vector2:
	return ctx.get("hub", ctx.get("from", ctx.get("at", Vector2.ZERO)))


## The wedge's radial span round the hub and its angular span: [r_lo, r_hi, a_mid, a_half] (radians).
static func span_of(poly: PackedVector2Array, hub: Vector2) -> Array:
	var c: Vector2 = FxFamPrims.centre(poly)
	var a_mid: float = (c - hub).angle()
	var r_lo: float = INF
	var r_hi: float = 0.0
	var a_half: float = 0.0
	for q in poly:
		r_lo = minf(r_lo, q.distance_to(hub))
		r_hi = maxf(r_hi, q.distance_to(hub))
		a_half = maxf(a_half, absf(wrapf((q - hub).angle() - a_mid, -PI, PI)))
	return [r_lo, r_hi, a_mid, a_half]


## The water level (px from the hub) at progress `u`: it rises from the wedge's inner edge to past its rim in W_RISE
## of the effect, fast then slowing as it brims; full after.
static func level_of(poly: PackedVector2Array, hub: Vector2, u: float) -> float:
	var sp: Array = span_of(poly, hub)
	var ru: float = clampf(u / W_RISE, 0.0, 1.0)
	return lerpf(float(sp[0]), float(sp[1]) + 2.0, 1.0 - pow(1.0 - ru, 2.0))


## The water under the line: the wedge cut to the disc of the level round the hub, in the owner's colour.
static func water_poly(poly: PackedVector2Array, hub: Vector2, level: float) -> Array:
	var disc := PackedVector2Array()
	for k in W_SEGMENTS:
		disc.append(hub + Vector2.from_angle(TAU * k / W_SEGMENTS) * level)
	return Geometry2D.intersect_polygons(poly, disc)


static func _water_fill(ci: CanvasItem, d: FxEffectData, u: float, ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var c: Color = _ink(d, ctx)
	for piece in water_poly(poly, hub_of(ctx), level_of(poly, hub_of(ctx), u)):
		if (piece as PackedVector2Array).size() >= 3:
			ci.draw_colored_polygon(piece, Color(c, c.a * W_ALPHA))


## The water line: `count` glyphs ride the level across the wedge (bobbing on the drawn frames, flickering 0 / 1), a
## sparser spray row hops above it; once the wedge is full the line fades on it.
static func _water_line(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
	var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
	if poly.size() < 3:
		return
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var hub: Vector2 = hub_of(ctx)
	var sp: Array = span_of(poly, hub)
	var level: float = level_of(poly, hub, u)
	var c: Color = _ink(d, ctx)
	var gpx: int = maxi(GLYPH_MIN_PX, int(d.size_px))
	var fade: float = 1.0 - clampf((u - W_RISE) / maxf(0.001, 1.0 - W_RISE), 0.0, 1.0)
	if fade <= 0.0:
		return
	var n: int = maxi(2, int(f["count"]))
	var fps: float = float(p.get("drawn_fps", 0.0))
	var tick: int = floori(t * fps) if fps > 0.0 else 0
	var half: float = float(sp[3])
	for row in W_ROWS:
		var rn: int = maxi(1, n * (W_ROWS - row) / W_ROWS)
		for k in rn:
			var key: int = k + row * 97
			var s: float = (float(k) + 0.5 + (FxKit.h(seed, key, 5) - 0.5) * 0.6) / float(rn)
			var ang: float = float(sp[2]) + lerpf(-half, half, s)
			var bob: float = (FxKit.h(seed, key, 60 + tick) - 0.5) * 2.0 * W_WAVE * gpx
			var r: float = level - gpx * 0.3 + bob
			var a: float = 1.0
			if row > 0:
				var cyc: float = fposmod(u * W_DRIFT + FxKit.h(seed, key, 7), 1.0)
				r += gpx * (W_SPRAY * float(row) * (0.5 + 0.7 * FxKit.h(seed, key, 6)) + W_FLOAT * cyc)
				a = sin(PI * cyc)
				if FxKit.h(seed, key, 80 + tick) < 0.25:
					continue
			var q: Vector2 = hub + Vector2.from_angle(ang) * r
			if not Geometry2D.is_point_in_polygon(q, FxFamPrims.inflate(poly, 2.0)):
				continue
			out.append(FxFamPrims.text(q, glyph(p, seed, key, t), gpx, FxFamPrims.fade(c, fade * a), 0.0, 1.0,
				FxFamPrims.fade(d.color_2, fade * a), OUTLINE_PX))
