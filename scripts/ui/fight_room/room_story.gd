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
const CURL := Vector2(0.58, 0.16)
## How high the glass of the burst tank still stands, corner by corner, in shares of its height.
const SHARDS: Array[float] = [0.10, 0.30, 0.16, 0.44, 0.24, 0.62, 0.30, 0.52, 0.18, 0.36, 0.08, 0.20]
## Where the edge of a side of it bends, and how deep: at a share of its width, times its height; twice.
const SPLINTER: Array[float] = [0.36, 0.62, 0.64, 1.22]
## How broad the light on a broken edge is, BU.
const RIM := 0.055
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


## Lays the things of a room that is `what` into `kit`; `wall` the back wall's size, `depth` how far the things may stand from it, `prop` the metal of the rooms.
## Its second layout has everything on the other side, and something else is broken.
static func lay(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color) -> void:
	var s := _new(kit, what, wall, depth, prop)
	var from := kit.count()
	match what.what:
		RoomWhat.SAMPLES: s._samples()
		RoomWhat.CAGE: s._cage()
		RoomWhat.LOCKERS: s._lockers()
		RoomWhat.EGGS: s._eggs()
		_: s._tanks()
	if what.layout == 1:
		kit.mirror(from)


## The one large thing of a room that is `what`, as its window shows it from the street: right of the middle, the room's word hangs on the left.
static func show_in_window(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color) -> void:
	var s := _new(kit, what, wall, depth, prop)
	match what.what:
		RoomWhat.SAMPLES: s._window_samples()
		RoomWhat.CAGE: s._window_cage()
		RoomWhat.LOCKERS: s._window_lockers()
		RoomWhat.EGGS: s._window_eggs()
		_: s._window_tank()


static func _new(kit: LockKit, what: RoomWhat, wall: Vector2, depth: float, prop: Color) -> RoomStory:
	var s := RoomStory.new()
	s._layout = what.layout
	s._key = what.key
	var look: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]
	s._kit = kit
	s._wall = wall
	s._depth = depth
	s._prop = prop
	s._glow = RoomMaterial.rgb(look["glow"])
	s._cloth = RoomMaterial.rgb(look["cloth"])
	s._strap = RoomMaterial.rgb(look["strap"])
	s._frost = RoomMaterial.rgb(look["frost"])
	s._egg = RoomMaterial.rgb(look["egg"])
	return s


## Before the left wall (-1) or the right one: `out` from it, `z` from the back, both in BU.
func _spot(side: float, out: float, z: float) -> Vector3:
	return Vector3(side * (_wall.x * 0.5 - out), 0.0, z)


func _tanks() -> void:
	var r := _wall.x * 0.115
	var tall := _wall.y * 0.70
	var gone := _spot(-1.0, r * 1.15, _depth * 0.30)
	_tank_ends(gone, r, tall)
	_burst(gone, r * 0.92, r * 0.5, tall)
	_pool(gone + Vector3(r * 0.5, 0.012, r * 0.9), r * 2.0, _glow)
	for t: Array in TRACKS:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _glow * 0.9)
	var full := _spot(1.0, r * 1.15, _depth * 0.30)
	_tank_ends(full, r, tall)
	for i in ROUND:
		_side(full, r * 0.92, i, r * 0.5, tall, tall, _glow)
	_liquid(full, r * 0.92, r * 0.5, tall)
	_worm(full + Vector3(-r * 0.14, r * 0.5 + (tall - r * 0.5) * 0.52, r * 0.96), r)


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
func _worm(mid: Vector3, r: float) -> void:
	var dark := _glow * 0.16  # never black: a hard dark shape on light is the loudest thing in a room
	var rim := _glow.lerp(Palette.NO_TINT, 0.4) * 1.1  # the light that comes round it
	var was := PackedVector3Array()
	for i in LINKS + 1:
		var k := float(i) / LINKS
		var a := PI * 0.80 - k * TAU * COILS
		var out := Vector3(cos(a), sin(a) * 1.25, 0.0)
		var on := mid + out * r * CURL.x * (1.0 - 0.72 * k)
		var thick := r * CURL.y * (1.0 - 0.75 * k) * (0.7 + 0.3 * minf(1.0, k * 9.0))
		var edge := PackedVector3Array([on - out * thick, on + out * thick])
		if i > 0:
			var near := Vector3(0.0, 0.0, 0.006)
			_flat([was[0], was[1], edge[1], edge[0]], dark)
			_flat([was[0] + near, was[0].lerp(was[1], 0.42) + near, edge[0].lerp(edge[1], 0.42) + near, edge[0] + near], _glow * (0.20 if i % 3 != 0 else 0.13))  # its belly, in rings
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
	_kit.box(mid + Vector3(cos(head), sin(head) * 1.25, 0.0) * r * CURL.x + Vector3(0.0, 0.0, 0.02), Vector3(r * 0.11, r * 0.07, 0.01), Palette.NOIR_WIN_WARM_HI * 1.3, LIT)


func _flat(q: Array, tone: Color) -> void:
	_kit.quad(PackedVector3Array(q), [tone, tone, tone, tone], LIT, 0.0, Vector2.ONE, NO_RIM)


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
	_kit.box(at + Vector3.UP * (tall + r * 0.45 + _wall.y) * 0.5, Vector3(r * 0.5, _wall.y - tall - r * 0.45, r * 0.5), _prop, PROP)


## Side `i` of a round thing at `at`, from `low` up to `left` and `right`.
func _side(at: Vector3, r: float, i: int, low: float, left: float, right: float, tone: Color, surface: int = LIT) -> void:
	var a := TAU * i / ROUND
	var b := TAU * (i + 1) / ROUND
	var p := at + Vector3(sin(a), 0.0, cos(a)) * r
	var q := at + Vector3(sin(b), 0.0, cos(b)) * r
	var c := tone * (1.0 if cos((a + b) * 0.5) > 0.5 else 0.62)
	_kit.quad(PackedVector3Array([p + Vector3.UP * low, q + Vector3.UP * low, q + Vector3.UP * right, p + Vector3.UP * left]), [c, c, c, c], surface, 0.0,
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
	var wide := _wall.x * 0.225
	var tall := _wall.y * 0.80
	var deep := _depth * 0.34
	var rows := 3
	var high := tall / rows
	for side: float in [-1.0, 1.0]:
		var at := _spot(side, wide * 0.5, _depth * 0.24)
		var front := at + Vector3(0.0, 0.0, deep * 0.5)
		_kit.box(at + Vector3.UP * tall * 0.5, Vector3(wide, tall, deep), _prop, PROP)
		for row in rows:
			var mid := front + Vector3.UP * (row + 0.5) * high
			if side > 0.0 and row == 1 + _layout:
				_flat(_square(mid + Vector3(0.0, 0.0, 0.02), wide * 0.84, high * 0.84), _frost)  # open: nothing but its light
				for k in 3:
					_kit.box(mid + Vector3((k - 1.0) * wide * 0.20, high * (0.30 - 0.09 * (k % 2)), 0.05), Vector3(0.05, high * (0.24 + 0.16 * (k % 2)), 0.04), _frost * 1.2, LIT)  # ice hangs in it
				_flat(_square(mid + Vector3(0.0, -high * 0.36, 0.04), wide * 0.84, high * 0.10), _prop * 0.4)
				continue
			_kit.box(mid + Vector3(0.0, 0.0, 0.03), Vector3(wide * 0.90, high * 0.90, 0.06), _prop * 1.7, PROP)
			var pane := mid + Vector3(0.0, high * 0.10, 0.075)
			_ice(pane, wide * 0.56, high * 0.46, 0.42 + 0.22 * float((row * 2 + int(side > 0.0)) % 3))
			var rim := _frost.lerp(Palette.NO_TINT, 0.4)
			var low := pane + Vector3(-wide * 0.28, -high * 0.23, 0.006)
			for k in 6:  # frost grows up from the pane's edge
				var x := wide * 0.56 * k / 6.0
				_flat([low + Vector3(x, 0.0, 0.0), low + Vector3(x + wide * 0.56 / 6.0, 0.0, 0.0), low + Vector3(x + wide * 0.06, high * 0.30 * SHARDS[k + row], 0.0), low + Vector3(x + wide * 0.04, high * 0.34 * SHARDS[k + row], 0.0)], rim)
			_kit.box(mid + Vector3(-side * wide * 0.33, -high * 0.27, 0.10), Vector3(0.05, high * 0.24, 0.05), _prop * 3.0, PROP)
	# The door leans against the lockers it came from.
	var lies := _spot(1.0, wide * 0.62, _depth * 0.24 + deep * 0.5 + 0.30)
	var top := Vector3(0.10, high * 0.88, -0.22)
	var half := Vector3(wide * 0.42, 0.0, 0.0)
	var q := PackedVector3Array([lies - half, lies + half, lies + half + top, lies - half + top])
	_kit.quad(q, [_prop * 1.9, _prop * 1.9, _prop * 1.9, _prop * 1.9], PROP)
	var on := lies + top * 0.56 + Vector3(0.0, 0.0, 0.02)
	_flat([on - half * 0.6 - top * 0.22, on + half * 0.6 - top * 0.22, on + half * 0.6 + top * 0.22, on - half * 0.6 + top * 0.22], _frost * 0.30)
	for t: Array in [[0.58, 0.62, 0.20], [0.40, 0.48, 0.13], [0.24, 0.40, 0.11], [0.08, 0.26, 0.09]]:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _frost * 0.8)


## A square round `mid` facing the window.
func _square(mid: Vector3, wide: float, high: float) -> Array:
	var x := Vector3(wide * 0.5, 0.0, 0.0)
	var y := Vector3(0.0, high * 0.5, 0.0)
	return [mid - x - y, mid + x - y, mid + x + y, mid - x + y]


## Shelves of eggs on both sides, each lit from below. On the left a whole row has hatched: open shells, and what came out went over the edge.
func _eggs() -> void:
	var wide := _wall.x * 0.235
	var tall := _wall.y * 0.80
	var deep := _depth * 0.30
	var rows := 4
	var high := tall / rows
	for side: float in [-1.0, 1.0]:
		var at := _spot(side, wide * 0.5, _depth * 0.24)
		_kit.box(at + Vector3(0.0, tall * 0.5, -deep * 0.5), Vector3(wide, tall, 0.04), _prop, PROP)
		for x: float in [-0.5, 0.5]:
			_kit.box(at + Vector3(x * wide, tall * 0.5, deep * 0.5), Vector3(0.05, tall, 0.05), _prop * 2.0, PROP)
		for row in rows + 1:
			_kit.box(at + Vector3.UP * row * high, Vector3(wide, 0.07, deep), _prop * 1.6, PROP)
			if row < rows:
				_kit.box(at + Vector3(0.0, row * high + 0.05, deep * 0.5 - 0.02), Vector3(wide * 0.92, 0.035, 0.03), _egg * 0.9, LIT)
		for row in rows:
			var hatched := side < 0.0 and row == 1 + _layout
			for i in 3:
				var foot := at + Vector3((i - 1.0) * wide * 0.29, row * high + 0.08, deep * 0.22)
				_one_egg(foot, wide * 0.135, high * 0.66, hatched or side > 0.0 and row == 2 and i == 0, row * 3 + i)
	var edge := _spot(-1.0, wide * 0.5, _depth * 0.24 + deep * 0.5 + 0.03) + Vector3.UP * (high * (1 + _layout) + 0.02)
	for i in 5:  # it ran down over the shelf below
		var x := (i / 4.0 - 0.5) * wide * 0.8
		var w := 0.035 + 0.03 * SHARDS[i]
		_flat([edge + Vector3(x, -high * (0.35 + SHARDS[i + 2]), 0.0), edge + Vector3(x, -high * (0.35 + SHARDS[i + 2]), 0.0), edge + Vector3(x + w, 0.0, 0.0), edge + Vector3(x - w, 0.0, 0.0)], _egg * 0.8)
	for t: Array in [[-0.60, 0.56, 0.17], [-0.44, 0.60, 0.10], [-0.36, 0.44, 0.10], [-0.26, 0.50, 0.08], [-0.17, 0.34, 0.08], [-0.08, 0.38, 0.07], [-0.02, 0.2, 0.06]]:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _egg * 0.7)


## An egg on `foot`, `r` broad to each side and `tall`; light shines through it, and something lies curled up in it. `open`: only its lower half, broken.
func _one_egg(foot: Vector3, r: float, tall: float, open: bool, n: int) -> void:
	var skin := _egg * (0.55 + 0.15 * (n % 3))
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
	for i in 7:  # curled up in it
		var a := TAU * (0.12 + 0.62 * i / 7.0) + n
		var b := TAU * (0.12 + 0.62 * (i + 1) / 7.0) + n
		var mid := foot + Vector3(-r * 0.08, tall * 0.42, 0.01)
		var p := Vector3(cos(a) * r, sin(a) * tall * 0.36, 0.0) * 0.62
		var q := Vector3(cos(b) * r, sin(b) * tall * 0.36, 0.0) * 0.62
		var thin := 0.42 + 0.06 * i
		_flat([mid + p * thin, mid + p, mid + q, mid + q * (thin + 0.06)], _egg * 0.16)


## How broad an egg is at height `k` of it (0 to 1).
func _egg_wide(k: float) -> float:
	return sqrt(maxf(0.0, 1.0 - pow(absf(k - 0.40) / (0.40 if k < 0.40 else 0.60), 2.0)))


# --- As the street sees it ----------------------------------------------------------------------

func _window_tank() -> void:
	var r := _wall.x * 0.17
	var tall := _wall.y * 0.84
	var at := Vector3(_wall.x * 0.17, 0.0, _depth * 0.35)
	_tank_ends(at, r, tall)
	if _layout == 1:
		_burst(at, r * 0.92, r * 0.5, tall)
		_pool(at + Vector3(-r * 1.4, 0.012, r * 0.6), r * 1.5, _glow)
		return
	for i in ROUND:
		_side(at, r * 0.92, i, r * 0.5, tall, tall, _glow)
	_liquid(at, r * 0.92, r * 0.5, tall)
	_worm(at + Vector3(0.0, r * 0.5 + (tall - r * 0.5) * 0.5, r * 0.97), r * 1.15)


func _window_lockers() -> void:
	var wide := _wall.x * 0.19
	var high := _wall.y * 0.44
	for col in 3:
		for row in 2:
			var mid := Vector3(_wall.x * (-0.05 + col * 0.21), high * (row + 0.5) + 0.02, _depth * 0.4)
			_kit.box(mid + Vector3(0.0, 0.0, -_depth * 0.15), Vector3(wide * 1.08, high * 0.98, _depth * 0.28), _prop, PROP)
			var open := col == 1 + _layout and row == 1 - _layout
			_flat(_square(mid + Vector3(0.0, 0.0, 0.02), wide * (0.92 if open else 0.62), high * (0.86 if open else 0.52)), _frost * (1.15 if open else 0.42 + 0.14 * ((col * 2 + row) % 3)))
			if open:
				for k in 3:
					_kit.box(mid + Vector3((k - 1.0) * wide * 0.24, high * (0.32 - 0.07 * (k % 2)), 0.04), Vector3(wide * 0.09, high * (0.2 + 0.14 * (k % 2)), 0.02), _prop, PROP)
			else:
				_flat(_square(mid + Vector3(wide * 0.40, -high * 0.05, 0.03), wide * 0.05, high * 0.30), _frost * 0.8)


func _window_eggs() -> void:
	var foot := _wall.y * 0.14
	_kit.box(Vector3(_wall.x * 0.14, foot * 0.5, _depth * 0.35), Vector3(_wall.x * 0.70, foot, _depth * 0.3), _prop, PROP)
	_flat(_square(Vector3(_wall.x * 0.14, foot * 0.9, _depth * 0.52), _wall.x * 0.68, foot * 0.16), _egg)
	for i in 3:
		_one_egg(Vector3(_wall.x * (-0.07 + i * 0.21), foot, _depth * 0.45), _wall.x * 0.095, _wall.y * 0.62, i == 2 if _layout == 0 else i != 1, i)


func _window_cage() -> void:
	var at := Vector3(_wall.x * 0.13, 0.0, _depth * 0.4)
	var wide := _wall.x * 0.62
	var tall := _wall.y * 0.86
	_flat(_square(at + Vector3(0.0, tall * 0.5, -0.05), wide, tall), _key * 0.75)
	_breach(at + Vector3(wide * 0.06, tall * 0.50, -0.03), wide * 0.20, tall * 0.34)
	for y: float in [0.03, tall]:
		_kit.box(at + Vector3.UP * y, Vector3(wide * 1.06, _wall.y * 0.07, 0.10), _prop, PROP)
	for i in 7:
		var bend: float = [0.0, -0.02, -0.09, 0.0, 0.10, 0.03, 0.0][i] * _wall.x
		var foot := at + Vector3((i / 6.0 - 0.5) * wide, 0.0, 0.04)
		if i == 3:
			_beam(foot, 0.0, tall * 0.2, _wall.x * 0.03)
			_beam(foot, tall * 0.84, tall, 0.0)
			continue
		_beam(foot, 0.0, tall * 0.5, bend)
		_beam(foot + Vector3(bend, 0.0, 0.0), tall * 0.5, tall, -bend)


## A thick dark bar with light on one edge, from `low` to `high`, its top `lean` to the right of its foot.
func _beam(at: Vector3, low: float, high: float, lean: float) -> void:
	var w := _wall.x * 0.014
	_flat([at + Vector3(-w, low, 0), at + Vector3(w, low, 0), at + Vector3(w + lean, high, 0), at + Vector3(-w + lean, high, 0)], _prop * 0.6)
	_flat([at + Vector3(w * 0.5, low, 0.004), at + Vector3(w, low, 0.004), at + Vector3(w + lean, high, 0.004), at + Vector3(w * 0.5 + lean, high, 0.004)], _key.lerp(Palette.NO_TINT, 0.3))


## A hole torn into a wall round `mid`: a jagged rim that glows, and it is dark behind it.
func _breach(mid: Vector3, wide: float, high: float) -> void:
	for ring: Array in [[1.0, _key.lerp(Palette.NO_TINT, 0.25), 0.0], [0.84, _key * 0.10, 0.006]]:
		for i in ROUND:
			var q := [mid + Vector3(0.0, 0.0, ring[2])]
			for n: int in [i, i + 1]:
				var a := TAU * n / ROUND
				q.append(mid + Vector3(cos(a) * wide, sin(a) * high, 0.0) * float(ring[0]) * (0.72 + 0.62 * SHARDS[n % ROUND]) + Vector3(0.0, 0.0, ring[2]))
			_flat([q[0], q[1], q[2], q[2]], ring[1])


func _window_samples() -> void:
	for col in 9:
		for row in 3:
			var mid := Vector3(_wall.x * (-0.16 + col * 0.070), _wall.y * (0.20 + row * 0.27), _depth * 0.4)
			var gone := (col + row * 4) % 7 == 3
			_flat(_square(mid, _wall.x * 0.036, _wall.y * 0.19), _prop if gone else _key * (0.5 + 0.5 * ((col * 5 + row * 3) % 4) / 3.0))
	for row in 4:
		_kit.box(Vector3(_wall.x * 0.12, _wall.y * (0.07 + row * 0.27), _depth * 0.4), Vector3(_wall.x * 0.68, _wall.y * 0.035, 0.10), _prop, PROP)


func _cage() -> void:
	var at := _spot(-1.0, _wall.x * 0.12, _depth * 0.28)
	var wide := _wall.x * 0.22
	var tall := _wall.y * 0.72
	var deep := _depth * 0.24
	for y: float in [0.05, tall]:
		_kit.box(at + Vector3.UP * y, Vector3(wide, 0.10, deep), _prop, PROP)
	_kit.box(at + Vector3(0.0, tall * 0.5, -deep * 0.5), Vector3(wide * 0.94, tall, 0.02), _key * 0.7, LIT)  # its back wall is lit
	_breach(at + Vector3(wide * 0.04, tall * 0.48, -deep * 0.5 + 0.03), wide * 0.34, tall * 0.26)
	for i in 7:
		var x := (i / 6.0 - 0.5) * wide * 0.94
		var bend: float = [0.0, -0.05, -0.13, 0.0, 0.14, 0.06, 0.0][i]
		if i == 3:
			_bar(at + Vector3(x, 0.0, deep * 0.5), 0.10, tall * 0.26, 0.10)  # broken off
			_bar(at + Vector3(x, 0.0, deep * 0.5), tall * 0.80, tall, 0.0)
			continue
		_bar(at + Vector3(x, 0.0, deep * 0.5), 0.10, tall * 0.5, bend)
		_bar(at + Vector3(x + bend, 0.0, deep * 0.5), tall * 0.5, tall, -bend)
	_bar(at + Vector3(wide * 0.55, 0.03, deep * 1.1), 0.0, 0.03, 0.45)  # a piece of it lies before the cage
	# The stretcher stands against the other wall, its straps torn; a drip beside it still gives light.
	var bed := _spot(1.0, _wall.x * 0.13, _depth * 0.24)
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
	_kit.box(drip + Vector3.UP * long * 1.02, Vector3(0.15, 0.24, 0.05), _key, LIT)


## A bar from height `low` to `high` whose top stands `lean` to the right of its foot.
func _bar(at: Vector3, low: float, high: float, lean: float) -> void:
	var w := 0.032
	var c := _prop * 3.0
	_flat([at + Vector3(w * 0.4, low, 0.004), at + Vector3(w, low, 0.004), at + Vector3(w + lean, high, 0.004), at + Vector3(w * 0.4 + lean, high, 0.004)], _key)  # the light on its edge
	_kit.quad(PackedVector3Array([at + Vector3(-w, low, 0), at + Vector3(w, low, 0), at + Vector3(w + lean, high, 0), at + Vector3(-w + lean, high, 0)]), [c, c, c, c], LockKit.STEEL)


## Drawers of samples from floor to ceiling on both sides. One is pulled out, half of what was in it is gone.
func _samples() -> void:
	var wide := _wall.x * 0.21
	var tall := _wall.y * 0.78
	var deep := _depth * 0.36
	var rows := 7
	var high := tall / rows
	for side: float in [-1.0, 1.0]:
		var at := _spot(side, wide * 0.5, _depth * 0.24)
		_kit.box(at + Vector3.UP * tall * 0.5, Vector3(wide, tall, deep), _prop, PROP)
		for row in rows:
			var out := 0.42 if side < 0.0 and row == 3 or side > 0.0 and row == 1 else 0.0
			var face := at + Vector3(0.0, (row + 0.5) * high, deep * 0.5 + 0.02 + out)
			if out > 0.0:
				_kit.box(face + Vector3(0.0, -high * 0.30, -out * 0.5), Vector3(wide * 0.90, high * 0.22, out), _prop * 1.6, PROP)
			for i in 6:
				var there := out == 0.0 or i in [0, 1, 4]
				var x := (i / 5.0 - 0.5) * wide * 0.74
				_kit.box(face + Vector3(x, high * 0.04, 0.0), Vector3(wide * 0.085, high * 0.56, 0.04), _key * (0.45 + 0.55 * float((row * 3 + i * 5) % 4) / 3.0) if there else _prop * 0.3, LIT if there else PROP)
	for t: Array in [[-0.56, 0.62, 0.16], [-0.66, 0.74, 0.10], [0.60, 0.66, 0.12]]:  # and broken on the floor
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _key)
