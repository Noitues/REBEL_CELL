class_name FxFamPressIn
extends RefCounted
## FX3-B family 8, press_in (ART-FX3): a control is pressed. Final option: sticker slap (FX2-B option A; keycap travel b
## and ink stamp c are gone, see docs/handoff/art_fx1/families/press_in.md). The real control moves (ctx.press:
## FxPlayer offsets and scales it by `pose`, then puts it back) and the family draws what the press throws: the
## sticker lifts a hair, slams flat (squashed through the hit-stop) and springs back; a slap outline flashes (white,
## with a dark rim under it so it shows on dark and on paper); a paper shadow falls along its right and bottom edges on
## the impact; a corner peels up as it springs back; short tape-snap ticks fly off its edges. A chip (Whisper) is the
## flash only. Events (content/config/fx/families/press_in.tres): `send_it` (Punch: hit-stop, shake), `deploy`,
## `verb` (title / menu verbs), `chip`, `continue`, `menu_chip` (Whisper: no shake, no debris).
## FX5 round 1 (#71-#76): no paper reaction to a press: no outline flash, shadow, corner peel or ticks; the control
## lifts a hair, slams flat with speed and stops hard (no spring past rest). SEND IT (#71, ctx.core = the wheel core):
## the sticker's top-right corner peels up, it lifts off its spot, flies to the core and slaps flat there with a hard
## stop; `send_it` (the helper) then hides it and dissolves it into code bits on the core (FxFamCodeBits `dissolve`,
## FX5-2's family, through its public play) and calls back when the bits are done, so the SEND IT sequence runs after.
## ctx: press (the Control), at (its centre, host px), size (its size), core (SEND IT: the wheel core), ink (overrides
## the ink: the owner; the bits' colour), label (SEND IT: the sticker's word for the dissolve, else the control's text),
## sticker_color (SEND IT: its body colour for the dissolve).
## Effect fields: `count` ticks, `size_px` a tick's length, `spread_px` how far they fly and the press's travel,
## `cone_deg` the peel (px at the corner; 0: no peel and no shadow).

const PATH := "res://content/config/fx/families/press_in.tres"
const FAMILY := "press_in"
const EVENTS: Array[StringName] = [&"send_it", &"deploy", &"verb", &"chip", &"continue", &"menu_chip"]
const VARIANTS: Array[StringName] = [&"A"]
## Shape constants (shares): the slap's lift scale and its contact squash (x, y).
const LIFT_SCALE := 1.04
const SLAP_SQUASH := Vector2(1.06, 0.88)
## SEND IT's peel: the share of the peel's part of the wind-up the corner takes to come fully up; the flap's fold line
## width (px).
const PEEL_UP := 1.0
const FOLD_PX := 2.0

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


## Plays `event` on `host`, or null when motion does not play (the control's own press shows at once).
static func play(event: StringName, ctx: Dictionary, host: Control, v: StringName = &"", own_input: bool = false) -> FxPlayer:
	return FxKit.play_plan(option(event, v), plan(event, ctx, v), ctx, host, own_input, {"frame": Callable(FxFamPressIn, &"frame"), "pose": Callable(FxFamPressIn, &"pose")})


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
		if _ctx.has("core"):
			return _fly_pose(p, b, a, su, Vector2(_ctx["core"]) - Vector2(_ctx.get("at", _ctx["core"])))
		if b < a:
			var ua: float = b / maxf(a, 0.0001)
			var wind: float = 1.0 - float(p["strike"])
			if ua < wind:
				var lu: float = FxFamPrims.out_expo(ua / maxf(wind, 0.0001))
				return {"offset": Vector2(0.0, lift_y * lu), "scale": Vector2.ONE * lerpf(1.0, LIFT_SCALE, lu)}
			var ku: float = FxFamPrims.in_cubic((ua - wind) / maxf(1.0 - wind, 0.0001))
			return {"offset": Vector2(0.0, lerpf(lift_y, hit["offset"].y, ku)),
				"scale": (Vector2.ONE * LIFT_SCALE).lerp(hit["scale"], ku)}
		var e: float = FxFamPrims.out_expo(su)  # FX5: a hard stop, no spring past rest
		return {"offset": (hit["offset"] as Vector2).lerp(Vector2.ZERO, e), "scale": (hit["scale"] as Vector2).lerp(Vector2.ONE, e)}
	return rest


## SEND IT's pose: still while its corner peels (the first 1 - strike of the wind-up), then lifted and flown to the
## core (`to_off` from its rest), accelerating into a hard stop; squashed flat through the hit-stop; back to its size
## at the core with no spring.
static func _fly_pose(p: Dictionary, b: float, a: float, su: float, to_off: Vector2) -> Dictionary:
	if b < a:
		var ua: float = b / maxf(a, 0.0001)
		var wind: float = 1.0 - float(p["strike"])
		if ua < wind:
			return {"offset": Vector2.ZERO, "scale": Vector2.ONE * lerpf(1.0, LIFT_SCALE, ua / maxf(wind, 0.0001))}
		var ku: float = FxFamPrims.in_cubic((ua - wind) / maxf(1.0 - wind, 0.0001))
		return {"offset": to_off * ku, "scale": Vector2.ONE * LIFT_SCALE}
	return {"offset": to_off, "scale": SLAP_SQUASH.lerp(Vector2.ONE, FxFamPrims.out_expo(su))}


## The primitives of plan `p` at real time `t`: SEND IT's peeled corner (ctx.core); nothing for any other press (FX5:
## speed and a hard stop are enough).
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	if not ctx.has("core"):
		return out
	for f in p.get("fx", []):
		if StringName(f["kind"]) == &"press_slap":
			_peel(out, p, f, t, ctx)
	return out


## How far SEND IT's top-right corner is folded back (0..1) at real time `t`: up through the wind-up's peel, held up
## through the flight, flat at the contact.
static func peel_u(p: Dictionary, t: float) -> float:
	var a: float = float(p["a"])
	if t >= a or a <= 0.0:
		return 0.0
	var wind: float = 1.0 - float(p["strike"])
	return FxFamPrims.out_expo(clampf(t / maxf(a * wind * PEEL_UP, 0.0001), 0.0, 1.0))


## SEND IT's peel: the top-right corner folds back along a diagonal: the corner's place shows the board (a dark
## triangle), the flap lies folded over the sticker (its paper back, a fold line); it moves with the sticker's pose.
static func _peel(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var pu: float = peel_u(p, t)
	if pu <= 0.0 or d.cone_deg <= 0.0:
		return
	var ps: Dictionary = pose(p, t, ctx)
	var size: Vector2 = ctx.get("size", Vector2(d.size_px * 4.0, d.size_px * 2.0)) * Vector2(ps["scale"])
	var at: Vector2 = Vector2(ctx.get("at", Vector2.ZERO)) + Vector2(ps["offset"])
	var corner: Vector2 = at + Vector2(size.x * 0.5, -size.y * 0.5)
	var pk: float = minf(d.cone_deg * pu, size.y * 0.9)
	var ea: Vector2 = corner + Vector2(-pk, 0.0)
	var eb: Vector2 = corner + Vector2(0.0, pk)
	out.append(FxFamPrims.poly(PackedVector2Array([corner, ea, eb]), Palette.NIGHT_STREET))
	out.append(FxFamPrims.poly(PackedVector2Array([ea, eb, corner + Vector2(-pk, pk)]), Palette.PAPER))
	out.append(FxFamPrims.line(PackedVector2Array([ea, eb]), Palette.NIGHT_STREET, FOLD_PX))


## FX5 (#71): SEND IT: the peel, flight and slap on the core (event `send_it`, ctx.core = the core), then the sticker
## (ctx.press) hidden while it dissolves into code bits on the core (FxFamCodeBits `dissolve`: at = to = the core, the
## sticker's size, word, body colour and ink), then `done`. Motion off (no player): `done` at once. Returns the press player (or null).
static func send_it(ctx: Dictionary, host: Control, done: Callable) -> FxPlayer:
	var fp: FxPlayer = play(&"send_it", ctx, host)
	if fp == null:
		done.call()
		return null
	var press: Control = ctx.get("press") as Control
	fp.finished.connect(func() -> void:
		var keep: Color = press.modulate if press != null and is_instance_valid(press) else Palette.NO_TINT
		if press != null and is_instance_valid(press):
			press.modulate = Color(keep, 0.0)
		var core: Vector2 = ctx.get("core", ctx.get("at", Vector2.ZERO))
		var word: Variant = ctx.get("label", press.get("text") if press != null and is_instance_valid(press) else "")
		var bits_ctx: Dictionary = {"seed": int(ctx.get("seed", 0)), "at": core, "to": core,
			"size": ctx.get("size", Vector2.ZERO), "label": String(word if word != null else ""),
			"sticker_color": ctx.get("sticker_color", Palette.CELL_PINK), "ink": ctx.get("ink", Palette.CELL_ACID)}
		var end := func() -> void:
			if press != null and is_instance_valid(press):
				press.modulate = keep
			done.call()
		var bits: FxPlayer = FxFamCodeBits.play(&"dissolve", bits_ctx, host) if is_instance_valid(host) else null
		if bits == null:
			end.call()
		else:
			bits.finished.connect(end))
	return fp


