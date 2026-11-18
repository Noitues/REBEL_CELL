class_name HqCircuitWires
extends Control
## HQ B7 wire layer (critic alts/hq_cyber alt_B7, PORT NOTES B7; user rulings 2026-11-18: no pillar, plinth or light
## pool under /root; A-194: the MAINFRAME sign's circuit style, bits flowing both ways). Every wire is a sign trace: a
## thin neon tube (a soft glow, a bright outline, a dark core) with right-angle and 45 deg bends, short stub branches
## ending in hollow pads (a small pad where they branch), a hollow pad on every on-screen end, and tiny sparkle dots
## along it. They leave /root through a circuit-pad socket under the drum (a chip footprint, never a stand).
##
## Two tiers (B7 judge): the trunks, a few bright traces from the socket to the BUILD plates' and WORKSHOP's plug
## sockets, carry the bits both ways (out from the core and back in, each stream its own speed and spacing, a white head
## on a coloured glow with a tail behind it) and flash where a bit enters a plug; every other trace runs haphazardly down
## and out to the screen's left, right and bottom edges at about DIM_A brightness, behind every panel.
##
## Pure decor (`mouse_filter` IGNORE). The board is fixed: a hash of the trace's index, never an RNG stream (no game rule
## reads it, and the same screen draws the same board every time). The bits run on this control's own clock, which stands
## still under reduce effects / reduce motion (`moving`), so a still frame is the same every time.

## The back traces: how many, every how many one is in the cell's pink (the rest cyan), their brightness (share), the
## arc of the drum's foot they leave from (radians either side of straight down), the lowest a target on a side edge
## sits (share of the height), the share of targets on the bottom edge.
const TRACES := 14
const PINK_EVERY := 4
const DIM_A := 0.3
## The back traces are drawn at BACK_A: in the gaps they read as live wiring, and under a panel's glass (HqTiltFrame
## FILL_A) they fall to about DIM_A.
const BACK_A := 0.8
const FOOT_SPREAD := 0.24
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
## The tube (the sign's double stroke): the outline's width, the dark core's width, the glow's width and alpha.
const TUBE_PX := 4.4
const CORE_PX := 2.0
const GLOW_PX := 11.0
const GLOW_A := 0.16
## Pads: a terminal's and a stub's ring radius, the branch point's dot, the ring's width (px). Sparkle dots: one every
## SPARKLE_EVERY px, their radius.
const PAD_R := 5.0
const STUB_PAD_R := 3.4
const BRANCH_R := 2.2
const PAD_LINE := 1.8
const SPARKLE_EVERY := 70.0
const SPARKLE_R := 1.4
## The socket under the drum: its size (px), its pins' length, how far under the rim it sits (px).
const SOCKET := Vector2(64, 14)
const PIN_LEN := 5.0
const SOCKET_DROP := 2.0
## A plug on a panel's edge: its size (px); the flash where a bit enters it (reach along the trace px, ring px, alpha).
const PLUG := Vector2(14, 22)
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
const HEAD_GLOW_A := 0.35

## The wheel's centre and radius in this control's coordinates (set by the stage's layout).
var core: Vector2 = Vector2.ZERO
var core_r: float = 0.0
## The plugs the trunks run to (this control's coordinates; each [where, the panel edge's outward normal]).
var plugs: Array = []
var cyan: Color = Palette.NET_CYAN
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
func set_core(c: Vector2, r: float, p_plugs: Array = []) -> void:
	core = c
	core_r = r
	plugs = p_plugs
	queue_redraw()


func _process(delta: float) -> void:
	if moving and is_visible_in_tree():
		clock += delta
		queue_redraw()


## The socket under the drum (this control's coordinates).
func socket_rect() -> Rect2:
	return Rect2(Vector2(core.x - SOCKET.x * 0.5, core.y + core_r + SOCKET_DROP), SOCKET)


## The back traces (point lists from the socket's pins to an edge, with PCB bends). Read by the tests.
func traces() -> Array:
	return _board()["back"]


## The trunks (point lists from the socket's pins to each plug). Read by the tests.
func trunks() -> Array:
	return _board()["trunks"]


func _board() -> Dictionary:
	var key: String = "%s|%s|%s|%s" % [str(core), str(core_r), str(size), str(plugs)]
	if key == _cache_key and not _cache.is_empty():
		return _cache
	_cache_key = key
	_cache = {"back": [], "trunks": [], "stubs": []}
	if core_r <= 0.0 or size.x <= 0.0:
		return _cache
	var sr: Rect2 = socket_rect()
	for i in TRACES:
		var u: float = (float(i) + 0.5) / float(TRACES) * 2.0 - 1.0
		var pin := Vector2(core.x + u * sr.size.x * 0.5 * cos(FOOT_SPREAD), sr.end.y)
		(_cache["back"] as Array).append(_bend(_route(i, u, pin)))
	for j in plugs.size():
		var t: float = (float(j) + 0.5) / float(plugs.size()) - 0.5
		var pin := Vector2(core.x + t * sr.size.x * 0.4, sr.end.y)
		(_cache["trunks"] as Array).append(_bend(_trunk(pin, plugs[j])))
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
		_trace(tr[j], cyan, 1.0, false)
		_plug(j)
	_socket()
	for j in tr.size():
		_streams(j, tr[j])


func _col(i: int) -> Color:
	return pink if i % PINK_EVERY == 0 else cyan


## A trace at brightness `a`: the glow, the tube, the sparkle dots, a hollow pad on its end (`end_pad`).
func _trace(pts: PackedVector2Array, col: Color, a: float, end_pad: bool) -> void:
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
	draw_polyline(pts, Color(col, a), TUBE_PX, true)
	draw_polyline(pts, Color(Palette.NET_BG_INNER.darkened(0.4), maxf(a, 0.85)), CORE_PX, true)


## A hollow pad: the dark well, its bright ring.
func _pad(at: Vector2, r: float, col: Color, a: float) -> void:
	draw_circle(at, r, Color(Palette.INK, maxf(a, 0.8)))
	draw_arc(at, r, 0.0, TAU, 18, Color(col, a), PAD_LINE, true)


## The circuit-pad socket under the drum: a chip footprint (dark body, bright rim, a pin under every trace).
func _socket() -> void:
	var r: Rect2 = socket_rect()
	for pts in traces() + trunks():
		var p: Vector2 = (pts as PackedVector2Array)[0]
		draw_line(Vector2(p.x, r.end.y - 1.0), Vector2(p.x, r.end.y + PIN_LEN), Color(cyan, 0.9), 2.0)
	draw_rect(r, Palette.HQ_SLATE)
	draw_rect(r, Color(cyan, 0.9), false, 1.5)
	draw_line(r.position + Vector2(4.0, r.size.y * 0.5), Vector2(r.end.x - 4.0, r.position.y + r.size.y * 0.5), Color(cyan, 0.35), 1.0)
	_pad(r.position + Vector2(6.0, r.size.y * 0.5), BRANCH_R + 0.6, cyan, 1.0)


## A plug on a panel's edge where trunk `j` ends: a dark plug with a cyan rim and a hollow pad, and the flash when a
## bit enters it.
func _plug(j: int) -> void:
	var at: Vector2 = plugs[j][0]
	var nrm: Vector2 = plugs[j][1]
	var sz: Vector2 = PLUG if absf(nrm.x) > 0.5 else Vector2(PLUG.y, PLUG.x)
	var r := Rect2(at - sz * 0.5, sz)
	draw_rect(r, Palette.HQ_SLATE)
	draw_rect(r, Color(cyan, 0.95), false, 1.5)
	_pad(at, PAD_R, cyan, 1.0)
	var f: float = flash(j)
	if f > 0.0:
		draw_circle(at, FLASH_R * f, Color(Palette.PAPER, FLASH_A * f * 0.5))
		draw_arc(at, FLASH_R * (0.6 + 0.6 * f), 0.0, TAU, 20, Color(cyan.lightened(0.5), FLASH_A * f), 2.0, true)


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


## The heads of trunk `j`'s stream `s` now, as distances from the socket (stream 0 flows out, stream 1 back in). Read by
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
	var lens: PackedFloat32Array = _lens(pts)
	var total: float = lens[lens.size() - 1]
	for s in STREAM_SPEED.size():
		var col: Color = cyan if s == 0 else pink
		var back: float = -1.0 if s == 0 else 1.0
		for h in heads(j, s):
			var d: float = float(h)
			for k in TAIL_STEPS:
				var t0: float = clampf(d + back * TAIL * float(k) / float(TAIL_STEPS), 0.0, total)
				var t1: float = clampf(d + back * TAIL * float(k + 1) / float(TAIL_STEPS), 0.0, total)
				var a: float = 0.55 * (1.0 - float(k) / float(TAIL_STEPS))
				draw_line(_at(pts, lens, t0), _at(pts, lens, t1), Color(col, a), CORE_PX, true)
			var p: Vector2 = _at(pts, lens, d)
			draw_circle(p, HEAD_GLOW_R, Color(col, HEAD_GLOW_A))
			draw_circle(p, HEAD_R, Palette.PAPER)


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


## A trunk: down from its pin, a 45 deg run toward the plug, then straight in along the plug's normal.
func _trunk(pin: Vector2, plug: Array) -> PackedVector2Array:
	var at: Vector2 = plug[0]
	var nrm: Vector2 = plug[1]
	var lead: Vector2 = at + nrm * PLUG.y
	var pts := PackedVector2Array([pin])
	if absf(nrm.x) > 0.5:
		# a side plug: down, then diagonal, then across into it
		var dx: float = lead.x - pin.x
		var dy: float = maxf(0.0, lead.y - pin.y - PIN_LEN)
		var diag: float = minf(absf(dx), dy)
		pts.append(Vector2(pin.x, lead.y - diag))
		pts.append(Vector2(pin.x + signf(dx) * diag, lead.y))
	else:
		# a plug on a head: down, diagonal across, down into it
		var dx2: float = lead.x - pin.x
		var room: float = maxf(0.0, lead.y - pin.y - PIN_LEN * 2.0)
		var diag2: float = minf(absf(dx2), room)
		var y0: float = pin.y + (room - diag2) * 0.5
		pts.append(Vector2(pin.x, y0))
		pts.append(Vector2(pin.x + signf(dx2) * diag2, y0 + diag2))
		pts.append(Vector2(lead.x, y0 + diag2))
	pts.append(lead)
	pts.append(at)
	var out := PackedVector2Array([pts[0]])
	for k in range(1, pts.size()):
		if pts[k].distance_to(out[out.size() - 1]) > 0.5:
			out.append(pts[k])
	return out


## One back trace's corners: it drops from its pin, then walks toward its edge target in legs (vertical, 45 deg,
## horizontal), and runs home.
func _route(i: int, u: float, pin: Vector2) -> PackedVector2Array:
	var p: Vector2 = pin
	var pts := PackedVector2Array([p])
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
				var s: float = minf(minf(absf(d.x), absf(d.y)), step)
				p += Vector2(signf(d.x) * s, signf(d.y) * s)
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


## Where back trace `i` ends: the left or the right edge low on the screen (the side its pin leans to), or the bottom
## edge; the outermost trace on each side always takes its side edge and the middle one the bottom (an exit on every
## edge).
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
