class_name UpgradePatch
extends Control
## A raid upgrade we carry as a patch of cloth in the WAR CHEST: the raid's own sign (`RaidBoardGlyphs`) on the colour of the piece it changes, sewn on with
## thread. Every rank is one thick stitch; those still to be won are the same shape, empty. An empty `id`: a place that is free. View only.

const LOOK := HqTable.LOOK

var id: String
var rank: int
var ranks: int
## Not the newest one: its colour is a little washed out.
var quiet := false:
	set(on):
		quiet = on
		queue_redraw()
var _dye: Color
var _tone: Color:
	get:
		return _dye.lerp(Palette.PAPER.darkened(0.25), LOOK.patch_quiet) if quiet else _dye


func _init(p_id: String, p_rank: int, p_ranks: int, tone: Color, tilt: float) -> void:
	id = p_id
	rank = p_rank
	ranks = p_ranks
	_dye = tone
	size = LOOK.patch
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	name = "Patch_" + id
	mouse_filter = MOUSE_FILTER_PASS


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if id == "":
		var at: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
		for i in 4:
			draw_dashed_line(at[i], at[(i + 1) % 4], NotebookLook.shared().grey_pen, 1.6, 6.0, true, true)
		return
	draw_rect(Rect2(Vector2(3, 5), size), Palette.SHADOW)
	_threads(r)
	draw_rect(r, _tone)
	var weave := LOOK.patch_weave
	for y in range(0, int(size.y), 4):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(_tone.darkened(0.35), weave), 1.0)
	for x in range(0, int(size.x), 4):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(_tone.lightened(0.45), weave), 1.0)
	var seam := r.grow(-LOOK.patch_seam)
	for side: Array in [[seam.position, Vector2(seam.end.x, seam.position.y)], [Vector2(seam.end.x, seam.position.y), seam.end],
			[seam.end, Vector2(seam.position.x, seam.end.y)], [Vector2(seam.position.x, seam.end.y), seam.position]]:
		draw_dashed_line(side[0] + Vector2(1, 2), side[1] + Vector2(1, 2), _tone.darkened(0.45), 2.5, 9.0, true, true)
		draw_dashed_line(side[0], side[1], Palette.PAPER, 2.5, 9.0, true, true)
	RaidBoardGlyphs.solid(self, id, Vector2(size.x * 0.5, size.y * LOOK.patch_sign_down), LOOK.patch_sign, Palette.VINYL_INK)
	_ranks(_tone.darkened(0.6))


## The cloth is cut, not hemmed: short ends of its threads all round.
func _threads(r: Rect2) -> void:
	for i in range(0, int(size.x), 5):
		var out := float((i * 7) % 5) + 1.0
		draw_line(Vector2(i, -out), Vector2(i, 2), _tone.darkened(0.15), 1.2)
		draw_line(Vector2(i, r.end.y - 2.0), Vector2(i, r.end.y + 6.0 - out), _tone.darkened(0.2), 1.2)
	for i in range(0, int(size.y), 5):
		var out := float((i * 11) % 5) + 1.0
		draw_line(Vector2(-out, i), Vector2(2, i), _tone.darkened(0.15), 1.2)
		draw_line(Vector2(r.end.x - 2.0, i), Vector2(r.end.x + 6.0 - out, i), _tone.darkened(0.2), 1.2)


## A stitch for every rank there is: sewn, or its empty place.
func _ranks(hole: Color) -> void:
	var one := LOOK.patch_stitch
	for i in ranks:
		var mid := Vector2(size.x * 0.5 + (i - (ranks - 1) * 0.5) * (one.x + LOOK.patch_stitch_gap), size.y - LOOK.patch_stitch_up)
		var a := mid - Vector2(one.x * 0.5, -2.0)
		var b := mid + Vector2(one.x * 0.5, -2.0)
		if i >= rank:
			draw_line(a, b, hole, one.y + 3.0, true)
			draw_line(a, b, _tone.darkened(0.12), one.y - 1.0, true)
		else:
			draw_line(a + Vector2(0, 2), b + Vector2(0, 2), Palette.SHADOW, one.y + 3.0, true)
			draw_line(a, b, Palette.VINYL_INK, one.y + 3.0, true)
			draw_line(a, b, Palette.PAPER, one.y, true)
