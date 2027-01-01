class_name FxFamNumberPop
extends RefCounted
## FX3-B family 7, number_pop (ART-FX3): a number changes. The number is final at once; the motion replays the change
## and never hides it. Final option: ink stamp thunk (FX2-B option A; grease-pen rewrite b and flip counter c are gone,
## see docs/handoff/art_fx1/families/number_pop.md): the new number drops from big onto the old one (the old one stays
## under it, then lingers as a faint ghost that fades), lands as a hard contact with uneven ink (a pooled edge, dry
## specks), a faint second impression beside it and a spring settle; ink specks fly; the change ("-3") stamps on
## beside it, big. The new number reads from the first frame and is final by NUMBER_READ_MS; the whole is
## <= 300 ms.
## FX5-2 (designer reel notes round 1): `damage` and `hp_dip` are gone (#63 / #64: on a resolve the hit plays and the
## new number is simply there under it); the thrown ink specks are 0 / 1 bits now (#70: no puff of smoke).
## Events (content/config/fx/families/number_pop.tres): stamps `charge_tick` (a TIME BOMB / LOCK countdown on its
## wedge; Whisper: no bits), `raid_hit` (paused with the raid work), `counter` (a count on the wheel); HUD stickers
## `credits_count`, `hud_tag`, `heat_rail` (#65 / #67 / #68): a "+N" die-cut sticker drops onto that HUD item with a
## hard stop, holds, and dissolves into bits in the owner's colour that sink into the item (whose own number rolls).
## Stamp ctx: at (the number's centre), from_text, to_text, delta ("-3"), ink (overrides the ink: the owner, or hot
## pink at 1 left), cover (a colour behind the number in a lab). HUD ctx: `hud_ctx(host, item, delta, seed)` builds
## it (at, size, to, label, ink, sticker_color); `hud_place(host, item)` is the placement alone (public: FX5-1's Heat
## "+1").

const PATH := "res://content/config/fx/families/number_pop.tres"
const FAMILY := "number_pop"
const EVENTS: Array[StringName] = [&"credits_count", &"charge_tick", &"hud_tag", &"heat_rail", &"raid_hit", &"counter"]
## The events that stamp a number, and the ones that drop a "+N" sticker on the HUD.
const STAMP_EVENTS: Array[StringName] = [&"charge_tick", &"raid_hit", &"counter"]
const HUD_EVENTS: Array[StringName] = [&"credits_count", &"hud_tag", &"heat_rail"]
## The HUD items `hud_place` knows (HudStats icon kinds; &"heat" is the HUD bar's Heat gauge): name -> icon kind.
const HUD_ITEMS := {&"heat": &"heat", &"credits": &"banked", &"hq": &"home", &"crew": &"crew", &"hp": &"hp",
	&"integrity": &"hp"}
const VARIANTS: Array[StringName] = [&"A"]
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
## A thrown bit's glyph (share of the number's size). The HUD sticker: its drop scale and height (share of the HUD
## item's height), where it sits on the item (share of the item's size, from its centre: over the value), its tilt
## (deg, seeded sign) and its width per character (share of its height).
const BIT_SHARE := 0.42
const HUD_DROP := 1.9
const HUD_H_SHARE := 0.62
const HUD_AT := Vector2(0.18, -0.12)
const HUD_TILT_DEG := 6.0
const HUD_CHAR_W := 0.62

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


## Plays `event` on `host`, or null when motion does not play (the caller shows the new number at once).
static func play(event: StringName, ctx: Dictionary, host: Control, v: StringName = &"", own_input: bool = false) -> FxPlayer:
	return FxKit.play_plan(option(event, v), plan(event, ctx, v), ctx, host, own_input, hooks())


## The FxPlayer hooks of this family (a lab sets the same).
static func hooks() -> Dictionary:
	return {"frame": Callable(FxFamNumberPop, &"frame"), "draw": Callable(FxFamNumberPop, &"draw")}


## The primitives of plan `p` at real time `t`.
static func frame(p: Dictionary, t: float, ctx: Dictionary) -> Array:
	var out: Array[Dictionary] = []
	for f in p.get("fx", []):
		match StringName(f["kind"]):
			&"num_stamp":
				_stamp(out, p, f, t, ctx)
			&"bits_sink":
				var u: float = FxFamPrims.smooth(p, f, t)
				if u >= 0.0 and u <= 1.0:
					FxFamCodeBits.sink(out, p, f, t, u, ctx)
	return out


## Draws the HUD sticker (FxPlayer's draw hook): it drops until its bits take over (code_bits holds it whole while
## they pop).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	match StringName(f["kind"]):
		&"np_hud":
			var bits: Dictionary = FxFamPrims.fx_of(p, &"bits_sink")
			if not bits.is_empty() and FxFamPrims.smooth(p, bits, t) >= 0.0:
				return
			var u: float = FxKit.fx_u(p, f, t)
			if u < 0.0 or u > 1.0:
				return
			var d: FxEffectData = FxFamPrims.data(f)
			var pose: Dictionary = hud_pose(p, t)
			FxFamCodeBits.label_sticker(ci, ctx.get("at", Vector2.ZERO), FxFamCodeBits.size_of(d, ctx), ctx.get("label", ""),
				ctx.get("sticker_color", d.color), pose["rot"], pose["sc"])
		&"bits_sink":
			FxFamCodeBits.draw(ci, p, f, t, ctx)


## The HUD sticker's pose at real time `t`: {sc, rot}. It falls from HUD_DROP to its size through the wind-up (fast,
## easing in), stops dead at the contact (no squash, no reaction) and holds; its tilt mostly straightens as it lands.
static func hud_pose(p: Dictionary, t: float) -> Dictionary:
	var a: float = maxf(float(p["a"]), 0.0001)
	var u: float = clampf(FxKit.body_t(p, t) / a, 0.0, 1.0)
	var tilt: float = deg_to_rad(HUD_TILT_DEG) * (1.0 if FxKit.h(int(p["seed"]), 9) > 0.5 else -1.0)
	return {"sc": lerpf(HUD_DROP, 1.0, u * u), "rot": lerpf(tilt, tilt * 0.25, u)}


## Where HUD item `item` (HUD_ITEMS: heat, credits, hq, crew, hp / integrity; or any HudStats icon kind) sits in
## `host`'s own space: {at: its centre, size, rect}; empty when no HUD bar on screen shows it. Public: any family that
## puts something on the HUD (FX5-1's Heat "+1") places it here.
static func hud_place(host: Control, item: StringName) -> Dictionary:
	if host == null or not host.is_inside_tree():
		return {}
	var kind: StringName = HUD_ITEMS.get(item, item)
	var to_host: Transform2D = host.get_global_transform_with_canvas().affine_inverse()
	for n in host.get_tree().root.find_children("*", "HudBar", true, false):
		var bar: HudBar = n as HudBar
		if bar == null or not bar.is_visible_in_tree():
			continue
		var node: Control = null
		var local := Rect2()
		if kind == &"heat":
			if bar.heat_gauge != null and bar.heat_gauge.is_visible_in_tree():
				node = bar.heat_gauge
				local = Rect2(Vector2.ZERO, node.size)
		elif bar.stats != null:
			var rects: Array[Rect2] = bar.stats.tag_rects()
			for i in mini(bar.stats.items.size(), rects.size()):
				if bar.stats.icon_of(i) == kind:
					node = bar.stats
					local = rects[i]
					break
		if node == null:
			continue
		var xf: Transform2D = to_host * node.get_global_transform_with_canvas()
		var r := Rect2(xf * local.position, Vector2.ZERO).expand(xf * local.end)
		return {"at": r.get_center(), "size": r.size, "rect": r}
	return {}


## The context of a HUD "+N" sticker (credits_count, hud_tag, heat_rail) on HUD item `item` for `host`: the sticker
## reading `delta` sits over the item's value, its bits (`ink`: the owner's colour) sink into the item. Empty when the
## item is not on screen (play nothing: the HUD's own number still changes).
static func hud_ctx(host: Control, item: StringName, delta: String, seed: int, ink: Color = Palette.CELL_ACID) -> Dictionary:
	var pl: Dictionary = hud_place(host, item)
	if pl.is_empty():
		return {}
	return sticker_ctx(pl["rect"], delta, seed, ink)


## The HUD sticker context for an item at `r` (host space): see hud_ctx (a lab places it on a stand-in).
static func sticker_ctx(r: Rect2, delta: String, seed: int, ink: Color = Palette.CELL_ACID) -> Dictionary:
	var h: float = maxf(r.size.y * HUD_H_SHARE, FxFamCodeBits.GLYPH_MIN_PX * 1.6)
	var size := Vector2(maxf(h * 1.2, (delta.length() + 1) * h * HUD_CHAR_W), h)
	var at: Vector2 = r.get_center() + r.size * HUD_AT
	return {"seed": seed, "at": at, "size": size, "to": r.get_center(), "label": delta, "ink": ink, "sticker_color": ink}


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
	# FX5 (#70): the contact throws 0 / 1 bits (in the ink, a dark rim), not a puff of ink specks
	var bpx: int = maxi(FxFamCodeBits.GLYPH_MIN_PX, int(d.size_px * BIT_SHARE))
	for k in int(f["count"]):
		var ang: float = FxKit.h(seed, k, 2) * TAU
		var dist: float = d.size_px * 0.45 + d.spread_px * FxFamPrims.out_expo(fu) * (0.4 + FxKit.h(seed, k, 3))
		var fa: float = 1.0 - fu * fu
		out.append(FxFamPrims.text(at + Vector2.from_angle(ang) * dist, FxFamCodeBits.glyph(p, seed, k, t), bpx,
			FxFamPrims.fade(c, fa), 0.0, 1.0, FxFamPrims.fade(d.color_2, fa), FxFamCodeBits.OUTLINE_PX, true))
