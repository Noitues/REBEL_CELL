class_name FxRefuse
extends RefCounted
## ART-FX3 (FX3-A) family 4, refuse: the game says no (a card or wedge refused, a place refused, a price refused, nothing
## picked, a disabled reason, a move refused). Whisper: short, no debris, no screen shake, nothing moves. One pen X for
## every event, tuned per event in content/config/fx/families/refuse.tres (FxFamilyData: the `default` event plays when none
## is named; one FxEventData per event, ids refuse_<event>): a thin pink grease-pen X scrawled over the
## piece on twos, two strokes with an uneven line, held still for ~70 ms, then wiped with a short smear. The strokes
## are thin and the X sits small and off to one side, so the card name and the wedge number under it stay legible.
## Losing FX2 options (A wobble, C bump): ids refuse_a / _c in history.
## Plans come from FxKit.plan on the kit's tiers and these events. Pure and seeded (ctx.seed). Context: seed, at, poly
## (the refused piece's outline, host px), poly_color (the "no" ink, else the event's), budget.
## Per kind: size_px = the line (px), cone_deg = the strokes (1 or 2: whisper has no debris, so not `count`),
## spread_px = the X's size when there is no poly.

const PATH := "res://content/config/fx/families/refuse.tres"
const FAMILY := "refuse"
const KINDS: Array[StringName] = [&"rf_cross"]
## Shape constants: the pen's points per stroke and its wobble (px), the width's unevenness (share either way), each
## stroke's share of the life, where the hold ends and the wipe begins (share), the X's inset (share of the box) and
## its shove toward the lower right (share), the smear's width over the line's and alpha.
const PEN_POINTS := 6
const PEN_WOBBLE := 2.2
const UNEVEN := 0.35
const STROKE_SHARE := 0.13
const WIPE_AT := 0.727
const X_INSET := 0.26
const X_SHOVE := 0.1
const SMEAR_WIDTH := 3.0
const SMEAR_ALPHA := 0.3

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
	return FxKit.plan_event(event(v), ctx)


## Plays event `v` on `host`, or null when motion does not play (reduce effects, headless, an unknown event): the
## caller shows the end state. The family's kinds draw through FxPlayer's family-kind hook.
static func play(ctx: Dictionary, host: Control, own_input: bool = false, v: StringName = &"") -> FxPlayer:
	return FxKit.play_event(event(v), ctx, host, own_input, {"draw": Callable(FxRefuse, &"draw")})


## Draws effect `f` of plan `p` at real time `t` (the family's kinds; nothing outside its life).
static func draw(ci: CanvasItem, p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> void:
	var u: float = FxKit.drawn_u(p, f, t)[1]
	if u < 0.0 or u > 1.0 or f["kind"] != &"rf_cross":
		return
	var d: FxEffectData = f["data"]
	var ink: Color = ctx.get("poly_color", d.color)
	var wipe: float = clampf((u - WIPE_AT) / (1.0 - WIPE_AT), 0.0, 1.0)
	for s in cross(d, u, int(f["seed"]), outline(d, ctx)):
		var line: PackedVector2Array = s
		var from: int = int(floor(wipe * float(line.size() - 1)))
		if wipe > 0.0:
			# the smear: the wiped part is a faint wide streak that follows the wipe's head, then nothing
			var head: Vector2 = line[mini(from, line.size() - 1)]
			ci.draw_line(line[0], head, _a(ink, SMEAR_ALPHA * (1.0 - wipe)), d.size_px * SMEAR_WIDTH, true)
		for k in range(from, line.size() - 1):
			var w: float = d.size_px * (1.0 + UNEVEN * lerpf(-1.0, 1.0, FxKit.h(int(f["seed"]), k, 9)))
			ci.draw_line(line[k], line[k + 1], _a(ink, 0.95), w, true)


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


## The strokes at progress `u` (the first over the first STROKE_SHARE, the second the next; on twos by the caller): each
## a wobbly polyline corner to corner of the piece's inset box, shoved toward the lower right; seeded, still once drawn.
static func cross(d: FxEffectData, u: float, seed: int, poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var b: Rect2 = _bounds(poly)
	var ins: Vector2 = b.size * X_INSET
	var shove: Vector2 = b.size * X_SHOVE
	var ends: Array = [[b.position + ins + shove, b.end - ins + shove],
		[Vector2(b.end.x - ins.x, b.position.y + ins.y) + shove, Vector2(b.position.x + ins.x, b.end.y - ins.y) + shove]]
	var out: Array[PackedVector2Array] = []
	for s in clampi(roundi(d.cone_deg), 1, 2):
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


static func _a(c: Color, a: float) -> Color:
	return Color(c, c.a * a)
