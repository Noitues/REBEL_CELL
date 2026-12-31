class_name RoomStory
extends RefCounted
## What was done in a room of theirs, told by the things along its side walls while it is fought in, left and right of the ring (storyboard group "rooms"): two
## tanks, one burst and its tenant gone; a cage bent open from inside and a stretcher with torn straps; a wall of samples with a drawer out and half of it gone.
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
## Where it went: wet marks on the floor from the tank to the door, [x, z, size] (x and z in shares of half the wall and of the depth).
const TRACKS: Array = [[-0.50, 0.50, 0.15], [-0.40, 0.36, 0.12], [-0.30, 0.42, 0.11], [-0.21, 0.27, 0.10], [-0.12, 0.32, 0.09], [-0.05, 0.16, 0.08]]

var _kit: LockKit
var _wall: Vector2
var _depth: float
var _prop: Color
var _glow: Color
var _cloth: Color
var _strap: Color


## Lays the things of a `kind` room into `kit`; `wall` the back wall's size, `depth` how far the things may stand from it, `prop` the metal of the rooms.
static func lay(kit: LockKit, kind: String, elite: bool, wall: Vector2, depth: float, prop: Color) -> void:
	var s := RoomStory.new()
	var look: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["story"]
	s._kit = kit
	s._wall = wall
	s._depth = depth
	s._prop = prop
	s._glow = RoomMaterial.rgb(look["glow"])
	s._cloth = RoomMaterial.rgb(look["cloth"])
	s._strap = RoomMaterial.rgb(look["strap"])
	if kind == "server_rack":
		s._samples()
	elif elite:
		s._cage()
	else:
		s._tanks()


## Before the left wall (-1) or the right one: `out` from it, `z` from the back, both in BU.
func _spot(side: float, out: float, z: float) -> Vector3:
	return Vector3(side * (_wall.x * 0.5 - out), 0.0, z)


func _tanks() -> void:
	var r := _wall.x * 0.115
	var tall := _wall.y * 0.70
	var gone := _spot(-1.0, r * 1.15, _depth * 0.30)
	_tank_ends(gone, r, tall)
	for i in ROUND:
		_side(gone, r * 0.92, i, r * 0.5, r * 0.5 + tall * SHARDS[i], r * 0.5 + tall * SHARDS[(i + 1) % ROUND], _glow * 0.55)
	_pool(gone + Vector3(r * 0.5, 0.012, r * 0.9), r * 2.0, _glow)
	for t: Array in TRACKS:
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _glow * 0.9)
	var full := _spot(1.0, r * 1.15, _depth * 0.30)
	_tank_ends(full, r, tall)
	for i in ROUND:
		_side(full, r * 0.92, i, r * 0.5, tall, tall, _glow)
	_worm(full + Vector3(-r * 0.14, r * 0.5 + (tall - r * 0.5) * 0.52, r * 0.96), r)


## The specimen round `mid`, flat before the glass's light: thick at its head outside, thin at its tail inside, which hangs loose.
func _worm(mid: Vector3, r: float) -> void:
	var dark := _prop * 0.35
	var was := PackedVector3Array()
	for i in LINKS + 1:
		var k := float(i) / LINKS
		var a := PI * 0.80 - k * TAU * COILS
		var out := Vector3(cos(a), sin(a) * 1.25, 0.0)
		var on := mid + out * r * CURL.x * (1.0 - 0.72 * k)
		var thick := r * CURL.y * (1.0 - 0.75 * k) * (0.7 + 0.3 * minf(1.0, k * 9.0))
		var edge := PackedVector3Array([on - out * thick, on + out * thick])
		if i > 0:
			_flat([was[0], was[1], edge[1], edge[0]], dark)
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


func _cage() -> void:
	var at := _spot(-1.0, _wall.x * 0.12, _depth * 0.28)
	var wide := _wall.x * 0.22
	var tall := _wall.y * 0.72
	var deep := _depth * 0.24
	for y: float in [0.05, tall]:
		_kit.box(at + Vector3.UP * y, Vector3(wide, 0.10, deep), _prop, PROP)
	_kit.box(at + Vector3(0.0, tall * 0.5, -deep * 0.5), Vector3(wide * 0.94, tall, 0.02), _glow * 0.35, LIT)  # its back wall is lit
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
	_kit.box(drip + Vector3.UP * long * 1.02, Vector3(0.15, 0.24, 0.05), _glow, LIT)


## A bar from height `low` to `high` whose top stands `lean` to the right of its foot.
func _bar(at: Vector3, low: float, high: float, lean: float) -> void:
	var w := 0.024
	var c := _prop * 3.0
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
				_kit.box(face + Vector3(x, high * 0.04, 0.0), Vector3(wide * 0.085, high * 0.56, 0.04), _glow * (0.45 + 0.55 * float((row * 3 + i * 5) % 4) / 3.0) if there else _prop * 0.3, LIT if there else PROP)
	for t: Array in [[-0.56, 0.62, 0.16], [-0.66, 0.74, 0.10], [0.60, 0.66, 0.12]]:  # and broken on the floor
		_pool(Vector3(float(t[0]) * _wall.x * 0.5, 0.012, float(t[1]) * _depth), float(t[2]), _glow)
