class_name FxPeelAway
extends RefCounted
## ART-FX3 (FX3-A) family 3, peel_away: a sticker or note leaves (discard, status expiry, undo / put back, toasts out,
## overlay close, sell tear-out, reward skip). One corner-flick for every event, tuned per event in
## content/config/fx/families/peel_away.tres (FxFamilyOptions: `variant` is the event in play when none is named; one
## FxEventData per event, ids peel_away_<event>): a corner lifts and folds back (the fold is a torn paper-fibre edge,
## the paper back showing), then the whole sticker is flicked off toward where it goes (ctx.to: the Deleted tab, the
## hand), turning and shrinking, with a smear of ghosts (the effect's `count`: two, one on the 200 ms expiry). Nothing
## is left behind, and the last frame holds the trajectory: a thin dotted streak from where it was to where it went.
## Losing FX2 options (B rip, C roll): ids peel_away_b / _c in history.
## Plans come from FxKit.plan on the kit's tiers and these events; the player draws the family's kinds. Pure and seeded
## (ctx.seed). Context: seed, at (where it sits), size, to (optional: where it goes), label (translated), poly_color
## (its colour), accent (optional: the streak's colour), paint (optional: the owner's real sticker), budget.
## Per kind: spread_px = how far it goes when there is no ctx.to, cone_deg = its turn on the way, knock = the fold
## (share), reach_px = how small it ends (share of its size), count = the smear's ghosts.

const PATH := "res://content/config/fx/families/peel_away.tres"
const FAMILY := "peel_away"
const KINDS: Array[StringName] = [&"pa_flick"]
## Shape constants: the smear's lag (share of the leave), the label's height (share), the torn edge's teeth (count) and
## depth (px), its fibres' length (px), the streak's dash and gap (px) and alpha.
const LABEL_SHARE := 0.5
const SMEAR_LAG := 0.14
const TEETH := 9
const TOOTH_PX := 2.2
const FIBRE_PX := 4.0
const DASH_PX := 5.0
const GAP_PX := 4.0
const STREAK_ALPHA := 0.55

## The family's events (the file, FxFamilyOptions; ResourceLoader caches it).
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


## Plays event `v` on `host`, or null when motion does not play: the caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = lang().event(event_id(v))
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
	if p.is_empty():
		return null
	var fp := Player.new()
	fp.own_input = own_input
	fp.draw_fn = Callable(FxPeelAway, &"draw")
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	if f["kind"] == &"pa_flick":
		_flick(ci, f["data"], p, t, ctx, int(f["count"]))


## Where it goes (host px): ctx.to, else `spread_px` up and to a seeded side.
static func dest(d: FxEffectData, ctx: Dictionary, seed: int) -> Vector2:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	if ctx.has("to"):
		return ctx["to"]
	return at + Vector2(lerpf(-0.6, 0.6, FxKit.h(seed, 4)), -1.0).normalized() * d.spread_px


static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", Vector2(d.size_px * 1.6, d.size_px))


## The corner that lifts first (tag-local): the one facing where it goes.
static func corner(size: Vector2, dir: Vector2) -> Vector2:
	return size * 0.5 * Vector2(1.0 if dir.x >= 0.0 else -1.0, -1.0 if dir.y <= 0.3 else 1.0)


## The pose at real time `t`: {fold (0..1), pos, rot, sc, alpha, leave (0..1)}.
static func flick_pose(d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> Dictionary:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var to: Vector2 = dest(d, ctx, seed)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	var out: Dictionary = {"fold": float(p["knock"]), "pos": at, "rot": 0.0, "sc": 1.0, "alpha": 1.0, "leave": 0.0}
	if int(pose[0]) == FxEffectData.Phase.ANTICIPATION:
		out["fold"] = eu * float(p["knock"])
		return out
	var lv: float = eu if int(pose[0]) == FxEffectData.Phase.IMPACT else 1.0
	var sgn: float = 1.0 if (to - at).x >= 0.0 else -1.0
	out["leave"] = lv
	out["pos"] = at.lerp(to, lv) + Vector2(0.0, -d.spread_px * 0.25 * sin(lv * PI))
	out["rot"] = deg_to_rad(d.cone_deg) * sgn * lv
	out["sc"] = lerpf(1.0, float(p["reach"]), lv)
	out["alpha"] = clampf((1.0 - lv) / 0.35, 0.0, 1.0)
	return out


static func _flap(size: Vector2, fold_c: Vector2, n: Vector2) -> Array:
	var rect: PackedVector2Array = FxDrawKit._rect_poly(size)
	var body: PackedVector2Array = FxDrawKit.clip_half(rect, fold_c, n)
	var src: PackedVector2Array = FxDrawKit.clip_half(rect, fold_c, -n)
	var flap := PackedVector2Array()
	for q in src:
		flap.append(q - n * 2.0 * (q - fold_c).dot(n))
	return [body, flap]


## The torn fold edge (tag-local) between the body and the flap: a toothed line along the fold, seeded, plus the fibres
## standing off it: [line, [[from, to], ...]].
static func torn_edge(size: Vector2, fold_c: Vector2, n: Vector2, seed: int) -> Array:
	var along: Vector2 = n.orthogonal()
	var half: float = size.length() * 0.5
	var line := PackedVector2Array()
	var fibres: Array = []
	for k in TEETH + 1:
		var s: float = lerpf(-half, half, float(k) / TEETH)
		var jit: float = lerpf(-TOOTH_PX, TOOTH_PX, FxKit.h(seed, k, 21))
		var q: Vector2 = fold_c + along * s + n * jit
		line.append(q)
		if FxKit.h(seed, k, 22) > 0.45:
			fibres.append([q, q + n * lerpf(1.0, 2.0, FxKit.h(seed, k, 23)) * FIBRE_PX + along * lerpf(-2.0, 2.0, FxKit.h(seed, k, 24))])
	return [line, fibres]


static func _tag(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		alpha: float, fold: float, dir: Vector2, seed: int) -> void:
	var c0: Vector2 = corner(size, dir)
	var n: Vector2 = c0.normalized()
	var fc: Vector2 = c0.lerp(-c0 * 0.15, fold)
	var parts: Array = _flap(size, fc, n)
	var fill: Color = ctx.get("poly_color", d.color)
	ci.draw_set_transform(pos, rot, Vector2.ONE * sc)
	var body: PackedVector2Array = parts[0]
	var flap: PackedVector2Array = parts[1]
	if body.size() >= 3:
		ci.draw_colored_polygon(body, _a(fill, alpha))
		ci.draw_polyline(body + PackedVector2Array([body[0]]), _a(Palette.INK, alpha), 2.0, true)
	if fold < 0.35:
		_label(ci, ctx, size, alpha)
	if flap.size() >= 3 and fold > 0.01:
		var sh := PackedVector2Array()
		for q in flap:
			sh.append(q + Vector2(3.0, 4.0))
		ci.draw_colored_polygon(sh, _a(Palette.PENCIL_SHADOW, 0.4 * alpha))
		ci.draw_colored_polygon(flap, _a(d.color_2, alpha))
		ci.draw_polyline(flap + PackedVector2Array([flap[0]]), _a(Palette.INK, alpha), 1.5, true)
		# the torn paper-fibre edge along the fold, white against the paper back
		var te: Array = torn_edge(size, fc, n, seed)
		ci.draw_polyline(te[0], _a(Palette.WHITE_HOT, alpha), 2.0, true)
		for fb in te[1]:
			ci.draw_line(fb[0], fb[1], _a(Palette.WHITE_HOT, alpha * 0.9), 1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The dotted streak from where it sat to where it is (host px), dash by dash.
static func streak(from: Vector2, to: Vector2) -> Array:
	var out: Array = []
	var len: float = from.distance_to(to)
	if len < 1.0:
		return out
	var dir: Vector2 = (to - from) / len
	var s: float = 0.0
	while s < len:
		out.append([from + dir * s, from + dir * minf(s + DASH_PX, len)])
		s += DASH_PX + GAP_PX
	return out


static func _flick(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, ghosts: int) -> void:
	var size: Vector2 = size_of(d, ctx)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var dir: Vector2 = (dest(d, ctx, seed) - at).normalized()
	var paint: Variant = ctx.get("paint")
	var dt: float = float(p["i"]) * SMEAR_LAG
	var head: Dictionary = flick_pose(d, p, t, ctx)
	if float(head["leave"]) > 0.0:
		# the trajectory: held to the last frame, a thin dotted streak under the sticker
		var col: Color = ctx.get("accent", d.color_2)
		var a: float = STREAK_ALPHA * clampf(float(head["leave"]) * 3.0, 0.0, 1.0)
		for s in streak(at, head["pos"]):
			ci.draw_line(s[0], s[1], _a(col, a), 1.5, true)
	for g in range(ghosts, -1, -1):
		var b: Dictionary = flick_pose(d, p, t - dt * g, ctx)
		if g > 0 and float(b["leave"]) <= 0.0:
			continue
		var a2: float = float(b["alpha"]) * (1.0 if g == 0 else 0.3 / g)
		if paint is Callable and (paint as Callable).is_valid() and g == 0 and float(b["leave"]) <= 0.0:
			# the owner's real sticker while it is still on the page; the paper tag takes over as it folds
			if float(b["fold"]) < 0.05:
				(paint as Callable).call(ci, b["pos"], 0.0, 0.0)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				continue
		_tag(ci, d, ctx, size, b["pos"], b["rot"], b["sc"], a2, b["fold"], dir, seed)


static func _label(ci: CanvasItem, ctx: Dictionary, size: Vector2, alpha: float) -> void:
	var label: String = ctx.get("label", "")
	if label == "" or alpha <= 0.0:
		return
	var f: Font = Palette.mono()
	var px: int = int(size.y * LABEL_SHARE)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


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
