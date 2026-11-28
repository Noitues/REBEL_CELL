class_name FxStickerSlap
extends Resource
## ART-FX2 (FX2-A) family 1, sticker_slap: a sticker lands (block, status stamps guard / mark / virus, RETAKEN,
## BOUGHT / SOLD, CREW, brief, outcome and crew result stickers, GO / STAY, heat tag). Three options for the critic
## panel, one FxEventData each in content/config/fx/families/sticker_slap.tres (`variant` picks the one in play):
##   A drop: falls from above, its shadow closing in under it, lands flat with a hard squash, comic impact lines,
##     back-out settle (zine slap; ease-in fall, expo contact).
##   B press: laid by hand like vinyl: unrolls from its top edge, a thumb press, the air bubbles pushed out to the
##     edges, a gloss sweep (smooth sine, no impact lines, no shake).
##   C flick: flicked in spinning from the side, skids to a stop leaving grease scuffs, kicks up paper flecks, wobbles
##     on a spring (linear flight, friction skid).
## Plans come from FxKit.plan (tier caps, budget fit) on a language of the kit's tiers and these options; the player
## draws the family's kinds and hands the kit's own (FxDrawKit.KINDS) to FxDrawKit. Pure and seeded (ctx.seed).
## Context (host-local px): seed, at (where it lands), from (optional: where it comes from), size, label (translated),
## poly_color (the owner's colour: the sticker's body), paint (optional: the owner's real sticker), budget, shake.
## The body fields of each option's event are read per kind: reach_px = A the lift (share of size) / C the spin
## (turns); knock = A, B the squash / C the skid (share of the width).

const PATH := "res://content/config/fx/families/sticker_slap.tres"
const FAMILY := "sticker_slap"
const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]
const KINDS: Array[StringName] = [&"ss_drop", &"ss_lines", &"ss_roll", &"ss_bubbles", &"ss_flick", &"ss_scuff", &"ss_flecks"]
## Shape constants (geometry, not tuning): the tag's chamfer (share of its height), the size of the label (share of
## its height), the roll's thickness (share of the height), the gloss band's width (share of the width), the
## tilt every sticker keeps at rest (deg, seeded either way), C's wobble half-turns, the flecks' fall (px).
const CHAMFER := 0.18
const LABEL_SHARE := 0.5
const ROLL_SHARE := 0.3
const GLOSS_W := 0.22
const REST_TILT_DEG := 4.0
const WOBBLE_HALF_TURNS := 3.0
const FLECK_FALL := 26.0

## The option in play (the critic panel's pick).
@export var variant: StringName = &"A"
## One event per option (ids sticker_slap_a / _b / _c).
@export var options: Array[FxEventData] = []

static var _res: FxStickerSlap = null
static var _lang: FxConfigData = null


## The family's config (loaded from PATH on first use).
static func config() -> FxStickerSlap:
	if _res == null:
		_res = load(PATH) as FxStickerSlap
	return _res


## Uses `res` instead of the file (a lab or a test); null goes back to the file.
static func use_config(res: FxStickerSlap) -> void:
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


## Plays option `v` on `host`, or null when motion does not play (reduce effects, headless, an unknown option): the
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
	fp.name = "Fx_%s" % String(event_id(v))
	host.add_child(fp)
	fp.start(p, ctx)
	return fp


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.drawn_u(p, f, t)[1] if kind in [&"ss_lines", &"ss_scuff"] else FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var seed: int = f["seed"]
	if not ctx.has("size"):
		# the body (the first effect) sets the sticker's size for the lines, scuffs and flecks round it
		ctx = ctx.duplicate()
		ctx["size"] = size_of(p["fx"][0]["data"], ctx)
	match kind:
		&"ss_drop", &"ss_roll", &"ss_flick":
			var pose: Dictionary = body(p, f, t, ctx)
			_draw_body(ci, d, pose, ctx)
		&"ss_lines":
			_lines(ci, d, u, seed, int(f["count"]), ctx)
		&"ss_bubbles":
			for b in bubbles(d, u, seed, int(f["count"]), size_of(d, ctx)):
				var at: Vector2 = Vector2(ctx.get("at", Vector2.ZERO))
				ci.draw_set_transform(at, rest_tilt(int(p["seed"])), Vector2.ONE)
				ci.draw_circle(b[0], d.size_px * float(b[1]), _a(d.color, 0.7 * float(b[1])))
				ci.draw_arc(b[0], d.size_px * float(b[1]), 0.0, TAU, 12, _a(d.color_2, 0.5 * float(b[1])), 1.0, true)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		&"ss_scuff":
			_scuff(ci, d, u, seed, ctx)
		&"ss_flecks":
			for q in flecks(d, u, seed, int(f["count"]), ctx):
				ci.draw_colored_polygon(q, _a(d.color, _fade(d, u)))
				ci.draw_polyline(q + PackedVector2Array([q[0]]), _a(d.color_2, _fade(d, u)), 1.0, true)


## The sticker's body at real time `t`: {pos, rot, sc (scale), lift (0..1: how high off the paper), laid (0..1: the
## share unrolled, B), press (0..1: the thumb, B), gloss (-1 none, else 0..1 across, B)}.
static func body(p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> Dictionary:
	var kind: StringName = f["kind"]
	var d: FxEffectData = f["data"]
	var seed: int = p["seed"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = size_of(d, ctx)
	var pose: Array = FxKit.body_pose(p, t)
	var ph: int = pose[0]
	var eu: float = FxKit.ease_phase(p, ph, pose[1])
	var rest: float = rest_tilt(seed)
	var out: Dictionary = {"pos": at, "rot": rest, "sc": Vector2.ONE, "lift": 0.0, "laid": 1.0, "press": 0.0, "gloss": -1.0}
	var squash: float = p["knock"]
	match kind:
		&"ss_drop":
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
				FxEffectData.Phase.SETTLE:
					var bounce: float = sin(clampf(pose[1], 0.0, 1.0) * PI) * squash * 0.35
					out["sc"] = Vector2(1.0 - bounce, 1.0 + bounce)
					out["rot"] = rest + tilt0 * 0.12 * (1.0 - eu)
		&"ss_roll":
			match ph:
				FxEffectData.Phase.ANTICIPATION:
					out["laid"] = eu
					out["sc"] = Vector2.ONE * lerpf(1.06, 1.0, clampf(eu * 3.0, 0.0, 1.0))
					out["lift"] = 1.0 - eu
				FxEffectData.Phase.IMPACT:
					out["press"] = sin(clampf(pose[1], 0.0, 1.0) * PI)
					out["sc"] = Vector2.ONE * (1.0 - squash * out["press"])
				FxEffectData.Phase.SETTLE:
					out["gloss"] = eu
		&"ss_flick":
			var dir: Vector2 = aim(ctx, seed)
			var skid: float = size.x * squash
			var start: Vector2 = at - dir * d.spread_px
			var turns: float = float(p["reach"]) * (1.0 if FxKit.h(seed, 6) > 0.5 else -1.0)
			match ph:
				FxEffectData.Phase.ANTICIPATION:
					out["pos"] = start.lerp(at - dir * skid, eu)
					out["rot"] = rest + turns * TAU * (1.0 - eu)
					out["lift"] = 1.0 - eu
				FxEffectData.Phase.IMPACT:
					out["pos"] = (at - dir * skid).lerp(at, eu)
					out["rot"] = rest + deg_to_rad(d.cone_deg) * sin(float(pose[1]) * TAU * 3.0) * (1.0 - eu)
				FxEffectData.Phase.SETTLE:
					out["rot"] = rest + deg_to_rad(d.cone_deg) * 1.5 * sin(float(pose[1]) * PI * WOBBLE_HALF_TURNS) * (1.0 - float(pose[1]))
	return out


## The tilt every sticker keeps at rest (rad, seeded).
static func rest_tilt(seed: int) -> float:
	return deg_to_rad(lerpf(-REST_TILT_DEG, REST_TILT_DEG, FxKit.h(seed, 3)))


## Where a flicked sticker comes from: ctx.from -> at, else a seeded side (never straight down).
static func aim(ctx: Dictionary, seed: int) -> Vector2:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var from: Vector2 = ctx.get("from", at)
	if from.distance_to(at) > 1.0:
		return (at - from).normalized()
	return Vector2(1.0 if FxKit.h(seed, 8) > 0.5 else -1.0, lerpf(-0.35, 0.2, FxKit.h(seed, 9))).normalized()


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


## The air bubbles of B at progress `u`: [[pos (tag-local), share 0..1 (its size and alpha)], ...]: born inside the
## tag, each pushed out to its nearest side edge, gone as it gets there.
static func bubbles(d: FxEffectData, u: float, seed: int, count: int, size: Vector2) -> Array:
	var out: Array = []
	for k in count:
		var p0 := Vector2(lerpf(-0.32, 0.32, FxKit.h(seed, k, 1)) * size.x, lerpf(-0.3, 0.3, FxKit.h(seed, k, 2)) * size.y)
		var to := Vector2(signf(p0.x) * size.x * 0.5, p0.y)
		if absf(p0.y) / size.y > absf(p0.x) / size.x:
			to = Vector2(p0.x, signf(p0.y) * size.y * 0.5)
		var lag: float = FxKit.h(seed, k, 3) * 0.3
		var w: float = clampf((u - lag) / (1.0 - lag), 0.0, 1.0)
		if w >= 1.0:
			continue
		out.append([p0.lerp(to, w * w), 1.0 - w * 0.6])
	return out


## C's paper flecks at progress `u`: one quad each, kicked on along the skid in the cone, tumbling and falling.
static func flecks(d: FxEffectData, u: float, seed: int, count: int, ctx: Dictionary) -> Array[PackedVector2Array]:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var dir: Vector2 = aim(ctx, seed)
	var out: Array[PackedVector2Array] = []
	var front: Vector2 = at + dir * size_of(d, ctx).x * 0.45
	for k in count:
		var ang: float = dir.angle() + deg_to_rad(d.cone_deg) * (FxKit.h(seed, k, 1) - 0.5)
		var sp: float = d.spread_px * lerpf(0.5, 1.0, FxKit.h(seed, k, 2))
		var e: float = 1.0 - pow(1.0 - u, 2.0)
		var c: Vector2 = front + Vector2.from_angle(ang) * sp * e + Vector2(0.0, FLECK_FALL * u * u)
		var spin: float = FxKit.h(seed, k, 3) * TAU + u * TAU * lerpf(1.0, 3.0, FxKit.h(seed, k, 4))
		var s: float = d.size_px * lerpf(0.6, 1.0, FxKit.h(seed, k, 5))
		var q := PackedVector2Array()
		for j in 4:
			q.append(c + Vector2.from_angle(spin + j * TAU / 4.0) * s * (1.0 if j % 2 == 0 else 0.55))
		out.append(q)
	return out


static func _fade(d: FxEffectData, u: float) -> float:
	return clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0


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
	var laid: float = b["laid"]
	# the shadow: far and soft while it is in the air, tight once it is down
	ci.draw_set_transform(pos + Vector2(3.0, 4.0) + Vector2(10.0, 22.0) * lift, rot, sc * (1.0 + 0.12 * lift))
	if laid >= 1.0:
		ci.draw_colored_polygon(die, _a(Palette.PENCIL_SHADOW, 0.35 + 0.2 * (1.0 - lift)))
	else:
		# B mid-roll: only the laid part and the tube cast a shadow
		var laid_die: PackedVector2Array = FxDrawKit.clip_half(die, Vector2(0.0, -size.y * 0.5 + size.y * laid), Vector2(0.0, 1.0))
		if laid_die.size() >= 3:
			ci.draw_colored_polygon(laid_die, _a(Palette.PENCIL_SHADOW, 0.45))
	ci.draw_set_transform(pos, rot, sc)
	if laid < 1.0:
		_draw_rolling(ci, d, poly, die, size, laid, fill)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	ci.draw_colored_polygon(die, d.color_2)
	ci.draw_colored_polygon(poly, fill)
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), Palette.INK, 2.0, true)
	_label(ci, ctx, size, 1.0)
	var press: float = b["press"]
	if press > 0.0:
		ci.draw_circle(Vector2(size.x * 0.08, size.y * 0.05), size.y * 0.42, _a(Palette.WHITE_HOT, 0.22 * press))
	var g: float = b["gloss"]
	if g >= 0.0:
		var x: float = lerpf(-size.x * 0.75, size.x * 0.75, g)
		var band: PackedVector2Array = FxDrawKit.clip_half(poly, Vector2(x + size.x * GLOSS_W * 0.5, 0.0), Vector2(1.0, -0.4).normalized())
		band = FxDrawKit.clip_half(band, Vector2(x - size.x * GLOSS_W * 0.5, 0.0), Vector2(-1.0, 0.4).normalized())
		if band.size() >= 3:
			ci.draw_colored_polygon(band, _a(Palette.WHITE_HOT, 0.35 * sin(g * PI)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## B mid-roll: the laid top part flat, the rest a tube at its edge (its back showing, a highlight on it).
static func _draw_rolling(ci: CanvasItem, d: FxEffectData, poly: PackedVector2Array, die: PackedVector2Array, size: Vector2,
		laid: float, fill: Color) -> void:
	var edge: float = -size.y * 0.5 + size.y * laid
	var flat: PackedVector2Array = FxDrawKit.clip_half(die, Vector2(0.0, edge), Vector2(0.0, 1.0))
	if flat.size() >= 3:
		ci.draw_colored_polygon(flat, d.color_2)
		var inner: PackedVector2Array = FxDrawKit.clip_half(poly, Vector2(0.0, edge), Vector2(0.0, 1.0))
		if inner.size() >= 3:
			ci.draw_colored_polygon(inner, fill)
			ci.draw_polyline(inner, Palette.INK, 2.0, true)
	var th: float = size.y * ROLL_SHARE * (1.0 - laid) + 3.0
	var w: float = size.x + d.size_px * 2.0
	var tube := Rect2(Vector2(-w * 0.5, edge - th * 0.5), Vector2(w, th))
	ci.draw_rect(Rect2(tube.position + Vector2(2.0, th * 0.9), tube.size), _a(Palette.PENCIL_SHADOW, 0.45))
	ci.draw_rect(tube, d.color_2)
	ci.draw_rect(Rect2(tube.position + Vector2(0.0, th * 0.55), Vector2(w, th * 0.45)), fill.darkened(0.25))
	ci.draw_rect(Rect2(tube.position + Vector2(0.0, th * 0.15), Vector2(w, maxf(1.0, th * 0.18))), _a(Palette.WHITE_HOT, 0.8))
	ci.draw_rect(tube, Palette.INK, false, 1.5)


static func _label(ci: CanvasItem, ctx: Dictionary, size: Vector2, alpha: float) -> void:
	var label: String = ctx.get("label", "")
	if label == "":
		return
	var f: Font = Palette.mono()
	var px: int = int(size.y * LABEL_SHARE)
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _a(Palette.INK, alpha))


## A: the comic impact lines, round the tag's edge, drawn out on twos, then the inner ends chase out and they are gone.
static func _lines(ci: CanvasItem, d: FxEffectData, u: float, seed: int, count: int, ctx: Dictionary) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = size_of(d, ctx)
	var grow: float = clampf(u / 0.4, 0.0, 1.0)
	var chase: float = clampf((u - 0.45) / 0.55, 0.0, 1.0)
	for k in count:
		var ang: float = (float(k) + lerpf(-0.3, 0.3, FxKit.h(seed, k))) / float(count) * TAU
		var v := Vector2.from_angle(ang)
		var r0: float = (size * 0.5 + Vector2.ONE * d.size_px * 2.0).length() * 0.92
		var len: float = d.spread_px * lerpf(0.55, 1.0, FxKit.h(seed, k, 1))
		var a: Vector2 = at + Vector2(v.x * r0, v.y * r0 * size.y / size.x * 1.25)
		var p0: Vector2 = a + v * len * chase
		var p1: Vector2 = a + v * len * grow
		if p0.distance_to(p1) > 0.5:
			ci.draw_line(p0, p1, d.color, d.size_px, true)


## C: the grease scuffs the skid leaves (laid as the sticker passes, on twos, then they hold and fade).
static func _scuff(ci: CanvasItem, d: FxEffectData, u: float, seed: int, ctx: Dictionary) -> void:
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var size: Vector2 = size_of(d, ctx)
	var dir: Vector2 = aim(ctx, seed)
	var nrm := Vector2(-dir.y, dir.x)
	var lay: float = clampf(u / 0.4, 0.0, 1.0)
	var alpha: float = _fade(d, u)
	for k in 3:
		var off: float = lerpf(-0.32, 0.32, (float(k) + FxKit.h(seed, k) * 0.6) / 3.0) * size.y
		var a: Vector2 = at - dir * (size.x * 0.5 + d.spread_px) + nrm * off
		var b: Vector2 = at - dir * size.x * 0.4 + nrm * (off + lerpf(-2.0, 2.0, FxKit.h(seed, k, 2)))
		ci.draw_line(a, a.lerp(b, lay), _a(d.color, alpha), d.size_px * lerpf(0.7, 1.2, FxKit.h(seed, k, 3)), true)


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
				FxStickerSlap.draw(ci, plan, f, t, ctx)
