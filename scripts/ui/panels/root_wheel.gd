class_name RootWheel
extends Control
## /root: the HQ's own wheel and its health. Five wedges, each may carry a sticker; a wedge cracks when the health falls to its mark
## (80, 60, 40, 20, 0 percent) and does nothing until the HQ is repaired above it.

const WEDGES := 5
const HUB := 0.36
const GAP := 0.03
const RIM := 7.0
const STEPS := 22
const SIGN_AT := 0.70
const SIGN_R := 0.2
const MARK_AT := 1.10
const MARK_PX := 18
const CALL_PX := 28
## The percentage in the hub, a share of the radius.
const HEALTH_PX := 0.235
## The cracks of a wedge: lines from the rim inward, each a row of (share of the wedge's width, share of its depth).
const CRACKS := [[Vector2(0.38, 1.0), Vector2(0.47, 0.8), Vector2(0.40, 0.62), Vector2(0.52, 0.42), Vector2(0.46, 0.2), Vector2(0.55, 0.0)],
	[Vector2(0.47, 0.8), Vector2(0.66, 0.7), Vector2(0.74, 0.5), Vector2(0.93, 0.42)], [Vector2(0.40, 0.62), Vector2(0.22, 0.5), Vector2(0.14, 0.28), Vector2(0.02, 0.22)],
	[Vector2(0.52, 0.42), Vector2(0.68, 0.24), Vector2(0.72, 0.0)]]

var health := 100
var wedges: Array[Dictionary] = []
var radius := 190.0
## Every wedge without a sticker is an open slot.
var open := false
## A sticker is in the hand: the free wedges call, and the numbers say which cracks last.
var calling := false:
	set(v):
		calling = v
		queue_redraw()
## The wedge whose sticker is in the hand, -1: none.
var lifted := -1:
	set(v):
		lifted = v
		queue_redraw()


func _init(p_health: int, p_wedges: Array[Dictionary], p_radius: float) -> void:
	name = "RootWheel"
	health = p_health
	wedges = p_wedges
	radius = p_radius
	size = Vector2.ONE * radius * 2.0
	mouse_filter = MOUSE_FILTER_IGNORE


## True when wedge `i` does nothing now.
func cracked(i: int) -> bool:
	return health <= int(wedges[i]["cracks_at"])


## The middle of wedge `i`'s sticker, on this control.
func sticker_at(i: int) -> Vector2:
	return size * 0.5 + Vector2.UP.rotated(_from(i) + TAU / WEDGES * 0.5) * radius * SIGN_AT


## The wedge at `at` on this control, -1: none there.
func wedge_at(at: Vector2) -> int:
	var v := at - size * 0.5
	if v.length() < radius * HUB or v.length() > radius + RIM:
		return -1
	return mini(WEDGES - 1, floori(fposmod(v.angle() + PI * 0.5, TAU) / (TAU / WEDGES)))


## How large a sticker is.
func sticker_r() -> float:
	return radius * SIGN_R


func _from(i: int) -> float:
	return TAU * i / WEDGES


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c + Vector2(0, 8), radius + RIM, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(c, radius + RIM, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(c, radius, Palette.VINYL_INK, true, -1.0, true)
	for i in wedges.size():
		_wedge(c, i)
	draw_circle(c, radius * HUB, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(c, radius * HUB - 5.0, Palette.VINYL_INK, true, -1.0, true)
	var ink := Palette.GAIN if health > 60 else Palette.WARN if health > 20 else Palette.HARM
	PanelKit.say(self, "%d%%" % health, c + Vector2(0, radius * 0.09), roundi(radius * HEALTH_PX), ink, 0.5)
	PanelKit.say(self, "/root", c + Vector2(0, radius * 0.225), roundi(radius * 0.1), Palette.TEXT_HI, 0.5, Palette.mono())


func _wedge(c: Vector2, i: int) -> void:
	var out := cracked(i)
	var a0 := _from(i) + GAP
	var a1 := _from(i + 1) - GAP
	var ring := PackedVector2Array()
	for k in STEPS + 1:
		ring.append(c + Vector2.UP.rotated(lerpf(a0, a1, k / float(STEPS))) * (radius - 4.0))
	for k in STEPS + 1:
		ring.append(c + Vector2.UP.rotated(lerpf(a1, a0, k / float(STEPS))) * radius * (HUB + 0.03))
	var thing: Dictionary = {} if i == lifted else wedges[i]["sticker"]
	var base := Palette.CELL_PINK.darkened(0.45)
	draw_colored_polygon(ring, Palette.DISABLED.darkened(0.6) if out else base if not thing.is_empty() else base.darkened(0.35))
	var at := sticker_at(i)
	if thing.is_empty() and (open or calling):
		ChoiceMark.round_slot(self, at, sticker_r(), Palette.TEXT_LO if out else Palette.CELL_ACID)
	elif thing.is_empty():
		draw_arc(at, sticker_r(), 0, TAU, 30, Color(Palette.STICKER_DIE_CUT, 0.3), 2.0, true)
	else:
		PanelKit.sign(self, thing["sign"], at, sticker_r(), not out)
	if out:
		for line: Array in CRACKS:
			var pts := PackedVector2Array()
			for q: Vector2 in line:
				pts.append(c + Vector2.UP.rotated(lerpf(a0, a1, q.x)) * radius * lerpf(HUB + 0.03, 0.98, q.y))
			draw_polyline(pts, Palette.VINYL_EXTRUDE, 7.0, true)
			draw_polyline(pts, Palette.STICKER_DIE_CUT, 2.0, true)
	# at the wedge's end: the health at which it cracks
	PanelKit.say(self, str(int(wedges[i]["cracks_at"])), c + Vector2.UP.rotated(a1 + GAP) * radius * MARK_AT + Vector2(0, 7), CALL_PX if calling else MARK_PX, Palette.STICKER_FILL_YELLOW[0] if calling else Palette.TEXT_LO if out else Palette.TEXT_HI, 0.5)
