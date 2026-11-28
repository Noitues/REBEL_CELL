class_name FxFamCodeBits
extends RefCounted
## FX3-B family 6, code_bits (ART-FX3): a program manifests as 0 / 1 bits. Final option: decompile and sink (FX2-B
## option A; scan-to-rows b and burst-hang-rush c are gone, see docs/handoff/art_fx1/families/code_bits.md).
## Designer 2026-11-28 (card play): the played sticker is carried to the target wedge (or the hub when untargeted),
## slapped down ON it, and dissolves there into its bits (never from the hand): a grid of cells in the sticker's own
## colours, with its die-cut edge, pops over it, each cell flips to a flickering 0 / 1 glyph (all one size) and sinks
## on a short bowed path into the target, front first, winking out as it lands; the target's outline pulses once as
## the program compiles. In a card play the sticker holds on the target through the whole play (its body) and the
## bits run inside the overlap tail (psa1_overlap, 135 ms) that follows it.
## Events (content/config/fx/families/code_bits.tres): `card_play` (sticker slap, then the bits), `gain_ram`,
## `take_us` (acid fills the taken wedge), `reward_bits`, `room_bits` (a room's sticker dissolves), `credits_flight`
## (bits stream up to the credits). ctx: from (the card), at (where the sticker lands / the bits start: a card's
## target), to (where the program acts / the bits end), poly (the target wedge: the bits land inside it; none: round
## `to`), size (the sticker, else a block of `size_px`), paint (the real sticker, FxFightCtx.of_card), ink (the
## bits' colour: the sticker's own or the owner's).

const PATH := "res://content/config/fx/families/code_bits.tres"
const FAMILY := "code_bits"
const EVENTS: Array[StringName] = [&"card_play", &"gain_ram", &"take_us", &"reward_bits", &"room_bits", &"credits_flight"]
const VARIANTS: Array[StringName] = [&"a"]
## Shape constants (shares of the bits' life): pop-on window, leave window, flight, the outline pulse's start. A
## gain's source block (shares of size_px). The glyph's share of its cell, the die-cut edge round a cell (px).
const A_ON := 0.15
const A_LEAVE := 0.3
const A_FLIGHT := 0.55
const A_PULSE := 0.7
const GAIN_BLOCK := Vector2(3.0, 2.0)
const GLYPH_SHARE := 0.9
const DIE_PX := 2.0
## The dark rim round a flying glyph (px): it reads on our acid wedges too.
const OUTLINE_PX := 4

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
		if kind == &"bits_sink":
			_sink(out, p, f, t, u, ctx)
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
	return maxi(8, int(minf(d.size_px, minf(cell.x, cell.y) * GLYPH_SHARE)))


## Decompile and sink.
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
			var box := Rect2(p0 - cell * 0.5 + Vector2(gap, gap) * 0.5, cell - Vector2(gap, gap))
			out.append(FxFamPrims.rect(box.grow(DIE_PX), Palette.WHITE_HOT))
			out.append(FxFamPrims.rect(box, c, 0.0, true))
			out.append(FxFamPrims.text(p0, g, gpx, d.color_2))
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
		out.append(FxFamPrims.text(pos, g, gpx, c, 0.0, 1.0, d.color_2, OUTLINE_PX, true))
	if u > A_PULSE:
		var pu: float = (u - A_PULSE) / (1.0 - A_PULSE)
		var poly: PackedVector2Array = ctx.get("poly", PackedVector2Array())
		var ring: PackedVector2Array = FxFamPrims.closed(FxFamPrims.inflate(poly, 2.0 + 4.0 * pu)) if poly.size() >= 3 \
			else FxFamPrims.arc(to, d.spread_px * (0.6 + 0.3 * pu), 0.0, TAU)
		out.append(FxFamPrims.line(ring, FxFamPrims.fade(c, 1.0 - pu), 3.0))
