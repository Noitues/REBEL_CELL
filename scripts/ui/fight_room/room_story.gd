class_name RoomStory
extends RefCounted
## What was done in a room of theirs, told by the things along its side walls while it is fought in, left and right of the ring (storyboard group "rooms"): two
## tanks, one burst and its tenant gone, or cold lockers with one door torn off, or shelves of eggs and one row hatched (the fights of a street take turns); a cage bent open from inside and a stretcher with torn straps; a wall of samples with a drawer out and half of it gone.
## Built with `LockKit` in the lock's frame (BU, y up from the floor, z from the back wall to the window), so the room's own material dresses it.
## Pure geometry, the same every time. Colours: `rooms.lock.story`.

const PROP := StreetRoomKit.Surface.PROP
const LIT := StreetRoomKit.Surface.LIT
const CLOTH := StreetRoomKit.Surface.CLOTH
## Corners of a tank.
const ROUND := 12
## A face that is part of a larger glow has no ink rim of its own: it lies in the middle of a surface so large.
const NO_RIM := Vector2(9.0, 9.0)
## The specimen in its tank: a worm curled round itself in `COILS` turns, [where it starts, how thick it is there] in shares of the tank's radius; its spines
## and its row of small legs. Nothing of a human shape.
const COILS := 1.65
const LINKS := 34
const WORM_LONG := 1.25  ## how much higher than broad it lies
const CURL := Vector2(0.58, 0.16)
## How high the glass of the burst tank still stands, corner by corner, in shares of its height.
const SHARDS: Array[float] = [0.10, 0.30, 0.16, 0.44, 0.24, 0.62, 0.30, 0.52, 0.18, 0.36, 0.08, 0.20]
## Where the edge of a side of it bends, and how deep: at a share of its width, times its height; twice.
const SPLINTER: Array[float] = [0.36, 0.62, 0.64, 1.22]
## How broad the light on a broken edge is, BU.
const RIM := 0.055
## CUSTOM0.w of what shines of a room's one lit thing: `route_room.gdshader` gives it neither the room's tint nor the dark of a fight.
const TANK_LIGHT := 0.55  ## the liquid round a tank's tenant: darker than the tenant
const COIL_TURNS := 0.30  ## how far what lies coiled up turns to each side, radians
const ICE_GROWS := 0.26  ## how much higher than they stand the crystals of a locker grow
const CRACK: Array[float] = [-0.10, 0.16, -0.06, 0.22, 0.02, 0.18]  ## a crack down an egg: where it turns, shares of the egg's half width
const HERO := LockKit.ALIVE
## That thing in the hall, in shares of the back wall: its middle beside the ring, how high it stands, its size. There no word, icon or button of a fight lies on it.
const HERO_AT := Vector2(0.390, 0.330)
const HERO_SIZE := Vector2(0.225, 0.290)
## A cage is as high as its room: its foot, its size.
const CAGE_AT := Vector2(0.375, 0.015)
const CAGE_SIZE := Vector2(0.250, 0.965)
## The goods stand on the lit thing's side as well, behind it: this much of the depth further back, in this much of their tone; not what lies lower than this (BU).
const GOODS_BACK := 0.23
const GOODS_LIGHT := 0.45
const GOODS_LOW := 0.06
const GOODS_FRONT := 0.21  ## and no further out than this (share of the depth): there the lit thing stands
## And behind its window in the street: how far from the middle, how high, and how broad it may be for its height.
const PANE_AT := 0.16
const PANE_HIGH := 0.90
const PANE_WIDE := 1.15
## The light in a cage: from, to (shares of its height), how strong. And the eyes of what is in it: [across from its middle, up, size] in shares of the cage.
const CAGE_LIGHT: Array = [[0.0, 0.16, 0.80], [0.16, 0.40, 0.50], [0.40, 0.74, 0.32], [0.74, 1.0, 0.16]]
const CAGE_EYES: Array = [[-0.21, 0.665, 0.12], [0.08, 0.685, 0.16], [-0.05, 0.615, 0.06], [0.25, 0.64, 0.07]]
## What sits in it: how much of the cage's height it may fill, how high it may be for the cage's breadth, and where its middle is.
const CAGE_HOLDS := 0.94
const CAGE_LONG := 1.9
const CAGE_MID := 0.47
## Where it went: wet marks on the floor from the tank to the door, [x, z, size] (x and z in shares of half the wall and of the depth).
const TRACKS: Array = [[-0.50, 0.50, 0.15], [-0.40, 0.36, 0.12], [-0.30, 0.42, 0.11], [-0.21, 0.27, 0.10], [-0.12, 0.32, 0.09], [-0.05, 0.16, 0.08]]

var _kit: LockKit
var _wall: Vector2
var _depth: float
var _prop: Color
var _glow: Color
var _cloth: Color
var _strap: Color
var _frost: Color
var _egg: Color
var _key: Color
var _layout := 0
var _what := RoomWhat.TANKS
var _form := &""
var _body: Color
var _mark := 0.0  # what is drawn now is part of the lit thing (`HERO`)


## Lays the things of a room that is `what` into `kit`; `wall` the back wall's size, `depth` how far the things may stand from it, `prop` the metal of the rooms.
## Its second layout has everything on the other side, and something else is broken. `thing`: what the room is known by comes into this kit instead.
static func lay(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color, thing: LockKit = null) -> void:
	var s := _new(kit, what, wall, depth, prop)
	var from := kit.count()
	var caged := what.what == RoomWhat.CAGE
	var at := CAGE_AT if caged else HERO_AT
	var size := (CAGE_SIZE if caged else HERO_SIZE) * wall
	var foot := Vector3(at.x * wall.x, at.y * wall.y, depth * 0.30)
	kit.box(foot * Vector3(1.0, 0.5, 1.0), Vector3(size.x, foot.y, depth * 0.16), prop, PROP)
	if thing != null:
		s._kit = thing
	s._hero(foot, size.x, size.y)
	s._kit = kit
	var goods := kit.count()
	match what.what:
		RoomWhat.SAMPLES: s._samples()
		RoomWhat.CAGE: s._cage()
		RoomWhat.LOCKERS: s._lockers()
		RoomWhat.EGGS: s._eggs()
		_: s._tanks()
	if not caged:
		kit.again(goods, kit.count(), depth * GOODS_BACK, GOODS_LIGHT, GOODS_LOW, depth * GOODS_FRONT)
	if what.layout == 1:
		kit.mirror(from)
		if thing != null:
			thing.mirror(0)


## The one lit thing of a room that is `what`, as its window shows it from the street: the same as in the hall, on the same side.
static func show_in_window(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color) -> void:
	var s := _new(kit, what, wall, depth, prop)
	var from := kit.count()
	var high := wall.y * PANE_HIGH
	kit.box(Vector3(-wall.x * 0.32, wall.y * 0.32, depth * 0.3), Vector3(wall.x * 0.20, wall.y * 0.64, depth * 0.3), prop, PROP)
	s._hero(Vector3(wall.x * PANE_AT, 0.0, depth * 0.42), minf(high * PANE_WIDE, wall.x * 0.62), high)
	if what.layout == 1:
		kit.mirror(from)


## That thing alone, before nothing, its foot in the origin.
static func show_alone(kit: LockKit, what: RoomWhat, wide: float, high: float, prop: Color) -> void:
	_new(kit, what, Vector2(wide, high), wide, prop)._hero(Vector3.ZERO, wide, high)


static func _new(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color) -> RoomStory:
	var s := RoomStory.new()
	s._layout = what.layout
	s._what = what.what
	s._key = what.key
	s._form = what.form
	s._body = what.body
	var look: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]
	s._kit = kit
	s._wall = wall
	s._depth = depth
	s._prop = prop
	s._glow = what.key if what.what == RoomWhat.TANKS else RoomMaterial.rgb(look["glow"])
	s._cloth = RoomMaterial.rgb(look["cloth"])
	s._strap = RoomMaterial.rgb(look["strap"])
	s._frost = RoomMaterial.rgb(look["frost"])
	s._egg = RoomMaterial.rgb(look["egg"])
	return s


## Before the left wall (-1) or the right one: `out` from it, `z` from the back, both in BU.
func _spot(side: float, out: float, z: float) -> Vector3:
	return Vector3(side * (_wall.x * 0.5 - out), 0.0, z)


func _tanks() -> void:
	var r := _wall.x * 0.072  # beside the wheel, not over it, from the moment the door is shut
	var tall := _wall.y * 0.70
	var gone := _spot(-1.0, r * 1.05, _depth * 0.30)
	_tank_ends(gone, r, tall)
	_burst(gone, r * 0.92, r * 0.5, tall)
	_pool(gone + Vector3(r * 0.5, 0.012, r * 0.9), r * 2.0, _glow)
	for t: Array in TRACKS:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _glow * 0.9)


## What tells a full tank at `at` from a lamp: the air over the liquid, its line, bubbles that rise in it, and the shine down its glass.
func _liquid(at: Vector3, r: float, low: float, tall: float) -> void:
	var level := lerpf(low, tall, 0.93)
	for i in ROUND:
		var k := cos(TAU * (i + 0.5) / ROUND)
		if k > 0.0:
			_side(at, r * 1.004, i, level, tall, tall, _glow * 0.34)
			_side(at, r * 1.008, i, level - r * 0.045, level, level, _glow.lerp(Palette.NO_TINT, 0.6) * 1.2)
	var near := at + Vector3(0.0, 0.0, r * 1.02)
	for i in SHARDS.size():
		var up := lerpf(low, level, 0.06 + 0.88 * float(i) / SHARDS.size())
		var side := (0.46 + 0.16 * SHARDS[i]) * (1.0 if i % 3 != 0 else -1.0)
		var size := r * (0.030 + 0.050 * SHARDS[(i + 3) % SHARDS.size()])
		_bubble(near + Vector3(side * r, up, 0.0), size)
	for s: Vector2 in [Vector2(-0.66, 0.07), Vector2(-0.52, 0.025)]:
		_flat(_square(at + Vector3(s.x * r, (low + level) * 0.5, r * 0.90), s.y * r, (level - low) * 0.94), _glow.lerp(Palette.NO_TINT, 0.45))


## A bubble: a ring of light with the liquid in it.
func _bubble(mid: Vector3, r: float) -> void:
	for ring: Array in [[1.0, _glow.lerp(Palette.NO_TINT, 0.7) * 1.2, 0.0], [0.62, _glow * 0.8, 0.004]]:
		for i in range(0, 8, 2):
			var q := [mid + Vector3(0.0, 0.0, ring[2])]
			for n in 3:
				var a := TAU * (i + n) / 8.0
				q.append(mid + Vector3(cos(a) * r * float(ring[0]), sin(a) * r * float(ring[0]), ring[2]))
			_flat(q, ring[1])


## The planes of a block of ice behind a pane round `mid`: flat, each in a tone of its own.
func _ice(mid: Vector3, wide: float, high: float, tone: float) -> void:
	var c := [mid + Vector3(-wide, -high, 0.0) * 0.5, mid + Vector3(wide, -high, 0.0) * 0.5, mid + Vector3(wide, high, 0.0) * 0.5, mid + Vector3(-wide, high, 0.0) * 0.5]
	var heart := mid + Vector3(wide * (SHARDS[1] - 0.5) * 0.5, high * 0.12, 0.0)
	for i in 4:
		_flat([heart, c[i], c[(i + 1) % 4], c[(i + 1) % 4]], _frost * tone * [0.62, 0.86, 1.25, 1.0][i])


## The specimen round `mid`, flat before the glass's light: thick at its head outside, thin at its tail inside, which hangs loose.
func _worm(mid: Vector3, r: float, long: float = WORM_LONG, skin: Color = _glow * 0.20) -> void:
	var from := _kit.count()
	var dark := _glow * 0.16  # never black: a hard dark shape on light is the loudest thing in a room
	var rim := _glow.lerp(Palette.NO_TINT, 0.4) * 1.1  # the light that comes round it
	var was := PackedVector3Array()
	for i in LINKS + 1:
		var k := float(i) / LINKS
		var a := PI * 0.80 - k * TAU * COILS
		var out := Vector3(cos(a), sin(a) * long, 0.0)
		var on := mid + out * r * CURL.x * (1.0 - 0.72 * k)
		var thick := r * CURL.y * (1.0 - 0.75 * k) * (0.7 + 0.3 * minf(1.0, k * 9.0))
		var edge := PackedVector3Array([on - out * thick, on + out * thick])
		if i > 0:
			var near := Vector3(0.0, 0.0, 0.006)
			_flat([was[0], was[1], edge[1], edge[0]], dark)
			_flat([was[0] + near, was[0].lerp(was[1], 0.42) + near, edge[0].lerp(edge[1], 0.42) + near, edge[0] + near], skin * (1.0 if i % 3 != 0 else 0.65))  # its belly, in rings
			_flat([was[0].lerp(was[1], 0.86) + near, was[1] + near, edge[1] + near, edge[0].lerp(edge[1], 0.86) + near], rim)
			if i % 2 == 0 and k < 0.62:
				_flat([was[1], was[1].lerp(edge[1], 0.5) + out * thick * 0.9, edge[1], edge[1]], dark)  # a spine
				_flat([was[0], edge[0], edge[0] - out * thick * 0.7, edge[0] - out * thick * 0.7], dark)  # a leg
		else:
			var jaw := Vector3(-out.y, out.x, 0.0).normalized() * thick
			_flat([edge[0], edge[1], on + out * thick * 0.7 + jaw * 1.5, on + jaw * 0.5], dark)
			_flat([edge[0], on + jaw * 0.5, on - out * thick * 0.6 + jaw * 1.3, on - out * thick * 0.6 + jaw * 1.3], dark)
		was = edge
	var head := PI * 0.80 - 0.05 * TAU * COILS
	var turns := func(p: Vector3) -> Vector2: return Vector2((mid.y - p.y) / long, (p.x - mid.x) * long) * COIL_TURNS
	_kit.stir(from, LockKit.Life.SWAYS, turns)
	from = _kit.count()
	_flat(_square(mid + Vector3(cos(head), sin(head) * long, 0.0) * r * CURL.x + Vector3(0.0, 0.0, 0.02), r * 0.15, r * 0.10), Palette.NOIR_WIN_WARM_HI * 1.6)
	_kit.stir(from, LockKit.Life.SWAYS_AND_GLOWS, turns)


func _flat(q: Array, tone: Color) -> void:
	_kit.quad(PackedVector3Array(q), [tone, tone, tone, tone], LIT, _mark, Vector2.ONE, NO_RIM)


## The broken glass of a tank at `at`: every side ends in splinters with light on their edge, the rest lies round it.
func _burst(at: Vector3, r: float, low: float, tall: float) -> void:
	var rim := _glow.lerp(Palette.NO_TINT, 0.55) * 1.2
	for i in ROUND:
		var from := Vector3(sin(TAU * i / ROUND), 0.0, cos(TAU * i / ROUND)) * r
		var to := Vector3(sin(TAU * (i + 1) / ROUND), 0.0, cos(TAU * (i + 1) / ROUND)) * r
		var a := SHARDS[i]
		var b := SHARDS[(i + 1) % ROUND]
		var tops: Array[float] = [a, lerpf(a, b, SPLINTER[0]) * SPLINTER[1], lerpf(a, b, SPLINTER[2]) * SPLINTER[3], b]
		var tone := _glow * (0.50 if i % 2 == 0 else 0.36)
		for n in 3:
			var p := at + from.lerp(to, [0.0, SPLINTER[0], SPLINTER[2]][n])
			var q := at + from.lerp(to, [SPLINTER[0], SPLINTER[2], 1.0][n])
			var up := Vector3.UP * (low + tall * tops[n])
			var on := Vector3.UP * (low + tall * tops[n + 1])
			_flat([p + Vector3.UP * low, q + Vector3.UP * low, q + on, p + up], tone)
			var edge := Vector3.UP * RIM
			var out := (p - at) * 0.01
			_flat([p + up - edge + out, q + on - edge + out, q + on + out, p + up + out], rim)
	for i in ROUND:
		var a := TAU * (i * 5 % ROUND) / ROUND + 0.4
		var on := at + Vector3(sin(a), 0.0, absf(cos(a))) * r * (1.25 + SHARDS[i] * 1.8) + Vector3.UP * 0.02
		var long := r * (0.16 + SHARDS[(i + 3) % ROUND] * 0.34)
		var lies := Vector3(cos(a * 3.0), 0.35, sin(a * 3.0)) * long
		var side := Vector3(-lies.z, 0.05, lies.x) * 0.35
		_flat([on, on + side, on + lies, on + lies], _glow * 0.7)
		_flat([on, on + side * 0.25, on + lies, on + lies], rim)


## Foot and cap of a tank at `at`, and the pipe that feeds it.
func _tank_ends(at: Vector3, r: float, tall: float) -> void:
	for band: Vector2 in [Vector2(0.0, r * 0.5), Vector2(tall, tall + r * 0.45)]:
		for i in ROUND:
			_side(at, r, i, band.x, band.y, band.y, _prop, PROP)
		_disc(at + Vector3.UP * band.y, r, _prop, 5.0)
		_disc(at + Vector3.UP * band.x, r, _prop, 4.0)
	_kit.box(at + Vector3.UP * (tall + r * 0.45 + _wall.y - at.y) * 0.5, Vector3(r * 0.5, maxf(0.01, _wall.y - at.y - tall - r * 0.45), r * 0.5), _prop, PROP)


## Side `i` of a round thing at `at`, from `low` up to `left` and `right`.
func _side(at: Vector3, r: float, i: int, low: float, left: float, right: float, tone: Color, surface: int = LIT) -> void:
	var a := TAU * i / ROUND
	var b := TAU * (i + 1) / ROUND
	var p := at + Vector3(sin(a), 0.0, cos(a)) * r
	var q := at + Vector3(sin(b), 0.0, cos(b)) * r
	var c := tone * (1.0 if cos((a + b) * 0.5) > 0.5 else 0.62)
	_kit.quad(PackedVector3Array([p + Vector3.UP * low, q + Vector3.UP * low, q + Vector3.UP * right, p + Vector3.UP * left]), [c, c, c, c], surface, _mark if surface == LIT else 0.0,
		Vector2(1.0 + i * 0.1, 1.0 + low), NO_RIM)


func _disc(at: Vector3, r: float, tone: Color, face: float) -> void:
	for i in range(0, ROUND, 2):
		var q := PackedVector3Array([at])
		for k in 3:
			var a := TAU * (i + k) / ROUND
			q.append(at + Vector3(sin(a), 0.0, cos(a)) * r)
		_kit.quad(q, [tone, tone, tone, tone], PROP, face)


## Something wet on the floor round `at`, about `r` large: no even edge.
func _pool(at: Vector3, r: float, tone: Color) -> void:
	for i in range(0, ROUND, 2):
		var q := PackedVector3Array([at])
		for k in 3:
			var n := (i + k) % ROUND
			var a := TAU * n / ROUND
			q.append(at + Vector3(sin(a), 0.0, cos(a) * 0.7) * r * (0.62 + SHARDS[n] * 0.8))
		_kit.quad(q, [tone, tone, tone, tone], LIT, 0.0, Vector2.ONE, NO_RIM)


## Cold lockers from floor to ceiling on both sides, frost light behind their panes. One door is torn off and leans there; what lay in it went over the floor.
func _lockers() -> void:
	var wide := _wall.x * 0.19
	var tall := _wall.y * 0.80
	var deep := _depth * 0.34
	var rows := 3
	var high := tall / rows
	var at := _spot(-1.0, wide * 0.5, _depth * 0.24)
	var front := at + Vector3(0.0, 0.0, deep * 0.5)
	_kit.box(at + Vector3.UP * tall * 0.5, Vector3(wide, tall, deep), _prop, PROP)
	for row in rows:
		var mid := front + Vector3.UP * (row + 0.5) * high
		if row == 1:
			_flat(_square(mid + Vector3(0.0, 0.0, 0.02), wide * 0.84, high * 0.84), _frost * 0.30)  # open: nothing but its light
			for k in 3:
				_kit.box(mid + Vector3((k - 1.0) * wide * 0.20, high * (0.30 - 0.09 * (k % 2)), 0.05), Vector3(0.05, high * (0.24 + 0.16 * (k % 2)), 0.04), _frost * 0.5, LIT)  # ice hangs in it
			_flat(_square(mid + Vector3(0.0, -high * 0.36, 0.04), wide * 0.84, high * 0.10), _prop * 0.4)
			continue
		_kit.box(mid + Vector3(0.0, 0.0, 0.03), Vector3(wide * 0.90, high * 0.90, 0.06), _prop * 1.7, PROP)
		var pane := mid + Vector3(0.0, high * 0.10, 0.075)
		_ice(pane, wide * 0.56, high * 0.46, 0.42 + 0.22 * float((row * 2) % 3))
		var rim := _frost.lerp(Palette.NO_TINT, 0.4)
		var low := pane + Vector3(-wide * 0.28, -high * 0.23, 0.006)
		for k in 6:  # frost grows up from the pane's edge
			var x := wide * 0.56 * k / 6.0
			_flat([low + Vector3(x, 0.0, 0.0), low + Vector3(x + wide * 0.56 / 6.0, 0.0, 0.0), low + Vector3(x + wide * 0.06, high * 0.30 * SHARDS[k + row], 0.0), low + Vector3(x + wide * 0.04, high * 0.34 * SHARDS[k + row], 0.0)], rim)
		_kit.box(mid + Vector3(wide * 0.33, -high * 0.27, 0.10), Vector3(0.05, high * 0.24, 0.05), _prop * 3.0, PROP)
	# The door leans against the lockers it came from.
	var lies := _spot(-1.0, wide * 0.62, _depth * 0.24 + deep * 0.5 + 0.30)
	var top := Vector3(0.10, high * 0.88, -0.22)
	var half := Vector3(wide * 0.42, 0.0, 0.0)
	var q := PackedVector3Array([lies - half, lies + half, lies + half + top, lies - half + top])
	_kit.quad(q, [_prop * 1.9, _prop * 1.9, _prop * 1.9, _prop * 1.9], PROP)
	var on := lies + top * 0.56 + Vector3(0.0, 0.0, 0.02)
	_flat([on - half * 0.6 - top * 0.22, on + half * 0.6 - top * 0.22, on + half * 0.6 + top * 0.22, on - half * 0.6 + top * 0.22], _frost * 0.30)
	for t: Array in [[-0.58, 0.62, 0.20], [-0.40, 0.48, 0.13], [-0.24, 0.40, 0.11], [-0.08, 0.26, 0.09]]:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _frost * 0.8)


## A square round `mid` facing the window.
func _square(mid: Vector3, wide: float, high: float) -> Array:
	var x := Vector3(wide * 0.5, 0.0, 0.0)
	var y := Vector3(0.0, high * 0.5, 0.0)
	return [mid - x - y, mid + x - y, mid + x + y, mid - x + y]


## Shelves of eggs on both sides, each lit from below. On the left a whole row has hatched: open shells, and what came out went over the edge.
func _eggs() -> void:
	var wide := _wall.x * 0.19
	var tall := _wall.y * 0.80
	var deep := _depth * 0.30
	var rows := 4
	var high := tall / rows
	var at := _spot(-1.0, wide * 0.5, _depth * 0.24)
	_kit.box(at + Vector3(0.0, tall * 0.5, -deep * 0.5), Vector3(wide, tall, 0.04), _prop, PROP)
	for x: float in [-0.5, 0.5]:
		_kit.box(at + Vector3(x * wide, tall * 0.5, deep * 0.5), Vector3(0.05, tall, 0.05), _prop * 2.0, PROP)
	for row in rows + 1:
		_kit.box(at + Vector3.UP * row * high, Vector3(wide, 0.07, deep), _prop * 1.6, PROP)
		if row < rows:
			_kit.box(at + Vector3(0.0, row * high + 0.05, deep * 0.5 - 0.02), Vector3(wide * 0.92, 0.035, 0.03), _egg * 0.9, LIT)
	for row in rows:
		var hatched := row != 3 - _layout
		for i in 3:
			var foot := at + Vector3((i - 1.0) * wide * 0.29, row * high + 0.08, deep * 0.22)
			_one_egg(foot, wide * 0.135, high * 0.66, hatched, row * 3 + i, 0.26)
	var edge := _spot(-1.0, wide * 0.5, _depth * 0.24 + deep * 0.5 + 0.03) + Vector3.UP * (high * (1 + _layout) + 0.02)
	for i in 5:  # it ran down over the shelf below
		var x := (i / 4.0 - 0.5) * wide * 0.8
		var w := 0.035 + 0.03 * SHARDS[i]
		_flat([edge + Vector3(x, -high * (0.35 + SHARDS[i + 2]), 0.0), edge + Vector3(x, -high * (0.35 + SHARDS[i + 2]), 0.0), edge + Vector3(x + w, 0.0, 0.0), edge + Vector3(x - w, 0.0, 0.0)], _egg * 0.8)
	for t: Array in [[-0.60, 0.56, 0.17], [-0.44, 0.60, 0.10], [-0.36, 0.44, 0.10], [-0.26, 0.50, 0.08], [-0.17, 0.34, 0.08], [-0.08, 0.38, 0.07], [-0.02, 0.2, 0.06]]:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _egg * 0.7)


## An egg on `foot`, `r` broad to each side and `tall`; light shines through it, and something lies curled up in it. `open`: only its lower half, broken.
func _one_egg(foot: Vector3, r: float, tall: float, open: bool, n: int, lit: float = 1.0) -> void:
	var skin := _egg * (0.55 + 0.15 * (n % 3)) * lit
	var steps := 10
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		if open and b > 0.5:
			var w := _egg_wide(a) * r
			for k in 5:  # the torn edge
				var x := (k / 5.0 * 2.0 - 1.0) * w
				var up := foot + Vector3(x, a * tall, 0.01)
				_flat([up, up + Vector3(w * 0.4, 0.0, 0.0), up + Vector3(w * 0.22, tall * 0.30 * SHARDS[(k + n) % ROUND], 0.0), up + Vector3(w * 0.18, tall * 0.30 * SHARDS[(k + n) % ROUND], 0.0)], _egg.lerp(Palette.NO_TINT, 0.35))
			_flat(_square(foot + Vector3(0.0, a * tall, 0.012), w * 1.5, tall * 0.05), _egg * 0.12)
			return
		var p := _egg_wide(a) * r
		var q := _egg_wide(b) * r
		_flat([foot + Vector3(-p, a * tall, 0.0), foot + Vector3(p, a * tall, 0.0), foot + Vector3(q, b * tall, 0.0), foot + Vector3(-q, b * tall, 0.0)], skin)
		if a < 0.3:  # the shelf's light in its foot
			_flat([foot + Vector3(-p, a * tall, 0.002), foot + Vector3(p, a * tall, 0.002), foot + Vector3(q, b * tall, 0.002), foot + Vector3(-q, b * tall, 0.002)], _egg * (1.15 - a))
		if a > 0.45 and a < 0.85:  # it is wet
			_flat([foot + Vector3(-p * 0.80, a * tall, 0.006), foot + Vector3(-p * 0.62, a * tall, 0.006), foot + Vector3(-q * 0.62, b * tall, 0.006), foot + Vector3(-q * 0.80, b * tall, 0.006)], _egg.lerp(Palette.NO_TINT, 0.55))
		_flat([foot + Vector3(p * 0.62, a * tall, 0.004), foot + Vector3(p, a * tall, 0.004), foot + Vector3(q, b * tall, 0.004), foot + Vector3(q * 0.62, b * tall, 0.004)], skin * 0.62)
	var from := _kit.count()
	for i in 7:  # curled up in it
		var a := TAU * (0.12 + 0.62 * i / 7.0) + n
		var b := TAU * (0.12 + 0.62 * (i + 1) / 7.0) + n
		var mid := foot + Vector3(-r * 0.08, tall * 0.42, 0.01)
		var p := Vector3(cos(a) * r, sin(a) * tall * 0.36, 0.0) * 0.62
		var q := Vector3(cos(b) * r, sin(b) * tall * 0.36, 0.0) * 0.62
		var thin := 0.42 + 0.06 * i
		_flat([mid + p * thin, mid + p, mid + q, mid + q * (thin + 0.06)], _egg * 0.16)
	if _mark == HERO:
		var on := foot + Vector3(-r * 0.08, tall * 0.42, 0.0)
		_kit.stir(from, LockKit.Life.SWAYS, func(p: Vector3) -> Vector2: return Vector2((on.y - p.y) * r / (tall * 0.36), (p.x - on.x) * tall * 0.36 / r) * COIL_TURNS)


## How broad an egg is at height `k` of it (0 to 1).
func _egg_wide(k: float) -> float:
	return sqrt(maxf(0.0, 1.0 - pow(absf(k - 0.40) / (0.40 if k < 0.40 else 0.60), 2.0)))


# --- The one lit thing ----------------------------------------------------------------------------

## What the room is known by, `wide` and `high` over `foot`: the same behind its window and in its hall.
func _hero(foot: Vector3, wide: float, high: float) -> void:
	_mark = HERO
	var from := _kit.count()
	if _what == RoomWhat.CAGE:
		_hero_cage(foot, wide, high)
	elif _form != &"":
		RoomFoe.draw(_kit, _form, foot, wide, high, _body, HERO)
	elif _what == RoomWhat.LOCKERS:
		_hero_locker(foot, wide, high)
	elif _what == RoomWhat.EGGS:
		_hero_eggs(foot, wide, high)
	else:
		_hero_tank(foot, wide, high)
	_kit.lay_over(from, HERO, foot, wide, high)
	_mark = 0.0


## A full tank, its tenant in it.
func _hero_tank(foot: Vector3, wide: float, high: float) -> void:
	var r := minf(wide * 0.47, high * 0.36)
	var tall := high - r * 0.45
	_tank_ends(foot, r, tall)
	for i in ROUND:
		_side(foot, r * 0.92, i, r * 0.5, tall, tall, _glow * TANK_LIGHT)
	_liquid(foot, r * 0.92, r * 0.5, tall)
	_worm(foot + Vector3(-r * 0.05, r * 0.5 + (tall - r * 0.5) * 0.48, r * 0.97), r * 1.12, WORM_LONG, _glow.lerp(Palette.NO_TINT, 0.45))


## Three golden pods on a lit shelf, the middle one the largest, one of the small ones hatched.
func _hero_eggs(foot: Vector3, wide: float, high: float) -> void:
	var up := high * 0.13
	_kit.box(foot + Vector3.UP * up * 0.5, Vector3(wide, up, 0.24), _prop, PROP)
	_flat(_square(foot + Vector3(0.0, up * 0.80, 0.13), wide * 0.96, up * 0.26), _egg)
	for i: int in [0, 2, 1]:
		var small := i != 1
		_one_egg(foot + Vector3((i - 1.0) * wide * 0.33, up, 0.02 if small else 0.06), wide * (0.155 if small else 0.205), (high - up) * (0.66 if small else 0.98), i == 2, i, 1.35)
	_crack(foot + Vector3(0.0, up, 0.09), wide * 0.205, (high - up) * 0.98)


## A crack down the egg on `foot`: light comes out of it, and it opens and shuts.
func _crack(foot: Vector3, r: float, tall: float) -> void:
	for pass_ in 2:
		for i in CRACK.size() - 1:
			var ends: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var half := r * 0.07 * (1.0 - absf(k / (CRACK.size() - 1.0) * 2.0 - 1.0)) * (1.0 if pass_ == 0 else 0.45)
				var on := foot + Vector3(CRACK[k] * r, tall * lerpf(0.90, 0.34, k / (CRACK.size() - 1.0)), 0.004 * pass_)
				ends.append_array([on - Vector3(half, 0.0, 0.0), on + Vector3(half, 0.0, 0.0)])
			var from := _kit.count()
			_flat([ends[0], ends[1], ends[3], ends[2]], _egg.lerp(Palette.NO_TINT, 0.75) * 1.3 if pass_ == 1 else _egg * 0.14)
			_kit.stir(from, LockKit.Life.SHUTS, func(p: Vector3) -> Vector2:
				var k := clampf((0.90 - (p.y - foot.y) / tall) / 0.56, 0.0, 1.0) * (CRACK.size() - 1.0)
				var line := lerpf(CRACK[floori(k)], CRACK[ceili(k)], k - floorf(k)) * r
				return Vector2((p.x - foot.x - line) * 2.2, 0.0))


## A cold locker, its door wide open: crystals have grown in it, ice hangs from its edge.
func _hero_locker(foot: Vector3, wide: float, high: float) -> void:
	var mid := foot + Vector3(-wide * 0.14, high * 0.5, 0.0)
	var w := wide * 0.66
	var white := _frost.lerp(Palette.NO_TINT, 0.65) * 1.25
	_kit.box(mid + Vector3(0.0, 0.0, -0.10), Vector3(wide * 0.72, high, 0.20), _prop, PROP)
	_flat(_square(mid + Vector3(0.0, 0.0, 0.01), w, high * 0.92), _frost * 0.62)
	_flat(_square(mid + Vector3(0.0, -high * 0.10, 0.012), w * 0.72, high * 0.70), _frost * 0.85)
	var floor_y := -high * 0.46
	for c: Array in [[-0.30, 0.16, 0.42, -0.10], [0.28, 0.17, 0.50, 0.12], [-0.02, 0.21, 0.72, 0.03]]:  # where, how broad, how high, its lean
		var at := mid + Vector3(float(c[0]) * w, floor_y, 0.02 + 0.01 * float(c[2]))
		var b := float(c[1]) * w
		var t := float(c[2]) * high
		var lean := float(c[3]) * w
		var tip := at + Vector3(lean * 1.4, t, 0.0)
		var left := at + Vector3(-b + lean, t * 0.72, 0.0)
		var right := at + Vector3(b + lean, t * 0.66, 0.0)
		var rib := at + Vector3(-b * 0.15 + lean, t * 0.62, 0.0)
		var root := _kit.count()
		_flat([at + Vector3(-b * 0.7, 0.0, 0.0), at + Vector3(-b * 0.1, 0.0, 0.0), rib, left], white)
		_flat([at + Vector3(-b * 0.1, 0.0, 0.0), at + Vector3(b * 0.7, 0.0, 0.0), right, rib], _frost * 0.42)
		_flat([left, rib, tip, tip], white * 0.82)
		_flat([rib, right, tip, tip], _frost * 0.58)
		_kit.stir(root, LockKit.Life.GROWS, func(p: Vector3) -> Vector2: return Vector2(lean, t) * ICE_GROWS * clampf((p.y - at.y) / t, 0.0, 1.0))
	for k in 6:
		var x := (k / 5.0 - 0.5) * w * 0.88
		var from := mid + Vector3(x, high * 0.46, 0.05)
		var long := high * (0.07 + 0.20 * SHARDS[k + 2])
		var root := _kit.count()
		_flat([from + Vector3(0.0, -long, 0.0), from + Vector3(0.0, -long, 0.0), from + Vector3(w * 0.06, 0.0, 0.0), from - Vector3(w * 0.06, 0.0, 0.0)], white)
		_kit.stir(root, LockKit.Life.GROWS if k % 2 == 0 else LockKit.Life.GROWS_LATER, func(p: Vector3) -> Vector2: return Vector2(0.0, (p.y - from.y) * 0.7))
	# the door stands open to the wall's side, its inside takes the light
	var hinge := mid + Vector3(wide * 0.36, -high * 0.5, 0.06)
	var out := Vector3(wide * 0.26, -high * 0.03, 0.10)
	var top := Vector3(0.0, high, 0.0)
	_flat([hinge, hinge + out, hinge + out + top * 1.04, hinge + top], _frost * 0.20)
	_flat([hinge + out * 0.2 + top * 0.10, hinge + out * 0.8 + top * 0.10, hinge + out * 0.8 + top * 0.93, hinge + out * 0.2 + top * 0.90], _frost * 0.34)
	_flat([hinge + out * 0.93, hinge + out, hinge + out + top * 1.04, hinge + out * 0.93 + top * 1.035], white * 0.8)


## A cage as high as its place, and what is in it fills it: it has bent the bars out, and it looks at us.
func _hero_cage(foot: Vector3, wide: float, high: float) -> void:
	for band: Array in CAGE_LIGHT:  # lit from below: the words of a fight lie over its upper end
		_flat(_square(foot + Vector3(0.0, high * (float(band[0]) + float(band[1])) * 0.5, -0.05), wide, high * (float(band[1]) - float(band[0]))), _key * float(band[2]))
	if _form != &"":
		var tall := minf(high * CAGE_HOLDS, wide * CAGE_LONG)
		RoomFoe.draw(_kit, _form, foot + Vector3(0.0, high * CAGE_MID - tall * 0.5, -0.04), wide * 0.92, tall, _body, HERO)
	else:
		_coiled(foot, wide, high)
	for y: float in [0.015, 0.985]:
		_kit.box(foot + Vector3.UP * y * high, Vector3(wide * 1.06, minf(high * 0.05, wide * 0.10), 0.16), _prop * 1.6, PROP)
	for i in 7:
		var bend: float = [-0.02, -0.06, -0.15, 0.0, 0.15, 0.06, 0.02][i] * wide
		var at := foot + Vector3((i / 6.0 - 0.5) * wide * 0.94, 0.0, 0.07)
		if i == 3:  # this one is broken
			_beam(at, 0.0, high * 0.16, wide * 0.08, wide)
			_beam(at, high * 0.80, high * 0.97, 0.0, wide)
			continue
		_beam(at, 0.0, high * 0.46, bend, wide)
		_beam(at + Vector3(bend, 0.0, 0.0), high * 0.46, high * 0.97, -bend, wide)


## LIFE SUPPORT: it lies coiled up on itself and looks at us.
func _coiled(foot: Vector3, wide: float, high: float) -> void:
	var own := _glow
	_glow = _body
	_worm(foot + Vector3(0.0, high * 0.47, 0.0), wide * 0.80, minf(high / wide * 0.66, 1.75))
	_glow = own
	for e: Array in CAGE_EYES:
		var at := foot + Vector3(float(e[0]) * wide, float(e[1]) * high, 0.05)
		var s := float(e[2]) * wide
		_flat([at + Vector3(-s, s * 0.35, 0.0), at + Vector3(0.0, -s * 0.45, 0.0), at + Vector3(s, 0.0, 0.0), at + Vector3(0.0, s * 0.5, 0.0)], Palette.NOIR_WIN_WARM_HI * 1.3)
		_flat([at + Vector3(-s * 0.12, -s * 0.38, 0.005), at + Vector3(s * 0.12, -s * 0.38, 0.005), at + Vector3(s * 0.10, s * 0.44, 0.005), at + Vector3(-s * 0.10, s * 0.44, 0.005)], _key * 0.10)


## A thick dark bar with light on one edge, from `low` to `high`, its top `lean` to the right of its foot; `wide` the thing it is of.
func _beam(at: Vector3, low: float, high: float, lean: float, wide: float) -> void:
	var w := wide * 0.008
	_flat([at + Vector3(-w, low, 0), at + Vector3(w, low, 0), at + Vector3(w + lean, high, 0), at + Vector3(-w + lean, high, 0)], _prop * 0.6)
	_flat([at + Vector3(w * 0.5, low, 0.004), at + Vector3(w, low, 0.004), at + Vector3(w + lean, high, 0.004), at + Vector3(w * 0.5 + lean, high, 0.004)], _key.lerp(Palette.NO_TINT, 0.3))


func _cage() -> void:
	var wide := _wall.x * 0.20
	# The stretcher stands against the other wall, its straps torn, a drip beside it.
	var bed := _spot(-1.0, _wall.x * 0.13, _depth * 0.24)
	var long := _wall.y * 0.60
	_kit.box(bed + Vector3(0.0, long * 0.5 + 0.12, 0.0), Vector3(wide * 0.86, long, 0.07), _prop, PROP)
	_kit.box(bed + Vector3(0.0, long * 0.5 + 0.12, 0.07), Vector3(wide * 0.74, long * 0.94, 0.08), _cloth, CLOTH)
	_kit.box(bed + Vector3(0.0, long * 0.92, 0.12), Vector3(wide * 0.5, long * 0.13, 0.06), _cloth * 1.3, CLOTH)
	for y: float in [0.30, 0.52, 0.72]:
		for side: float in [-1.0, 1.0]:
			var half := wide * (0.26 if side < 0.0 else 0.17)
			_kit.box(bed + Vector3(side * (wide * 0.40 - half * 0.5), long * y + 0.12, 0.13), Vector3(half, 0.075, 0.02), _strap, CLOTH)
		_kit.box(bed + Vector3(wide * 0.23, long * y - 0.03, 0.14), Vector3(0.07, 0.24, 0.015), _strap * 0.8, CLOTH)  # an end hangs down
	var drip := bed + Vector3(-wide * 0.62, 0.0, 0.12)
	_kit.box(drip + Vector3.UP * long * 0.55, Vector3(0.03, long * 1.1, 0.03), _prop * 2.0, PROP)
	_kit.box(drip + Vector3.UP * long * 1.02, Vector3(0.15, 0.24, 0.05), _key * 0.5, LIT)


## Drawers of samples from floor to ceiling. One is pulled out, half of what was in it is gone.
func _samples() -> void:
	var wide := _wall.x * 0.19
	var tall := _wall.y * 0.78
	var deep := _depth * 0.36
	var rows := 7
	var high := tall / rows
	var at := _spot(-1.0, wide * 0.5, _depth * 0.24)
	_kit.box(at + Vector3.UP * tall * 0.5, Vector3(wide, tall, deep), _prop, PROP)
	for row in rows:
		var out := 0.42 if row == 3 else 0.0
		var face := at + Vector3(0.0, (row + 0.5) * high, deep * 0.5 + 0.02 + out)
		if out > 0.0:
			_kit.box(face + Vector3(0.0, -high * 0.30, -out * 0.5), Vector3(wide * 0.90, high * 0.22, out), _prop * 1.6, PROP)
		for i in 6:
			var there := out == 0.0 or i in [0, 1, 4]
			var x := (i / 5.0 - 0.5) * wide * 0.74
			_kit.box(face + Vector3(x, high * 0.04, 0.0), Vector3(wide * 0.085, high * 0.56, 0.04), _key * (0.45 + 0.55 * float((row * 3 + i * 5) % 4) / 3.0) if there else _prop * 0.3, LIT if there else PROP)
	for t: Array in [[-0.56, 0.62, 0.16], [-0.66, 0.74, 0.10]]:  # and broken on the floor
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _key)
