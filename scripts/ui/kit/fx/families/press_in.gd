class_name FxFamPressIn
extends RefCounted
## FX2-B family 8, press_in (ART-FX2): a control is pressed (chips, deploy, raid SEND IT, continue, verbs, menu
## chips). The real control moves (ctx.press: FxFamPlayer offsets and scales it by `pose`, then puts it back) and the
## family draws what the press throws. Options, chosen by `variant` (content/config/fx/families/press_in.tres):
##   a  sticker slap: the sticker lifts a hair, slams flat (squashed through the hit-stop) and springs back; a white
##      slap outline flashes and tape-snap ticks fly off its edges.
##   b  keycap travel: the control sinks straight down its key travel, bottoms out hard (a dark gap opens above it,
##      click lines either side) and springs back up; no squash, no tilt: a machine.
##   c  ink stamp: the control pushes in evenly and leaves a rubber-stamp frame round itself that thunks down from big
##      on twos, broken where the stamp missed, with ink specks at its corners; the frame holds, then fades.
## Events: `send_it` (Punch: hit-stop, shake) and `chip` (Whisper: no shake, no debris). ctx: press (the Control),
## at (its centre, host px), size (its size), ink (overrides the ink: the owner).

const PATH := "res://content/config/fx/families/press_in.tres"
const FAMILY := "press_in"
const EVENTS: Array[StringName] = [&"send_it", &"chip"]
const VARIANTS: Array[StringName] = [&"a", &"b", &"c"]
## Shape constants (shares): the slap's lift scale and its contact squash (x, y); the stamp's drop scale, its border
## pieces and the share of each it misses; the keycap's side squeeze.
const LIFT_SCALE := 1.04
const SLAP_SQUASH := Vector2(1.06, 0.88)
const STAMP_DROP := 1.25
const STAMP_PIECES := 16
const STAMP_MISS := 0.3
const KEY_SQUEEZE := 0.985
const PRESS_SCALE := 0.93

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
		match StringName(f["kind"]):
			&"press_slap":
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
			&"press_key":
				var depth: float = d.spread_px
				if b < a:
					var ua2: float = b / maxf(a, 0.0001)
					return {"offset": Vector2(0.0, depth * ua2), "scale": Vector2(lerpf(1.0, KEY_SQUEEZE, ua2), 1.0)}
				var up: float = FxFamPrims.spring(su, 2.0, 7.0)
				return {"offset": Vector2(0.0, depth * (1.0 - up)), "scale": Vector2(lerpf(KEY_SQUEEZE, 1.0, clampf(up, 0.0, 1.0)), 1.0)}
			&"press_stamp":
				if b < a:
					return {"offset": Vector2.ZERO, "scale": Vector2.ONE * lerpf(1.0, PRESS_SCALE, FxFamPrims.out_expo(b / maxf(a, 0.0001)))}
				return {"offset": Vector2.ZERO, "scale": Vector2.ONE * lerpf(PRESS_SCALE, 1.0, FxFamPrims.out_expo(su))}
	return rest


## The primitives of plan `p` at real time `t` (what the press throws; the control itself moves by `pose`).
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		match StringName(f["kind"]):
			&"press_slap":
				_slap(out, p, f, t, ctx)
			&"press_key":
				_key(out, p, f, t, ctx)
			&"press_stamp":
				_stamp(out, p, f, t, ctx)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


static func _after(p: Dictionary, t: float) -> float:
	var a: float = float(p["a"])
	return clampf((t - a) / maxf(float(p["end"]) - a, 0.0001), 0.0, 1.0) if t >= a else -1.0


## a: the slap's outline (second ink) flashes at the contact and fades fast; `count` tape-snap ticks fly off the
## edges (the ink), out `spread_px`.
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
	if flash > 0.0:
		var box := FxFamPrims.closed(FxFamPrims.quad(at, size * SLAP_SQUASH + Vector2(6.0, 6.0) * (1.0 + fu * 4.0), 0.0))
		out.append(FxFamPrims.line(box, FxFamPrims.fade(d.color_2, flash), 3.0))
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


## b: the gap above the sinking key (the second ink, as tall as it has sunk) and `count` click lines either side at
## the bottom-out, gone by the end of the settle.
static func _key(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = ctx.get("size", Vector2(d.size_px * 4.0, d.size_px * 2.0))
	var off: Vector2 = pose(p, t, ctx)["offset"]
	if off.y > 0.5:
		out.append(FxFamPrims.rect(Rect2(at + Vector2(-size.x * 0.5, -size.y * 0.5), Vector2(size.x, off.y)), d.color_2))
	var fu: float = _after(p, t)
	if fu < 0.0 or fu >= 1.0:
		return
	var c: Color = _ink(d, ctx)
	var n: int = int(f["count"])
	for k in n:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var row: float = (float(k >> 1) - (ceilf(n * 0.5) - 1.0) * 0.5) * d.size_px * 0.9
		var x0: float = at.x + side * (size.x * 0.5 + 4.0 + d.spread_px * 0.4 * FxFamPrims.out_expo(fu))
		var y: float = at.y + off.y + row
		var len: float = d.size_px * (1.2 + 0.8 * FxKit.h(int(f["seed"]), k, 1)) * (1.0 - fu)
		out.append(FxFamPrims.line(PackedVector2Array([Vector2(x0, y), Vector2(x0 + side * len, y)]), FxFamPrims.fade(c, 1.0 - fu), 2.0, true))


## c: the stamp frame (drawn on twos): STAMP_PIECES border pieces round the control, pushed out `spread_px` x 0.2,
## thunking down from STAMP_DROP to the contact, STAMP_MISS of them missed (seeded); holds, then fades over the
## effect's fade share; `count` ink specks at its corners from the contact.
static func _stamp(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var u: float = FxFamPrims.drawn(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = ctx.get("size", Vector2(d.size_px * 4.0, d.size_px * 2.0)) + Vector2.ONE * d.spread_px * 0.4
	var c: Color = _ink(d, ctx)
	var land: float = clampf(float(p["a"]) / maxf(float(f["dur"]), 0.0001), 0.05, 0.9)
	var du: float = clampf(u / land, 0.0, 1.0)
	var sc: float = lerpf(STAMP_DROP, 1.0, du * du)
	var alpha: float = lerpf(0.35, 1.0, du) * (1.0 - clampf((u - (1.0 - d.fade_share)) / maxf(d.fade_share, 0.0001), 0.0, 1.0))
	var box: PackedVector2Array = FxFamPrims.closed(FxFamPrims.quad(at, size * sc, (FxKit.h(seed, 1) - 0.5) * 0.06))
	for k in STAMP_PIECES:
		if FxKit.h(seed, k, 2) < STAMP_MISS:
			continue
		var seg: PackedVector2Array = FxFamPrims.sub(box, float(k) / STAMP_PIECES, float(k + 1) / STAMP_PIECES - 0.008)
		out.append(FxFamPrims.line(seg, FxFamPrims.fade(c, alpha), d.size_px * (0.7 + 0.5 * FxKit.h(seed, k, 3))))
	if du >= 1.0:
		var fu: float = _after(p, t)
		for k in int(f["count"]):
			var corner: Vector2 = box[k % 4]
			var ang: float = FxKit.h(seed, k, 4) * TAU
			var dist: float = d.spread_px * 0.5 * FxFamPrims.out_expo(fu) * (0.3 + FxKit.h(seed, k, 5))
			out.append(FxFamPrims.circle(corner + Vector2.from_angle(ang) * dist, 1.0 + FxKit.h(seed, k, 6) * 1.8, FxFamPrims.fade(c, alpha), true))
