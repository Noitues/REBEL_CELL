class_name BJackPulse
extends Control
## PCN1 (CY5 beats 3-4): the electric pulse of the jack-in. Over the game it draws our HQ's dot, the path along the raid streets to
## the picked node, a bright head running fast along it (`run` 0..1) with a fading trail, and the ring at the node. View only,
## every px given in the overlay's own space; the caller drives `run` and `fade`.

const HEAD_R := 7.0
const GLOW_R := 18.0
const TRAIL_SHARE := 0.22
const LINE_W := 3.0
const HALO_W := 9.0
const RING_R := 26.0
const RING_W := 3.0

var path: PackedVector2Array = PackedVector2Array()
## 0..1 along the path (the head); the trail is the stretch behind it.
var run: float = 0.0
## 1 fully shown, 0 gone (the trail and the ring fade after the landing).
var fade: float = 1.0
var _len: Array[float] = []
var _total: float = 0.0


func _init() -> void:
	name = "JackPulse"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50


## Sets the path (overlay px, source first) and measures it.
func set_path(p: PackedVector2Array) -> void:
	path = p
	_len.clear()
	_total = 0.0
	for i in p.size():
		if i > 0:
			_total += p[i].distance_to(p[i - 1])
		_len.append(_total)
	queue_redraw()


## The point `share` (0..1) of the path's length along it.
func point_at(share: float) -> Vector2:
	if path.is_empty():
		return Vector2.ZERO
	if path.size() == 1 or _total <= 0.0:
		return path[0]
	var d: float = clampf(share, 0.0, 1.0) * _total
	for i in range(1, path.size()):
		if d <= _len[i]:
			var seg: float = _len[i] - _len[i - 1]
			return path[i - 1].lerp(path[i], 0.0 if seg <= 0.0 else (d - _len[i - 1]) / seg)
	return path[path.size() - 1]


## Sets the head and the fade and redraws.
func drive(p_run: float, p_fade: float) -> void:
	run = clampf(p_run, 0.0, 1.0)
	fade = clampf(p_fade, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if path.size() < 1 or fade <= 0.0:
		return
	var col: Color = Palette.NET_CYAN
	draw_circle(path[0], HEAD_R * 0.7, Color(col, 0.8 * fade))
	# the node's ring (shown from the start, bright at the landing)
	var end: Vector2 = path[path.size() - 1]
	var land: float = smoothstep(0.85, 1.0, run)
	draw_arc(end, RING_R, 0.0, TAU, 40, Color(col, (0.45 + 0.55 * land) * fade), RING_W + 2.0 * land)
	if path.size() < 2:
		return
	var tail: float = maxf(0.0, run - TRAIL_SHARE)
	var pts := PackedVector2Array()
	pts.append(point_at(tail))
	for i in range(1, path.size()):
		var s: float = _len[i] / maxf(_total, 0.001)
		if s > tail and s < run:
			pts.append(path[i])
	pts.append(point_at(run))
	if pts.size() > 1:
		draw_polyline(pts, Color(col, 0.25 * fade), HALO_W, true)
		draw_polyline(pts, Color(Palette.TERMINAL_TEXT, 0.9 * fade), LINE_W, true)
	var head: Vector2 = point_at(run)
	draw_circle(head, GLOW_R, Color(col, 0.22 * fade))
	draw_circle(head, HEAD_R, Color(Palette.TERMINAL_TEXT, fade))
