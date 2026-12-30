class_name GenomeCoreMesher
extends TheirHqBuild
## What stands round THE GENOME CORE (Solace's HQ, the double helix; the helix itself is the art kit's `solace_compound.glb`): the plinth
## with the gatehouse, and on five of its bridges the board of one of their boss's powers. One building for all five bosses.

const POWERS := 5
## The bridges that carry a board: how high they are (metres), and which way they run (degrees, in the kit's frame).
const BRIDGES: Array[float] = [119.0, 208.0, 297.0, 564.0, 653.0]
const WAYS: Array[float] = [48.0, 88.0, 128.0, 248.0, 288.0]
## How the helix is turned to its avenue (degrees): so that these five bridges are seen from the side.
const TURNED := 75.0
## Metres: half a board, its middle under its bridge, half a bridge between the two towers.
const BOARD := Vector2(36.0, 23.0)
const HANGS := 34.0
const BRIDGE := 62.0
## Metres: the front of the gatehouse, the top of the plinth, half the gate's width and its height, the helix's top.
const FOOT := 150.0
const FOOT_HIGH := 24.0
const GATE := Vector2(17.0, 34.0)
const TOP := 890.0


## The middle of board `i` in the tower's frame.
static func board(i: int) -> Vector3:
	return Vector3(0, BRIDGES[i] - HANGS, 3.0)


func _init(p_metre: float) -> void:
	super(p_metre)
	middle = Vector3(0, TOP, 0)
	storey = TOWER
	seed_of = 3.0
	_plinth()
	_gatehouse()
	for i in POWERS:
		_board(i)


## Two flat steps with their own light along the edges; the two towers land in it.
func _plinth() -> void:
	box(Vector2.ZERO, Vector2(138, 138), 0, FOOT_HIGH - 6, Part.WALL, Part.ROOF)
	box(Vector2.ZERO, Vector2(141, 141), FOOT_HIGH - 6, FOOT_HIGH - 3)
	box(Vector2.ZERO, Vector2(122, 122), FOOT_HIGH - 3, FOOT_HIGH + 2, Part.WALL, Part.ROOF)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		beam(turn * Vector3(-141, FOOT_HIGH - 4.5, 141.6), turn * Vector3(141, FOOT_HIGH - 4.5, 141.6), 1.0, Part.LAMP, Palette.HQ_COLD)
		beam(turn * Vector3(-122, FOOT_HIGH + 2.4, 122.4), turn * Vector3(122, FOOT_HIGH + 2.4, 122.4), 0.8, Part.LAMP, Palette.HQ_TUBE_LIME)
	for s: float in [-1.0, 1.0]:  # collars round the towers' feet
		var at := Vector2(cos(deg_to_rad(TURNED)), sin(deg_to_rad(TURNED))) * 94.0 * s
		at.y = -at.y
		for k in 3:
			for q in 2:
				box(at, Vector2(44 - k * 4, 44 - k * 4), FOOT_HIGH + 2 + k * 3.4, FOOT_HIGH + 5.4 + k * 3.4, Part.WALL, Part.ROOF, Palette.NO_TINT, q * PI * 0.25)
	for i in 26:  # what stands about on it: vents, masts, tanks
		var a := luck(i * 5 + 2) * TAU
		var p := Vector2.from_angle(a) * lerpf(70, 116, luck(i * 7))
		var wide := lerpf(2, 7, luck(i * 11))
		box(p, Vector2(wide, wide * 0.7), FOOT_HIGH + 2, FOOT_HIGH + lerpf(5, 14, luck(i * 13)), Part.VENT if i % 3 else Part.METAL, Part.ROOF, Palette.NO_TINT, a)
		if i % 4 == 0:
			beam(Vector3(p.x, FOOT_HIGH, p.y), Vector3(p.x, FOOT_HIGH + 30, p.y), 1.0)
			box(p, Vector2(1.2, 1.2), FOOT_HIGH + 30, FOOT_HIGH + 32, Part.LAMP, Part.LAMP, Palette.HQ_WARN)
	for side: float in [-1.0, 1.0]:  # pipes and buttresses on the front
		for k in 3:
			wedge(side * (76 + k * 26), 4, 138, 150, 0, FOOT_HIGH - 7)
			beam(Vector3(side * (84 + k * 26), 0, 140), Vector3(side * (84 + k * 26), FOOT_HIGH - 6, 140), 1.6)


## The gatehouse before the plinth: a deep portal of three steps, their crest, banners and masts beside it.
func _gatehouse() -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector2(side * 38, FOOT - 9), Vector2(20, 9), 0, 46, Part.WALL, Part.ROOF)
		box(Vector2(side * 21, FOOT + 1), Vector2(4, 9), 0, GATE.y + 6, Part.WALL)
		box(Vector2(side * 27, FOOT - 1), Vector2(2.4, 6), 0, 42)
		box(Vector2(side * 17.6, FOOT + 8), Vector2(0.7, 2.4), 0, GATE.y, Part.LAMP, Part.LAMP, Palette.HQ_COLD)
		_banner(Vector3(side * 38 - 7, 7, FOOT + 1), Vector2(14, 34))
		for k in 2:
			var at := Vector3(side * (66 + k * 34), 0, FOOT + 56)
			beam(at, at + Vector3(0, 26, 0), 1.6)
			beam(at + Vector3(-4, 26, 0), at + Vector3(4, 26, 0), 2.0)
			for l in 3:
				box(Vector2(at.x - 3 + l * 3, at.z - 1.2), Vector2(1.2, 1.0), 26, 28.4, Part.LAMP, Part.LAMP, Palette.HQ_FLOOD)
	box(Vector2(0, FOOT - 9), Vector2(18, 9), GATE.y, 46, Part.WALL, Part.ROOF)
	box(Vector2(0, FOOT - 6), Vector2(61, 14), 46, 49)
	box(Vector2(0, FOOT + 1), Vector2(25, 9), GATE.y, GATE.y + 5)
	box(Vector2(0, FOOT + 6), Vector2(17, 0.9), GATE.y - 1.6, GATE.y - 0.2, Part.LAMP, Part.LAMP, Palette.HQ_COLD)
	face(Vector3(-GATE.x, 0, FOOT - 6), Vector3(GATE.x * 2, 0, 0), Vector3(0, GATE.y, 0), Part.GATE)
	for side: float in [-1.0, 1.0]:
		face(Vector3(side * 54 - 5, 34, FOOT + 1.2), Vector3(10, 0, 0), Vector3(0, 10, 0), Part.CREST)
	for k in 3:
		box(Vector2(0, FOOT + 14 + k * 4), Vector2(30 + k * 5, 4), 0, 2.4 - k * 0.7)


## Board `i` in its frame under its bridge, and a tube along the bridge in the same light.
func _board(i: int) -> void:
	storey = i
	seed_of = 11.0 + i * 7.0
	var m := board(i)
	var b := BOARD
	var bridge := BRIDGES[i]
	var a := deg_to_rad(WAYS[i] - TURNED)
	var way := Vector3(cos(a), 0, sin(a))
	if way.x < 0.0:
		way = -way
	box(Vector2(0, m.z - 3), Vector2(b.x + 2, 2.4), m.y - b.y - 2, m.y + b.y + 2)
	face(Vector3(-b.x, m.y - b.y, m.z), Vector3(b.x * 2, 0, 0), Vector3(0, b.y * 2, 0), Part.BOARD)
	for side: float in [-1.0, 1.0]:
		var at := way * side * 30.0
		beam(Vector3(side * 26, m.y + b.y + 2, m.z - 3), Vector3(at.x, bridge, at.z), 1.8)
		beam(Vector3(side * 10, m.y + b.y + 2, m.z - 3), Vector3(at.x, bridge, at.z), 1.0)
		cable(Vector3(side * 30, m.y - b.y - 2, m.z - 3), way * side * 58.0 + Vector3(0, bridge - 40, 0), 7, 0.9, 6)
	box(Vector2(0, m.z + 3), Vector2(b.x + 3, 3), m.y - b.y - 6, m.y - b.y - 5)
	for k in 8:
		var x := lerpf(-b.x - 2, b.x + 2, k / 7.0)
		beam(Vector3(x, m.y - b.y - 5, m.z + 5.6), Vector3(x, m.y - b.y - 2, m.z + 5.6), 0.5)
	beam(Vector3(-b.x - 3, m.y - b.y - 2, m.z + 5.6), Vector3(b.x + 3, m.y - b.y - 2, m.z + 5.6), 0.5)
	for k in 4:
		var x := lerpf(-b.x + 8, b.x - 8, k / 3.0)
		beam(Vector3(x, m.y + b.y + 2, m.z - 2), Vector3(x, m.y + b.y + 5, m.z + 6), 0.7)
		box(Vector2(x, m.z + 6), Vector2(2.2, 1.1), m.y + b.y + 4, m.y + b.y + 5.4)
	for up: float in [-3.5, 5.5]:
		beam(-way * BRIDGE + Vector3(0, bridge + up, 0), way * BRIDGE + Vector3(0, bridge + up, 0), 2.6, Part.BAND)


func _banner(at: Vector3, size: Vector2) -> void:
	beam(at + Vector3(-1.4, size.y, 0), at + Vector3(size.x + 1.4, size.y, 0), 1.0)
	face(at, Vector3(size.x, 0, 0), Vector3(0, size.y, 0), Part.BANNER)
