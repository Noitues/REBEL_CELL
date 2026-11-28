class_name FxStickerSlap
extends RefCounted
## ART-FX3 (FX3-A) family 1, sticker_slap: a sticker lands (block, the status stamps, RETAKEN, BOUGHT / SOLD, CREW,
## brief, outcome and crew result stickers, GO / STAY, the heat tag). One drop for every event, tuned per event in
## content/config/fx/families/sticker_slap.tres (FxFamilyOptions: `variant` is the event in play when none is named;
## one FxEventData per event, ids sticker_slap_<event>): it falls from above with its shadow closing in under it, lands
## flat with a hard squash and a back-out settle; six comic impact lines kick out from the edge of the tag (never over
## the label); as it presses one corner lifts a hair and a gloss sweeps across it (vinyl). Losing FX2 options (B press,
## C flick) are gone: ids sticker_slap_b / _c in history.
## Plans come from FxKit.plan (tier caps, budget fit); the player draws the family's kinds and hands the kit's own to
## FxDrawKit. Pure and seeded (ctx.seed). Context (host-local px): seed, at (where it lands), size, label (translated),
## poly_color (the owner's colour: the sticker's body), accent (optional: the owner's colour for the lines), paint
## (optional: the owner's real sticker), budget, shake.
## The body fields of each event are read per kind: reach_px = the lift (share of size), knock = the squash (share).

const PATH := "res://content/config/fx/families/sticker_slap.tres"
const FAMILY := "sticker_slap"
const KINDS: Array[StringName] = [&"ss_drop", &"ss_lines"]
## Shape constants (geometry, not tuning): the tag's chamfer (share of its height), the size of the label (share of
## its height), the gloss band's width (share of the width), the tilt every sticker keeps at rest (deg, seeded either
## way), the lifted corner's size (share of the height), the lines' gap off the tag's edge (px).
const CHAMFER := 0.18
const LABEL_SHARE := 0.5
const GLOSS_W := 0.22
const REST_TILT_DEG := 4.0
const CORNER_SHARE := 0.3
const LINE_GAP := 3.0

## The family's options (the file, FxFamilyOptions; ResourceLoader caches it).
static func config() -> FxFamilyOptions:
	return load(PATH) as FxFamilyOptions


## The event id of event `v` (empty: the one in play).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else config().variant).to_lower()])


## The language the plans are made in: the kit's tiers and this family's events (built per call, never the loaded
## file).
static func lang() -> FxConfigData:
	var l := FxConfigData.new()
	l.tiers = FxKit.config().tiers
	l.events = config().options
	return l


## The plan of event `v` (empty: the one in play) for `ctx`: FxKit.plan on the family's language.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var keep: FxConfigData = FxKit.config()
	FxKit.use_config(lang())
	var p: Dictionary = FxKit.plan(event_id(v), ctx)
	FxKit.use_config(keep)
	return p


## Plays event `v` on `host`, or null when motion does not play (reduce effects, headless, an unknown event): the
## caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = lang().event(event_id(v))
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
	if p.is_empty():
		return null
	var fp := Player.new()
	fp.own_input = own_input
	fp.draw_fn = Callable(FxStickerSlap, &"draw")
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.drawn_u(p, f, t)[1] if kind == &"ss_lines" else FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	if not ctx.has("size"):
		# the body (the first effect) sets the sticker's size for the lines round it
		ctx = ctx.duplicate()
		ctx["size"] = size_of(p["fx"][0]["data"], ctx)
	match kind:
		&"ss_drop":
			_draw_body(ci, d, body(p, f, t, ctx), ctx)
		&"ss_lines":
			_lines(ci, d, u, int(f["seed"]), int(f["count"]), ctx)


## The sticker's body at real time `t`: {pos, rot, sc (scale), lift (0..1: how high off the paper), corner (0..1: the
## lifted corner), gloss (-1 none, else 0..1 across)}.
static func body(p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> Dictionary:
	var d: FxEffectData = f["data"]
	var seed: int = p["seed"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var pose: Array = FxKit.body_pose(p, t)
	var ph: int = pose[0]
	var eu: float = FxKit.ease_phase(p, ph, pose[1])
	var rest: float = rest_tilt(seed)
	var out: Dictionary = {"pos": at, "rot": rest, "sc": Vector2.ONE, "lift": 0.0, "corner": 0.0, "gloss": -1.0}
	var squash: float = p["knock"]
	var tilt0: float = deg_to_rad(d.cone_deg) * (1.0 if FxKit.h(seed, 5) > 0.5 else -1.0)
	match ph:
		FxEffectData.Phase.ANTICIPATION:
			var hgt: float = 1.0 - eu
			out["pos"] = at + Vector2(0.0, -d.spread_px * hgt)
			out["sc"] = Vector2.ONE * (1.0 + float(p["reach"]) * hgt)
			out["rot"] = rest + tilt0 * hgt
			out["lift"] = hgt
		FxEffectData.Phase.IMPACT:
			out["sc"] = Vector2(1.0 + squash * (1.0 - eu), 1.0 - squash * (1.0 - eu))
			out["corner"] = eu
		FxEffectData.Phase.SETTLE:
			var bounce: float = sin(clampf(pose[1], 0.0, 1.0) * PI) * squash * 0.35
			out["sc"] = Vector2(1.0 - bounce, 1.0 + bounce)
			out["rot"] = rest + tilt0 * 0.12 * (1.0 - eu)
			out["corner"] = 1.0 - eu
			out["gloss"] = eu
	return out


## The tilt every sticker keeps at rest (rad, seeded).
static func rest_tilt(seed: int) -> float:
	return deg_to_rad(lerpf(-REST_TILT_DEG, REST_TILT_DEG, FxKit.h(seed, 3)))


## A sticker's size: ctx.size, else a 1.6 : 1 tag `size_px * 3` tall.
static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", Vector2(d.size_px * 4.8, d.size_px * 3.0))


## The tag's outline round the origin: a rect with chamfered corners.
static func tag_poly(size: Vector2) -> PackedVector2Array:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var c: float = size.y * CHAMFER
	return PackedVector2Array([Vector2(-hx + c, -hy), Vector2(hx - c, -hy), Vector2(hx, -hy + c), Vector2(hx, hy - c),
		Vector2(hx - c, hy), Vector2(-hx + c, hy), Vector2(-hx, hy - c), Vector2(-hx, -hy + c)])


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


static func _draw_body(ci: CanvasItem, d: FxEffectData, b: Dictionary, ctx: Dictionary) -> void:
	var size: Vector2 = size_of(d, ctx)
	var pos: Vector2 = b["pos"]
	var rot: float = b["rot"]
	var sc: Vector2 = b["sc"]
	var lift: float = b["lift"]
	var paint: Variant = ctx.get("paint")
	if paint is Callable and (paint as Callable).is_valid():
		(paint as Callable).call(ci, pos, rad_to_deg(rot), lift * size.y * 0.3)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var fill: Color = ctx.get("poly_color", d.color)
	var poly: PackedVector2Array = tag_poly(size)
	var die: PackedVector2Array = tag_poly(size + Vector2.ONE * d.size_px * 2.0)
	# the shadow: far and soft while it is in the air, tight once it is down
	ci.draw_set_transform(pos + Vector2(3.0, 4.0) + Vector2(10.0, 22.0) * lift, rot, sc * (1.0 + 0.12 * lift))
	ci.draw_colored_polygon(die, _a(Palette.PENCIL_SHADOW, 0.35 + 0.2 * (1.0 - lift)))
	ci.draw_set_transform(pos, rot, sc)
	ci.draw_colored_polygon(die, d.color_2)
	ci.draw_colored_polygon(poly, fill)
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.INK, 2.0, true)
	_label(ci, ctx, size, 1.0)
	var corner: float = b["corner"]
	if corner > 0.0:
		# one corner (bottom right) lifts a hair: its back shows as a small paper triangle with a shadow
		var c: float = size.y * CORNER_SHARE * corner
		var hx: float = size.x * 0.5
		var hy: float = size.y * 0.5
		var tri := PackedVector2Array([Vector2(hx - c, hy), Vector2(hx, hy - c), Vector2(hx - c * 0.55, hy - c * 0.55)])
		ci.draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(1.5, 2.0), tri[1] + Vector2(2.0, 1.5), tri[2] + Vector2(2.5, 2.5)]),
			_a(Palette.PENCIL_SHADOW, 0.5))
		ci.draw_colored_polygon(tri, d.color_2)
	var g: float = b["gloss"]
	if g >= 0.0:
		var x: float = lerpf(-size.x * 0.75, size.x * 0.75, g)
		var band: PackedVector2Array = FxDrawKit.clip_half(poly, Vector2(x + size.x * GLOSS_W * 0.5, 0.0), Vector2(1.0, -0.4).normalized())
		band = FxDrawKit.clip_half(band, Vector2(x - size.x * GLOSS_W * 0.5, 0.0), Vector2(-1.0, 0.4).normalized())
		if band.size() >= 3:
			ci.draw_colored_polygon(band, _a(Palette.WHITE_HOT, 0.35 * sin(g * PI)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _label(ci: CanvasItem, ctx: Dictionary, size: Vector2, alpha: float) -> void:
	var label: String = ctx.get("label", "")
	if label == "":
		return
	var f: Font = Palette.mono()
	var px: int = int(size.y * LABEL_SHARE)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))


## The start of impact line `k` of `count` (host px) and its outward direction: where the ray from the tag's centre
## leaves the tag's box (plus the die-cut and a gap), so no line ever touches the label.
static func line_start(d: FxEffectData, k: int, count: int, seed: int, ctx: Dictionary) -> Array:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var half: Vector2 = size_of(d, ctx) * 0.5 + Vector2.ONE * (d.size_px + LINE_GAP)
	var ang: float = (float(k) + lerpf(-0.3, 0.3, FxKit.h(seed, k))) / float(maxi(count, 1)) * TAU
	var v := Vector2.from_angle(ang)
	var r: float = minf(half.x / maxf(absf(v.x), 0.001), half.y / maxf(absf(v.y), 0.001))
	return [at + v * r, v]


## The comic impact lines, round the tag's edge, drawn out on twos, then the inner ends chase out and they are gone.
static func _lines(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, ctx: Dictionary) -> void:
	var grow: float = clampf(u / 0.4, 0.0, 1.0)
	var chase: float = clampf((u - 0.45) / 0.55, 0.0, 1.0)
	var col: Color = ctx.get("accent", d.color)
	for k in count:
		var s: Array = line_start(d, k, count, seed, ctx)
		var len: float = d.spread_px * lerpf(0.55, 1.0, FxKit.h(seed, k, 1))
		var a: Vector2 = s[0]
		var v: Vector2 = s[1]
		var p0: Vector2 = a + v * len * chase
		var p1: Vector2 = a + v * len * grow
		if p0.distance_to(p1) > 0.5:
			ci.draw_line(p0, p1, col, d.size_px, true)


## The family's player: the kit's FxPlayer, drawing this family's kinds beside the kit's (through `draw_fn`: the
## inner class never names its outer one, which would tie the two scripts in a cycle that leaks at exit).
class Player extends FxPlayer:
	var draw_fn: Callable

	func _draw_layer(ci: CanvasItem, grained: bool) -> void:
		if _done:
			return
		for f in plan.get("fx", []):
			var kind: StringName = f["kind"]
			if kind in FxDrawKit.KINDS:
				if (kind in FxDrawKit.GRAINED) == grained:
					FxDrawKit.draw(ci, plan, f, t, ctx)
			elif not grained:
				draw_fn.call(ci, plan, f, t, ctx)
