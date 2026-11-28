class_name FxFamPressIn
extends RefCounted
## FX3-B family 8, press_in (ART-FX3): a control is pressed. Final option: sticker slap (FX2-B option A; keycap travel b
## and ink stamp c are gone, see docs/handoff/art_fx1/families/press_in.md). The real control moves (ctx.press:
## FxFamPlayer offsets and scales it by `pose`, then puts it back) and the family draws what the press throws: the
## sticker lifts a hair, slams flat (squashed through the hit-stop) and springs back; a slap outline flashes (white,
## with a dark rim under it so it shows on dark and on paper); a paper shadow falls along its right and bottom edges on
## the impact; a corner peels up as it springs back; short tape-snap ticks fly off its edges. A chip (Whisper) is the
## flash only. Events (content/config/fx/families/press_in.tres): `send_it` (Punch: hit-stop, shake), `deploy`,
## `verb` (title / menu verbs), `chip`, `continue`, `menu_chip` (Whisper: no shake, no debris).
## ctx: press (the Control), at (its centre, host px), size (its size), ink (overrides the ink: the owner).
## Effect fields: `count` ticks, `size_px` a tick's length, `spread_px` how far they fly and the press's travel,
## `cone_deg` the peel (px at the corner; 0: no peel and no shadow).

const PATH := "res://content/config/fx/families/press_in.tres"
const FAMILY := "press_in"
const EVENTS: Array[StringName] = [&"send_it", &"deploy", &"verb", &"chip", &"continue", &"menu_chip"]
const VARIANTS: Array[StringName] = [&"a"]
## Shape constants (shares): the slap's lift scale and its contact squash (x, y); the outline's widths (px: dark rim,
## white line), the paper shadow's share of the peel size and its alpha.
const LIFT_SCALE := 1.04
const SLAP_SQUASH := Vector2(1.06, 0.88)
const RIM_PX := 6.0
const LINE_PX := 3.0
const SHADOW_SHARE := 0.45
const SHADOW_ALPHA := 0.4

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


## Plays `event` on `host`, or null when motion does not play (the control's own press shows at once).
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
	fp.start(p, ctx, func(pp: Dictionary, tt: float, cc: Dictionary) -> Array: return frame(pp, tt, cc),
		func(pp: Dictionary, tt: float, cc: Dictionary) -> Dictionary: return pose(pp, tt, cc))
	return fp


## Where the pressed control sits at real time `t`: {offset (px), scale}. Rest ({0, 1}) outside the plan.
static func pose(p: Dictionary, t: float, _ctx: Dictionary) -> Dictionary:
	var rest: Dictionary = {"offset": Vector2.ZERO, "scale": Vector2.ONE}
	if p.is_empty() or t <= 0.0 or t >= float(p["total"]):
		return rest
	var a: float = float(p["a"])
	var b: float = FxKit.body_t(p, t)
	var su: float = clampf((b - a) / maxf(float(p["i"]) + float(p["s"]), 0.0001), 0.0, 1.0)
	for f in p.get("fx", []):
		var d: FxEffectData = FxFamPrims.data(f)
		if StringName(f["kind"]) != &"press_slap":
			continue
		var lift_y: float = -d.spread_px * 0.25
		var hit := {"offset": Vector2(0.0, d.spread_px * 0.15), "scale": SLAP_SQUASH}
		if b < a:
			var ua: float = b / maxf(a, 0.0001)
			var wind: float = 1.0 - float(p["strike"])
			if ua < wind:
				var lu: float = FxFamPrims.out_expo(ua / maxf(wind, 0.0001))
				return {"offset": Vector2(0.0, lift_y * lu), "scale": Vector2.ONE * lerpf(1.0, LIFT_SCALE, lu)}
			var ku: float = FxFamPrims.in_cubic((ua - wind) / maxf(1.0 - wind, 0.0001))
			return {"offset": Vector2(0.0, lerpf(lift_y, hit["offset"].y, ku)),
				"scale": (Vector2.ONE * LIFT_SCALE).lerp(hit["scale"], ku)}
		var e: float = FxFamPrims.back_out(su, 2.4)
		return {"offset": (hit["offset"] as Vector2).lerp(Vector2.ZERO, e), "scale": (hit["scale"] as Vector2).lerp(Vector2.ONE, e)}
	return rest


## The primitives of plan `p` at real time `t` (what the press throws; the control itself moves by `pose`).
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		if StringName(f["kind"]) == &"press_slap":
			_slap(out, p, f, t, ctx)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


static func _after(p: Dictionary, t: float) -> float:
	var a: float = float(p["a"])
	return clampf((t - a) / maxf(float(p["end"]) - a, 0.0001), 0.0, 1.0) if t >= a else -1.0


## The slap's outline (a dark rim, the second ink on top) flashes at the contact and fades fast; the paper shadow
## along the right and bottom edges on the impact; a corner peels up (a folded triangle) on the spring-back; `count`
## short tape-snap ticks fly off the edges (the ink), out `spread_px`.
static func _slap(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var fu: float = _after(p, t)
	if fu < 0.0:
		return
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = ctx.get("size", Vector2(d.size_px * 4.0, d.size_px * 2.0))
	var c: Color = _ink(d, ctx)
	var flash: float = 1.0 - clampf(fu * 3.0, 0.0, 1.0)
	var box_size: Vector2 = size * SLAP_SQUASH
	if flash > 0.0:
		var box := FxFamPrims.closed(FxFamPrims.quad(at, box_size + Vector2(6.0, 6.0) * (1.0 + fu * 4.0), 0.0))
		out.append(FxFamPrims.line(box, FxFamPrims.fade(Palette.NIGHT_STREET, flash * 0.85), RIM_PX))
		out.append(FxFamPrims.line(box, FxFamPrims.fade(d.color_2, flash), LINE_PX))
	var peel: float = d.cone_deg
	if peel > 0.0:
		var rest: float = float(p["i"]) + float(p["s"])
		var su: float = clampf((t - float(p["a"]) - float(p["h"])) / maxf(rest, 0.0001), 0.0, 1.0)
		var sh: float = (1.0 - su) * SHADOW_ALPHA
		var sw: float = peel * SHADOW_SHARE
		if sh > 0.0:
			out.append(FxFamPrims.rect(Rect2(at + Vector2(box_size.x * 0.5, -box_size.y * 0.5 + sw), Vector2(sw, box_size.y)), Color(Palette.PENCIL_SHADOW, sh)))
			out.append(FxFamPrims.rect(Rect2(at + Vector2(-box_size.x * 0.5 + sw, box_size.y * 0.5), Vector2(box_size.x, sw)), Color(Palette.PENCIL_SHADOW, sh)))
		var lift: float = sin(PI * su)
		if lift > 0.02:
			var corner: Vector2 = at + box_size * 0.5
			var pk: float = peel * lift
			var tri := PackedVector2Array([corner, corner + Vector2(-pk, 0.0), corner + Vector2(0.0, -pk)])
			out.append(FxFamPrims.poly(tri, Palette.PAPER))
			out.append(FxFamPrims.line(PackedVector2Array([corner + Vector2(-pk, 0.0), corner + Vector2(0.0, -pk)]), Palette.NIGHT_STREET, 2.0))
	for k in int(f["count"]):
		var side: int = k % 4
		var s: float = FxKit.h(seed, k, 1) - 0.5
		var o: Vector2
		var n: Vector2
		match side:
			0:
				o = Vector2(s * size.x, -size.y * 0.5)
				n = Vector2.UP
			1:
				o = Vector2(s * size.x, size.y * 0.5)
				n = Vector2.DOWN
			2:
				o = Vector2(-size.x * 0.5, s * size.y)
				n = Vector2.LEFT
			_:
				o = Vector2(size.x * 0.5, s * size.y)
				n = Vector2.RIGHT
		n = n.rotated((FxKit.h(seed, k, 2) - 0.5) * 0.9)
		var go: float = d.spread_px * FxFamPrims.out_expo(fu) * (0.5 + FxKit.h(seed, k, 3))
		var p0: Vector2 = at + o + n * go
		var len: float = d.size_px * (1.0 - fu)
		if len > 0.5:
			out.append(FxFamPrims.line(PackedVector2Array([p0, p0 + n * len]), FxFamPrims.fade(c, 1.0 - fu), 2.5, true))
