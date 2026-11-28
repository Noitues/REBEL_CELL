class_name FxPeelAway
extends Resource
## ART-FX2 (FX2-A) family 3, peel_away: a sticker or note leaves (discard, status expiry, undo / put back, toasts out,
## overlay close, sell tear-out, reward skip). Three options for the critic panel, one FxEventData each in
## content/config/fx/families/peel_away.tres (`variant` picks the one in play):
##   A flick: a corner lifts and folds back (paper back showing), then the whole sticker is flicked off toward where
##     it goes (ctx.to: the Deleted tab, the hand), turning and shrinking, with a two-ghost smear (ease-in leave).
##   B rip: it resists (stretches toward the pull), then rips along a jagged line: the torn piece flutters off and
##     down on a sway, a white paper residue stays a moment and fades; fibres drift (paper physics).
##   C roll: rolled up from one edge into a tight tube like tape, the tube pops up and off; a faint adhesive ghost of
##     the outline is left and fades (smooth sine roll, clean, no debris).
## Plans come from FxKit.plan on the kit's tiers and these options; the player draws the family's kinds and hands the
## kit's own to FxDrawKit. Pure and seeded (ctx.seed). Context: seed, at (where it sits), size, to (optional: where it
## goes), label (translated), poly_color (its colour), paint (optional: the owner's real sticker, A), budget.
## Per kind: spread_px = how far it goes when there is no ctx.to, cone_deg = its turn on the way, knock = B's stretch /
## A's fold (share), reach_px = how small it ends (share of its size).

const PATH := "res://content/config/fx/families/peel_away.tres"
const FAMILY := "peel_away"
const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]
const KINDS: Array[StringName] = [&"pa_flick", &"pa_rip", &"pa_fibres", &"pa_roll"]
## Shape constants: the label's height (share), the smear's ghosts and their lag (share of the leave), the torn
## piece's sway (cycles, px) and fall (px), the tube's fullest thickness (share of the height), the adhesive ghost's
## alpha, the fibres' length (px).
const LABEL_SHARE := 0.5
const SMEAR_GHOSTS := 2
const SMEAR_LAG := 0.14
const SWAY_CYCLES := 1.25
const SWAY_PX := 10.0
const FALL_PX := 40.0
const TUBE_SHARE := 0.32
const GHOST_ALPHA := 0.35
const FIBRE_PX := 6.0

## The option in play (the critic panel's pick).
@export var variant: StringName = &"A"
## One event per option (ids peel_away_a / _b / _c).
@export var options: Array[FxEventData] = []

static var _res: FxPeelAway = null
static var _lang: FxConfigData = null


## The family's config (loaded from PATH on first use).
static func config() -> FxPeelAway:
	if _res == null:
		_res = load(PATH) as FxPeelAway
	return _res


## Uses `res` instead of the file (a lab or a test); null goes back to the file.
static func use_config(res: FxPeelAway) -> void:
	_res = res
	_lang = null


## The event id of option `v` (empty: the one in play).
static func event_id(v: StringName = &"") -> StringName:
	return StringName("%s_%s" % [FAMILY, String(v if v != &"" else config().variant).to_lower()])


## The language the plans are made in: the kit's tiers and this family's options (built, never the loaded file).
static func lang() -> FxConfigData:
	if _lang == null:
		_lang = FxConfigData.new()
		_lang.tiers = FxKit.config().tiers
		_lang.events = config().options
	return _lang


## The plan of option `v` (empty: the one in play) for `ctx`: FxKit.plan on the family's language.
static func plan(ctx: Dictionary, v: StringName = &"") -> Dictionary:
	var keep: FxConfigData = FxKit.config()
	FxKit.use_config(lang())
	var p: Dictionary = FxKit.plan(event_id(v), ctx)
	FxKit.use_config(keep)
	return p


## Plays option `v` on `host`, or null when motion does not play: the caller shows the end state.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	var e: FxEventData = lang().event(event_id(v))
	if e == null or not Motion.live(e.budget_motion):
		return null
	var p: Dictionary = plan(ctx, v)
	if p.is_empty():
		return null
	var fp := Player.new()
	fp.own_input = own_input
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = p["seed"]
	match kind:
		&"pa_flick":
			_flick(ci, d, p, t, ctx)
		&"pa_rip":
			_rip(ci, d, p, t, ctx)
		&"pa_roll":
			_roll(ci, d, p, t, ctx)
		&"pa_fibres":
			for fb in fibres(d, u, int(f["seed"]), int(f["count"]), ctx):
				ci.draw_polyline(fb, _a(d.color, _fade(d, u)), 1.0, true)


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


## A's pose at real time `t`: {fold (0..1), pos, rot, sc, alpha, leave (0..1)}.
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


static func _tag(ci: CanvasItem, d: FxEffectData, ctx: Dictionary, size: Vector2, pos: Vector2, rot: float, sc: float,
		alpha: float, fold: float, dir: Vector2) -> void:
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
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _flick(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> void:
	var size: Vector2 = size_of(d, ctx)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var dir: Vector2 = (dest(d, ctx, int(p["seed"])) - at).normalized()
	var paint: Variant = ctx.get("paint")
	var dt: float = float(p["i"]) * SMEAR_LAG
	for g in range(SMEAR_GHOSTS, -1, -1):
		var b: Dictionary = flick_pose(d, p, t - dt * g, ctx)
		if g > 0 and float(b["leave"]) <= 0.0:
			continue
		var a: float = float(b["alpha"]) * (1.0 if g == 0 else 0.3 / g)
		if paint is Callable and (paint as Callable).is_valid() and g == 0 and float(b["leave"]) <= 0.0:
			# the owner's real sticker while it is still on the page; the paper tag takes over as it folds
			if float(b["fold"]) < 0.05:
				(paint as Callable).call(ci, b["pos"], 0.0, 0.0)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				continue
		_tag(ci, d, ctx, size, b["pos"], b["rot"], b["sc"], a, b["fold"], dir)


## B's tear: the jagged line across the tag (tag-local), square to the pull.
static func tear_line(seed: int, size: Vector2, dir: Vector2) -> PackedVector2Array:
	var cut := Vector2(-dir.y, dir.x)
	return FxDrawKit.crack_line(seed, dir * size.y * 0.08, cut, size.length() * 0.6)


static func _rip(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> void:
	var size: Vector2 = size_of(d, ctx)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var to: Vector2 = dest(d, ctx, seed)
	var dir: Vector2 = (to - at).normalized()
	var fill: Color = ctx.get("poly_color", d.color)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	var rect: PackedVector2Array = FxDrawKit._rect_poly(size)
	if int(pose[0]) == FxEffectData.Phase.ANTICIPATION:
		# it resists: stretched toward the pull, the stress line whitening
		var st: float = float(p["knock"]) * eu
		var xf := Transform2D(0.0, at) * Transform2D(dir.angle(), Vector2.ZERO) * Transform2D.IDENTITY.scaled(Vector2(1.0 + st, 1.0 - st * 0.5)) * Transform2D(-dir.angle(), Vector2.ZERO)
		ci.draw_set_transform_matrix(xf)
		ci.draw_colored_polygon(rect, fill)
		ci.draw_polyline(rect + PackedVector2Array([rect[0]]), Palette.INK, 2.0, true)
		_label(ci, ctx, size, 1.0)
		ci.draw_polyline(tear_line(seed, size, dir), _a(Palette.PAPER, 0.85 * eu), 2.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var w: float = eu if int(pose[0]) == FxEffectData.Phase.IMPACT else 1.0
	var s2: float = 0.0 if int(pose[0]) == FxEffectData.Phase.IMPACT else float(pose[1])
	var halves: Array = FxDrawKit.split_halves(rect, tear_line(seed, size, dir), dir, size.length())
	# the residue: the half that stays, white backing with a fibre edge, fading through the settle
	ci.draw_set_transform(at, 0.0, Vector2.ONE)
	for q in halves[1]:
		ci.draw_colored_polygon(q, _a(Palette.PAPER, 0.9 * (1.0 - s2)))
		ci.draw_polyline(q + PackedVector2Array([q[0]]), _a(fill, 0.6 * (1.0 - s2)), 1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the torn piece: off along the pull, swaying and falling, turning, shrinking
	var lv: float = clampf(w * 0.6 + s2 * 0.4, 0.0, 1.0)
	var pos: Vector2 = at + (to - at) * lv * 0.7 + Vector2(sin(lv * TAU * SWAY_CYCLES) * SWAY_PX, FALL_PX * lv * lv)
	var rot: float = deg_to_rad(d.cone_deg) * sin(lv * PI * 1.5) * (1.0 if dir.x >= 0.0 else -1.0)
	var a: float = clampf((1.0 - lv) / 0.4, 0.0, 1.0)
	ci.draw_set_transform(pos, rot, Vector2.ONE * lerpf(1.0, float(p["reach"]), lv))
	for q in halves[0]:
		ci.draw_colored_polygon(q, _a(fill, a))
		ci.draw_polyline(q + PackedVector2Array([q[0]]), _a(Palette.INK, a), 2.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## B's fibres at progress `u`: short bent strands off the tear, drifting up the pull and fading.
static func fibres(d: FxEffectData, u: float, seed: int, count: int, ctx: Dictionary) -> Array[PackedVector2Array]:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = size_of(d, ctx)
	var dir: Vector2 = (dest(d, ctx, seed) - at).normalized()
	var line: PackedVector2Array = tear_line(seed, size, dir)
	var out: Array[PackedVector2Array] = []
	for k in count:
		var base: Vector2 = at + line[int(FxKit.h(seed, k) * (line.size() - 1))]
		var v: Vector2 = dir.rotated(lerpf(-0.9, 0.9, FxKit.h(seed, k, 1)))
		var c: Vector2 = base + v * d.spread_px * (1.0 - pow(1.0 - u, 2.0)) * lerpf(0.4, 1.0, FxKit.h(seed, k, 2))
		var bend: Vector2 = v.orthogonal() * lerpf(-2.0, 2.0, FxKit.h(seed, k, 3))
		out.append(PackedVector2Array([c, c + v * FIBRE_PX * 0.5 + bend, c + v * FIBRE_PX]))
	return out


## C: rolled up from the edge away from where it goes into a tube that fattens, then the tube pops up and off; the
## adhesive ghost of the outline stays a moment.
static func _roll(ci: CanvasItem, d: FxEffectData, p: Dictionary, t: float, ctx: Dictionary) -> void:
	var size: Vector2 = size_of(d, ctx)
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var seed: int = p["seed"]
	var to: Vector2 = dest(d, ctx, seed)
	var sx: float = 1.0 if (to - at).x >= 0.0 else -1.0
	var fill: Color = ctx.get("poly_color", d.color)
	var pose: Array = FxKit.body_pose(p, t)
	var eu: float = FxKit.ease_phase(p, int(pose[0]), pose[1])
	var rect: PackedVector2Array = FxDrawKit._rect_poly(size)
	var rolled: float = eu if int(pose[0]) == FxEffectData.Phase.ANTICIPATION else 1.0
	var ghost: float = 0.0 if int(pose[0]) == FxEffectData.Phase.ANTICIPATION else (1.0 if int(pose[0]) == FxEffectData.Phase.IMPACT else 1.0 - float(pose[1]))
	ci.draw_set_transform(at, 0.0, Vector2.ONE)
	if ghost > 0.0:
		ci.draw_polyline(rect + PackedVector2Array([rect[0]]), _a(Palette.PAPER, GHOST_ALPHA * ghost), 1.5, true)
	# the tube's edge runs from the back edge (-sx) to the front (+sx)
	var edge: float = -sx * size.x * 0.5 + sx * size.x * rolled
	var th: float = 3.0 + size.y * TUBE_SHARE * rolled
	if int(pose[0]) == FxEffectData.Phase.ANTICIPATION:
		var flat: PackedVector2Array = FxDrawKit.clip_half(rect, Vector2(edge, 0.0), Vector2(-sx, 0.0))
		if flat.size() >= 3:
			ci.draw_colored_polygon(flat, fill)
			ci.draw_polyline(flat + PackedVector2Array([flat[0]]), Palette.INK, 2.0, true)
		if rolled < 0.3:
			_label(ci, ctx, size, 1.0 - rolled / 0.3)
		_tube(ci, Vector2(edge, 0.0), th, size.y + 2.0, fill, 1.0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if int(pose[0]) != FxEffectData.Phase.IMPACT:
		return
	var start: Vector2 = at + Vector2(sx * size.x * 0.5, 0.0)
	var pos: Vector2 = start.lerp(to, eu) + Vector2(0.0, -d.spread_px * 0.4 * sin(eu * PI))
	var sc: float = lerpf(1.0, float(p["reach"]), eu)
	ci.draw_set_transform(pos, deg_to_rad(d.cone_deg) * sx * eu, Vector2.ONE * sc)
	_tube(ci, Vector2.ZERO, th, size.y + 2.0, fill, clampf((1.0 - eu) / 0.4, 0.0, 1.0))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _tube(ci: CanvasItem, c: Vector2, th: float, len: float, fill: Color, alpha: float) -> void:
	var r := Rect2(c - Vector2(th * 0.5, len * 0.5), Vector2(th, len))
	ci.draw_rect(Rect2(r.position + Vector2(3.0, 3.0), r.size), _a(Palette.PENCIL_SHADOW, 0.45 * alpha))
	ci.draw_rect(r, _a(fill.darkened(0.3), alpha))
	ci.draw_rect(Rect2(r.position + Vector2(th * 0.25, 0.0), Vector2(maxf(1.0, th * 0.2), len)), _a(Palette.WHITE_HOT, 0.6 * alpha))
	ci.draw_rect(r, _a(Palette.INK, alpha), false, 1.5)


static func _label(ci: CanvasItem, ctx: Dictionary, size: Vector2, alpha: float) -> void:
	var label: String = ctx.get("label", "")
	if label == "" or alpha <= 0.0:
		return
	var f: Font = Palette.mono()
	var px: int = int(size.y * LABEL_SHARE)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))


static func _fade(d: FxEffectData, u: float) -> float:
	return clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


## The family's player: the kit's FxPlayer, drawing this family's kinds beside the kit's.
class Player extends FxPlayer:
	func _draw_layer(ci: CanvasItem, grained: bool) -> void:
		if _done:
			return
		for f in plan.get("fx", []):
			var kind: StringName = f["kind"]
			if kind in FxDrawKit.KINDS:
				if (kind in FxDrawKit.GRAINED) == grained:
					FxDrawKit.draw(ci, plan, f, t, ctx)
			elif not grained:
				FxPeelAway.draw(ci, plan, f, t, ctx)
