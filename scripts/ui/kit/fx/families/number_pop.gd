class_name FxFamNumberPop
extends RefCounted
## FX3-B family 7, number_pop (ART-FX3): a number changes. The number is final at once; the motion replays the change
## and never hides it. Final option: ink stamp thunk (FX2-B option A; grease-pen rewrite b and flip counter c are gone,
## see docs/handoff/art_fx1/families/number_pop.md): the new number drops from big onto the old one (the old one stays
## under it, then lingers as a faint ghost that fades), lands as a hard contact with uneven ink (a pooled edge, dry
## specks), a faint second impression beside it and a spring settle; ink specks fly; the change ("-3") stamps on
## beside it, big. The new number reads from the first frame and is final by NUMBER_READ_MS; the whole is
## <= 300 ms. Events (content/config/fx/families/number_pop.tres): `damage` (a wedge's hit number), `hp_dip` (a health
## change), `credits_count`, `charge_tick` (Whisper: no specks), `hud_tag` (a turn number stamps over, back-out),
## `heat_rail`, `raid_hit` (a raid hit's number), `counter` (a HUD count).
## ctx: at (the number's centre), from_text, to_text, delta ("-3"), ink (overrides the ink: the owner, or hot pink at
## 1 left), cover (a colour behind the number: hides the label under it in a lab; a real view hides its own label
## instead).

const PATH := "res://content/config/fx/families/number_pop.tres"
const FAMILY := "number_pop"
const EVENTS: Array[StringName] = [&"damage", &"hp_dip", &"credits_count", &"charge_tick", &"hud_tag", &"heat_rail", &"raid_hit", &"counter"]
const VARIANTS: Array[StringName] = [&"a"]
## Shape constants (geometry, shares of the number's size): a mono glyph's width, the stamp's drop scale and its
## contact squash, where the change sits beside the number and its scale, how many dry specks the uneven ink has,
## the old number's ghost offset (px) and strength, and when the new number must read at full size (ms).
const GLYPH_W := 0.6
const DROP_SCALE := 1.6
const SQUASH := 0.12
const DELTA_AT := Vector2(0.85, -0.55)
const DELTA_SCALE := 0.85
const DRY_SPECKS := 3
const GHOST_OFF := Vector2(-3.0, -2.0)
const GHOST_ALPHA := 0.3
const NUMBER_READ_MS := 130.0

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
		if StringName(f["kind"]) == &"num_stamp":
			_stamp(out, p, f, t, ctx)
	return out


static func _ink(d: FxEffectData, ctx: Dictionary) -> Color:
	return ctx.get("ink", d.color)


static func _cover(out: Array[Dictionary], d: FxEffectData, ctx: Dictionary, at: Vector2) -> void:
	if ctx.has("cover"):
		var w: float = maxf(String(ctx.get("from_text", "")).length(), String(ctx.get("to_text", "")).length()) * d.size_px * GLYPH_W
		out.append(FxFamPrims.rect(Rect2(at - Vector2(w * 0.5 + 4.0, d.size_px * 0.62), Vector2(w + 8.0, d.size_px * 1.24)), ctx["cover"]))


## The ink stamp (the body clock: it holds through the hit-stop). The old number until the contact; the new one
## falls from DROP_SCALE (readable all the way down), lands squashed and springs to rest; the old number lingers as a
## ghost; the ink is uneven (a pooled second copy, dry specks); a faint second impression; `count` ink specks thrown
## from the contact on real time; the change stamps on beside it.
static func _stamp(out: Array[Dictionary], p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var d: FxEffectData = FxFamPrims.data(f)
	var seed: int = int(f["seed"])
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var c: Color = _ink(d, ctx)
	var px: int = int(d.size_px)
	var a: float = float(p["a"])
	var b: float = FxKit.body_t(p, t)
	var rot: float = (FxKit.h(seed, 1) - 0.5) * 2.0 * deg_to_rad(d.cone_deg)
	var from_s: String = ctx.get("from_text", "")
	var to_s: String = ctx.get("to_text", "")
	var delta: String = ctx.get("delta", "")
	var dat: Vector2 = at + Vector2(DELTA_AT.x * maxf(1.0, to_s.length()) * GLYPH_W, DELTA_AT.y) * d.size_px
	_cover(out, d, ctx, at)
	if b < a:
		var ua: float = b / maxf(a, 0.0001)
		out.append(FxFamPrims.text(at, from_s, px, Palette.TEXT_HI, 0.0, 1.0, d.color_2, 4))
		var sc: float = lerpf(DROP_SCALE, 1.0, ua * ua)
		out.append(FxFamPrims.text(at + Vector2(0.0, -d.spread_px * (1.0 - ua)), to_s, px, FxFamPrims.fade(c, 0.55 + 0.45 * ua), rot * 2.0, sc, FxFamPrims.fade(d.color_2, ua), 4))
		return
	var rest: float = float(p["i"]) + float(p["s"])
	var su: float = clampf((b - a) / maxf(rest, 0.0001), 0.0, 1.0)
	var sc2: float = lerpf(1.0 + SQUASH, 1.0, FxFamPrims.back_out(su, 3.0))
	var fade_out: float = 1.0 - su
	out.append(FxFamPrims.text(at + GHOST_OFF, from_s, px, FxFamPrims.fade(Palette.TEXT_HI, GHOST_ALPHA * fade_out), 0.0, 1.0))
	out.append(FxFamPrims.text(at + Vector2(2.5, 1.5), to_s, px, FxFamPrims.fade(c, 0.3 * (1.0 - su * 0.5)), rot + 0.05, 1.02))
	out.append(FxFamPrims.text(at + Vector2(1.0, 1.0), to_s, px, FxFamPrims.fade(c, 0.5), rot, sc2))
	out.append(FxFamPrims.text(at, to_s, px, c, rot, sc2, d.color_2, 4))
	var w: float = maxf(1.0, to_s.length()) * d.size_px * GLYPH_W
	for k in DRY_SPECKS:
		var sp: Vector2 = at + Vector2((FxKit.h(seed, k, 20) - 0.5) * w * 0.8, (FxKit.h(seed, k, 21) - 0.5) * d.size_px * 0.6)
		out.append(FxFamPrims.circle(sp, 1.5 + FxKit.h(seed, k, 22) * 2.0, FxFamPrims.fade(d.color_2, 0.55 * fade_out)))
	if delta != "":
		var dsc: float = lerpf(1.0 + SQUASH * 2.0, 1.0, FxFamPrims.back_out(su, 3.0)) * DELTA_SCALE
		out.append(FxFamPrims.text(dat + Vector2(0.0, -d.spread_px * 0.3 * su), delta, px, c, -rot, dsc, d.color_2, 4))
	var fu: float = clampf((t - a) / maxf(float(p["end"]) - a, 0.0001), 0.0, 1.0)
	for k in int(f["count"]):
		var ang: float = FxKit.h(seed, k, 2) * TAU
		var dist: float = d.size_px * 0.45 + d.spread_px * FxFamPrims.out_expo(fu) * (0.4 + FxKit.h(seed, k, 3))
		out.append(FxFamPrims.circle(at + Vector2.from_angle(ang) * dist, 1.8 + FxKit.h(seed, k, 4) * 2.4, FxFamPrims.fade(c, 1.0 - fu * fu), true))
