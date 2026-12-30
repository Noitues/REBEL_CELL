class_name TheirTowerMesher
extends TheirHqBuild
## Their tower: a foot with the gate, five storeys that each carry the board of one of their boss's powers, a crown with the crest.
## One body for all five bosses; the colours are the material's.

const STOREYS := 5
## Metres: where the first storey begins, a storey with its band of light, the wall of one, half its width and what each next one is thinner.
const FIRST := 96.0
const STEP := 150.0
const WALL_HIGH := 118.0
const WIDE := 112.0
const THINNER := 11.0
const FOOT := 150.0
const FOOT_HIGH := 70.0
## Half a board, and its middle over the storey's foot.
const BOARD := Vector2(54.0, 38.0)
const BOARD_UP := 52.0
const GATE := Vector2(21.0, 46.0)
const TOP := 1000.0


## Half the width of storey `i`.
static func half(i: int) -> float:
	return WIDE - THINNER * i


## The middle of board `i` in the tower's frame.
static func board(i: int) -> Vector3:
	return Vector3(0, FIRST + STEP * i + BOARD_UP, half(i) + 7.0)


func _init(p_metre: float) -> void:
	super(p_metre)
	middle = Vector3(0, TOP, 0)
	_foot()
	for i in STOREYS:
		_storey(i)
	_crown()


func _foot() -> void:
	storey = TOWER
	seed_of = 3.0
	box(Vector2.ZERO, Vector2(FOOT, FOOT), 0, FOOT_HIGH, Part.WALL, Part.ROOF)
	box(Vector2.ZERO, Vector2(FOOT + 6, FOOT + 6), FOOT_HIGH, FOOT_HIGH + 5)
	box(Vector2.ZERO, Vector2(FOOT + 4, FOOT + 4), 0, 7)
	box(Vector2.ZERO, Vector2(128, 128), FOOT_HIGH + 5, FIRST, Part.WALL, Part.ROOF)
	for i in 14:  # what stands on the foot's roof
		var x := lerpf(-140, 140, luck(i * 3 + 11))
		if absf(x) > 40.0:
			box(Vector2(x, 139), Vector2(lerpf(3, 9, luck(i + 40)), 5), FOOT_HIGH + 5, FOOT_HIGH + lerpf(10, 22, luck(i + 60)), Part.VENT if i % 2 else Part.METAL)
	for side: float in [-1.0, 1.0]:
		wedge(side * 48, 7, FOOT, FOOT + 40, 0, 66)
		wedge(side * 112, 8, FOOT, FOOT + 30, 0, 58)
		wedge(side * 144, 6, FOOT, FOOT + 22, 0, 66)
		for k in 3:
			beam(Vector3(side * (122 + k * 4.5), 0, FOOT + 2.5), Vector3(side * (122 + k * 4.5), 62 - k * 9, FOOT + 2.5), 2.4)
		beam(Vector3(side * 58, 63, FOOT + 5), Vector3(side * 104, 63, FOOT + 5), 1.6)
		_banner(Vector3(side * 81 - 15, 8, FOOT + 4), Vector2(30, 54))
		for k in 2:  # masts whose light climbs the wall
			var at := Vector3(side * (70 + k * 56), 0, FOOT + 62)
			beam(at, at + Vector3(0, 30, 0), 2.0)
			beam(at + Vector3(-5, 30, 0), at + Vector3(5, 30, 0), 2.6)
			for l in 3:
				box(Vector2(at.x - 4 + l * 4, at.z - 1.5), Vector2(1.5, 1.2), 30, 33, Part.LAMP, Part.LAMP, Color(0.8, 0.93, 1.0))
	# the gate: a portal of three steps with a lintel, and the door deep in it
	for side: float in [-1.0, 1.0]:
		box(Vector2(side * 27, FOOT + 8), Vector2(6, 9), 0, 54, Part.WALL)
		box(Vector2(side * 35, FOOT + 5), Vector2(3, 6), 0, 46)
		box(Vector2(side * 21.6, FOOT + 14), Vector2(0.9, 3.2), 0, GATE.y, Part.LAMP, Part.LAMP, Color(1.0, 0.05, 0.05))
	box(Vector2(0, FOOT + 9), Vector2(36, 11), 54, 62, Part.WALL)
	box(Vector2(0, FOOT + 12), Vector2(26, 11), 47, 54)
	box(Vector2(0, FOOT + 18), Vector2(22, 1.2), 47.6, 49.4, Part.LAMP, Part.LAMP, Color(1.0, 0.05, 0.05))
	face(Vector3(-GATE.x, 0, FOOT + 1), Vector3(GATE.x * 2, 0, 0), Vector3(0, GATE.y, 0), Part.GATE)
	for k in 3:
		box(Vector2(0, FOOT + 22 + k * 5), Vector2(34 + k * 5, 6), 0, 3.0 - k)


func _storey(i: int) -> void:
	storey = i
	seed_of = 11.0 + i * 7.0
	var low := FIRST + STEP * i
	var w := half(i)
	var top := low + WALL_HIGH
	box(Vector2.ZERO, Vector2(w, w), low, top, Part.WALL, Part.ROOF)
	for x: float in [-1.0, 1.0]:  # piers on the corners, cut off at a slant
		for z: float in [-1.0, 1.0]:
			box(Vector2(x * (w - 5), z * (w - 5)), Vector2(9, 9), low, top - 14, Part.WALL)
			var c := Vector3(x * (w - 5), top - 14, z * (w - 5))
			var tip := Vector3(x * (w - 9), top, z * (w - 9))
			for k in 4:
				var a: Vector3 = c + [Vector3(-9, 0, 9), Vector3(9, 0, 9), Vector3(9, 0, -9), Vector3(-9, 0, -9)][k]
				var b: Vector3 = c + [Vector3(9, 0, 9), Vector3(9, 0, -9), Vector3(-9, 0, -9), Vector3(-9, 0, 9)][k]
				facet(a, b, tip, Part.METAL)
	box(Vector2.ZERO, Vector2(w + 7, w + 7), low - 3, low + 2)
	# the band: light in a deep joint between two slabs
	box(Vector2.ZERO, Vector2(w + 9, w + 9), top, top + 5)
	box(Vector2.ZERO, Vector2(w + 3, w + 3), top + 5, top + 15, Part.BAND)
	box(Vector2.ZERO, Vector2(w + 9, w + 9), top + 15, top + 19)
	box(Vector2.ZERO, Vector2(w - 4, w - 4), top + 19, low + STEP - 3, Part.VENT, Part.ROOF)
	for k in 7:  # ribs across the band
		var x := lerpf(-w, w, (k + 0.5) / 7.0)
		box(Vector2(x, w + 4), Vector2(1.6, 4), top + 4, top + 16)
	# narrow ledges beside the board, uneven
	for side: float in [-1.0, 1.0]:
		for k in 4:
			var h := low + 18.0 + 25.0 * k + 6.0 * luck(i * 9 + k)
			var from := BOARD.x + 6.0
			box(Vector2(side * (from + w - 9) * 0.5, w + 2), Vector2((w - 9 - from) * 0.5, 3), h, h + 1.8)
	_board(i, low, w)
	# pipes down the front and the left flank, with clamps
	var pipes := 2 + i % 2
	for k in pipes:
		var x := (w - 18 - k * 5.0) * (1.0 if i % 2 else -1.0)
		beam(Vector3(x, low, w + 4), Vector3(x, top, w + 4), 2.4)
		box(Vector2(x, w + 3), Vector2(2.2, 2.6), low + 30 + k * 17, low + 33 + k * 17)
	for k in 5:
		var z := lerpf(-w + 20, w - 20, luck(i * 5 + k + 90))
		beam(Vector3(-w - 2, low, z), Vector3(-w - 2, top - 30 * luck(k + i), z), 2.6)
	for k in 9:  # machines hung on the walls
		var h := low + lerpf(6, WALL_HIGH - 20, luck(i * 13 + k * 3))
		var s := Vector2(lerpf(4, 9, luck(i * 17 + k)), 3.5)
		var x := lerpf(BOARD.x + 10, w - 14, luck(i * 19 + k)) * (1.0 if k % 2 else -1.0)
		if k < 5:
			box(Vector2(x, w + 3), s, h, h + s.x * 1.1, Part.VENT)
		else:
			box(Vector2(-w - 3, lerpf(-w + 15, w - 15, luck(k * 7 + i))), Vector2(3.5, s.x), h, h + s.x * 1.3, Part.VENT)
	if i < 2:
		var x := (w - 26 + BOARD.x) * 0.5 * (-1.0 if i % 2 else 1.0)
		_banner(Vector3(x - 11, low + 8, w + 6), Vector2(22, 100))
	if i < STOREYS - 1:  # cables over the joint to the next storey
		for side: float in [-1.0, 1.0]:
			cable(Vector3(side * w * 0.8, top - 6, w + 6), Vector3(side * w * 0.55, low + STEP + 14, w - 4), 9, 1.3)
	for side: float in [-1.0, 1.0]:  # red lamps on the slab's corners
		box(Vector2(side * (w + 7), w + 7), Vector2(1.6, 1.6), top + 19, top + 23, Part.LAMP, Part.LAMP, Color(1.0, 0.05, 0.05))


## The board of power `i`: a box on struts before the wall, a walkway under it, lamps over it, cables down.
func _board(i: int, low: float, w: float) -> void:
	var m := board(i)
	var b := BOARD
	box(Vector2(0, w + 3.5), Vector2(b.x + 3, 3), m.y - b.y - 3, m.y + b.y + 3)
	face(Vector3(-b.x, m.y - b.y, w + 7), Vector3(b.x * 2, 0, 0), Vector3(0, b.y * 2, 0), Part.BOARD)
	for side: float in [-1.0, 1.0]:
		beam(Vector3(side * 38, m.y + b.y + 2, w + 6), Vector3(side * 26, low + WALL_HIGH, w + 2), 2.2)
		beam(Vector3(side * 44, m.y - b.y - 9, w + 11), Vector3(side * 44, low, w + 1), 1.8)
		cable(Vector3(side * 30, m.y - b.y - 3, w + 6), Vector3(side * 52, low + 3, w + 5), 3, 1.1, 4)
		cable(Vector3(side * 12, m.y - b.y - 3, w + 6), Vector3(side * 34, low + 1, w + 6), 5, 0.9, 5)
	box(Vector2(0, w + 8), Vector2(b.x + 5, 5), m.y - b.y - 9, m.y - b.y - 7.4)
	beam(Vector3(-b.x - 5, m.y - b.y - 4.4, w + 12.6), Vector3(b.x + 5, m.y - b.y - 4.4, w + 12.6), 0.8)
	for k in 9:
		var x := lerpf(-b.x - 4, b.x + 4, k / 8.0)
		beam(Vector3(x, m.y - b.y - 8, w + 12.6), Vector3(x, m.y - b.y - 4.4, w + 12.6), 0.7)
	for k in 4:
		var x := lerpf(-b.x + 12, b.x - 12, k / 3.0)
		beam(Vector3(x, m.y + b.y + 3, w + 4), Vector3(x, m.y + b.y + 7, w + 14), 1.0)
		box(Vector2(x, w + 14), Vector2(3.2, 1.6), m.y + b.y + 5.4, m.y + b.y + 7.4)


func _crown() -> void:
	storey = TOWER
	seed_of = 71.0
	var low := FIRST + STEP * STOREYS - 3
	var w := half(STOREYS)
	box(Vector2.ZERO, Vector2(w, w), low, low + 30, Part.WALL, Part.ROOF)
	box(Vector2.ZERO, Vector2(w + 5, w + 5), low + 30, low + 34)
	for k in 5:
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			var x := lerpf(-w + 6, w - 6, k / 4.0)
			var a := turn * Vector3(x - 4, low + 34, w)
			var b := turn * Vector3(x + 4, low + 34, w)
			var tip := turn * Vector3(x, low + (52 if k % 2 else 64), w - 8)
			facet(a, b, tip, Part.METAL)
			facet(b, a, tip - turn * Vector3(0, 0, 2), Part.METAL)
	box(Vector2.ZERO, Vector2(w * 0.55, w * 0.55), low + 34, low + 62, Part.VENT, Part.ROOF)
	# the crest on its frame, over the roof's edge
	for side: float in [-1.0, 1.0]:
		beam(Vector3(side * 22, low + 34, w - 2), Vector3(side * 22, low + 96, w - 2), 2.4)
		beam(Vector3(side * 22, low + 90, w - 3), Vector3(side * 16, low + 36, w - 26), 1.8)
	box(Vector2(0, w - 3), Vector2(29, 1.6), low + 42, low + 98)
	face(Vector3(-28, low + 43, w - 1), Vector3(56, 0, 0), Vector3(0, 54, 0), Part.CREST)
	# the mast
	var a := low + 62.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			beam(Vector3(x * 9, a, z * 9), Vector3(x * 1.5, a + 130, z * 1.5), 1.6)
	for k in 7:
		var s := 9.0 * (1.0 - k / 8.2)
		var y := a + k * 17.0
		beam(Vector3(-s, y, s), Vector3(s, y + 17, s * 0.86), 1.0)
		beam(Vector3(s, y, s), Vector3(-s, y + 17, s * 0.86), 1.0)
	for k in 3:
		beam(Vector3(-11 + k * 3, a + 60 + k * 26, 0), Vector3(11 - k * 3, a + 60 + k * 26, 0), 1.6)
		box(Vector2(0, 0), Vector2(2.4, 2.4), a + 62 + k * 32, a + 67 + k * 32, Part.LAMP, Part.LAMP, Color(1.0, 0.05, 0.05))
	for side: float in [-1.0, 1.0]:
		cable(Vector3(0, a + 104, 0), Vector3(side * w, low + 34, w), 5, 1.0)


func _banner(at: Vector3, size: Vector2) -> void:
	beam(at + Vector3(-2, size.y, 0), at + Vector3(size.x + 2, size.y, 0), 1.4)
	face(at, Vector3(size.x, 0, 0), Vector3(0, size.y, 0), Part.BANNER)
