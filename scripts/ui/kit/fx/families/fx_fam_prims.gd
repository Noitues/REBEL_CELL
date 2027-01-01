class_name FxFamPrims
extends RefCounted
## FX2-B / FX4 (ART-FX2): the one prims file of the 2D effect families (FX4: batch E's timeline helpers moved here).
## A family keeps its options as FxEventData (one per event and option) and plans them with FxKit's own timing
## (`plan_of`: tier caps, budget fit, hit-stop, shake, drawn frames on twos), then describes each frame as a list of
## draw primitives (`line`, `poly`, `circle`, `rect`, `text`) that `render` draws. The primitives are plain data, so
## a test can check them (same seed, same show; still once drawn; debris within the tier). Pure: no RNG, no nodes.
## A primitive tagged `debris` counts toward its tier's debris cap.

const MS := 1000.0
## Shape constants (geometry, not tuning): the step (px) paths are resampled at for a hand-drawn wobble, the knots
## of its noise (every N samples) and the segments of a full circle.
const WOBBLE_STEP := 6.0
const WOBBLE_KNOT := 4
const CIRCLE_SEGMENTS := 40


## The FxKit plan of event `e` (an FxEventData from a family's FxFamilyData) for `ctx`: FxKit.plan_event (the kit's
## tiers, budget fit, hit-stop, shake). Empty when null.
static func plan_of(e: FxEventData, ctx: Dictionary) -> Dictionary:
	return FxKit.plan_event(e, ctx)


## FX4 (from batch E's player): the phase names of a timeline, in order (anticipation, hit-stop, impact, settle).
const PHASES: Array[StringName] = [&"ant", &"hit", &"imp", &"set"]


## The phase lengths (s) of plan `p`: {ant, hit, imp, set, total} (all 0 for an empty plan).
static func times_of(p: Dictionary) -> Dictionary:
	return {&"ant": float(p.get("a", 0.0)), &"hit": float(p.get("h", 0.0)), &"imp": float(p.get("i", 0.0)),
		&"set": float(p.get("s", 0.0)), &"total": float(p.get("total", 0.0))}


## The timeline of event `o` played now: FxKit.plan_event's phases (budget `budget_s`, <= 0: its budget entry's; `beats`
## times its tier's longest) as `times_of`. total 0 when there is no time to play.
static func timeline(o: FxEventData, budget_s: float = -1.0, beats: int = 1) -> Dictionary:
	var c: Dictionary = {"beats": beats}
	if budget_s > 0.0:
		c["budget"] = budget_s
	return times_of(FxKit.plan_event(o, c))


## The phase at real time `at` of a timeline and its linear progress in it: [phase index 0..3, u 0..1] (past the end:
## [3, 1]). An empty phase is skipped.
static func phase_at(tl: Dictionary, at: float) -> Array:
	var t0: float = 0.0
	for i in PHASES.size():
		var len_: float = float(tl[PHASES[i]])
		if len_ > 0.0 and at < t0 + len_:
			return [i, clampf((at - t0) / len_, 0.0, 1.0)]
		t0 += len_
	return [PHASES.size() - 1, 1.0]


## The start (s) of phase `i` in a timeline.
static func phase_start(tl: Dictionary, i: int) -> float:
	var t0: float = 0.0
	for k in i:
		t0 += float(tl[PHASES[k]])
	return t0


## `u` 0..1 eased with a Tween transition and ease (overshoots allowed: back and elastic spring past their end).
static func eased(u: float, trans: int, ease_: int) -> float:
	return Tween.interpolate_value(0.0, 1.0, clampf(u, 0.0, 1.0), 1.0, trans as Tween.TransitionType, ease_ as Tween.EaseType)


## `u` stepped to the drawn frames of `fps` over `len_s` seconds ("on twos": a stroke is laid in steps, then holds).
static func stepped(u: float, len_s: float, fps: float) -> float:
	if fps <= 0.0 or len_s <= 0.0:
		return clampf(u, 0.0, 1.0)
	var frames: float = maxf(1.0, ceilf(len_s * fps))
	return clampf(floorf(clampf(u, 0.0, 1.0) * frames) / frames, 0.0, 1.0)


## A decaying seeded shake (px) `since` s after its start: two sines at `hz` under exp(-decay * since), cut to zero by
## `end_s`, held to `cap` px.
static func shake_of(seed: int, peak: float, hz: float, decay: float, since: float, end_s: float, cap: float) -> Vector2:
	if since < 0.0 or since >= end_s or peak <= 0.0:
		return Vector2.ZERO
	var amp: float = minf(peak, cap) * exp(-decay * since) * (1.0 - since / end_s)
	var ph: float = FxKit.h(seed, 71) * TAU
	return Vector2(sin(since * hz * TAU + ph), cos(since * hz * TAU * 1.37 + ph * 0.5)) * amp


## True when option `e` plays now (its budget entry live: effects on, a display or force_live).
static func live(e: FxEventData) -> bool:
	return e != null and Motion.live(e.budget_motion)


## The effect of kind `kind` in plan `p` (empty when none).
static func fx_of(p: Dictionary, kind: StringName) -> Dictionary:
	for f in p.get("fx", []):
		if StringName(f["kind"]) == kind:
			return f
	return {}


## Effect `f`'s progress at `t` on its drawn frames (on twos): stepped while it plays, -1 before, > 1 after.
static func drawn(p: Dictionary, f: Dictionary, t: float) -> float:
	return float(FxKit.drawn_u(p, f, t)[1])


## Effect `f`'s smooth progress at `t` (FxKit.fx_u).
static func smooth(p: Dictionary, f: Dictionary, t: float) -> float:
	return FxKit.fx_u(p, f, t)


## The data of effect `f`.
static func data(f: Dictionary) -> FxEffectData:
	return f["data"] as FxEffectData


static func line(pts: PackedVector2Array, c: Color, w: float, debris: bool = false) -> Dictionary:
	return {"k": &"line", "pts": pts, "c": c, "w": w, "debris": debris}


static func poly(pts: PackedVector2Array, c: Color, debris: bool = false) -> Dictionary:
	return {"k": &"poly", "pts": pts, "c": c, "debris": debris}


static func circle(at: Vector2, r: float, c: Color, debris: bool = false) -> Dictionary:
	return {"k": &"circle", "at": at, "r": r, "c": c, "debris": debris}


static func rect(r: Rect2, c: Color, rot: float = 0.0, debris: bool = false) -> Dictionary:
	return {"k": &"rect", "r": r, "c": c, "rot": rot, "debris": debris}


## Text `s` centred on `at` (its baseline box), `px` tall, turned `rot` (rad) and scaled `sc`, with an outline `ow`
## px wide in `oc` (0: none).
static func text(at: Vector2, s: String, px: int, c: Color, rot: float = 0.0, sc: float = 1.0, oc: Color = Palette.CLEAR,
		ow: int = 0, debris: bool = false) -> Dictionary:
	return {"k": &"text", "at": at, "s": s, "px": px, "c": c, "rot": rot, "sc": sc, "oc": oc, "ow": ow, "debris": debris}


## An FxKit effect `f` of plan `p` drawn by FxDrawKit at `t` (the sticker a family carries over from FX1b).
static func fxkit(p: Dictionary, f: Dictionary, t: float, ctx: Dictionary) -> Dictionary:
	return {"k": &"fxkit", "p": p, "f": f, "t": t, "ctx": ctx, "c": Palette.NO_TINT, "debris": false}


## How many primitives in `prims` are debris.
static func debris_n(prims: Array) -> int:
	var n: int = 0
	for d in prims:
		if bool(d.get("debris", false)):
			n += 1
	return n


## Draws `prims` on `ci` in order.
static func render(ci: CanvasItem, prims: Array, font: Font = null) -> void:
	var f: Font = font if font != null else Palette.mono()
	for d in prims:
		var c: Color = d["c"]
		if c.a <= 0.0:
			continue
		match StringName(d["k"]):
			&"line":
				var pts: PackedVector2Array = d["pts"]
				if pts.size() >= 2:
					ci.draw_polyline(pts, c, float(d["w"]), true)
			&"poly":
				var pp: PackedVector2Array = d["pts"]
				if pp.size() >= 3:
					ci.draw_colored_polygon(pp, c)
			&"circle":
				ci.draw_circle(d["at"], float(d["r"]), c)
			&"rect":
				var r: Rect2 = d["r"]
				ci.draw_set_transform(r.get_center(), float(d["rot"]), Vector2.ONE)
				ci.draw_rect(Rect2(-r.size * 0.5, r.size), c)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			&"fxkit":
				FxDrawKit.draw(ci, d["p"], d["f"], float(d["t"]), d["ctx"])
			&"text":
				var px: int = int(d["px"])
				var s: String = d["s"]
				var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				var sc: float = float(d["sc"])
				ci.draw_set_transform(d["at"], float(d["rot"]), Vector2(sc, sc))
				var o := Vector2(-w * 0.5, px * 0.36)
				if int(d["ow"]) > 0 and Color(d["oc"]).a > 0.0:
					ci.draw_string_outline(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(d["ow"]), d["oc"])
				ci.draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## `c` with alpha times `a`.
static func fade(c: Color, a: float) -> Color:
	return Color(c, c.a * clampf(a, 0.0, 1.0))


## Expo ease-out (arrive).
static func out_expo(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return 1.0 if x >= 1.0 else 1.0 - pow(2.0, -10.0 * x)


## Cubic ease-in (leave, rush).
static func in_cubic(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return x * x * x


## Back-out with overshoot `s` (a sticker landing, a spring).
static func back_out(u: float, s: float = 1.70158) -> float:
	var x: float = clampf(u, 0.0, 1.0) - 1.0
	return 1.0 + x * x * ((s + 1.0) * x + s)


## A damped spring from 0 to 1 (physical toys): `bounces` half-waves under an exponential decay.
static func spring(u: float, bounces: float = 2.5, decay: float = 6.0) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return 1.0 - exp(-decay * x) * cos(PI * bounces * x)


## Polyline length.
static func length(pts: PackedVector2Array) -> float:
	var l: float = 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


## `pts` resampled every `step` px (its ends kept).
static func resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2:
		return pts
	out.append(pts[0])
	var carry: float = 0.0
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var seg: float = a.distance_to(b)
		var d: float = step - carry
		while d < seg:
			out.append(a.lerp(b, d / seg))
			d += step
		carry = seg - (d - step)
	if out[out.size() - 1].distance_to(pts[pts.size() - 1]) > 0.5:
		out.append(pts[pts.size() - 1])
	return out


## A smooth seeded noise -1..1 at sample `i` (value noise on knots every WOBBLE_KNOT samples).
static func noise(seed: int, i: int, lane: int = 0) -> float:
	var k: int = floori(float(i) / WOBBLE_KNOT)
	var fr: float = float(i - k * WOBBLE_KNOT) / WOBBLE_KNOT
	var a: float = FxKit.h(seed, k, lane) * 2.0 - 1.0
	var b: float = FxKit.h(seed, k + 1, lane) * 2.0 - 1.0
	return lerpf(a, b, fr * fr * (3.0 - 2.0 * fr))


## `pts` resampled and pushed off its line by up to `amp` px of seeded smooth noise: an imperfect hand line that is
## the same for the same seed (it never moves once drawn).
static func wobble(pts: PackedVector2Array, seed: int, amp: float, lane: int = 0) -> PackedVector2Array:
	var r: PackedVector2Array = resample(pts, WOBBLE_STEP)
	var out := PackedVector2Array()
	for i in r.size():
		var a: Vector2 = r[maxi(0, i - 1)]
		var b: Vector2 = r[mini(r.size() - 1, i + 1)]
		var n: Vector2 = (b - a).orthogonal().normalized() if a.distance_to(b) > 0.01 else Vector2.ZERO
		out.append(r[i] + n * noise(seed, i, lane) * amp)
	return out


## The first share `u` (0..1, by length) of polyline `pts`, its end interpolated.
static func partial(pts: PackedVector2Array, u: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2 or u <= 0.0:
		return out
	var want: float = length(pts) * clampf(u, 0.0, 1.0)
	out.append(pts[0])
	var acc: float = 0.0
	for i in range(1, pts.size()):
		var seg: float = pts[i - 1].distance_to(pts[i])
		if acc + seg >= want:
			out.append(pts[i - 1].lerp(pts[i], (want - acc) / maxf(seg, 0.0001)))
			return out
		acc += seg
		out.append(pts[i])
	return out


## The piece of `pts` from share `u0` to `u1` (by length).
static func sub(pts: PackedVector2Array, u0: float, u1: float) -> PackedVector2Array:
	var head: PackedVector2Array = partial(pts, u1)
	if u0 <= 0.0:
		return head
	var skip: float = length(pts) * clampf(u0, 0.0, 1.0)
	var out := PackedVector2Array()
	var acc: float = 0.0
	for i in range(1, head.size()):
		var seg: float = head[i - 1].distance_to(head[i])
		if out.is_empty() and acc + seg >= skip:
			out.append(head[i - 1].lerp(head[i], (skip - acc) / maxf(seg, 0.0001)))
		if not out.is_empty():
			out.append(head[i])
		acc += seg
	return out


## The point share `u` (0..1, by length) along `pts`.
static func along(pts: PackedVector2Array, u: float) -> Vector2:
	var pp: PackedVector2Array = partial(pts, u)
	return pp[pp.size() - 1] if pp.size() > 0 else (pts[0] if pts.size() > 0 else Vector2.ZERO)


## The points of an arc round `c` (radius `r`) from angle `a0` sweeping `sweep` rad.
static func arc(c: Vector2, r: float, a0: float, sweep: float) -> PackedVector2Array:
	var n: int = maxi(4, ceili(CIRCLE_SEGMENTS * absf(sweep) / TAU))
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(c + Vector2.from_angle(a0 + sweep * float(i) / n) * r)
	return out


## `poly` closed (its first point again at the end).
static func closed(poly: PackedVector2Array) -> PackedVector2Array:
	var out := poly.duplicate()
	if poly.size() > 0:
		out.append(poly[0])
	return out


## `poly` pushed out from its centroid by `px`.
static func inflate(poly: PackedVector2Array, px: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for v in poly:
		c += v
	c /= maxf(1.0, poly.size())
	var out := PackedVector2Array()
	for v in poly:
		out.append(v + (v - c).normalized() * px)
	return out


## The centroid (vertex mean) of `poly`.
static func centre(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in poly:
		c += v
	return c / maxf(1.0, poly.size())


## A rect of `size` centred on `at`, turned `rot`, as a polygon.
static func quad(at: Vector2, size: Vector2, rot: float) -> PackedVector2Array:
	var h: Vector2 = size * 0.5
	var out := PackedVector2Array()
	for v in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		out.append(at + (v as Vector2).rotated(rot))
	return out


## The variable-width stroke of `pts` as segments: width `w0` at its start to `w1` at point `n_total` - 1 (the whole
## stroke's length in points, so a part drawn so far keeps the widths it will have: a drawn line never changes).
static func taper(pts: PackedVector2Array, c: Color, w0: float, w1: float, n_total: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n: int = pts.size()
	var span: float = maxf(1.0, (n_total if n_total > 0 else n) - 1)
	for i in range(1, n):
		var w: float = lerpf(w0, w1, minf(1.0, float(i) / span))
		out.append(line(PackedVector2Array([pts[i - 1], pts[i]]), c, w))
		out.append(circle(pts[i], w * 0.5, c))
	return out
