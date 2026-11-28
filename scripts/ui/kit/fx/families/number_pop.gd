class_name FxFamNumberPop
extends RefCounted
## FX2-B family 7, number_pop (ART-FX2): a number changes (damage numbers, HP dip, credits count, charge tick, HUD
## tags, heat rail). The number is final at once; the motion replays the change and never hides it. Options, chosen
## by `variant` (content/config/fx/families/number_pop.tres):
##   a  ink stamp thunk: the new number drops from big onto the old one, a hard contact (the tier's hit-stop), ink
##      specks thrown, a faint second impression beside it, a spring settle; the change stamps on small beside.
##   b  grease-pen rewrite: the old number is struck through with a pen line, the new one is written above it a
##      character at a time and the change is tallied and ringed, all laid on twos, held.
##   c  flip counter: the number sits in a dark slot and its digits roll over on a spring (right to left, as an
##      odometer), the change pops out beside it as a die-cut tag.
## Events: `damage` (a hit's number on its wedge: the damage ink, a small shake) and `counter` (a HUD count: neutral).
## ctx: at (the number's centre), from_text, to_text, delta ("-3"), ink (overrides the ink: the owner), cover (a
## colour behind the number: hides the label under it in a lab; a real view hides its own label instead).

const PATH := "res://content/config/fx/families/number_pop.tres"
const FAMILY := "number_pop"
const EVENTS: Array[StringName] = [&"damage", &"counter"]
const VARIANTS: Array[StringName] = [&"a", &"b", &"c"]
## Shape constants (geometry, shares of the number's size): a mono glyph's width, the stamp's drop scale and its
## contact squash, where the change sits beside the number, the slot's margin, the pen's write-above lift; the
## pen's timeline (strike, write, tally: shares of its life) and the counter's per-digit stagger.
const GLYPH_W := 0.6
const DROP_SCALE := 1.9
const SQUASH := 0.12
const DELTA_AT := Vector2(0.85, -0.55)
const DELTA_SCALE := 0.55
const SLOT_PAD := Vector2(0.35, 0.22)
const WRITE_LIFT := 1.0
const PEN_STRIKE := 0.3
const PEN_WRITE := 0.45
const ROLL_STAGGER := 0.18
## How far a rolling digit travels (share of the number's size): it stays near its slot.
const ROLL_LIFT := 0.6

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


## Plays `event` on `host`, or null when motion does not play (the caller shows the new number at once).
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
		match StringName(f["kind"]):
			&"num_stamp":
				_stamp(out, p, f, t, ctx)
			&"num_pen":
				_pen(out, p, f, t, ctx)
			&"num_flip":
				_flip(out, p, f, t, ctx)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


static func _cover(out: Array[Dictionary], d: FxEffectData, ctx: Dictionary, at: Vector2) -> void:
	if ctx.has("cover"):
		var w: float = maxf(String(ctx.get("from_text", "")).length(), String(ctx.get("to_text", "")).length()) * d.size_px * GLYPH_W
		out.append(FxFamPrims.rect(Rect2(at - Vector2(w * 0.5 + 4.0, d.size_px * 0.62), Vector2(w + 8.0, d.size_px * 1.24)), ctx["cover"]))


## a: ink stamp thunk (the body clock: it holds through the hit-stop). The old number until the contact; the new one
## falls from DROP_SCALE, darkening, lands squashed and springs to rest; a faint second impression; `count` ink
## specks thrown from the contact on real time; the change stamps on small beside it.
static func _stamp(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var px: int = int(d.size_px)
	var a: float = float(p["a"])
	var b: float = FxKit.body_t(p, t)
	var rot: float = (FxKit.h(seed, 1) - 0.5) * 2.0 * deg_to_rad(d.cone_deg)
	var to_s: String = ctx.get("to_text", "")
	var delta: String = ctx.get("delta", "")
	var dat: Vector2 = at + Vector2(DELTA_AT.x * maxf(1.0, to_s.length()) * GLYPH_W, DELTA_AT.y) * d.size_px
	_cover(out, d, ctx, at)
	if b < a:
		var ua: float = b / maxf(a, 0.0001)
		out.append(FxFamPrims.text(at, ctx.get("from_text", ""), px, Palette.TEXT_HI, 0.0, 1.0, d.color_2, 4))
		var sc: float = lerpf(DROP_SCALE, 1.0, ua * ua)
		out.append(FxFamPrims.text(at + Vector2(0.0, -d.spread_px * (1.0 - ua)), to_s, px, FxFamPrims.fade(c, 0.3 + 0.7 * ua), rot * 2.0, sc, FxFamPrims.fade(d.color_2, ua), 4))
		return
	var rest: float = float(p["i"]) + float(p["s"])
	var su: float = clampf((b - a) / maxf(rest, 0.0001), 0.0, 1.0)
	var sc2: float = lerpf(1.0 + SQUASH, 1.0, FxFamPrims.back_out(su, 3.0))
	out.append(FxFamPrims.text(at + Vector2(2.5, 1.5), to_s, px, FxFamPrims.fade(c, 0.3 * (1.0 - su * 0.5)), rot + 0.05, 1.02))
	out.append(FxFamPrims.text(at, to_s, px, c, rot, sc2, d.color_2, 4))
	if delta != "":
		var dsc: float = lerpf(1.0 + SQUASH * 2.0, 1.0, FxFamPrims.back_out(su, 3.0)) * DELTA_SCALE
		out.append(FxFamPrims.text(dat + Vector2(0.0, -d.spread_px * 0.3 * su), delta, px, c, -rot, dsc, d.color_2, 3))
	var fu: float = clampf((t - a) / maxf(float(p["end"]) - a, 0.0001), 0.0, 1.0)
	for k in int(f["count"]):
		var ang: float = FxKit.h(seed, k, 2) * TAU
		var dist: float = d.size_px * 0.45 + d.spread_px * FxFamPrims.out_expo(fu) * (0.4 + FxKit.h(seed, k, 3))
		out.append(FxFamPrims.circle(at + Vector2.from_angle(ang) * dist, 1.8 + FxKit.h(seed, k, 4) * 2.4, FxFamPrims.fade(c, 1.0 - fu * fu), true))


## b: grease-pen rewrite (drawn on twos). The old number struck through (the first PEN_STRIKE of the life), the new
## one written above it a character at a time (PEN_WRITE), the change tallied beside and ringed with a quick loop.
static func _pen(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var u: float = FxFamPrims.drawn(p, f, t)
	if u < 0.0:
		return
	u = minf(u, 1.0)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var px: int = int(d.size_px)
	var from_s: String = ctx.get("from_text", "")
	var to_s: String = ctx.get("to_text", "")
	var delta: String = ctx.get("delta", "")
	_cover(out, d, ctx, at)
	out.append(FxFamPrims.text(at, from_s, px, FxFamPrims.fade(Palette.TEXT_HI, 1.0 - 0.45 * minf(1.0, u / PEN_STRIKE)), 0.0, 1.0, d.color_2, 4))
	var w: float = maxf(1.0, from_s.length()) * d.size_px * GLYPH_W
	var strike := PackedVector2Array([at + Vector2(-w * 0.5 - 5.0, 3.0), at + Vector2(w * 0.5 + 5.0, -4.0)])
	var su: float = minf(1.0, u / PEN_STRIKE)
	out.append(FxFamPrims.line(FxFamPrims.partial(FxFamPrims.wobble(strike, seed, 1.2), su), c, maxf(2.0, d.size_px * 0.13)))
	var top: Vector2 = at + Vector2(0.0, -d.size_px * WRITE_LIFT)
	var n: int = to_s.length()
	var cw: float = d.size_px * GLYPH_W * 0.9
	for k in n:
		var k0: float = PEN_STRIKE + PEN_WRITE * float(k) / maxf(1.0, n)
		if u < k0:
			break
		var cx: Vector2 = top + Vector2((float(k) - (n - 1) * 0.5) * cw, (FxKit.h(seed, k, 5) - 0.5) * 3.0)
		out.append(FxFamPrims.text(cx, to_s[k], int(px * 0.9), c, (FxKit.h(seed, k, 6) - 0.5) * 0.25, 1.0, d.color_2, 3))
	var tu: float = clampf((u - PEN_STRIKE - PEN_WRITE) / (1.0 - PEN_STRIKE - PEN_WRITE), 0.0, 1.0)
	if delta != "" and tu > 0.0:
		var dat: Vector2 = top + Vector2(DELTA_AT.x * maxf(1.0, n) * GLYPH_W, 0.1) * d.size_px
		out.append(FxFamPrims.text(dat, delta, int(px * DELTA_SCALE), c, -0.08, 1.0, d.color_2, 2))
		var loop: PackedVector2Array = FxFamPrims.wobble(FxFamPrims.arc(dat, d.size_px * 0.42, FxKit.h(seed, 9) * TAU, TAU * 1.12), seed + 3, 1.5)
		out.append(FxFamPrims.line(FxFamPrims.partial(loop, tu), c, maxf(1.5, d.size_px * 0.07)))


## c: flip counter (smooth: a physical toy on a spring). A dark slot round the number; each digit that changes rolls
## up out and the new one up in from below on a spring, the rightmost first (ROLL_STAGGER); the change pops out
## beside it as a die-cut tag (back-out), tilted, and holds.
static func _flip(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var u: float = FxFamPrims.smooth(p, f, t)
	if u < 0.0:
		return
	u = minf(u, 1.0)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var px: int = int(d.size_px)
	var from_s: String = ctx.get("from_text", "")
	var to_s: String = ctx.get("to_text", "")
	var delta: String = ctx.get("delta", "")
	var n: int = maxi(from_s.length(), to_s.length())
	var cw: float = d.size_px * GLYPH_W
	from_s = from_s.lpad(n)
	to_s = to_s.lpad(n)
	var slot := Vector2(n * cw, d.size_px) + Vector2(SLOT_PAD.x, SLOT_PAD.y) * d.size_px * 2.0
	out.append(FxFamPrims.rect(Rect2(at - slot * 0.5, slot), d.color_2))
	out.append(FxFamPrims.line(FxFamPrims.closed(FxFamPrims.quad(at, slot, 0.0)), FxFamPrims.fade(c, 0.6), 1.5))
	var span: float = 1.0 - ROLL_STAGGER * maxf(0.0, n - 1)
	for k in n:
		var cx: Vector2 = at + Vector2((float(k) - (n - 1) * 0.5) * cw, 0.0)
		if from_s[k] == to_s[k]:
			out.append(FxFamPrims.text(cx, to_s[k], px, Palette.TEXT_HI))
			continue
		var ku: float = clampf((u - ROLL_STAGGER * float(n - 1 - k)) / maxf(span, 0.1), 0.0, 1.0)
		var e: float = FxFamPrims.spring(ku, 1.5, 7.0)
		var lift: float = d.size_px * ROLL_LIFT
		out.append(FxFamPrims.text(cx + Vector2(0.0, -lift * e), from_s[k], px, FxFamPrims.fade(Palette.TEXT_HI, 1.0 - clampf(e * 2.5, 0.0, 1.0)), 0.0, 1.0 - 0.3 * clampf(e, 0.0, 1.0)))
		out.append(FxFamPrims.text(cx + Vector2(0.0, lift * (1.0 - e)), to_s[k], px, FxFamPrims.fade(c, clampf(e * 2.0 - 0.4, 0.0, 1.0)), 0.0, lerpf(0.7, 1.0, clampf(e, 0.0, 1.0))))
	if delta != "":
		var tu: float = clampf(u / 0.45, 0.0, 1.0)
		var tag := Vector2(delta.length() * cw * DELTA_SCALE + 10.0, d.size_px * DELTA_SCALE + 8.0)
		var tat: Vector2 = at + Vector2(slot.x * 0.5 + tag.x * 0.5 + d.spread_px * 0.2 * tu, -slot.y * 0.45)
		var sc: float = FxFamPrims.back_out(tu, 2.6)
		var rot: float = (FxKit.h(seed, 2) - 0.5) * 2.0 * deg_to_rad(d.cone_deg)
		if sc > 0.01:
			out.append(FxFamPrims.poly(FxFamPrims.quad(tat, tag * sc + Vector2(4, 4), rot), Palette.PAPER))
			out.append(FxFamPrims.poly(FxFamPrims.quad(tat, tag * sc, rot), c))
			out.append(FxFamPrims.text(tat, delta, int(px * DELTA_SCALE), Palette.INK, rot, sc))
