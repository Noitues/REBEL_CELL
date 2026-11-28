class_name FxFamCodeBits
extends RefCounted
## FX2-B family 6, code_bits (ART-FX2): a program manifests as 0 / 1 bits (card play, RAM / status gains, reward
## bits, room sticker bits, credits flight). Builds on the FX1b card play: the sticker is the code. Designer
## 2026-11-28: the played sticker is carried to the target wedge (or the hub when untargeted) and slapped down ON it,
## then dissolves into its bits there (never from the hand). Options, chosen by `variant`
## (content/config/fx/families/code_bits.tres):
##   a  decompile and sink: a grid of cells pops over the slapped sticker, each flips to a flickering 0 / 1 glyph and
##      sinks on a short bowed path into the target, front first, winking out as it lands; the target's outline
##      pulses once as the program compiles.
##   b  scan to rows: a bright scan bar runs down the sticker and turns it, row by row, into strings of code that run
##      off at an even speed into the target, trailing ghost copies (a data transfer, not a spray).
##   c  burst, hang, rush: the sticker pops into glyphs that spring out round it, hang flickering for a beat, then
##      rush in (accelerating) to the target and land as tiny bright stamps.
## Events: `card_play` (the sticker slap, FxDrawKit's, from the card to the target, then the bits) and `gain_ram`
## (no sticker: bits rise off where the gain happened and stream to the RAM hub). ctx: from (the card), at (where the
## sticker lands: the target), to (where the program acts), poly (the target wedge: the bits land inside it; none:
## round `to`), size (the sticker), paint (the real sticker, FxFightCtx.of_card), ink (overrides the bits' ink).

const PATH := "res://content/config/fx/families/code_bits.tres"
const FAMILY := "code_bits"
const EVENTS: Array[StringName] = [&"card_play", &"gain_ram"]
const VARIANTS: Array[StringName] = [&"a", &"b", &"c"]
## Shape constants (shares of the bits' life): a: pop-on window, leave window, flight, the outline pulse's start;
## b: the scan's share, each row's flight, its ghosts and their spacing (share of the flight); c: pop, burst, hang,
## rush (the rest lands). A gain's source block (shares of size_px).
const A_ON := 0.12
const A_LEAVE := 0.3
const A_FLIGHT := 0.5
const A_PULSE := 0.72
const B_SCAN := 0.4
const B_FLIGHT := 0.5
const B_GHOSTS := 3
const B_GHOST_GAP := 0.07
const C_POP := 0.12
const C_BURST := 0.32
const C_HANG := 0.5
const C_RUSH := 0.88
const GAIN_BLOCK := Vector2(3.0, 2.0)
## The smallest row of code that still reads (px).
const ROW_MIN_PX := 14
## The dark rim round a flying glyph (px): it reads on our acid wedges too.
const OUTLINE_PX := 4

static var _data: FxFamilyData = null


static func data() -> FxFamilyData:
	if _data == null:
		_data = load(PATH) as FxFamilyData
	return _data


static func use_data(d: FxFamilyData) -> void:
	_data = d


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


## Plays `event` on `host`, or null when motion does not play (the caller shows the end state).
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
		match kind:
			&"bits_sink":
				_sink(out, p, f, t, u, ctx)
			&"bits_rows":
				_rows(out, p, f, t, u, ctx)
			&"bits_rush":
				_rush(out, p, f, t, u, ctx)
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


## a: decompile and sink.
static func _sink(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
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
	var gap: float = maxf(1.0, cell.x * 0.12)
	for k in mini(count, cols * rows):
		var cc: Array = FxDrawKit.code_cell(seed, k, cols, rows, at, size, to)
		var p0: Vector2 = cc[0]
		var on: float = float(cc[1]) * A_ON / FxDrawKit.CODE_ON
		var leave: float = A_ON + float(cc[2]) / (FxDrawKit.CODE_ON + FxDrawKit.CODE_LEAVE) * A_LEAVE
		if u < on:
			continue
		var g: String = glyph(p, seed, k, t)
		var gpx: int = maxi(6, int(minf(cell.x, cell.y) * 0.8))
		if u < leave:
			out.append(FxFamPrims.rect(Rect2(p0 - cell * 0.5 + Vector2(gap, gap) * 0.5, cell - Vector2(gap, gap)), FxFamPrims.fade(d.color_2, 0.92), 0.0, true))
			out.append(FxFamPrims.text(p0, g, gpx, c))
			continue
		var fu: float = (u - leave) / A_FLIGHT
		if fu > 1.0:
			continue
		var dst: Vector2 = dest(seed, k, d, ctx)
		var eu: float = fu * fu * (3.0 - 2.0 * fu)
		var perp: Vector2 = (dst - p0).orthogonal().normalized() if dst.distance_to(p0) > 1.0 else Vector2.RIGHT
		var ctrl: Vector2 = (p0 + dst) * 0.5 + perp * (FxKit.h(seed, k, 3) - 0.5) * d.spread_px * 0.6
		var pos: Vector2 = p0.lerp(ctrl, eu).lerp(ctrl.lerp(dst, eu), eu)
		if fu > 0.85:
			var wink: float = (fu - 0.85) / 0.15
			out.append(FxFamPrims.circle(dst, d.size_px * 0.35 * (1.0 - wink), FxFamPrims.fade(Palette.WHITE_HOT, 1.0 - wink), true))
			continue
		out.append(FxFamPrims.text(pos, g, maxi(6, int(d.size_px * (1.0 - 0.4 * eu))), c, 0.0, 1.0, d.color_2, OUTLINE_PX, true))
	if u > A_PULSE:
		var pu: float = (u - A_PULSE) / (1.0 - A_PULSE)
		var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
		var ring: PackedVector2Array = FxFamPrims.closed(FxFamPrims.inflate(poly, 2.0 + 4.0 * pu)) if poly.size() >= 3 \
			else FxFamPrims.arc(to, d.spread_px * (0.6 + 0.3 * pu), 0.0, TAU)
		out.append(FxFamPrims.line(ring, FxFamPrims.fade(c, 1.0 - pu), 3.0))


## b: scan to rows.
static func _rows(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var size: Vector2 = size_of(d, ctx)
	var rows: int = maxi(1, int(f["count"]))
	var rh: float = size.y / rows
	var top: float = at.y - size.y * 0.5
	var su: float = clampf(u / B_SCAN, 0.0, 1.0)
	var gpx: int = maxi(ROW_MIN_PX, int(rh * 0.9))
	var cols: int = maxi(3, int(size.x / (gpx * 0.62)))
	if su < 1.0:
		var y: float = top + size.y * su
		out.append(FxFamPrims.line(PackedVector2Array([Vector2(at.x - size.x * 0.6, y), Vector2(at.x + size.x * 0.6, y)]), Palette.WHITE_HOT, 3.0))
		out.append(FxFamPrims.line(PackedVector2Array([Vector2(at.x - size.x * 0.6, y - 3.0), Vector2(at.x + size.x * 0.6, y - 3.0)]), FxFamPrims.fade(c, 0.6), 4.0))
	for r in rows:
		var r0: float = B_SCAN * (float(r) + 1.0) / rows
		if u < r0:
			continue
		var s: String = ""
		for k in cols:
			s += glyph(p, seed, r * 31 + k, t) if k == (r % cols) else ("1" if FxKit.h(seed, r, k) > 0.5 else "0")
		var p0: Vector2 = Vector2(at.x, top + rh * (float(r) + 0.5))
		var fu: float = clampf((u - r0) / B_FLIGHT, 0.0, 1.0)
		if fu <= 0.0:
			out.append(FxFamPrims.rect(Rect2(Vector2(at.x - size.x * 0.5, top + rh * r), Vector2(size.x, rh)), d.color_2, 0.0, false))
			out.append(FxFamPrims.text(p0, s, gpx, c, 0.0, 1.0, Palette.CLEAR, 0, true))
			continue
		if fu >= 1.0:
			continue
		var dst: Vector2 = dest(seed, r, d, ctx)
		for g in range(B_GHOSTS, -1, -1):
			var gu: float = fu - B_GHOST_GAP * g
			if gu < 0.0:
				continue
			var pos: Vector2 = p0.lerp(dst, gu)
			var a: float = (1.0 if g == 0 else 0.45 / g) * (1.0 - smoothstep(0.85, 1.0, fu))
			out.append(FxFamPrims.text(pos, s, gpx, FxFamPrims.fade(Palette.WHITE_HOT if g == 0 else c, a), 0.0, lerpf(1.0, 0.45, gu),
				FxFamPrims.fade(Palette.NIGHT_STREET, a), 3 if g == 0 else 0, g == 0))


## c: burst, hang, rush.
static func _rush(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, u: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var size: Vector2 = size_of(d, ctx)
	var count: int = int(f["count"])
	if u < C_POP:
		var pu: float = u / C_POP
		out.append(FxFamPrims.circle(at, maxf(size.x, size.y) * 0.5 * (0.6 + 0.6 * pu), FxFamPrims.fade(Palette.WHITE_HOT, 0.85 * (1.0 - pu))))
	for k in count:
		var cell: Vector2 = at + Vector2(FxKit.h(seed, k, 1) - 0.5, FxKit.h(seed, k, 2) - 0.5) * size * 0.8
		var dir: Vector2 = (cell - at).normalized() if cell.distance_to(at) > 1.0 else Vector2.from_angle(FxKit.h(seed, k, 3) * TAU)
		var out_at: Vector2 = at + dir * d.spread_px * (0.55 + 0.45 * FxKit.h(seed, k, 4))
		var dst: Vector2 = dest(seed, k, d, ctx)
		var g: String = glyph(p, seed, k, t)
		var px: int = int(d.size_px)
		if u < C_HANG:
			var bu: float = FxFamPrims.back_out(clampf(u / C_BURST, 0.0, 1.0), 2.2)
			var pulse: float = 1.0 + 0.15 * sin(clampf((u - C_BURST) / (C_HANG - C_BURST), 0.0, 1.0) * TAU * 2.0)
			out.append(FxFamPrims.text(cell.lerp(out_at, bu), g, px, c, 0.0, pulse, d.color_2, OUTLINE_PX, true))
		elif u < C_RUSH:
			var ru: float = FxFamPrims.in_cubic((u - C_HANG) / (C_RUSH - C_HANG))
			var pos: Vector2 = out_at.lerp(dst, ru)
			var tail: Vector2 = out_at.lerp(dst, maxf(0.0, ru - 0.25))
			out.append(FxFamPrims.line(PackedVector2Array([tail, pos]), FxFamPrims.fade(c, 0.5), 2.0))
			out.append(FxFamPrims.text(pos, g, maxi(6, int(px * (1.0 - 0.35 * ru))), Palette.WHITE_HOT if ru > 0.6 else c, 0.0, 1.0, d.color_2, OUTLINE_PX, true))
		else:
			var lu: float = (u - C_RUSH) / (1.0 - C_RUSH)
			var s: float = d.size_px * 0.5 * (1.0 - lu * 0.5)
			out.append(FxFamPrims.rect(Rect2(dst - Vector2(s, s) * 0.5, Vector2(s, s)), FxFamPrims.fade(c, 1.0 - lu), 0.785, true))
