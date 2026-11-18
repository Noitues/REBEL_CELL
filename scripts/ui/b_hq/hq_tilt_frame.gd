class_name HqTiltFrame
extends PanelContainer
## HQ B5 (critic alts/hq_cyber alt_B5 "Core Stage", PORT NOTES B5: the counter-skew method): a holo-terminal whose frame
## is a tilted quad (its far edge drawn toward the core, the vanishing point) and whose content is flat. The frame is
## drawn here (halo, translucent glass with scanlines, inner glow, edge, the bright chamfer along its head, the rim light
## on the far edge, the floor emitter under it); the children are an ordinary flat layout inside the largest
## axis-aligned rect the quad contains (this container's content margins), so every click target is exactly its art.
## The frame takes no input of its own beyond a PanelContainer's (it stops clicks reaching what lies behind it).

## Which edge is far: the right one (a left-hand terminal), the left one (a right-hand terminal), or the head (the
## WORKSHOP console, pitched back).
enum Tilt { FAR_RIGHT, FAR_LEFT, FAR_TOP }

## The far edge keeps this share of its distance to the vanishing point's height (B5: 0.90) and moves in by this share
## of the width (B5: 0.04); the console's head moves in by its own share on each side.
const KEEP := 0.90
const SQUEEZE := 0.04
const PITCH_SQUEEZE := 0.02
## The cut corners (the head's near corner, the foot's far corner) and the content's inset inside the flat rect (px).
const CUT := 10.0
const PAD := 10.0
## The glass: the fill's alpha (the floor shows through; PORT NOTES B5 fallback 2 raises it toward 0.65), the
## scanlines' pitch (px) and alpha.
const FILL_A := 0.62
const SCAN_PITCH := 3.0
const SCAN_A := 0.07
## The inner glow (steps, depth px, alpha), the halo outside (steps, reach px, alpha), the edge's alpha and width, the
## chamfer's lift and width.
const GLOW_STEPS := 5
const GLOW_PX := 10.0
const GLOW_A := 0.12
const HALO_STEPS := 4
const HALO_PX := 14.0
const HALO_A := 0.08
const EDGE_A := 0.8
const EDGE_PX := 1.5
const CHAMFER_LIFT := 0.4
const CHAMFER_PX := 2.0
## The rim light on the far edge: the core's light on the side that faces it (width px, alpha; its glow's steps and
## reach px).
const RIM_PX := 2.0
const RIM_A := 0.9
const RIM_GLOW_STEPS := 3
const RIM_GLOW_PX := 8.0
## The floor emitter under the foot: its width (share of the foot), its depth (px), its alpha and rings.
const EMIT_W := 0.6
const EMIT_H := 9.0
const EMIT_A := 0.18
const EMIT_RINGS := 4
const EMIT_STEPS := 28

var tilt: Tilt = Tilt.FAR_RIGHT
## The vanishing point's height in this frame's own coordinates (the core's centre; set by the stage's layout).
var vp_y: float = 0.0
var fill: Color = Palette.HQ_SLATE
var edge: Color = Palette.DESK_METAL
var rim: Color = Palette.CELL_PINK
var _box := StyleBoxEmpty.new()


func _init(p_tilt: Tilt = Tilt.FAR_RIGHT, p_fill: Color = Palette.HQ_SLATE, p_edge: Color = Palette.DESK_METAL,
		p_rim: Color = Palette.CELL_PINK) -> void:
	tilt = p_tilt
	fill = p_fill
	edge = p_edge
	rim = p_rim
	add_theme_stylebox_override("panel", _box)
	resized.connect(_refit)


## Call Down: the vanishing point's height in this frame's coordinates; the quad and the content rect follow.
func set_vp(y: float) -> void:
	vp_y = y
	_refit()


## The tilted quad's four corners, clockwise from the head's left (this frame's coordinates).
func quad() -> PackedVector2Array:
	var w: float = size.x
	var h: float = size.y
	match tilt:
		Tilt.FAR_RIGHT:
			var fx: float = w * (1.0 - SQUEEZE)
			return PackedVector2Array([Vector2.ZERO, Vector2(fx, _far(0.0)), Vector2(fx, _far(h)), Vector2(0.0, h)])
		Tilt.FAR_LEFT:
			var lx: float = w * SQUEEZE
			return PackedVector2Array([Vector2(lx, _far(0.0)), Vector2(w, 0.0), Vector2(w, h), Vector2(lx, _far(h))])
		_:
			var s: float = w * PITCH_SQUEEZE
			return PackedVector2Array([Vector2(s, 0.0), Vector2(w - s, 0.0), Vector2(w, h), Vector2(0.0, h)])


## The largest axis-aligned rect inside the quad (PORT NOTES B5: top = the lower of the head's ends, bottom = the
## higher of the foot's, left / right the near and the far edge), clamped to this frame.
func content_rect() -> Rect2:
	var q: PackedVector2Array = quad()
	var top: float = clampf(maxf(q[0].y, q[1].y), 0.0, size.y)
	var bottom: float = clampf(minf(q[2].y, q[3].y), top, size.y)
	var left: float = maxf(q[0].x, q[3].x)
	var right: float = minf(q[1].x, q[2].x)
	return Rect2(left, top, maxf(0.0, right - left), bottom - top)


## The outline drawn: the quad with its head's near corner and its foot's far corner cut.
func outline() -> PackedVector2Array:
	var q: PackedVector2Array = quad()
	var near_head: int = 1 if tilt == Tilt.FAR_LEFT else 0
	var far_foot: int = 3 if tilt == Tilt.FAR_LEFT else 2
	var out := PackedVector2Array()
	for i in 4:
		if i == near_head or i == far_foot:
			var prev: Vector2 = q[(i + 3) % 4]
			var nxt: Vector2 = q[(i + 1) % 4]
			out.append(q[i] + (prev - q[i]).normalized() * CUT)
			out.append(q[i] + (nxt - q[i]).normalized() * CUT)
		else:
			out.append(q[i])
	return out


func _far(y: float) -> float:
	return vp_y + (y - vp_y) * KEEP


func _refit() -> void:
	var r: Rect2 = content_rect()
	_box.content_margin_left = r.position.x + PAD
	_box.content_margin_top = r.position.y + PAD
	_box.content_margin_right = maxf(0.0, size.x - r.end.x) + PAD
	_box.content_margin_bottom = maxf(0.0, size.y - r.end.y) + PAD
	queue_redraw()


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var poly: PackedVector2Array = outline()
	var q: PackedVector2Array = quad()
	for i in HALO_STEPS:
		var t: float = float(i + 1) / float(HALO_STEPS)
		for ring in Geometry2D.offset_polygon(poly, HALO_PX * t):
			_closed(ring, Color(edge.lightened(0.3), HALO_A * (1.0 - t)), HALO_PX / float(HALO_STEPS) + 1.0)
	_emitter(q)
	draw_colored_polygon(poly, Color(fill, FILL_A))
	var y: float = SCAN_PITCH
	while y < size.y:
		for seg in Geometry2D.clip_polyline_with_polygon(PackedVector2Array([Vector2(-1.0, y), Vector2(size.x + 1.0, y)]), poly):
			if seg.size() >= 2:
				draw_line(seg[0], seg[seg.size() - 1], Color(Palette.INK, SCAN_A), 1.0)
		y += SCAN_PITCH
	for i in GLOW_STEPS:
		var t: float = float(i + 1) / float(GLOW_STEPS)
		for ring in Geometry2D.offset_polygon(poly, -GLOW_PX * t):
			_closed(ring, Color(edge.lightened(0.2), GLOW_A * (1.0 - t)), GLOW_PX / float(GLOW_STEPS) + 0.5)
	_closed(poly, Color(edge, EDGE_A), EDGE_PX)
	draw_line(q[0], q[1], Color(edge.lightened(CHAMFER_LIFT), EDGE_A), CHAMFER_PX, true)
	var far: Array = _far_edge(q)
	if not far.is_empty():
		for i in RIM_GLOW_STEPS:
			var t: float = float(i + 1) / float(RIM_GLOW_STEPS)
			draw_line(far[0], far[1], Color(rim, RIM_A * 0.25 * (1.0 - t)), RIM_PX + RIM_GLOW_PX * t, true)
		draw_line(far[0], far[1], Color(rim, RIM_A), RIM_PX, true)


## The far edge (the side the core lights), or none for the console.
func _far_edge(q: PackedVector2Array) -> Array:
	match tilt:
		Tilt.FAR_RIGHT:
			return [q[1], q[2]]
		Tilt.FAR_LEFT:
			return [q[0], q[3]]
	return []


## The floor emitter: a flat light pool under the foot's middle.
func _emitter(q: PackedVector2Array) -> void:
	var mid: Vector2 = (q[2] + q[3]) * 0.5 + Vector2(0.0, EMIT_H * 0.6)
	var rx: float = absf(q[2].x - q[3].x) * EMIT_W * 0.5
	for i in EMIT_RINGS:
		var t: float = float(i + 1) / float(EMIT_RINGS)
		var pts := PackedVector2Array()
		for k in EMIT_STEPS:
			var a: float = TAU * float(k) / float(EMIT_STEPS)
			pts.append(mid + Vector2(cos(a) * rx * t, sin(a) * EMIT_H * t))
		draw_colored_polygon(pts, Color(edge.lightened(0.4), EMIT_A / float(EMIT_RINGS)))


func _closed(pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, col, w, true)
