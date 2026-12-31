class_name CityNeon
extends Node3D
## The few places on nobody's ground where a night burns in neon, blue or violet: small groups with calm between them. Over some stands a sign that can be read on the map.

## So many groups the shader knows (`city_view.gdshaderinc`).
const MOST := 12
## What stands there; they are shops, no places of the campaign.
const WORDS: Array[String] = ["24H", "HOTEL", "NOODLES", "ARCADE"]
## Pixels of a letter as it is cut: the look says how high it is in metres.
const CUT := 64

var look: CityViewLookData
## x, z (metres), how far it reaches, 0 = blue, 1 = violet.
var groups := PackedVector4Array()
var _signs: Array[Label3D] = []
var _of: PackedInt32Array = []  # the group each sign stands over


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	name = "Neon"


## The houses of `city` its groups stand round: the highest first, `apart` metres from each other, `off` from each of `places` and `far` from `theirs`.
static func pick(city: RaidBoardCity, places: PackedVector2Array, theirs: Vector2, apart: float, off: float, far: float) -> PackedInt32Array:
	var order := range(city.footprints.size())
	order.sort_custom(func(a: int, b: int) -> bool: return a < b if city.heights[a] == city.heights[b] else city.heights[a] > city.heights[b])
	var out := PackedInt32Array()
	var taken := PackedVector2Array()
	for i: int in order:
		if city.footprints[i].size() < 3:
			continue
		var at := PencilShapes.bounds(city.footprints[i]).get_center()
		if at.distance_to(theirs) < far or Array(places).any(func(p: Vector2) -> bool: return p.distance_to(at) < off) or Array(taken).any(func(p: Vector2) -> bool: return p.distance_to(at) < apart):
			continue
		out.append(i)
		taken.append(at)
		if out.size() == MOST:
			break
	return out


## Lays the groups out round `places` (metres), blue ones only near `home`; `eye` = towards the map's camera.
func lay(city: RaidBoardCity, places: PackedVector2Array, theirs: Vector2, home: Vector2, eye: Vector3) -> void:
	groups.clear()
	for s in _signs:
		s.queue_free()
	_signs.clear()
	_of.clear()
	var side := Vector3(signf(eye.x), 0, 0)  # they stand on a roof's edge, along the houses, not towards who looks
	var face := Basis(Vector3.UP.cross(side), Vector3.UP, side)
	var houses := pick(city, places, theirs, look.neon_apart, look.neon_off, look.core_quarter.x)
	for i in houses.size():
		var at := PencilShapes.bounds(city.footprints[houses[i]]).get_center()
		var violet := i % 2 == 1 and at.distance_to(home) > look.neon_violet_off
		groups.append(Vector4(at.x, at.y, look.neon_reach * lerpf(0.75, 1.2, RaidBoardEffects.luck(i + 41)), 1.0 if violet else 0.0))
		var clear := not Array(places).any(func(p: Vector2) -> bool: return p.distance_to(at) < look.neon_word_off)  # beside a place's name it would be read with it
		if clear and _signs.size() < WORDS.size():
			var s := Label3D.new()
			s.text = WORDS[_signs.size()]
			s.font = Palette.display()
			s.font_size = CUT
			s.pixel_size = look.neon_word * look.metre / CUT
			s.outline_size = 8
			s.outline_modulate = Palette.VINYL_EXTRUDE
			s.modulate = look.neon_words[int(violet)]
			s.shaded = false
			s.no_depth_test = true  # a sign half behind a roof is no word
			s.transform = Transform3D(face, Vector3(at.x, look.neon_high, at.y) * look.metre)
			add_child(s)
			_signs.append(s)
			_of.append(i)


## Which signs stand there: none off the map or on ground that is `lit` (func(at: Vector2) -> bool), nor in the dark of a cut; `dark`: how much darker it is there.
func show_signs(on_map: float, lit: Callable, dark: float) -> void:
	for i in _signs.size():
		var g := groups[_of[i]]
		var near := [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]  # a word across the border would be a place of ours
		_signs[i].visible = on_map >= 1.0 and not near.any(func(off: Vector2) -> bool: return lit.call(Vector2(g.x, g.y) + off * look.neon_word * 3.0))
		_signs[i].modulate = look.neon_words[int(g.w)].darkened(clampf(dark, 0.0, 1.0))
