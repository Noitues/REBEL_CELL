class_name HqCircuitWires
extends Control
## HQ B7 wire layer (critic alts/hq_cyber alt_B7, PORT NOTES B7; user rulings 2026-11-18: no pillar, plinth or light
## pool under /root; A-194: the MAINFRAME sign's circuit style, bits flowing both ways; A-197: no socket under the wheel,
## brighter and more saturated, the traces leave from all over the lower third of the rim, and a trunk runs to every
## panel). Every wire is a sign trace: a thin neon tube (a soft glow, a bright outline, a dark core) with right-angle and
## 45 deg bends, short stub branches ending in hollow pads (a small pad where they branch), a hollow pad on every on-screen
## end, and tiny sparkle dots along it. Each one leaves the drum's rim (a pad on the rim) in the lower third.
##
## Two tiers (B7 judge): the trunks, one bright trace from the rim to each panel's terminal (a plug on the panel's edge),
## run along given lanes through the gaps between the panels, carry the bits both ways (out from the core and back in,
## each stream its own speed and spacing, a white head on a coloured glow with a tail behind it) and flash where a bit
## enters a plug; the back traces run haphazardly down and out to the screen's left, right and bottom edges behind every
## panel (they read at about DIM_A under the panels' glass).
##
## HQ B9a2 (alt_B9a2, A-198 / A-200): every wire is live (nothing is disabled): each trunk takes its panel's colour
## (`plugs` [4]) and ends in a small emitter pad on the panel's edge (no plug, no socket; the pad flashes as a bit
## lands); the back traces carry bits both ways too, sparser and dimmer than the trunks'. REPAIR's trunk leaves the rim
## at its own angle (`plugs` [5]) and climbs into the panel's foot.
##
## Pure decor (`mouse_filter` IGNORE). The board is fixed: a hash of the trace's index, never an RNG stream (no game rule
## reads it, and the same screen draws the same board every time). The bits run on this control's own clock, which stands
## still under reduce effects / reduce motion (`moving`), so a still frame is the same every time.

## The back traces: how many, every how many one is in the cell's pink (the rest cyan), their brightness under a panel's
## glass (share), the lowest a target on a side edge sits (share of the height), the share of targets on the bottom edge.
const TRACES := 14
const PINK_EVERY := 4
const DIM_A := 0.3
## A-197 (brighter, more saturated): the back traces are drawn at BACK_A (under a panel's glass, HqTiltFrame FILL_A, they
## fall to about DIM_A); the trunks at full strength.
const BACK_A := 1.0
## The arc of the rim the traces leave from: radians either side of straight down (A-197: the lower third of the rim).
const FOOT_SPREAD := 1.05
## How far a trace runs out along the rim's normal before it bends (px).
const RIM_STUB := 14.0
const SIDE_TOP := 0.5
const BOTTOM_SHARE := 0.35
## A leg's length range (px), the legs a trace takes at most before it runs home, the 45 deg cut at every bend (px).
const LEG_MIN := 28.0
const LEG_MAX := 120.0
const LEGS_MAX := 6
const BEND_CUT := 9.0
## Stubs (B7: ten on the board): their length (px), the shortest leg that takes one (px), the most on one trace.
const STUBS := 10
const STUBS_PER := 2
const STUB_LEN := 16.0
const STUB_LEG_MIN := 40.0
## The tube (the sign's double stroke): the outline's width, the dark core's width, the inner glow's width and alpha,
## the outer haze's width and alpha.
const TUBE_PX := 4.4
const CORE_PX := 2.0
const GLOW_PX := 10.0
const GLOW_A := 0.28
const HAZE_PX := 22.0
const HAZE_A := 0.08
## A-197: the trace colours are lifted toward white by this share at the outline (the neon's hot edge).
const HOT_LIFT := 0.15
## Pads: a terminal's and a stub's ring radius, the branch point's dot, the ring's width (px). Sparkle dots: one every
## SPARKLE_EVERY px, their radius.
const PAD_R := 5.0
const STUB_PAD_R := 3.4
const BRANCH_R := 2.2
const PAD_LINE := 1.8
## HQ1: a via's ring radius (px).
const VIA_R := 4.2
const SPARKLE_EVERY := 70.0
const SPARKLE_R := 1.4
## A plug on a panel's edge: its size (px; B9a2: no plug is drawn, the trunk's lead into the edge keeps this length);
## the flash where a bit enters it (reach along the trace px, ring px, alpha).
const PLUG := Vector2(14, 22)
## B9a2's emitter pad where a trunk enters a panel (A-202: the concept's own `pad8`, b8_parts, px of its 1920 frame
## scaled by HqBoard.KIT_SCALE): the dark well's and the ring's radius, the ring's width, the glow's extra reach and
## alpha.
const EMIT_R := 3.4
const EMIT_RING_PX := 1.6
const EMIT_GLOW_REACH := 3.0
const EMIT_GLOW_A := 110.0 / 255.0
## Bits on a back trace (B9a2: bits on every wire): one stream each way, its speed (px / s) and spacing (px), and their
## brightness against a trunk's.
const BACK_SPEED: Array[float] = [70.0, 55.0]
const BACK_SPACING: Array[float] = [420.0, 520.0]
const BACK_BIT_A := 0.6
const FLASH_REACH := 48.0
const FLASH_R := 12.0
const FLASH_A := 0.9
## Bits on a trunk: two streams (one out, one in), their speeds (px / s) and spacing (px); the head's radius, the tail's
## length (px) and steps, the glow's radius and alpha.
const STREAM_SPEED: Array[float] = [150.0, 95.0]
const STREAM_SPACING: Array[float] = [210.0, 260.0]
const HEAD_R := 2.4
const TAIL := 54.0
const TAIL_STEPS := 6
const HEAD_GLOW_R := 6.0
const HEAD_GLOW_A := 0.45

## The wheel's centre and radius in this control's coordinates (set by the stage's layout).
var core: Vector2 = Vector2.ZERO
var core_r: float = 0.0
## The plugs the trunks run to (this control's coordinates), left to right round the rim. Each is [where, the panel
## edge's outward normal] plus, optionally, the lane's height (the y of the trunk's long run, in a gap between panels)
## and the x of its drop (a column in the gap under the wheel; NAN: it drops where it leaves the rim), its colour (the
## panel's; none: cyan) and the angle it leaves the rim at (radians from straight down; none: its place in the order).
var plugs: Array = []
## HQ1: the panels' rects (this control's coordinates) the routed trunks keep clear of.
var obstacles: Array[Rect2] = []
var cyan: Color = BHqLook.cyan()
var pink: Color = Palette.CELL_PINK
## The bits' clock (s) and whether it runs (false under reduce effects / reduce motion, and in tests that freeze it).
var clock: float = 0.0
var moving: bool = true
var _cache: Dictionary = {}
var _cache_key: String = ""


func _init() -> void:
	name = "CircuitWires"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	moving = not (Settings.reduce_effects or Settings.reduce_motion)


## Call Down: where the wheel sits and where the plugs are (this control's coordinates); the board redraws.
func set_core(c: Vector2, r: float, p_plugs: Array = [], p_obstacles: Array[Rect2] = []) -> void:
	core = c
	core_r = r
	plugs = p_plugs
	obstacles = p_obstacles
	queue_redraw()


func _process(delta: float) -> void:
	if moving and is_visible_in_tree():
		clock += delta
		queue_redraw()


## The point on the rim at `a` radians from straight down (positive: toward the right).
func rim_point(a: float) -> Vector2:
	return core + Vector2(sin(a), cos(a)) * core_r


## The back traces (point lists from the rim to an edge, with PCB bends). Read by the tests.
func traces() -> Array:
	return _board()["back"]


## The trunks (point lists from the rim to each plug). Read by the tests.
func trunks() -> Array:
	return _board()["trunks"]


func _board() -> Dictionary:
	var key: String = "%s|%s|%s|%s|%s" % [str(core), str(core_r), str(size), str(plugs), str(obstacles)]
	if key == _cache_key and not _cache.is_empty():
		return _cache
	_cache_key = key
	_cache = {"back": [], "trunks": [], "stubs": [], "vias": []}
	if core_r <= 0.0 or size.x <= 0.0:
		return _cache
	for i in TRACES:
		var u: float = (float(i) + 0.5) / float(TRACES) * 2.0 - 1.0
		(_cache["back"] as Array).append(_bend(_route(i, u, u * FOOT_SPREAD)))
	for j in plugs.size():
		# the trunks sit a little inside the back traces' arc, so the two tiers interleave along the rim
		var u: float = (float(j) + 0.5) / float(plugs.size()) * 2.0 - 1.0
		var a: float = u * FOOT_SPREAD * 0.92
		if (plugs[j] as Array).size() > 5 and not is_nan(float(plugs[j][5])):
			a = float(plugs[j][5])
		var routed: PackedVector2Array = _trunk_routed(a, plugs[j])
		if routed.size() >= 2:
			(_cache["trunks"] as Array).append(routed)
			(_cache["vias"] as Array).append_array(HqPcbRouter.vias(routed, _seed_of(plugs[j])))
		else:
			(_cache["trunks"] as Array).append(_bend(_trunk(a, plugs[j])))
	var n: int = 0
	for i in TRACES:
		var pts: PackedVector2Array = _cache["back"][i]
		var on: int = 0
		for k in range(1, pts.size() - 2):
			if n >= STUBS or on >= STUBS_PER:
				break
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			if a.distance_to(b) < STUB_LEG_MIN or _h(i, 40 + k) < 0.45:
				continue
			var at: Vector2 = a.lerp(b, 0.35 + 0.3 * _h(i, 50 + k))
			var nrm := Vector2(-(b - a).y, (b - a).x).normalized() * (1.0 if _h(i, 60 + k) < 0.5 else -1.0)
			(_cache["stubs"] as Array).append([i, at, at + nrm * STUB_LEN])
			n += 1
			on += 1
	return _cache


func _draw() -> void:
	var b: Dictionary = _board()
	if (b["back"] as Array).is_empty():
		return
	var back: Array = b["back"]
	for i in back.size():
		_trace(back[i], _col(i), BACK_A, true)
	for st in b["stubs"]:
		var col: Color = _col(int(st[0]))
		_tube(PackedVector2Array([st[1], st[2]]), col, BACK_A)
		_pad(st[2], STUB_PAD_R, col, BACK_A)
		draw_circle(st[1], BRANCH_R, Color(col, BACK_A))
	var tr: Array = b["trunks"]
	for j in tr.size():
		_trace(tr[j], trunk_colour(j), 1.0, false)
	# HQ1: vias on the routed trunks (a ring with a dark well)
	for v in b["vias"]:
		draw_circle(v, VIA_R, Color(Palette.NET_BG_INNER.darkened(0.4), 1.0))
		draw_arc(v, VIA_R, 0.0, TAU, 14, Color(cyan.lerp(Palette.PAPER, HOT_LIFT), 1.0), PAD_LINE, true)
	# a pad where every trace leaves the rim
	for pts in back + tr:
		_pad((pts as PackedVector2Array)[0], BRANCH_R + 1.2, cyan, 1.0)
	for i in back.size():
		_back_streams(i, back[i])
	for j in tr.size():
		_streams(j, tr[j])
		_plug(j)


## Trunk `j`'s colour: its panel's (cyan when the plug names none).
func trunk_colour(j: int) -> Color:
	if j < plugs.size() and (plugs[j] as Array).size() > 4 and plugs[j][4] is Color:
		return plugs[j][4]
	return cyan


func _col(i: int) -> Color:
	return pink if i % PINK_EVERY == 0 else cyan


## A trace at brightness `a`: the haze and glow, the tube, the sparkle dots, a hollow pad on its end (`end_pad`).
func _trace(pts: PackedVector2Array, col: Color, a: float, end_pad: bool) -> void:
	draw_polyline(pts, Color(col, HAZE_A * a), HAZE_PX, true)
	draw_polyline(pts, Color(col, GLOW_A * a), GLOW_PX, true)
	_tube(pts, col, a)
	var lens: PackedFloat32Array = _lens(pts)
	var d: float = SPARKLE_EVERY * 0.5
	while d < lens[lens.size() - 1]:
		draw_circle(_at(pts, lens, d), SPARKLE_R, Color(Palette.PAPER, a))
		d += SPARKLE_EVERY
	if end_pad:
		_pad(pts[pts.size() - 1], PAD_R, col, a)


## The sign's tube: a bright outline round a dark core.
func _tube(pts: PackedVector2Array, col: Color, a: float) -> void:
	draw_polyline(pts, Color(col.lerp(Palette.PAPER, HOT_LIFT), a), TUBE_PX, true)
	draw_polyline(pts, Color(Palette.NET_BG_INNER.darkened(0.4), maxf(a, 0.85)), CORE_PX, true)


## A hollow pad: its bright ring (PTH1: no black disc in it).
func _pad(at: Vector2, r: float, col: Color, a: float) -> void:
	draw_arc(at, r, 0.0, TAU, 18, Color(col.lerp(Palette.PAPER, HOT_LIFT), a), PAD_LINE, true)


## B9a2: the emitter pad where trunk `j` enters its panel (a soft glow, a dark well, a bright ring in the panel's
## colour, a hot core), and its flash when a bit lands. No plug, no socket.
func _plug(j: int) -> void:
	var at: Vector2 = plugs[j][0]
	var col: Color = trunk_colour(j)
	var k: float = HqBoard.KIT_SCALE
	draw_circle(at, (EMIT_R + EMIT_GLOW_REACH) * k, Color(col, EMIT_GLOW_A))
	draw_arc(at, EMIT_R * k, 0.0, TAU, 18, col, EMIT_RING_PX * k, true)
	var f: float = flash(j)
	if f > 0.0:
		draw_circle(at, FLASH_R * f, Color(Palette.PAPER, FLASH_A * f * 0.5))
		draw_arc(at, FLASH_R * (0.6 + 0.6 * f), 0.0, TAU, 20, Color(col.lightened(0.5), FLASH_A * f), 2.0, true)


## How bright plug `j` flashes now (0..1): the outbound bit nearest its end, within FLASH_REACH. Read by the tests.
func flash(j: int) -> float:
	var tr: Array = trunks()
	if j >= tr.size():
		return 0.0
	var lens: PackedFloat32Array = _lens(tr[j])
	var total: float = lens[lens.size() - 1]
	var best: float = 0.0
	for h in heads(j, 0):
		best = maxf(best, 1.0 - clampf((total - float(h)) / FLASH_REACH, 0.0, 1.0))
	return best


## The heads of trunk `j`'s stream `s` now, as distances from the rim (stream 0 flows out, stream 1 back in). Read by
## the tests.
func heads(j: int, s: int) -> Array:
	var lens: PackedFloat32Array = _lens(trunks()[j])
	var total: float = lens[lens.size() - 1]
	var sp: float = STREAM_SPACING[s]
	var d: float = fposmod(_h(j, 80 + s) * sp + clock * STREAM_SPEED[s], sp)
	var out: Array = []
	while d < total:
		out.append(d if s == 0 else total - d)
		d += sp
	return out


func _streams(j: int, pts: PackedVector2Array) -> void:
	for s in STREAM_SPEED.size():
		_bits(pts, heads(j, s), trunk_colour(j) if s == 0 else pink, -1.0 if s == 0 else 1.0, 1.0)


## The heads of back trace `i`'s stream `s` now (0 out from the rim, 1 back in). Read by the tests.
func back_heads(i: int, s: int) -> Array:
	var pts: PackedVector2Array = traces()[i]
	var lens: PackedFloat32Array = _lens(pts)
	var total: float = lens[lens.size() - 1]
	var sp: float = BACK_SPACING[s]
	var d: float = fposmod(_h(i, 90 + s) * sp + clock * BACK_SPEED[s], sp)
	var out: Array = []
	while d < total:
		out.append(d if s == 0 else total - d)
		d += sp
	return out


func _back_streams(i: int, pts: PackedVector2Array) -> void:
	for s in BACK_SPEED.size():
		_bits(pts, back_heads(i, s), _col(i) if s == 0 else pink, -1.0 if s == 0 else 1.0, BACK_BIT_A)


## Bits along `pts` at distances `hs`: a tail behind each (toward `back`), a coloured glow and a white head.
func _bits(pts: PackedVector2Array, hs: Array, col: Color, back: float, k: float) -> void:
	var lens: PackedFloat32Array = _lens(pts)
	var total: float = lens[lens.size() - 1]
	for h in hs:
		var d: float = float(h)
		for t in TAIL_STEPS:
			var t0: float = clampf(d + back * TAIL * float(t) / float(TAIL_STEPS), 0.0, total)
			var t1: float = clampf(d + back * TAIL * float(t + 1) / float(TAIL_STEPS), 0.0, total)
			var a: float = 0.7 * k * (1.0 - float(t) / float(TAIL_STEPS))
			draw_line(_at(pts, lens, t0), _at(pts, lens, t1), Color(col, a), CORE_PX, true)
		var p: Vector2 = _at(pts, lens, d)
		draw_circle(p, HEAD_GLOW_R, Color(col, HEAD_GLOW_A * k))
		draw_circle(p, HEAD_R, Color(Palette.PAPER, k))


static func _lens(pts: PackedVector2Array) -> PackedFloat32Array:
	var lens := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		lens.append(lens[k - 1] + pts[k - 1].distance_to(pts[k]))
	return lens


## The point at distance `d` along a polyline (its cumulative lengths `lens`).
static func _at(pts: PackedVector2Array, lens: PackedFloat32Array, d: float) -> Vector2:
	for k in range(1, pts.size()):
		if d <= lens[k]:
			var seg: float = lens[k] - lens[k - 1]
			return pts[k - 1].lerp(pts[k], 0.0 if seg <= 0.0 else (d - lens[k - 1]) / seg)
	return pts[pts.size() - 1]


## HQ1: the panel a plug serves (its name, plug slot 6; "" when none) as the router's seed.
static func _seed_of(plug: Array) -> int:
	return HqPcbRouter.seed_of(String(plug[6]) if plug.size() > 6 else "")


## HQ1: the trunk to `plug` routed like a PCB (HqPcbRouter): out from the rim at `a`, orthogonal and 45 deg runs that keep clear of
## the panels (`obstacles`) and the wheel, to the plug's lead, then straight into the plug along its normal. Empty when no route is
## clear (the caller falls back to the lane trunk).
func _trunk_routed(a: float, plug: Array) -> PackedVector2Array:
	var at: Vector2 = plug[0]
	var lead: Vector2 = at + (plug[1] as Vector2) * PLUG.y
	var s: Vector2 = rim_point(a)
	var dir := Vector2(sin(a), cos(a))
	var mid: PackedVector2Array = HqPcbRouter.route(s + dir * RIM_STUB, dir, lead, Rect2(Vector2.ZERO, size), obstacles, core,
		core_r, _seed_of(plug))
	if mid.size() < 2:
		return PackedVector2Array()
	var out := PackedVector2Array([s])
	out.append_array(mid)
	out.append(at)
	return HqPcbRouter.simplify(out)


## A trunk: out from the rim at `a`, a 45 deg run to its drop column (if it has one), down or up to its lane, along the
## lane to the plug's lead, then straight into the plug along its normal.
func _trunk(a: float, plug: Array) -> PackedVector2Array:
	var at: Vector2 = plug[0]
	var nrm: Vector2 = plug[1]
	var lead: Vector2 = at + nrm * PLUG.y
	var lane: float = float(plug[2]) if plug.size() > 2 else lead.y
	var via: float = float(plug[3]) if plug.size() > 3 else NAN
	var s: Vector2 = rim_point(a)
	var p: Vector2 = s + Vector2(sin(a), cos(a)) * RIM_STUB
	var pts := PackedVector2Array([s, p])
	if not is_nan(via):
		p = Vector2(via, p.y + absf(via - p.x))
		pts.append(p)
	# NAN lane: the run stays at the stub's height (REPAIR's trunk runs straight across, then climbs into the foot)
	if is_nan(lane):
		lane = p.y
	pts.append(Vector2(p.x, lane))
	pts.append(Vector2(lead.x, lane))
	pts.append(lead)
	pts.append(at)
	var out := PackedVector2Array([pts[0]])
	for k in range(1, pts.size()):
		if pts[k].distance_to(out[out.size() - 1]) <= 0.5:
			continue
		# a run that overshoots and doubles back (a lead past its plug) goes straight to the next point instead
		if out.size() >= 2:
			var qa: Vector2 = out[out.size() - 2]
			var qb: Vector2 = out[out.size() - 1]
			if (qb - qa).normalized().dot((pts[k] - qb).normalized()) < -0.99:
				out.remove_at(out.size() - 1)
				if pts[k].distance_to(out[out.size() - 1]) <= 0.5:
					continue
		out.append(pts[k])
	return out


## One back trace's corners: it leaves the rim at `a`, drops, then walks toward its edge target in legs (vertical, 45
## deg, horizontal), and runs home.
func _route(i: int, u: float, a: float) -> PackedVector2Array:
	var s: Vector2 = rim_point(a)
	var p: Vector2 = s + Vector2(sin(a), cos(a)) * RIM_STUB
	var pts := PackedVector2Array([s, p])
	p = Vector2(p.x, p.y + LEG_MIN * (0.5 + _h(i, 1)))
	pts.append(p)
	var goal: Vector2 = _target(i, u)
	for leg in LEGS_MAX:
		var d: Vector2 = goal - p
		if d.length() < LEG_MIN:
			break
		var step: float = lerpf(LEG_MIN, LEG_MAX, _h(i, 20 + leg))
		match (leg + i) % 3:
			0:
				p += Vector2(0.0, signf(d.y) * minf(absf(d.y), step))
			1:
				var st: float = minf(minf(absf(d.x), absf(d.y)), step)
				p += Vector2(signf(d.x) * st, signf(d.y) * st)
			_:
				p += Vector2(signf(d.x) * minf(absf(d.x), step), 0.0)
		if pts[pts.size() - 1] != p:
			pts.append(p)
	# home: a bottom exit drops straight down, a side exit runs straight across
	if absf(goal.x - p.x) > 0.5 and absf(goal.y - p.y) > 0.5:
		pts.append(Vector2(goal.x, p.y) if goal.y >= size.y else Vector2(p.x, goal.y))
	pts.append(goal)
	return pts


## The PCB bends: every inner corner cut at 45 deg (by BEND_CUT, less on a short leg).
static func _bend(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out := PackedVector2Array([pts[0]])
	for k in range(1, pts.size() - 1):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[k + 1]
		var din: Vector2 = (b - a).normalized()
		var dout: Vector2 = (c - b).normalized()
		if din.dot(dout) > 0.999:
			continue
		var cut: float = minf(BEND_CUT, minf(a.distance_to(b), b.distance_to(c)) * 0.4)
		out.append(b - din * cut)
		out.append(b + dout * cut)
	out.append(pts[pts.size() - 1])
	return out


## Where back trace `i` ends: the left or the right edge low on the screen (the side its rim point leans to), or the
## bottom edge; the outermost trace on each side always takes its side edge and the middle one the bottom (an exit on
## every edge).
func _target(i: int, u: float) -> Vector2:
	var bottom: bool = _h(i, 2) < BOTTOM_SHARE
	if i == 0 or i == TRACES - 1:
		bottom = false
	elif i == TRACES / 2:
		bottom = true
	if bottom:
		return Vector2(lerpf(size.x * 0.05, size.x * 0.95, _h(i, 3)), size.y)
	var y: float = lerpf(size.y * SIDE_TOP, size.y * 0.98, _h(i, 4))
	return Vector2(0.0 if u < 0.0 else size.x, y)


## A fixed hash in 0..1 of a trace's index and a slot (the board's layout; no RNG stream).
static func _h(i: int, k: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453, 1.0)
