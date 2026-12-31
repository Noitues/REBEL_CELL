class_name PanelTalentWheel
extends Control
## The talents of one person as a wheel in ballpoint on the page (plate notebook_talent_wheel.jpg, LOOK B; a stand-in for the kit's
## talent_wheel_view). Its places are the rules' places: the middle is level 2 (the class's own card), each later level fills one third:
## a large one and the two thin arcs outside it. A filled place is sprayed in its family's colour; an empty one is ink only.

## A talent's "size".
const CORE := &"core"
const MAJOR := &"major"
const MINOR := &"minor"
const LEVELS := 3
## The rings, shares of the radius: middle, large, inner arc, outer arc.
const RINGS := [Vector2(0.0, 0.2), Vector2(0.24, 0.57), Vector2(0.61, 0.77), Vector2(0.83, 1.0)]
## Where a level's third begins, and how far its inner arc is turned from it (so the arcs overlap like on the plate).
const FROM := -PI * 2.0 / 3.0
const INNER_TURN := PI / 3.0
const GAP := 0.05
const STEPS := 20
const TAG_PX := 20
const PICTURE := 0.13

var talents: Array = []
## The places of the next level glow.
var open := false
var radius := 160.0


func _init(p_talents: Array, p_open: bool, p_radius: float) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	name = "PanelTalentWheel"
	talents = p_talents
	open = p_open
	radius = p_radius
	size = Vector2.ONE * radius * 2.0
	mouse_filter = MOUSE_FILTER_IGNORE


## The talents of `kind` in the order they came.
func of_size(kind: StringName) -> Array:
	return talents.filter(func(t: Dictionary) -> bool: return t.get("size", MAJOR) == kind)


## Every filled place: [thing, its ring, its third], for the pointer.
func filled() -> Array:
	var out: Array = []
	for t: Dictionary in of_size(CORE).slice(0, 1):
		out.append([t, 0, 0])
	var major := of_size(MAJOR)
	for i in mini(LEVELS, major.size()):
		out.append([major[i], 1, i])
	var minor := of_size(MINOR)
	for i in mini(LEVELS * 2, minor.size()):
		@warning_ignore("integer_division")
		out.append([minor[i], 3 - i % 2, i / 2])
	return out


## The places the next level fills: [ring, third].
func opens() -> Array:
	if not open:
		return []
	if of_size(CORE).is_empty():
		return [[0, 0]]
	var n := of_size(MAJOR).size()
	return [[1, n], [2, n], [3, n]] if n < LEVELS else []


## The middle of a place, on this control.
func middle(ring: int, third: int) -> Vector2:
	var r: Vector2 = RINGS[ring]
	return size * 0.5 + (Vector2.ZERO if ring == 0 else Vector2.UP.rotated(_from(ring, third) + PI / LEVELS) * radius * (r.x + r.y) * 0.5)


func _from(ring: int, third: int) -> float:
	return FROM + TAU * third / LEVELS + (INNER_TURN if ring == 2 else 0.0)


func _shape(ring: int, third: int) -> PackedVector2Array:
	var c := size * 0.5
	var r: Vector2 = RINGS[ring] * radius
	var out := PackedVector2Array()
	if ring == 0:
		for i in STEPS * 2:
			out.append(c + Vector2.UP.rotated(TAU * i / (STEPS * 2.0)) * r.y)
		return out
	var a := _from(ring, third) + GAP
	var b := a + TAU / LEVELS - GAP * 2.0
	for i in STEPS + 1:
		out.append(c + Vector2.UP.rotated(lerpf(a, b, i / float(STEPS))) * r.y)
	for i in STEPS + 1:
		out.append(c + Vector2.UP.rotated(lerpf(b, a, i / float(STEPS))) * r.x)
	return out


func _draw() -> void:
	var k := radius / 160.0
	for q: Array in filled():
		NotebookKit.paint(self, _shape(q[1], q[2]), NotebookKit.tone(q[0]["sign"]), k, q[1] * 7 + q[2])
	for ring in RINGS.size():
		for third in (1 if ring == 0 else LEVELS):
			_ink(_shape(ring, third), k)
	for q: Array in filled():
		if q[1] >= 2:
			_tag(String(q[0]["name"]), q[1], q[2], NotebookKit.tone(q[0]["sign"]))
		else:
			NotebookKit.stencil(self, q[0], middle(q[1], q[2]), radius * PICTURE)
	for q: Array in opens():
		var ring := _shape(q[0], q[1])
		ring.append(ring[0])
		draw_polyline(ring, Palette.VINYL_INK, 7.0 * k, true)
		draw_polyline(ring, Palette.CELL_ACID, 4.0 * k, true)
		ChoiceMark.draw(self, middle(q[0], q[1]), (1.1 if q[0] < 2 else 0.6) * k)


## A line of ballpoint, gone over twice.
func _ink(ring: PackedVector2Array, k: float) -> void:
	for pass_n in 2:
		var line := PackedVector2Array()
		for i in ring.size():
			line.append(ring[i] + (Vector2(NotebookKit.same(i, pass_n), NotebookKit.same(i, pass_n + 9)) - Vector2(0.5, 0.5)) * 1.8 * k)
		line.append(line[0])
		draw_polyline(line, NotebookKit.look.pen, 1.4 * k, true)


## The name as a tag along the arc: pale in the family's colour, with a thick dark edge. At the foot of the wheel it reads the other way round.
func _tag(words: String, ring: int, third: int, tone: Color) -> void:
	var f := Palette.hand()
	var r: float = (RINGS[ring].x + RINGS[ring].y) * 0.5 * radius
	var mid := _from(ring, third) + PI / LEVELS
	var foot := cos(mid) < -0.1
	var px := roundi(TAG_PX * radius / 160.0)
	var room := (TAU / LEVELS - GAP * 4.0) * r
	while px > 9 and f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var way := -1.0 if foot else 1.0
	for rim: bool in [true, false]:
		var x := -f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
		for i in words.length():
			var w := f.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var a := mid + way * (x + w * 0.5) / r
			draw_set_transform(size * 0.5 + Vector2.UP.rotated(a) * r, a + (PI if foot else 0.0))
			var at := Vector2(-w * 0.5, px * 0.36)
			if rim:
				draw_string_outline(f, at, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, NotebookKit.look.stencil)
			else:
				draw_string(f, at, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, tone.lightened(0.8))
			x += w
	draw_set_transform(Vector2.ZERO)
