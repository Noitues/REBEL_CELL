class_name FxRefuse
extends Resource
## ART-FX2 (FX2-A) family 4, refuse: the game says no (a card or wedge refused, a place refused, a price refused,
## nothing picked, a disabled reason, a move refused). Whisper: short, no debris, no screen shake; the refused piece
## itself may move (ctx.shake: its node, put back at the end). Three options for the critic panel, one FxEventData each
## in content/config/fx/families/refuse.tres (`variant` picks the one in play):
##   A wobble: the piece shakes its head (a damped side-to-side, like a tag held by one strip of tape) under a pink
##     outline that flashes and fades (sine timing).
##   B cross: a pink grease-pen X is scrawled over it on twos, two strokes, wobbly line, held, then gone; nothing
##     moves (drawn medium).
##   C bump: the piece is shoved a few px as if into a wall and springs back with an overshoot, two pairs of short
##     "nope" ticks pop at its sides (spring timing, rubber).
## Plans come from FxKit.plan on the kit's tiers and these options. Pure and seeded (ctx.seed). Context: seed, at,
## poly (the refused piece's outline, host px), shake (its node), poly_color (the "no" ink, else the option's), budget.
## Per kind: size_px = the move (px) / the line (px), cone_deg = the wobble's cycles, spread_px = the X's / ticks' size
## when there is no poly.

const PATH := "res://content/config/fx/families/refuse.tres"
const FAMILY := "refuse"
const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]
const KINDS: Array[StringName] = [&"rf_wobble", &"rf_cross", &"rf_bump", &"rf_ticks"]
## Shape constants: the pen's points per stroke and its wobble (px), the bump's shove share (of its life) and its
## spring's half-turns, the ticks' length (share of spread) and their gap off the piece (px), the X's inset (share).
const PEN_POINTS := 6
const PEN_WOBBLE := 2.2
const SHOVE := 0.22
const SPRING_HALF_TURNS := 3.0
const TICK_SHARE := 0.45
const TICK_GAP := 6.0
const X_INSET := 0.18
## B: each stroke's share of the life (the first, then the second; the rest is the hold and the wipe).
const STROKE_SHARE := 0.27
const OUTLINE_PX := 3.0

## The option in play (the critic panel's pick).
@export var variant: StringName = &"A"
## One event per option (ids refuse_a / _b / _c).
@export var options: Array[FxEventData] = []

static var _res: FxRefuse = null
static var _lang: FxConfigData = null


## The family's config (loaded from PATH on first use).
static func config() -> FxRefuse:
	if _res == null:
		_res = load(PATH) as FxRefuse
	return _res


## Uses `res` instead of the file (a lab or a test); null goes back to the file.
static func use_config(res: FxRefuse) -> void:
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


## Plays option `v` on `host`, or null when motion does not play: the caller shows the end state (the piece where
## it is, nothing drawn).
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


## How far the refused piece sits off its rest at real time `t` (px): A's head-shake, C's shove and spring, else 0.
static func piece_offset(p: Dictionary, t: float) -> Vector2:
	for f in p.get("fx", []):
		var kind: StringName = f["kind"]
		if kind != &"rf_wobble" and kind != &"rf_bump":
			continue
		var u: float = FxKit.fx_u(p, f, t)
		if u < 0.0 or u > 1.0:
			return Vector2.ZERO
		var d: FxEffectData = f["data"]
		if kind == &"rf_wobble":
			return Vector2(d.size_px * sin(u * TAU * d.cone_deg) * (1.0 - u), 0.0)
		var dir: Vector2 = Vector2.from_angle(deg_to_rad(d.cone_deg))
		if u < SHOVE:
			return dir * d.size_px * sin(u / SHOVE * PI * 0.5)
		var w: float = (u - SHOVE) / (1.0 - SHOVE)
		return dir * d.size_px * cos(w * PI * SPRING_HALF_TURNS) * (1.0 - w) * (1.0 - w)
	return Vector2.ZERO


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var kind: StringName = f["kind"]
	var u: float = FxKit.drawn_u(p, f, t)[1] if kind in [&"rf_cross", &"rf_ticks"] else FxKit.fx_u(p, f, t)
	if u < 0.0 or u > 1.0:
		return
	var d: FxEffectData = f["data"]
	var ink: Color = ctx.get("poly_color", d.color)
	var poly: PackedVector2Array = outline(d, ctx)
	match kind:
		&"rf_wobble", &"rf_bump":
			var off: Vector2 = piece_offset(p, t)
			var a: float = sqrt(clampf(1.0 - u, 0.0, 1.0))
			var moved := PackedVector2Array()
			for q in poly:
				moved.append(q + off)
			ci.draw_colored_polygon(moved, _a(ink, 0.14 * a))
			ci.draw_polyline(moved + PackedVector2Array([moved[0]]), _a(ink, a), OUTLINE_PX, true)
		&"rf_cross":
			for s in cross(d, u, int(f["seed"]), poly):
				ci.draw_polyline(s, _a(Palette.PENCIL_SHADOW, 0.5 * _fade(d, u)), d.size_px + 2.0, true)
				ci.draw_polyline(s, _a(ink, _fade(d, u)), d.size_px, true)
		&"rf_ticks":
			for s in ticks(d, u, poly):
				ci.draw_line(s[0], s[1], _a(ink, _fade(d, u)), d.size_px, true)


## The refused piece's outline (host px): ctx.poly, else a square `spread_px` round ctx.at.
static func outline(d: FxEffectData, ctx: Dictionary) -> PackedVector2Array:
	if ctx.has("poly") and (ctx["poly"] as PackedVector2Array).size() >= 3:
		return ctx["poly"]
	var at: Vector2 = ctx.get("at", Vector2.ZERO)
	var r: float = d.spread_px * 0.5
	return PackedVector2Array([at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(r, r), at + Vector2(-r, r)])


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


## B's strokes at progress `u` (the first over the first STROKE_SHARE, the second the next; on twos by the caller): each
## a wobbly polyline corner to corner of the piece's box, inset; seeded.
static func cross(d: FxEffectData, u: float, seed: int, poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var b: Rect2 = _bounds(poly).grow_individual(0.0, 0.0, 0.0, 0.0)
	var ins: Vector2 = b.size * X_INSET
	var ends: Array = [[b.position + ins, b.end - ins], [Vector2(b.end.x - ins.x, b.position.y + ins.y), Vector2(b.position.x + ins.x, b.end.y - ins.y)]]
	var out: Array[PackedVector2Array] = []
	for s in 2:
		var w: float = clampf((u - STROKE_SHARE * s) / STROKE_SHARE, 0.0, 1.0)
		if w <= 0.0:
			continue
		var a: Vector2 = ends[s][0]
		var e: Vector2 = ends[s][1]
		var n: Vector2 = (e - a).normalized().orthogonal()
		var line := PackedVector2Array()
		var last: int = maxi(1, ceili(w * (PEN_POINTS - 1)))
		for k in last + 1:
			var q: float = minf(float(k) / (PEN_POINTS - 1), w)
			var jit: float = 0.0 if k == 0 else lerpf(-PEN_WOBBLE, PEN_WOBBLE, FxKit.h(seed, s * 16 + k))
			line.append(a.lerp(e, q) + n * jit)
		out.append(line)
	return out


## C's ticks at progress `u`: two short strokes each side of the piece's box, angled out, popping on (on twos).
static func ticks(d: FxEffectData, u: float, poly: PackedVector2Array) -> Array:
	var b: Rect2 = _bounds(poly)
	var len: float = minf(b.size.y, d.spread_px) * TICK_SHARE * clampf(u / 0.3, 0.0, 1.0)
	var c: Vector2 = b.get_center()
	var out: Array = []
	for side in [-1.0, 1.0]:
		var x: float = c.x + side * (b.size.x * 0.5 + TICK_GAP)
		for k in 2:
			var y: float = c.y + (float(k) - 0.5) * b.size.y * 0.35
			var v: Vector2 = Vector2(side, (float(k) - 0.5) * 1.2).normalized()
			out.append([Vector2(x, y), Vector2(x, y) + v * len])
	return out


static func _fade(d: FxEffectData, u: float) -> float:
	return clampf((1.0 - u) / d.fade_share, 0.0, 1.0) if d.fade_share > 0.0 else 1.0


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


## The family's player: the kit's FxPlayer, drawing this family's kinds and moving the refused piece by
## `piece_offset` (never a screen shake: Whisper has none).
class Player extends FxPlayer:
	func _apply_shake() -> void:
		var off: Vector2 = FxRefuse.piece_offset(plan, t)
		for n in _shakes.size():
			if is_instance_valid(_shakes[n]):
				_shakes[n].set("position", _rests[n] + off)

	func _draw_layer(ci: CanvasItem, grained: bool) -> void:
		if _done:
			return
		for f in plan.get("fx", []):
			var kind: StringName = f["kind"]
			if kind in FxDrawKit.KINDS:
				if (kind in FxDrawKit.GRAINED) == grained:
					FxDrawKit.draw(ci, plan, f, t, ctx)
			elif not grained:
				FxRefuse.draw(ci, plan, f, t, ctx)
