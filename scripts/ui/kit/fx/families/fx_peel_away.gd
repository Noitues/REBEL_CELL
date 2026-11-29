class_name FxPeelAway
extends RefCounted
## ART-FX3 (FX3-A) family 3, peel_away: a sticker or note leaves (discard, status expiry, undo / put back, toasts out,
## overlay close, sell tear-out, reward skip). One corner-flick for every event, tuned per event in
## content/config/fx/families/peel_away.tres (FxFamilyData: the `default` event plays when none is named; one
## FxEventData per event, ids peel_away_<event>): a corner lifts and folds back (the fold is a torn paper-fibre edge,
## the paper back showing), then the whole sticker is flicked off toward where it goes (ctx.to: the Deleted tab, the
## hand), turning and shrinking, with a smear of ghosts (the effect's `count`: two, one on the 200 ms expiry). Nothing
## is left behind, and the last frame holds the trajectory: a thin dotted streak from where it was to where it went.
## Losing FX2 options (B rip, C roll): ids peel_away_b / _c in history.
## FX5-2 (designer reel notes round 1, #30-#37): the peel always starts at the TOP-RIGHT corner; the sticker keeps its
## real die-cut shape (the owner's painted sticker through the whole peel when ctx.paint is given, else the drawn tag
## is cut like a sticker, or ctx.shape); the fold is a clean crease (no torn fibre edge) and nothing trails it (no
## dotted streak: speed and a hard stop are enough). `undo` is the discard run backwards: the sticker comes back from
## where it went (ctx.to: the Deleted tab) to its spot (ctx.at), turning flat, and its corner lays down last.
## Plans come from FxKit.plan on the kit's tiers and these events; the player draws the family's kinds. Pure and seeded
## (ctx.seed). Context: seed, at (where it sits), size, to (optional: where it goes), label (translated), poly_color
## (its colour), accent (optional: the streak's colour), paint (optional: the owner's real sticker), budget.
## Per kind: spread_px = how far it goes when there is no ctx.to, cone_deg = its turn on the way, knock = the fold
## (share), reach_px = how small it ends (share of its size), count = the smear's ghosts.

const PATH := "res://content/config/fx/families/peel_away.tres"
const FAMILY := "peel_away"
const KINDS: Array[StringName] = [&"pa_flick"]
## Shape constants: the smear's lag (share of the leave), the label's height (share), the crease's width (px).
const LABEL_SHARE := 0.5
const SMEAR_LAG := 0.14
const CREASE_PX := 1.5
## The events that play the peel backwards (the undo puts the sticker back).
const REVERSED: Array[StringName] = [&"undo"]

## The family's events (the file, FxFamilyData; ResourceLoader caches it).
static func config() -> FxFamilyData:
	return load(PATH) as FxFamilyData


## The event id of event `v` (empty: the family's default).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else &"default").to_lower()])


## The event resource of `v` (empty: the default), or null.
static func event(v: StringName = &"") -> FxEventData:
	return config().event_for(event_id(v))


## The plan of event `v` (empty: the default) for `ctx`: FxKit.plan_event on the family's event.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var p: Dictionary = FxKit.plan_event(event(v), ctx)
	if not p.is_empty():
		p["reverse"] = v in REVERSED
	return p


## Plays event `v` on `host`, or null when motion does not play (reduce effects, headless, an unknown event): the
## caller shows the end state. The family's kinds draw through FxPlayer's family-kind hook.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	return FxKit.play_plan(event(v), plan(ctx, v), ctx, host, own_input, {"draw": Callable(FxPeelAway, &"draw")})


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	t = clock(p, t)
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	if f["kind"] == &"pa_flick":
		_flick(ci, f["data"], p, t, ctx, int(f["count"]))


## The peel's own clock at real time `t`: backwards for a REVERSED event (the undo), clamped to the plan.
static func clock(p: Dictionary, t: float) -> float:
	if not bool(p.get("reverse", false)):
		return t
	return clampf(float(p["total"]) - t, 0.0, float(p["total"]))


## Where it goes (host px): ctx.to, else `spread_px` up and to a seeded side.
static func dest(d: FxEffectData, ctx: Dictionary, seed: int) -> Vector2:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	if ctx.has("to"):
		return ctx["to"]
	return at + Vector2(lerpf(-0.6, 0.6, FxKit.h(seed, 4)), -1.0).normalized() * d.spread_px


static func size_of(d: FxEffectData, ctx: Dictionary) -> Vector2:
	return ctx.get("size", Vector2(d.size_px * 1.6, d.size_px))


## The corner that lifts first (tag-local): always the top-right one (designer #30), whichever way it goes.
static func corner(size: Vector2, _dir: Vector2 = Vector2.ZERO) -> Vector2:
	return size * 0.5 * Vector2(1.0, -1.0)


## The sticker's outline (tag-local): ctx.shape (its real die-cut), else a die-cut sticker of `size`.
static func shape_of(size: Vector2, ctx: Dictionary) -> PackedVector2Array:
	var sh: PackedVector2Array = ctx.get("shape", PackedVector2Array())
	return sh if sh.size() >= 3 else FxFamCodeBits.die_cut(size)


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


static func _flap(rect: PackedVector2Array, fold_c: Vector2, n: Vector2) -> Array:
	var body: PackedVector2Array = FxDrawKit.clip_half(rect, fold_c, n)
	var src: PackedVector2Array = FxDrawKit.clip_half(rect, fold_c, -n)
	var flap := PackedVector2Array()
	for q in src:
		flap.append(q - n * 2.0 * (q - fold_c).dot(n))
	return [body, flap]


static func _tag(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		alpha: float, fold: float, dir: Vector2, _seed: int) -> void:
	var c0: Vector2 = corner(size, dir)
	var n: Vector2 = c0.normalized()
	var fc: Vector2 = c0.lerp(-c0 * 0.15, fold)
	var parts: Array = _flap(shape_of(size, ctx), fc, n)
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
		# a clean crease along the fold (FX5: no torn fibre edge)
		var crease: Array = crease_of(flap, fc, n)
		if crease.size() == 2:
			ci.draw_line(crease[0], crease[1], _a(Palette.INK, alpha), CREASE_PX, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The crease of a fold: the two flap points that lie on the fold line through `fold_c` (normal `n`), or [] when none.
static func crease_of(flap: PackedVector2Array, fold_c: Vector2, n: Vector2) -> Array:
	var on: Array = []
	for q in flap:
		if absf((q - fold_c).dot(n)) < 0.5:
			on.append(q)
	if on.size() < 2:
		return []
	on.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.dot(n.orthogonal()) < y.dot(n.orthogonal()))
	return [on[0], on[on.size() - 1]]


static func _flick(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary, ghosts: int) -> void:
	var size: Vector2 = size_of(d, ctx)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var dir: Vector2 = (dest(d, ctx, seed) - at).normalized()
	var paint: Variant = ctx.get("paint")
	var dt: float = float(p["i"]) * SMEAR_LAG
	for g in range(ghosts, -1, -1):
		var b: Dictionary = flick_pose(d, p, t - dt * g, ctx)
		if g > 0 and float(b["leave"]) <= 0.0:
			continue
		var a2: float = float(b["alpha"]) * (1.0 if g == 0 else 0.3 / g)
		if paint is Callable and (paint as Callable).is_valid():
			# FX5 (#31): the owner's real sticker, its own die-cut, through the whole peel (it turns and lifts, the
			# paper back of its top-right corner folds over it); the smear's ghosts are not drawn for it
			if g == 0 and float(b["alpha"]) > 0.0:
				(paint as Callable).call(ci, b["pos"], rad_to_deg(float(b["rot"])), float(b["leave"]) * d.size_px * 0.3)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_fold_only(ci, d, ctx, size, b, dir, seed)
			continue
		_tag(ci, d, ctx, size, b["pos"], b["rot"], b["sc"], a2, b["fold"], dir, seed)


## Only the folded corner of a painted sticker: the paper back over its top-right corner and the crease.
static func _fold_only(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, b: Dictionary, dir: Vector2,
		_seed: int) -> void:
	var fold: float = float(b["fold"])
	if fold <= 0.01:
		return
	var c0: Vector2 = corner(size, dir)
	var n: Vector2 = c0.normalized()
	var fc: Vector2 = c0.lerp(-c0 * 0.15, fold)
	var parts: Array = _flap(shape_of(size, ctx), fc, n)
	var flap: PackedVector2Array = parts[1]
	var src: PackedVector2Array = FxDrawKit.clip_half(shape_of(size, ctx), fc, -n)
	if flap.size() < 3:
		return
	var alpha: float = float(b["alpha"])
	ci.draw_set_transform(b["pos"], float(b["rot"]), Vector2.ONE)
	# the lifted corner leaves the page under it (ctx.page_color: the colour under the sticker), else the flap lies on it
	if src.size() >= 3 and ctx.has("page_color"):
		ci.draw_colored_polygon(src, _a(ctx["page_color"], alpha))
	var sh := PackedVector2Array()
	for q in flap:
		sh.append(q + Vector2(3.0, 4.0))
	ci.draw_colored_polygon(sh, _a(Palette.PENCIL_SHADOW, 0.4 * alpha))
	ci.draw_colored_polygon(flap, _a(d.color_2, alpha))
	ci.draw_polyline(flap + PackedVector2Array([flap[0]]), _a(Palette.INK, alpha), 1.5, true)
	var crease: Array = crease_of(flap, fc, n)
	if crease.size() == 2:
		ci.draw_line(crease[0], crease[1], _a(Palette.INK, alpha), CREASE_PX, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
