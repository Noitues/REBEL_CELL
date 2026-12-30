class_name TheirAvenueMesher
extends TheirHqBuild
## The avenue to their gate at eye level: two rows of houses with shops, ledges, balconies, pipes, machines, tanks and signs, lamps and
## cables over the road, and what stands about in the street. The road itself is one flat face of its own (`their_street.gdshader`).

## Metres: from the tower's middle to where the houses begin and end, half the way between the two rows, half the road, a house's depth.
const FROM := 222.0
const TO := 2640.0
const HALF := 66.0
const ROAD := 50.0
const DEEP := 44.0
const SHOP := 6.5
const FLOOR := 4.6
## How far a street between two houses is, and after how many metres one comes.
const LANE := 15.0
const LANE_EACH := 165.0
## Half the yard round the tower, and how high the road lies.
const YARD := 214.0
const ROAD_UP := 0.8
const TUBES: Array[Color] = [Palette.HQ_TUBE_PINK, Palette.HQ_TUBE_CYAN, Palette.HQ_TUBE_ORANGE, Palette.HQ_TUBE_GREEN, Palette.HQ_TUBE_LIME]
const COLD := Palette.HQ_COLD


func _init(p_metre: float) -> void:
	super(p_metre)
	storey = AVENUE
	for side: float in [-1.0, 1.0]:
		_row(side)
		var z := FROM
		while z < TO:  # the pavement, in pieces that are each somebody's
			middle = Vector3(side * HALF, 1, z + 20.0)
			seed_of = z
			box(Vector2(side * (ROAD + HALF + 6.0) * 0.5, z + 20.0), Vector2((HALF + 6.0 - ROAD) * 0.5, 20.0), 0, 1.25, Part.METAL, Part.ROOF)
			z += 40.0
	_over()
	_about()
	_post()


## The road and the yard round the tower as flat faces.
static func road(p_metre: float) -> ArrayMesh:
	var b := TheirHqBuild.new(p_metre)
	for q: Rect2 in [Rect2(-YARD, -YARD, YARD * 2.0, YARD * 2.0), Rect2(-HALF, YARD, HALF * 2.0, TO - YARD)]:
		b.face(Vector3(q.position.x, ROAD_UP, q.end.y), Vector3(q.size.x, 0, 0), Vector3(0, 0, -q.size.y), Part.ROOF)
	return b.mesh()


func _row(side: float) -> void:
	var z := FROM
	var n := 100 if side > 0.0 else 500
	var lane := 0.0
	while z < TO:
		n += 1
		var wide := lerpf(19, 38, luck(n * 3))
		var up := 7.0 + FLOOR * roundf(lerpf(5, 14, luck(n * 5 + 1)))
		if luck(n * 7 + 2) > 0.86:
			up += FLOOR * 11.0
		_house(side, z + wide * 0.5, wide * 0.5 - 0.3, up, n)
		z += wide
		lane += wide
		if lane > LANE_EACH:
			lane = 0.0
			z += LANE


func _house(side: float, z: float, w: float, up: float, n: int) -> void:
	seed_of = float(n)
	middle = Vector3(side * (HALF + DEEP * 0.5), up, z)
	var x := HALF + 2.5 * luck(n + 5)  # the rows are not in one line
	var tone := Color(luck(n + 31), luck(n + 32), luck(n + 33))
	var mid := Vector2(side * (x + DEEP * 0.5), z)
	box(mid, Vector2(DEEP * 0.5 - 0.8, w - 0.5), 0.5, SHOP, Part.SHOP, Part.METAL, tone)
	box(mid, Vector2(DEEP * 0.5, w), SHOP, up, Part.WALL, Part.ROOF, tone)
	var out := func(d: float) -> float: return side * (x - d)  # `d` metres out into the street from the wall
	box(Vector2(out.call(0.6), z), Vector2(1.6, w + 0.2), SHOP - 0.4, SHOP + 0.8)
	box(Vector2(out.call(-0.2), z), Vector2(1.6, w + 0.3), up - 1.0, up + 1.4)
	if luck(n + 6) > 0.35:
		var h := SHOP + FLOOR * floorf((up - SHOP) / FLOOR * 0.55)
		box(Vector2(out.call(0.1), z), Vector2(1.0, w + 0.1), h, h + 0.9)
	for k in 2:  # piers
		if luck(n * 2 + k + 7) > 0.45:
			box(Vector2(out.call(0.2), z + (w - 1.2) * (1.0 if k else -1.0)), Vector2(0.9, 1.2), SHOP, up, Part.WALL, Part.METAL, tone)
	# pipes and machines
	for k in 3:
		var at := z + lerpf(-w + 2.5, w - 2.5, luck(n * 11 + k))
		if luck(n * 13 + k) > 0.4:
			beam(Vector3(out.call(0.6), SHOP, at), Vector3(out.call(0.6), up * lerpf(0.6, 1.0, luck(n + k)), at), 0.5)
	for k in int(up / 9.0):
		var at := z + lerpf(-w + 3, w - 3, luck(n * 17 + k))
		var h := SHOP + FLOOR * (floorf(luck(n * 19 + k) * (up - SHOP - 6) / FLOOR)) + 0.4
		box(Vector2(out.call(1.0), at), Vector2(1.0, 1.3), h, h + 1.7, Part.VENT)
	if luck(n + 8) > 0.55:
		_escape(side, x, z + (w - 5.5) * (1.0 if luck(n + 9) > 0.5 else -1.0), up)
	_signs(side, x, z, w, up, n)
	_roof(mid, w, up, n)


## Balconies with rails and the ladder between them.
func _escape(side: float, x: float, z: float, up: float) -> void:
	var h := SHOP + FLOOR
	var k := 0
	while h < up - 4.0:
		box(Vector2(side * (x - 1.4), z), Vector2(1.4, 3.6), h, h + 0.3)
		for q: float in [-3.5, -1.2, 1.2, 3.5]:
			beam(Vector3(side * (x - 2.7), h, z + q), Vector3(side * (x - 2.7), h + 1.3, z + q), 0.16)
		beam(Vector3(side * (x - 2.7), h + 1.3, z - 3.5), Vector3(side * (x - 2.7), h + 1.3, z + 3.5), 0.2)
		var d := 3.0 if k % 2 else -3.0
		beam(Vector3(side * (x - 2.0), h, z - d), Vector3(side * (x - 2.0), h + FLOOR, z + d), 0.3)
		h += FLOOR
		k += 1


func _signs(side: float, x: float, z: float, w: float, up: float, n: int) -> void:
	var tube := TUBES[int(luck(n + 51) * TUBES.size()) % TUBES.size()]
	if luck(n + 52) > 0.3:  # over the shop
		box(Vector2(side * (x - 1.6), z), Vector2(0.5, w * 0.7), SHOP - 0.2, SHOP + 2.4, Part.SIGN, Part.METAL, tube)
	if luck(n + 53) > 0.42:  # out over the pavement, across the street's way
		var high := lerpf(9, 22, luck(n + 54))
		var low := SHOP + 4.0
		if low + high < up:
			var at := z + (w - 2.5) * (1.0 if luck(n + 55) > 0.5 else -1.0)
			box(Vector2(side * (x - 4.0), at), Vector2(2.2, 0.6), low, low + high, Part.SIGN, Part.METAL, TUBES[int(luck(n + 56) * 97.0) % TUBES.size()])
			beam(Vector3(side * x, low + 1.5, at), Vector3(side * (x - 4), low + 1.5, at), 0.4)
			beam(Vector3(side * x, low + high - 1.5, at), Vector3(side * (x - 4), low + high - 1.5, at), 0.4)
	if z < 760.0 and luck(n + 57) > 0.45 and up > 32.0:  # their colours hang near their gate
		var high := minf(up - SHOP - 6.0, 30.0)
		var a := Vector3(side * (x - 1.6), up - 3.0 - high, z - 4.0 * side)
		face(a if side > 0.0 else a, Vector3(0, 0, 8.0 * side), Vector3(0, high, 0), Part.BANNER)


func _roof(mid: Vector2, w: float, up: float, n: int) -> void:
	var kind := int(luck(n + 61) * 5.0)
	match kind:
		0:  # a tank on legs
			for q: Vector2 in [Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)]:
				beam(Vector3(mid.x + q.x, up, mid.y + q.y), Vector3(mid.x + q.x, up + 5, mid.y + q.y), 0.6)
			box(mid, Vector2(4.2, 4.2), up + 5, up + 11)
			box(mid, Vector2(2.9, 2.9), up + 11, up + 13, Part.METAL, Part.METAL, Palette.NO_TINT, 0.78)
		1:
			box(mid + Vector2(0, w * 0.3), Vector2(6, 4), up, up + 5.5, Part.WALL, Part.ROOF)
			beam(Vector3(mid.x, up + 5, mid.y), Vector3(mid.x, up + 19, mid.y), 0.5)
			for k in 3:
				beam(Vector3(mid.x, up + 11 + k * 3, mid.y - 2.5 + k * 0.6), Vector3(mid.x, up + 11 + k * 3, mid.y + 2.5 - k * 0.6), 0.35)
		2:  # a billboard to the street
			var x := mid.x - signf(mid.x) * (DEEP * 0.5 - 3.0)
			for q: float in [-0.6, 0.6]:
				beam(Vector3(x, up, mid.y + w * q), Vector3(x, up + 10, mid.y + w * q), 0.6)
			box(Vector2(x, mid.y), Vector2(0.6, w * 0.8), up + 3, up + 11, Part.SIGN, Part.METAL, TUBES[int(luck(n + 62) * 97.0) % TUBES.size()])
	for k in 4:
		var q := mid + Vector2(lerpf(-15, 15, luck(n * 3 + k + 63)), lerpf(-w + 2, w - 2, luck(n * 5 + k + 64)))
		box(q, Vector2(1.8, 1.4), up, up + lerpf(1.5, 4.0, luck(n + k + 65)), Part.VENT)


## Lamps, and cables from house to house.
func _over() -> void:
	var z := FROM + 26.0
	var n := 900
	while z < TO:
		n += 1
		middle = Vector3(0, 12, z)
		seed_of = float(n)
		for side: float in [-1.0, 1.0]:
			var x := side * (ROAD + 3.0)
			beam(Vector3(x, 1, z), Vector3(x, 12.5, z), 0.55)
			beam(Vector3(x, 12.5, z), Vector3(x - side * 7.0, 13.6, z), 0.45)
			box(Vector2(x - side * 7.0, z), Vector2(1.7, 0.6), 13.0, 13.5, Part.LAMP, Part.METAL, COLD)
			box(Vector2(x, z), Vector2(0.9, 0.7), 1, 3.4)
		if n % 2 and (z < 420.0 or z > 990.0):  # none across the boards as one looks up from `HqPose.face`
			var a := Vector3(-HALF, lerpf(19, 30, luck(n + 1)), z + 14.0)
			var b := Vector3(HALF, lerpf(19, 30, luck(n + 2)), z + lerpf(0, 30, luck(n + 3)))
			cable(a, b, 5.0, 0.35, 10)
			cable(a + Vector3(0, 1.6, 1), b + Vector3(0, 0.8, 1), 6.5, 0.3, 10)
			for k in 3:
				var s := (k + 1) * 0.25
				var p := a.lerp(b, s) - Vector3(0, 20.0 * s * (1.0 - s), 0)
				box(Vector2(p.x, p.z), Vector2(0.45, 0.45), p.y - 1.7, p.y - 0.4, Part.LAMP, Part.METAL, TUBES[(n + k) % TUBES.size()])
		z += 42.0


## What stands about: wrecks and parked cars, concrete blocks, bins, boxes.
func _about() -> void:
	for n in range(1300, 1430):
		var side := -1.0 if n % 2 else 1.0
		var z := lerpf(FROM + 90.0, TO, luck(n))
		middle = Vector3(side * 45.0, 3, z)
		seed_of = float(n)
		var kind := luck(n + 200)
		if kind < 0.5:
			_car(Vector2(side * lerpf(43, 47, luck(n + 201)), z), lerpf(-0.09, 0.09, luck(n + 202)) + (0.5 if kind < 0.07 else 0.0), n)
		elif kind < 0.75:
			for k in 3:
				_block(Vector2(side * (47.5 - k * 0.7), z + k * 6.4), 0.08 * k)
		else:
			box(Vector2(side * 57.0, z), Vector2(1.5, 3.0), 1.2, 3.8, Part.VENT)
			box(Vector2(side * 56.4, z + 4.6), Vector2(0.9, 1.0), 1.2, 2.7, Part.METAL, Part.METAL, Palette.NO_TINT, 0.4)


	_before()


## What stands nearest to the place from which one first looks up at the tower (`HqPose.FACE`): a burnt car, blocks, a barrow of junk.
func _before() -> void:
	middle = Vector3(0, 3, 940)
	seed_of = 41.0
	_car(Vector2(-9.0, 957.0), 1.1, 77)
	for k in 4:
		_block(Vector2(26.5 + k * 1.6, 962.0 - k * 6.6), 0.2 - k * 0.12)
	for k in 5:
		box(Vector2(-17.0 - 2.1 * k, 948.0 + 3.0 * luck(k + 5)), Vector2(0.8, 0.7), 0.6, 1.5 + 1.4 * luck(k + 9), Part.METAL, Part.METAL, Palette.NO_TINT, luck(k + 3))
	for k in 4:  # posts with a chain
		var a := Vector3(8.0 + k * 4.0, 0.6, 944.0 - k * 1.5)
		beam(a, a + Vector3(0, 2.0, 0), 0.5)
		if k < 3:
			cable(a + Vector3(0, 1.8, 0), a + Vector3(4.0, 1.8, -1.5), 0.6, 0.16, 5)


func _car(at: Vector2, turn: float, n: int) -> void:
	var tone := Color(luck(n + 1), luck(n + 2), luck(n + 3))
	var high := lerpf(1.0, 1.7, luck(n + 4))
	box(at, Vector2(1.7, 4.0), 0.9, 1.1 + high, Part.METAL, Part.METAL, tone, turn)
	box(at + Vector2(0, -0.4).rotated(turn), Vector2(1.4, 2.0), 1.1 + high, 2.4 + high, Part.VENT, Part.METAL, tone, turn)
	for q: float in [-1.0, 1.0]:
		box(at + Vector2(q * 1.1, 4.0).rotated(turn), Vector2(0.4, 0.15), 1.5, 2.0, Part.LAMP, Part.LAMP, Palette.HQ_TAIL_LAMP, turn)
		for w: float in [-2.5, 2.5]:
			box(at + Vector2(q * 1.55, w).rotated(turn), Vector2(0.3, 0.8), 0.2, 1.7, Part.METAL, Part.METAL, Palette.TIDE_BLACK, turn)


func _block(at: Vector2, turn: float) -> void:
	box(at, Vector2(1.1, 3.0), 0.2, 0.9, Part.METAL, Part.METAL, Palette.NO_TINT, turn)
	box(at, Vector2(0.5, 2.9), 0.9, 2.6, Part.METAL, Part.METAL, Palette.NO_TINT, turn)


## Their post before the gate: two huts, raised bars, blocks in a zigzag, a wall on both sides.
func _post() -> void:
	storey = TOWER
	middle = Vector3(0, 10, 330)
	seed_of = 77.0
	for side: float in [-1.0, 1.0]:
		box(Vector2(side * 27, 330), Vector2(4.5, 6), 0.8, 8.5, Part.SHOP, Part.ROOF)
		box(Vector2(side * 27, 330), Vector2(5.6, 7.2), 8.5, 9.6)
		box(Vector2(side * 27, 337.4), Vector2(4.0, 0.3), 9.6, 11.4, Part.SIGN, Part.METAL, Palette.HQ_GATE_SIGN)
		beam(Vector3(side * 21, 3, 338), Vector3(side * 5, 17, 338), 0.9, Part.LAMP, Palette.HQ_WARN)
		beam(Vector3(side * 21, 0, 338), Vector3(side * 21, 4, 338), 2.0)
		beam(Vector3(side * 34, 0, 334), Vector3(side * 34, 26, 334), 1.0)
		box(Vector2(side * 34, 334.8), Vector2(2.6, 0.8), 24, 26.5, Part.LAMP, Part.METAL, COLD)
		for k in 6:
			_block(Vector2(side * (34 + k * 2.6), 345 + k * 0.6), 1.5)
		for k in 3:
			_block(Vector2(side * (12 + k * 3.0), 392 + k * 34 + side * 9), 1.35 * side)
