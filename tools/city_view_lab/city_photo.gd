class_name CityPhoto
extends Control
## Lab: one of the crew as a photo: in the hand, on a site where they are locked, or held over one.

const FACES := {"HACKER": &"ghost", "GUNNER": &"breaker", "SAPPER": &"wrecker", "FIXER": &"rigger"}
const SIZE := Vector2(100, 124)

var person: Dictionary
## Out of the hand's reach: greyed, `place` written over it.
var away := false
var place := ""
## Only the outline of where somebody was.
var empty := false
var lost := false
## Locked at a site.
var posted := false
var lit := false


func _init(p_person: Dictionary, k: float = 1.0, tilt: float = 0.0) -> void:
	person = p_person
	size = SIZE * k
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var k := size.x / SIZE.x
	var all := Rect2(Vector2.ZERO, size)
	if empty:
		for i in 4:  # a dashed slot
			var a: Vector2 = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)][i]
			var b: Vector2 = [Vector2(size.x, 0), size, Vector2(0, size.y), Vector2.ZERO][i]
			draw_dashed_line(a, b, Color(Palette.TEXT_LO, 0.55), 2.0, 7.0)
		if place != "":
			draw_string(Palette.display(), Vector2(0, size.y * 0.42), place, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Palette.TEXT_LO)
		draw_string(Palette.hand(), Vector2(0, size.y - 9.0 * k), person["sign"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Palette.TEXT_LO)
		return
	draw_rect(Rect2(Vector2(3, 5) * k, size), Color(0, 0, 0, 0.6))
	if lit:
		draw_rect(all.grow(4.0), Palette.PENCIL_PLAN)
	draw_rect(all, Palette.PAPER if not away else Palette.PAPER.darkened(0.62))
	var pic := Rect2(Vector2(6, 6) * k, Vector2(size.x - 12.0 * k, size.y - 32.0 * k))
	var cls: StringName = FACES[person["cls"]]
	var at := PortraitBust.print_texture(cls, 0) as AtlasTexture
	var region := PortraitBust.square_region(at.region)
	region.size.y = minf(region.size.y, region.size.x * pic.size.y / pic.size.x)
	draw_texture_rect_region(at.atlas, pic, region, Color(1.25, 1.25, 1.25) if not away and not lost else Color(0.3, 0.3, 0.34))
	var px := roundi(17.0 * k)
	draw_string(Palette.hand(), Vector2(0, size.y - 8.0 * k), person["sign"], HORIZONTAL_ALIGNMENT_CENTER, size.x, px, Palette.INK)
	if away and place != "":
		var band := Rect2(pic.position + Vector2(0, pic.size.y - 21.0 * k), Vector2(pic.size.x, 21.0 * k))
		draw_rect(band, Color(0, 0, 0, 0.82))
		draw_string(Palette.display(), band.position + Vector2(0, 16.0 * k), place, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, roundi(12.0 * k), Palette.CELL_ACID)
	if posted:  # a padlock: here until the raid is over
		var c := Vector2(size.x - 4.0, 4.0)
		draw_circle(c, 11.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
		draw_arc(c + Vector2(0, -2), 4.0, PI, TAU, 12, Palette.PENCIL_PLAN, 2.5, true)
		draw_rect(Rect2(c + Vector2(-6, -2), Vector2(12, 8)), Palette.PENCIL_PLAN)
	if lost:
		draw_line(pic.position, pic.end, Palette.PENCIL_THREAT, 5.0 * k, true)
		draw_line(Vector2(pic.end.x, pic.position.y), Vector2(pic.position.x, pic.end.y), Palette.PENCIL_THREAT, 5.0 * k, true)
