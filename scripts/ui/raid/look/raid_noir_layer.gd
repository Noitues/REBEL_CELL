class_name RaidNoirLayer
extends Control
## A-196 raid noir side version (RaidLook noir_*, behind RaidLook.noir): the raid route drawn as glowing data
## ribbons over the darkened city, after the user's night reference (dark slate blocks, cyan and pink strands along
## the route streets with traffic running on them, their light spilling onto the wet road, a holo ring stack at each
## stop). Drawn additive, over the city's picture and under the board, the stop marks and the panels, so it never
## hides information. View only: RaidLookSkin fills `legs`, `ends` and `rings` (Call Down); the layer only animates
## its own clock.

const NODE_NAME := "RaidNoir"
## Points round a holo ring.
const RING_POINTS := 72
## Corners straighter than this (radians) are not filleted.
const STRAIGHT := 0.05
## The most street corners looked at for node spots (the look's noir_nodes_max of them on screen are kept).
const CORNERS_CAP := 64

var look: RaidLook = RaidLook.shared()
## The route legs: [{pts: PackedVector2Array (layer px), k: float (strength 0-1)}].
var legs: Array[Dictionary] = []
## The stop layer whose off-map ends' paths (RaidStopMarksLayer.end_paths, as it last drew them) are drawn at
## RaidLook noir_end_k.
var ends_src: RaidStopMarksLayer = null
## The off-map ends along the real streets (layer px); when any, drawn in place of the stop layer's straight end paths.
var end_walks: Array[PackedVector2Array] = []
## The node ring stacks on the road (the route's street corners and its stops): [{c, a, b, code}].
var nodes: Array[Dictionary] = []
## The holo ring stacks: [{c, a, b (the stop's ground ellipse c + a cos t + b sin t, layer px)}].
var rings: Array[Dictionary] = []
## The layer's own clock (s): the strands' traffic and the rings' arc turn with it. Frozen under reduce motion.
var clock: float = 0.0


func _init() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		return
	clock += delta
	queue_redraw()


func _draw() -> void:
	var paths: Array[Dictionary] = []
	for lg in legs:
		paths.append({"pts": rounded(RaidStopMarksLayer.simplify(lg["pts"], look.noir_simplify_px), look.noir_corner_px, look.noir_corner_steps), "k": float(lg["k"])})
	var ends: Array[PackedVector2Array] = end_walks
	if ends.is_empty() and ends_src != null and is_instance_valid(ends_src):
		ends = ends_src.end_paths
	for e in ends:
		paths.append({"pts": rounded(RaidStopMarksLayer.simplify(e, look.noir_simplify_px), look.noir_corner_px, look.noir_corner_steps), "k": look.noir_end_k})
	# the spill first (the road's soft reflection under every ribbon), then the strands over it
	for p in paths:
		_spill(p["pts"], float(p["k"]))
	for p in paths:
		_ribbon(p["pts"], float(p["k"]))
	for r in rings:
		_ring_stack(r, look.noir_ring_cur_shares if bool(r.get("cur", false)) else look.noir_ring_shares)
	if look.noir_rings_on:
		for nd in nodes:
			_ring_stack(nd, look.noir_ring_shares)
			_chip(nd)
	# the off-map ends' glyphs sit in a small stack too (the reference's node rings at the route's ends)
	if ends_src != null and is_instance_valid(ends_src) and look.noir_end_ring_px > 0.0:
		for g: Vector2 in ends_src.end_glyphs:
			var rr: float = look.noir_end_ring_px
			_ring_stack({"c": g, "a": Vector2(rr, 0.0), "b": Vector2(0.0, rr * look.noir_end_ring_squash)}, look.noir_ring_shares)


## The wide blurred copy of a ribbon on the road: `noir_spill_layers` strokes, widest first, each faint.
func _spill(pts: PackedVector2Array, k: float) -> void:
	if pts.size() < 2 or k <= 0.0:
		return
	var n: int = maxi(1, look.noir_spill_layers)
	for j in n:
		var w: float = look.noir_spill_px * float(n - j) / float(n)
		draw_polyline(pts, Color(look.noir_spill_ink, look.noir_spill_alpha * k), w, true)


## The strands of one ribbon: each offset across the street, a soft glow under its thin core, the traffic dashes on it.
func _ribbon(pts: PackedVector2Array, k: float) -> void:
	if pts.size() < 2 or k <= 0.0:
		return
	var inks: Array[Color] = look.noir_strand_inks
	var n: int = inks.size()
	for i in n:
		var off: float = (float(i) - float(n - 1) * 0.5) * look.noir_strand_gap_px
		var s: PackedVector2Array = offset(pts, off)
		var ink: Color = inks[i]
		draw_polyline(s, Color(ink, look.noir_glow_alpha * k), look.noir_glow_px, true)
		draw_polyline(s, Color(ink, look.noir_core_alpha * k), look.noir_strand_px, true)
		var phase: float = clock * look.noir_dash_speed + float(i) * look.noir_dash_shift * look.noir_dash_every_px
		for d in dash_runs(s, look.noir_dash_px, look.noir_dash_every_px, phase):
			draw_polyline(d, Color(ink, k), look.noir_dash_w_px + look.noir_strand_px, true)
			draw_polyline(d, Color(look.noir_dash_ink, k * look.noir_dash_hot), look.noir_dash_w_px, true)


## The holo ring stack on a stop's ground ellipse: thin concentric rings, a turning pink arc on the outer one, tick
## marks round the middle one, a small diamond glyph at the centre.
func _ring_stack(r: Dictionary, shares: Array[float]) -> void:
	var c: Vector2 = r["c"]
	var a: Vector2 = r["a"]
	var b: Vector2 = r["b"]
	var ink := Color(look.noir_ring_ink, look.noir_ring_alpha)
	for i in shares.size():
		var loop: PackedVector2Array = ellipse(c, a * shares[i], b * shares[i], 0.0, TAU, RING_POINTS)
		draw_polyline(loop, Color(ink, look.noir_glow_alpha), look.noir_glow_px * 0.6, true)
		draw_polyline(loop, ink, look.noir_ring_px, true)
	if shares.is_empty():
		return
	var outer: float = shares[shares.size() - 1]
	var t0: float = deg_to_rad(clock * look.noir_arc_dps)
	var arc: PackedVector2Array = ellipse(c, a * outer, b * outer, t0, t0 + deg_to_rad(look.noir_arc_deg), RING_POINTS / 4)
	draw_polyline(arc, Color(look.noir_arc_ink, look.noir_glow_alpha * 2.0), look.noir_glow_px, true)
	draw_polyline(arc, look.noir_arc_ink, look.noir_ring_px * 2.0, true)
	var mid: float = shares[shares.size() / 2]
	for j in maxi(0, look.noir_ticks):
		var t: float = TAU * float(j) / float(look.noir_ticks)
		var p: Vector2 = c + (a * cos(t) + b * sin(t)) * mid
		var out: Vector2 = (p - c).normalized()
		draw_line(p, p + out * look.noir_tick_px, ink, look.noir_ring_px * 0.8, true)
	if bool(r.get("cur", false)):
		return  # the stop fought keeps its own centre (the board)
	var g: float = look.noir_glyph_px * 0.5
	var dia := PackedVector2Array([c + Vector2(0.0, -g), c + Vector2(g, 0.0), c + Vector2(0.0, g), c + Vector2(-g, 0.0), c + Vector2(0.0, -g)])
	draw_polyline(dia, ink, look.noir_ring_px * 1.2, true)
	draw_circle(c, g * 0.3, look.noir_arc_ink)


## A node's small holo chip beside its ring (right of it): a diamond glyph and its code, in the ring's ink.
func _chip(nd: Dictionary) -> void:
	var code: String = String(nd.get("code", ""))
	if code == "":
		return
	var c: Vector2 = nd["c"]
	var rx: float = maxf(absf(Vector2(nd["a"]).x), absf(Vector2(nd["b"]).x))
	var f: Font = get_theme_default_font()
	var px: int = look.noir_chip_px
	var ink := Color(look.noir_ring_ink, look.noir_chip_alpha)
	var tw: float = f.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h: float = float(px) * 1.3
	var at := Vector2(c.x + rx + look.noir_chip_gap_px, c.y - h * 1.2)
	var box := Rect2(at, Vector2(tw + h + 8.0, h))
	draw_rect(box, Color(ink, look.noir_glow_alpha), true)
	draw_rect(box, ink, false, 1.0, true)
	var g: Vector2 = at + Vector2(h * 0.55, h * 0.5)
	var gs: float = h * 0.28
	draw_colored_polygon(PackedVector2Array([g + Vector2(0, -gs), g + Vector2(gs, 0), g + Vector2(0, gs), g + Vector2(-gs, 0)]), Color(look.noir_arc_ink, look.noir_chip_alpha))
	draw_string(f, at + Vector2(h + 2.0, h * 0.5 + float(px) * 0.36), code, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## The corners of the walks `walks` (lots; their jogs within `jog` lots of a straighter line dropped) as node spots:
## every inner joint at least `gap` lots from the stops `stops` and from the spots kept before it (walk then point
## order), at most `cap`. Pure.
static func corner_lots(walks: Array[PackedVector2Array], stops: Array[Vector2], gap: float, cap: int, jog: float = 0.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for w in walks:
		var p: PackedVector2Array = straighten(RaidStopMarksLayer.simplify(w, jog) if jog > 0.0 else w)
		for i in range(1, p.size() - 1):
			if out.size() >= cap:
				return out
			var ok: bool = true
			for q in stops:
				ok = ok and p[i].distance_to(q) >= gap
			for q in out:
				ok = ok and p[i].distance_to(q) >= gap
			if ok:
				out.append(p[i])
	return out


## Points of the ellipse c + a cos t + b sin t from `t0` to `t1` (radians), `n` steps. Pure.
static func ellipse(c: Vector2, a: Vector2, b: Vector2, t0: float, t1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m: int = maxi(2, n)
	for i in m + 1:
		var t: float = lerpf(t0, t1, float(i) / float(m))
		out.append(c + a * cos(t) + b * sin(t))
	return out


## Polyline `pts` with its nearly straight joints dropped and every corner filleted: cut back `r` px each way (at most
## 0.45 of either side) and joined by a quadratic curve of `steps` points. Pure.
static func rounded(pts: PackedVector2Array, r: float, steps: int) -> PackedVector2Array:
	var p: PackedVector2Array = straighten(pts)
	if p.size() < 3 or r <= 0.0:
		return p
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size() - 1):
		var a: Vector2 = p[i - 1]
		var v: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		var cut: float = minf(r, 0.45 * minf(a.distance_to(v), v.distance_to(b)))
		var p0: Vector2 = v + (a - v).normalized() * cut
		var p1: Vector2 = v + (b - v).normalized() * cut
		for s in maxi(2, steps) + 1:
			var t: float = float(s) / float(maxi(2, steps))
			out.append(p0.lerp(v, t).lerp(v.lerp(p1, t), t))
	out.append(p[p.size() - 1])
	return out


## Polyline `pts` without repeated points and without joints that turn less than STRAIGHT. Pure.
static func straighten(pts: PackedVector2Array) -> PackedVector2Array:
	var q := PackedVector2Array()
	for x in pts:
		if q.is_empty() or q[q.size() - 1].distance_to(x) > 0.5:
			q.append(x)
	if q.size() < 3:
		return q
	var out := PackedVector2Array([q[0]])
	for i in range(1, q.size() - 1):
		var d0: Vector2 = (q[i] - out[out.size() - 1]).normalized()
		var d1: Vector2 = (q[i + 1] - q[i]).normalized()
		if absf(d0.angle_to(d1)) > STRAIGHT:
			out.append(q[i])
	out.append(q[q.size() - 1])
	return out


## Polyline `pts` moved `d` px along its left normal (each joint's normal the mean of its two sides'). Pure.
static func offset(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	if is_zero_approx(d) or pts.size() < 2:
		return pts
	var out := PackedVector2Array()
	for i in pts.size():
		var t0: Vector2 = (pts[i] - pts[maxi(0, i - 1)]).normalized() if i > 0 else Vector2.ZERO
		var t1: Vector2 = (pts[mini(pts.size() - 1, i + 1)] - pts[i]).normalized() if i < pts.size() - 1 else Vector2.ZERO
		var t: Vector2 = (t0 + t1).normalized()
		if t == Vector2.ZERO:
			t = t1 if t1 != Vector2.ZERO else t0
		out.append(pts[i] + t.orthogonal() * d)
	return out


## Runs `run` px long every `every` px along polyline `pts`, the first starting `phase` px in (wrapped). Pure.
static func dash_runs(pts: PackedVector2Array, run: float, every: float, phase: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if pts.size() < 2 or every <= 0.0 or run <= 0.0:
		return out
	var total: float = 0.0
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
		cum.append(total)
	var s: float = fposmod(phase, every) - every
	while s < total:
		var e: float = minf(s + run, total)
		var b: float = maxf(s, 0.0)
		if e > b:
			out.append(_cut(pts, cum, b, e))
		s += every
	return out


static func _cut(pts: PackedVector2Array, cum: PackedFloat32Array, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array([_at(pts, cum, a)])
	for i in pts.size():
		if cum[i] > a and cum[i] < b:
			out.append(pts[i])
	out.append(_at(pts, cum, b))
	return out


static func _at(pts: PackedVector2Array, cum: PackedFloat32Array, s: float) -> Vector2:
	for i in range(1, pts.size()):
		if cum[i] >= s:
			var seg: float = maxf(cum[i] - cum[i - 1], 0.0001)
			return pts[i - 1].lerp(pts[i], (s - cum[i - 1]) / seg)
	return pts[pts.size() - 1]
