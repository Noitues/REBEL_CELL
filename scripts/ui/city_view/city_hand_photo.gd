class_name CityHandPhoto
extends Control
## One of the crew as a photo: in the hand, on the way, beside the place they go to, or at the place they hold.

const FACES := {"HACKER": &"ghost", "GUNNER": &"breaker", "SAPPER": &"wrecker", "FIXER": &"rigger"}

var look: CityViewLookData
var person: Dictionary
## Chosen or held; at a place they cannot leave before the raid is over; pointed at there; over ground where nobody can be sent.
var lit := false
var posted := false
var hot := false
## The kind of the place they are posted at ("": our HQ).
var post := ""
var _pencil: PencilSet
var slash := false
## How far the loss is written on a lost one: first it goes dim, then one stroke, then the other (1 = all of it).
var written := 1.0
## Turned away: what is seen is the good it was bought as.
var back: Dictionary = {}


func _init(p_person: Dictionary, p_look: CityViewLookData) -> void:
	person = p_person
	look = p_look
	size = look.card_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Stands with its middle at `at`, `k` of its size, turned `tilt` degrees, seen `wide` of its width (while it turns over).
func stand(at: Vector2, k: float, tilt: float, wide: float = 1.0) -> void:
	position = at - size * 0.5
	scale = Vector2(k * wide, k)
	rotation_degrees = tilt


## What it covers on the screen (upright).
func area() -> Rect2:
	var s := size * scale.y
	return Rect2(position + size * 0.5 - s * 0.5, s)


func _draw() -> void:
	if not back.is_empty():
		CityGood.paint(self, look, back, true, false, false)
		return
	var lost: bool = person.get("lost", false)
	var all := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(9, 13) if lit else Vector2(3, 5), size), look.card_shade)
	if lit or hot:
		draw_rect(all.grow(4.0 if lit else 6.0), Palette.STICKER_SAFE)
	draw_rect(all, Palette.PAPER)
	var pic := Rect2(Vector2(6, 6), Vector2(size.x - 12.0, size.y - 32.0))
	var at := PortraitBust.print_texture(FACES.get(person["cls"], StringName(person["cls"])), 0) as AtlasTexture
	var region := PortraitBust.square_region(at.region)
	region.size.y = minf(region.size.y, region.size.x * pic.size.y / pic.size.x)
	draw_texture_rect_region(at.atlas, pic, region, look.photo_light.lerp(look.photo_lost, clampf(written * 3.0, 0.0, 1.0)) if lost else look.photo_light)
	draw_string(Palette.hand(), Vector2(0, size.y - 8.0), person["sign"], HORIZONTAL_ALIGNMENT_CENTER, size.x, look.text_name, Palette.INK)
	if post != "":  # the sign of the place they start from
		var c := Vector2(size.x - 8.0, 8.0)
		draw_circle(c, 19.0, Palette.STICKER_DIE_CUT, true, -1.0, true)
		draw_circle(c, 16.0, Palette.CELL_ACID, true, -1.0, true)
		RaidBoardGlyphs.site(self, post, c, 10.0, Palette.VINYL_INK)
	if posted and not person.get("asked", false):  # a padlock: here until the raid is over
		var c := Vector2(size.x - 6.0, 6.0)
		draw_circle(c, 21.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
		draw_arc(c + Vector2(0, -4), 7.5, PI, TAU, 12, Palette.STICKER_SAFE, 4.5, true)
		draw_rect(Rect2(c + Vector2(-11, -4), Vector2(22, 15)), Palette.STICKER_SAFE)
	_cross.call_deferred(pic)  # no node is made while drawing


## The pencil over picture `pic`: one stroke where nobody can go, two over who is lost, as far as they are `written`.
func _cross(pic: Rect2) -> void:
	if _pencil == null:
		if not _marked():
			return
		_pencil = PencilSet.under(self)
	_pencil.begin()
	var first := clampf(written * 3.0 - 1.0, 0.0, 1.0)
	if slash or (person.get("lost", false) and first > 0.0):
		_pencil.stroke("one", [PackedVector2Array([pic.position, pic.end])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, 1.0 if slash else first, 0.0, false, 6)
	if person.get("lost", false) and written > 0.67:
		_pencil.stroke("two", [PackedVector2Array([Vector2(pic.end.x, pic.position.y), Vector2(pic.position.x, pic.end.y)])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, clampf(written * 3.0 - 2.0, 0.0, 1.0), 0.0, false, 7)
	_pencil.end()


func _marked() -> bool:
	return slash or person.get("lost", false)
