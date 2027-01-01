class_name RootWheel
extends Control
## /root: the HQ's own wheel and its health. Five wedges, each may carry a sticker; a wedge cracks when the health falls to its mark
## (80, 60, 40, 20, 0 percent) and does nothing until the HQ is repaired above it. The look is the plate notebook_root_wheel.jpg: painted on
## the marbled cover, a filled wedge is torn, sprayed paper with a black stencil. One Control, drawn by itself at any size.

const WEDGES := 5
const HUB := 0.36
const GAP := 0.045
const RIM := 7.0
const RIM_W := 0.05
const STEPS := 22
const SIGN_AT := 0.70
const SIGN_R := 0.2
const MARK_AT := 1.15
const MARK_PX := 20
const CALL_PX := 28
## The percentage in the hub and the name under it, shares of the radius; the splatter round the hub.
const HEALTH_PX := 0.25
const NAME_PX := 0.13
const SPLASH := 26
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
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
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
	var k := radius / 190.0
	NotebookKit.polygon(self, _disc(c, radius), NotebookKit.look.marble, NotebookKit.look.marble_scale, Palette.TEXT_MID)
	for i in wedges.size():
		_wedge(c, i)
	draw_arc(c, radius + RIM * k * 0.5, 0, TAU, 72, Palette.VINYL_INK, radius * RIM_W, true)
	draw_arc(c, radius + RIM * k, 0, TAU, 72, Palette.LABEL_TAPE.lightened(0.25), maxf(1.0, 1.5 * k), true)
	for i in SPLASH:
		var at := Vector2.UP.rotated(TAU * i / SPLASH) * radius * (HUB + 0.045 * NotebookKit.same(i, 3))
		draw_circle(c + at, radius * (0.012 + 0.03 * NotebookKit.same(i, 5)), Palette.VINYL_INK, true, -1.0, true)
	draw_circle(c, radius * HUB, Palette.VINYL_INK, true, -1.0, true)
	var ink := Palette.GAIN if health > 60 else Palette.WARN if health > 20 else Palette.HARM
	PanelKit.say(self, "%d%%" % health, c + Vector2(0, radius * 0.06), roundi(radius * HEALTH_PX), ink, 0.5)
	NotebookKit.pen(self, "/ROOT", c + Vector2(0, radius * 0.22), roundi(radius * NAME_PX), Palette.TEXT_HI, 0.5)
	for i in wedges.size():
		_mark(c, i)


static func _disc(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 72:
		out.append(c + Vector2.UP.rotated(TAU * i / 72.0) * r)
	return out


func _ring(c: Vector2, i: int, inner: float, outer: float) -> PackedVector2Array:
	var a0 := _from(i) + GAP
	var a1 := _from(i + 1) - GAP
	var ring := PackedVector2Array()
	for k in STEPS + 1:
		ring.append(c + Vector2.UP.rotated(lerpf(a0, a1, k / float(STEPS))) * radius * outer)
	for k in STEPS + 1:
		ring.append(c + Vector2.UP.rotated(lerpf(a1, a0, k / float(STEPS))) * radius * inner)
	return ring


func _wedge(c: Vector2, i: int) -> void:
	var out := cracked(i)
	var a0 := _from(i) + GAP
	var a1 := _from(i + 1) - GAP
	var k := radius / 190.0
	var thing: Dictionary = {} if i == lifted else wedges[i]["sticker"]
	var at := sticker_at(i)
	if thing.is_empty():
		var ring := _ring(c, i, HUB + 0.04, 0.95)
		ring.append(ring[0])
		draw_polyline(ring, Palette.TEXT_MID, maxf(1.0, 2.0 * k), true)
		if open or calling:
			ChoiceMark.round_slot(self, at, sticker_r(), Palette.TEXT_LO if out else Palette.CELL_ACID)
	else:
		NotebookKit.torn(self, _ring(c, i, HUB + 0.03, 0.94), NotebookKit.tone(thing["sign"]), k * 1.2, i, not out)
		NotebookKit.stencil(self, thing, at, sticker_r() * 1.12)
	if out:
		for line: Array in CRACKS:
			var pts := PackedVector2Array()
			for q: Vector2 in line:
				pts.append(c + Vector2.UP.rotated(lerpf(a0, a1, q.x)) * radius * lerpf(HUB + 0.03, 0.98, q.y))
			draw_polyline(pts, Palette.VINYL_EXTRUDE, 7.0 * k, true)
			draw_polyline(pts, Palette.STICKER_DIE_CUT, 2.0 * k, true)


## At the wedge's end: the health at which it cracks, by hand on the marble.
func _mark(c: Vector2, i: int) -> void:
	var px := roundi((CALL_PX if calling else MARK_PX) * radius / 190.0)
	if px < 8:
		return
	var words := str(int(wedges[i]["cracks_at"]))
	var f := Palette.hand()
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := c + Vector2.UP.rotated(_from(i + 1)) * radius * MARK_AT + Vector2(-w * 0.5, px * 0.36)
	draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(px * 0.7), Palette.VINYL_INK)
	draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.STICKER_FILL_YELLOW[0] if calling else Palette.TEXT_LO if cracked(i) else Palette.TEXT_HI)
