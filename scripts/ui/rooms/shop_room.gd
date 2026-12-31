class_name ShopRoom
extends RefCounted
## What stands in the shop: a dark back room somewhere behind theirs, with a light of its own. Pegboard, hatch and counter are where `BOfferView` draws them,
## so its page comes on over the room's own; boxes and shelves stand along the side walls, seen only on the way in. Built with `LockKit` in the frame of a
## room's things (BU, x from the middle, y up from the floor, z from the back wall). Pure geometry. Numbers: `at_rest.mainframe.shop`.

const PROP := StreetRoomKit.Surface.PROP
const LIT := StreetRoomKit.Surface.LIT
const CLOTH := StreetRoomKit.Surface.CLOTH
## Boxes on a side shelf: [along it, how wide, how high] in shares of a board; the two sides read it from other ends.
const BOXES: Array = [[0.02, 0.24, 0.62], [0.29, 0.17, 0.42], [0.50, 0.28, 0.74], [0.81, 0.16, 0.5]]
const LINKS := 10

var _kit := LockKit.new()
var _look: Dictionary
var _across: float
var _high: float
var _eye: float


## The things of the shop for a hall `size` large whose picture at rest is `across` wide at its back wall, seen from `eye` before that wall.
static func mesh(look: Dictionary, size: Vector2, across: float, eye: float) -> ArrayMesh:
	var s := ShopRoom.new()
	s._look = look
	s._across = across
	s._high = size.y
	s._eye = eye
	s._board()
	s._hatch()
	s._counter()
	s._sides(size.x)
	s._cables()
	return s._kit.commit()


## Page px of the shop (`BOfferView`) as shares of the whole picture: the page lies under the run's bar.
static func share(px: Vector2) -> Vector2:
	var k := (WorldRoom.PAGE.y - BGame.BODY_TOP) / WorldRoom.PAGE.y
	return (px * k + Vector2(0.0, BGame.BODY_TOP)) / WorldRoom.PAGE


## Where `px` of the page is `z` before the back wall.
func _at(px: Vector2, z: float) -> Vector3:
	var on := (share(px) - Vector2(0.5, 0.5)) * Vector2(1.0, -WorldRoom.PAGE.y / WorldRoom.PAGE.x) * _across * (_eye - z) / _eye
	return Vector3(on.x, on.y + _high * 0.5, z)


## A box whose front fills `r` of the page, from `back` to `front` before the wall.
func _box(r: Rect2, back: float, front: float, tone: Color, surface: int) -> void:
	var a := _at(r.position, front)
	var b := _at(r.end, front)
	_kit.box(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (back + front) * 0.5), Vector3(b.x - a.x, a.y - b.y, front - back), tone, surface)


func _tone(key: String) -> Color:
	return RoomMaterial.rgb(_look[key])


func _board() -> void:
	var r := BOfferView.BOARD
	_box(r.grow(6.0), 0.0, 0.03, _tone("steel"), PROP)
	_box(r, 0.03, 0.05, _tone("board"), CLOTH)
	for row in BOfferView.SHEET_ROWS:
		for i in 4:
			var hook := r.position + Vector2(BOfferView.SHEET_X + i * BOfferView.SHEET_PITCH + BOfferView.SHEET_SIZE.x * 0.5, BOfferView.SHEET_TOP + row * BOfferView.SHEET_ROW_PITCH)
			_box(Rect2(hook - Vector2(2.0, 14.0), Vector2(4.0, 14.0)), 0.05, 0.12, _tone("steel") * 6.0, PROP)
	_box(Rect2(r.position.x + 40.0, r.position.y - 16.0, r.size.x - 80.0, 6.0), 0.04, 0.10, _tone("pink"), LIT)


## The hatch to the outside: a shutter rolled half up before the opening in the wall (`opening`).
func _hatch() -> void:
	var r := BOfferView.CLERK
	var slats := int(_look["slats"])
	var down := r.size.y * float(_look["shut"])
	_box(Rect2(r.position - Vector2(6.0, 14.0), Vector2(r.size.x + 12.0, 26.0)), 0.0, 0.26, _tone("steel"), PROP)
	for i in slats:
		var high := down / slats
		_box(Rect2(r.position + Vector2(0.0, 12.0 + i * high), Vector2(r.size.x, high - 1.5)), 0.05, 0.10 if i % 2 == 0 else 0.085, _tone("slat") * (1.0 if i % 2 == 0 else 0.7), CLOTH)
	for x: float in [r.position.x - 6.0, r.end.x - 4.0]:
		_box(Rect2(x, r.position.y, 10.0, r.size.y), 0.0, 0.14, _tone("steel"), PROP)
	_box(Rect2(r.position + Vector2(0.0, 14.0 + down), Vector2(r.size.x, 5.0)), 0.05, 0.13, _tone("pink") * 0.5, LIT)


func _counter() -> void:
	var r := BOfferView.COUNTER
	var z := Vector2(_look["counter"][0], _look["counter"][1])
	_box(Rect2(r.position.x - 60.0, r.position.y + 10.0, r.size.x + 160.0, r.size.y + 120.0), z.x, z.y, _tone("steel"), PROP)
	_box(Rect2(r.position.x - 60.0, r.position.y, r.size.x + 160.0, 10.0), z.x - 0.05, z.y + 0.04, _tone("top"), PROP)
	_box(Rect2(r.position.x - 60.0, r.position.y + 11.0, r.size.x + 160.0, 3.0), z.y, z.y + 0.03, _tone("blue"), LIT)


## Shelves with boxes along both side walls, before the picture at rest begins.
func _sides(wide: float) -> void:
	var z := Vector2(_look["shelves"][0], _look["shelves"][1])
	var deep := float(_look["shelf_deep"])
	var rows := int(_look["rows"])
	var step := _high * 0.94 / rows
	for side: float in [-1.0, 1.0]:
		var x := side * (wide * 0.5 - deep * 0.5)
		for end: float in [z.x, z.y]:
			_kit.box(Vector3(x - side * deep * 0.45, _high * 0.45, end), Vector3(0.05, _high * 0.9, 0.05), _tone("steel"), PROP)
		for row in rows:
			var y := 0.12 + row * step
			_kit.box(Vector3(x, y, (z.x + z.y) * 0.5), Vector3(deep, 0.04, z.y - z.x), _tone("steel"), PROP)
			for i in BOXES.size():
				if (row * 3 + i + int(side)) % 5 == 0:
					continue
				var b: Array = BOXES[i if side > 0.0 else BOXES.size() - 1 - i]
				var long := (z.y - z.x) * float(b[1])
				var high := step * float(b[2])
				var at := lerpf(z.x, z.y, float(b[0])) + long * 0.5
				_kit.box(Vector3(x, y + 0.02 + high * 0.5, at), Vector3(deep * 0.8, high, long), _tone("card") * (1.0 if (row + i) % 2 == 0 else 0.65), CLOTH)
				if (row + i) % 3 == 0:  # its label
					_kit.box(Vector3(x - side * deep * 0.41, y + 0.02 + high * 0.5, at), Vector3(0.01, high * 0.35, long * 0.4), _tone("pink" if side > 0.0 else "blue") * 0.6, LIT)


## Cables from the sign along the ceiling to the hatch.
func _cables() -> void:
	for c: Array in _look["cables"]:
		var a := _at(Vector2(c[0], c[1]), 0.12)
		var b := _at(Vector2(c[2], c[3]), 0.12)
		var was := a
		for i in LINKS:
			var k := float(i + 1) / LINKS
			var now := a.lerp(b, k) + Vector3.DOWN * float(c[4]) * 4.0 * k * (1.0 - k)
			var thick := Vector3.UP * float(_look["cable"])
			var tone := _tone("steel") * 0.4
			_kit.quad(PackedVector3Array([was - thick, now - thick, now + thick, was + thick]), [tone, tone, tone, tone], CLOTH)
			was = now
