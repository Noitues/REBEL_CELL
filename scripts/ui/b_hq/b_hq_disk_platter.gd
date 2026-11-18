class_name BHqDiskPlatter
extends Control
## SC6b (designer pick 2026-11-17, HQ = Disk Map A2): the /root platter, HQ integrity as wedges round a hub, one wedge
## per integrity point. A corrupted wedge carries only the corrupted effect on the slice (no words, no tape, no marker);
## the next wedge REPAIR fixes is marked. This is the plain placeholder (Palette tokens); art supplies the look and the
## corrupted-slice effect.
##
## ART SEAM: the screen's "PlatterSlot" holds one view. `mount` fills the slot with `make_view()` (art swaps that one
## function for its `HqPlatter`) and drives it with the three values `show_platter(integrity, max_integrity, next_repair)`;
## a view that has `show_integrity(integrity, max_integrity, next_repair: bool)` (art's HqPlatter) is called with that instead
## (the next wedge is marked only when next_repair and integrity < max). View only; changes no state.

## Hub radius and the inner / outer rim, as shares of the half size.
const HUB_SHARE := 0.30
const RIM_INNER := 0.38
const RIM_OUTER := 0.94
## Gap between wedges (rad) and the arc steps per wedge.
const WEDGE_GAP := 0.03
const ARC_STEPS := 6
## The corrupted effect: two offset rims (px) and the dark slice fill share.
const GLITCH_OFFSET := 2.0
const GLITCH_PX := 2.0
const NEXT_PX := 3.0
const HUB_PX := 2.0
const START_ANGLE := -PI / 2.0

var integrity: int = 0
var max_integrity: int = 1
## The wedge the next REPAIR fixes (0-based; -1 = none, integrity is full).
var next_repair: int = -1


## Fills `slot` with the platter view (once) and shows the three values on it.
static func mount(slot: Control, p_integrity: int, p_max: int) -> void:
	if slot.get_child_count() == 0:
		slot.add_child(make_view())
	var v: Node = slot.get_child(0)
	var nxt: int = next_of(p_integrity, p_max)
	if v.has_method("show_integrity"):
		v.call("show_integrity", p_integrity, p_max, nxt >= 0)
	elif v.has_method("show_platter"):
		v.call("show_platter", p_integrity, p_max, nxt)


## The view the slot holds (art replaces this with its HqPlatter).
static func make_view() -> Control:
	var v := BHqDiskPlatter.new()
	v.name = "Platter"
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	return v


## The wedge one REPAIR fixes: the first corrupted one (-1 when integrity is full).
static func next_of(p_integrity: int, p_max: int) -> int:
	return p_integrity if p_integrity < p_max else -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The three values the platter shows.
func show_platter(p_integrity: int, p_max: int, p_next: int) -> void:
	integrity = clampi(p_integrity, 0, maxi(1, p_max))
	max_integrity = maxi(1, p_max)
	next_repair = p_next
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var half: float = minf(size.x, size.y) * 0.5
	var n: int = max_integrity
	var step: float = TAU / float(n)
	for i in n:
		var a0: float = START_ANGLE + step * i + WEDGE_GAP * 0.5
		var a1: float = START_ANGLE + step * (i + 1) - WEDGE_GAP * 0.5
		var pts: PackedVector2Array = _ring(c, half * RIM_INNER, half * RIM_OUTER, a0, a1)
		if i < integrity:
			draw_colored_polygon(pts, BHqLook.cyan())
			continue
		draw_colored_polygon(pts, Palette.NIGHT_BLOCK)
		# the corrupted effect: the rims split into two offset colors
		var outer: PackedVector2Array = _arc(c, half * RIM_OUTER, a0, a1)
		draw_polyline(_shift(outer, Vector2(GLITCH_OFFSET, 0.0)), Palette.HEAT_FLAGGED, GLITCH_PX)
		draw_polyline(_shift(outer, Vector2(-GLITCH_OFFSET, 0.0)), BHqLook.cyan(), GLITCH_PX)
		if i == next_repair:
			draw_polyline(pts + PackedVector2Array([pts[0]]), Palette.CELL_ACID, NEXT_PX)
	draw_circle(c, half * HUB_SHARE, BHqLook.GLASS)
	draw_arc(c, half * HUB_SHARE, 0.0, TAU, n * ARC_STEPS, BHqLook.cyan(), HUB_PX, true)


static func _arc(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in ARC_STEPS + 1:
		out.append(c + Vector2.from_angle(lerpf(a0, a1, float(k) / ARC_STEPS)) * r)
	return out


static func _ring(c: Vector2, r0: float, r1: float, a0: float, a1: float) -> PackedVector2Array:
	var out: PackedVector2Array = _arc(c, r1, a0, a1)
	var inner: PackedVector2Array = _arc(c, r0, a0, a1)
	inner.reverse()
	out.append_array(inner)
	return out


static func _shift(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + d)
	return out
