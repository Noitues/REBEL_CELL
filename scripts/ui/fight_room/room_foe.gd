class_name RoomFoe
extends RefCounted
## The one lit thing each enemy is known by, drawn flat with `LockKit`: the same behind its window in the street and in its hall (`RoomStory`), in every
## street. Which enemy has which: `rooms.lock.story.foes` (`form`, one of `FORMS`). Also what the rooms nobody fights in show in their windows.
## Lengths are shares of half the smaller side of the place it stands in; its middle is the origin. Later strokes lie before earlier ones. Pure geometry.

const FORMS: Array[StringName] = [&"iris", &"syringes", &"eye", &"coils", &"jelly", &"snakes", &"scar", &"arms", &"tubes", &"batteries", &"capsule", &"loop", &"drum", &"wheel",
	&"goods", &"screen", &"box"]
const STEP_Z := 0.0035  ## so far one stroke lies before the last, BU
const NO_RIM := Vector2(9.0, 9.0)
const ROUND := 20
const IRIS_OPEN := 0.42  ## so far from the middle the blades of the iris end while it is open, and when it has shut
const IRIS_SHUT := 0.04
const FILLS := 0.26  ## how much of a syringe runs empty and full again
## A flash from one coil to the other, across at even steps down.
const BOLT: Array[float] = [0.0, 0.34, -0.22, 0.28, -0.30, 0.16, 0.0]

var _kit: LockKit
var _mid: Vector3
var _r := 1.0
var _high := 1.0  # half the height of its place, in `_r`
var _mark := 0.0
var _z := 0.0
var _body: Color  # what glows
var _hot: Color  # its brightest
var _dim: Color
var _dark: Color  # never black: a hard dark shape on light is the loudest thing in a room
var _steel: Color
var _edge: Color


## Draws `form` into the place `wide` and `high` (BU) over `foot`; `body` its colour, `mark` what its faces carry.
static func draw(kit: LockKit, form: StringName, foot: Vector3, wide: float, high: float, body: Color, mark: float) -> void:
	var f := RoomFoe.new()
	f._kit = kit
	f._r = minf(wide, high) * 0.5
	f._high = high * 0.5 / f._r
	f._mid = foot + Vector3.UP * high * 0.5
	f._mark = mark
	f._body = body
	f._hot = body.lerp(Palette.NO_TINT, 0.62) * 1.3
	f._dim = body * 0.5
	f._dark = body * 0.13
	f._steel = body.lerp(Palette.NO_TINT, 0.25) * 0.26
	f._edge = body.lerp(Palette.NO_TINT, 0.4) * 0.75
	f.call("_" + form)


# --- Strokes --------------------------------------------------------------------------------------

func _poly(a: Vector2, b: Vector2, c: Vector2, d: Vector2, tone: Color) -> void:
	_z += STEP_Z
	_put(a, b, c, d, tone)


func _put(a: Vector2, b: Vector2, c: Vector2, d: Vector2, tone: Color) -> void:
	var q := PackedVector3Array()
	for p: Vector2 in [a, b, c, d]:
		q.append(_mid + Vector3(p.x * _r, p.y * _r, _z))
	_kit.quad(q, [tone, tone, tone, tone], StreetRoomKit.Surface.LIT, _mark, Vector2.ONE, NO_RIM)


func _rect(mid: Vector2, size: Vector2, tone: Color) -> void:
	var h := size * 0.5
	_poly(mid - h, mid + Vector2(h.x, -h.y), mid + h, mid + Vector2(-h.x, h.y), tone)


## A plate with a light upper edge.
func _plate(mid: Vector2, size: Vector2, tone: Color) -> void:
	_rect(mid, size, tone)
	_rect(mid + Vector2(0.0, size.y * 0.5 - 0.02), Vector2(size.x, 0.04), _edge)


## A ring round `mid` between `r0` and `r1` (0: a disc), from angle `from` to `to`, `long` times as high as broad.
func _ring(mid: Vector2, r0: float, r1: float, tone: Color, from: float = 0.0, to: float = TAU, long: float = 1.0) -> void:
	_z += STEP_Z
	var n := maxi(3, ceili(ROUND * (to - from) / TAU))
	for i in n:
		var a := Vector2.from_angle(lerpf(from, to, float(i) / n)) * Vector2(1.0, long)
		var b := Vector2.from_angle(lerpf(from, to, float(i + 1) / n)) * Vector2(1.0, long)
		_put(mid + a * r0, mid + a * r1, mid + b * r1, mid + b * r0, tone)


func _line(a: Vector2, b: Vector2, wide: float, tone: Color, end: float = -1.0) -> void:
	var side := (b - a).orthogonal().normalized() * 0.5
	var tip := wide if end < 0.0 else end
	_poly(a - side * wide, a + side * wide, b + side * tip, b - side * tip, tone)


## A soft thing along `at`, `from` thick at its beginning and `to` at its end: dark round it, light down its middle.
func _limb(at: PackedVector2Array, from: float, to: float, tone: Color, rim: Color) -> void:
	for pass_ in 3:
		_z += STEP_Z
		var last := at.size() - 1
		for i in last:
			var w := lerpf(from, to, float(i) / last)
			var v := lerpf(from, to, float(i + 1) / last)
			var k: float = [1.0, 0.72, 0.18][pass_]
			var s := _side_at(at, i)
			var t := _side_at(at, i + 1)
			var off := 0.0 if pass_ < 2 else 0.22
			_put(at[i] + s * w * (off - k), at[i] + s * w * (off + k), at[i + 1] + t * v * (off + k), at[i + 1] + t * v * (off - k), [_dark, tone, rim][pass_])


static func _side_at(at: PackedVector2Array, i: int) -> Vector2:
	return (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).orthogonal().normalized() * 0.5


## The corners since `from` live as `life` says; `by` tells for a corner (lengths as in every stroke) how far it goes.
func _stir(from: int, life: LockKit.Life, by: Callable) -> void:
	_kit.stir(from, life, func(p: Vector3) -> Vector2: return Vector2(by.call(Vector2(p.x - _mid.x, p.y - _mid.y) / _r)) * _r)


# --- The fights -----------------------------------------------------------------------------------

## FIREBREAK: a bulkhead of blades that closes over a fire.
func _iris() -> void:
	_plate(Vector2(0.0, 0.0), Vector2(1.96, 1.96), _steel)
	for x: float in [-0.86, 0.86]:
		for y: float in [-0.86, 0.86]:
			_ring(Vector2(x, y), 0.0, 0.07, _edge)
	_ring(Vector2.ZERO, 0.0, 0.95, _dark)
	_ring(Vector2.ZERO, 0.86, 0.93, _body)
	_ring(Vector2.ZERO, 0.0, 0.84, _body)
	_ring(Vector2.ZERO, 0.0, 0.44, _hot)
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		var root := Vector2.from_angle(a) * 0.84
		var next := Vector2.from_angle(a + TAU / 6.0) * 0.84
		var tip := Vector2.from_angle(a + 1.45) * IRIS_OPEN
		var from := _kit.count()
		_poly(root, root.lerp(next, 0.5) * 1.12, next, tip, _steel * (0.8 if i % 2 == 0 else 1.25))
		_line(root, tip, 0.05, _hot, 0.02)
		_stir(from, LockKit.Life.SHUTS, func(p: Vector2) -> Vector2: return tip * (IRIS_SHUT / IRIS_OPEN - 1.0) if p.distance_to(tip) < 0.03 else Vector2.ZERO)


## PREVENTATIVE CARE: three syringes as large as shells, point up.
func _syringes() -> void:
	_plate(Vector2(0.0, -_high + 0.10), Vector2(1.9, 0.20), _steel)
	for i: int in [0, 2, 1]:
		var x := (i - 1.0) * 0.62
		var k := 1.0 if i == 1 else 0.78
		var foot := -_high + 0.20
		var tall := (_high * 2.0 - 0.24) * k
		var w := 0.46 * (1.0 if i == 1 else 0.86)
		_rect(Vector2(x, foot + tall * 0.05), Vector2(w * 1.25, tall * 0.06), _edge)
		_rect(Vector2(x, foot + tall * 0.12), Vector2(w * 0.28, tall * 0.12), _steel)
		_rect(Vector2(x, foot + tall * 0.44), Vector2(w, tall * 0.54), _dark)
		var from := _kit.count()
		_rect(Vector2(x, foot + tall * 0.42), Vector2(w * 0.80, tall * 0.46), _body)
		_rect(Vector2(x, foot + tall * 0.60), Vector2(w * 0.80, tall * 0.035), _hot)
		_rect(Vector2(x - w * 0.26, foot + tall * 0.44), Vector2(w * 0.10, tall * 0.44), _hot)
		_stir(from, LockKit.Life.GROWS if i == 1 else LockKit.Life.GROWS_LATER, func(p: Vector2) -> Vector2: return Vector2(0.0, -tall * FILLS if p.y > foot + tall * 0.5 else 0.0))
		for n in 5:
			_rect(Vector2(x + w * 0.24, foot + tall * (0.24 + n * 0.08)), Vector2(w * (0.30 if n % 2 == 0 else 0.18), 0.025), _dark)
		_poly(Vector2(x - w * 0.5, foot + tall * 0.71), Vector2(x + w * 0.5, foot + tall * 0.71), Vector2(x + w * 0.13, foot + tall * 0.80), Vector2(x - w * 0.13, foot + tall * 0.80), _edge)
		_line(Vector2(x, foot + tall * 0.79), Vector2(x, foot + tall), 0.07, _hot, 0.012)


# --- What sits in the cages of the elites ---------------------------------------------------------

## QUARANTINE WARDEN: one eye that fills it.
func _eye() -> void:
	for i in 16:  # what holds it to the walls
		var out := Vector2.from_angle(TAU * i / 16.0 + 0.1)
		_line(out * Vector2(0.5, 0.7), out * Vector2(1.02, 1.55 if i % 2 == 0 else 1.25), 0.22, _dark, 0.02)
	_ring(Vector2.ZERO, 0.0, 0.90, _dark, 0.0, TAU, 1.12)
	_ring(Vector2.ZERO, 0.0, 0.80, _hot, 0.0, TAU, 1.12)
	for i in 9:
		var out := Vector2.from_angle(TAU * i / 9.0 + 0.5)
		_line(out * 0.88, out * 0.60, 0.05, _body * 0.7, 0.01)
	_ring(Vector2.ZERO, 0.0, 0.52, _dark)
	_ring(Vector2.ZERO, 0.0, 0.46, _body)
	_ring(Vector2.ZERO, 0.30, 0.36, _dim)
	_line(Vector2(0.0, -0.44), Vector2.ZERO, 0.0, _dark, 0.24)
	_line(Vector2(0.0, 0.44), Vector2.ZERO, 0.0, _dark, 0.24)
	_ring(Vector2(-0.22, 0.24), 0.0, 0.09, _hot)


## CRASH CART: two coils, and what jumps between them.
func _coils() -> void:
	for up: float in [-1.0, 1.0]:
		for n in 4:
			var y := up * (1.42 - n * 0.17)
			_rect(Vector2(0.0, y), Vector2(1.36 - n * 0.16, 0.13), _dark)
			_rect(Vector2(-0.08, y + 0.02), Vector2(1.14 - n * 0.16, 0.05), _edge)
		_ring(Vector2(0.0, up * 0.72), 0.0, 0.25, _dark)
		_ring(Vector2(0.0, up * 0.72), 0.0, 0.19, _hot)
	for lane: Vector2 in [Vector2(-0.8, 0.7), Vector2(1.5, 0.7), Vector2(1.0, 1.0)]:
		var was := Vector2(0.0, 0.60)
		for tone: Color in [_body, _hot]:
			was = Vector2(0.0, 0.60)
			for n in range(1, BOLT.size()):
				var to := Vector2(BOLT[n] * lane.x * 1.5, 0.60 - 1.20 * n / (BOLT.size() - 1.0))
				_line(was, to, (0.17 if tone == _body else 0.07) * lane.y, tone)
				was = to


## SEDATION WARD: a bell that hangs in the air, its threads down to the floor.
func _jelly() -> void:
	for i in 7:
		var x := (i - 3.0) * 0.21
		var at := PackedVector2Array()
		for n in 12:
			var k := n / 11.0
			at.append(Vector2(x * (1.0 + 0.4 * k) + 0.11 * sin(k * 9.0 + i * 1.7) * (0.3 + k), 0.45 - k * (1.55 + 0.35 * (i * 3 % 4) / 3.0)))
		_limb(at, 0.17, 0.05, _dim if i % 2 == 0 else _body, _hot)
	_ring(Vector2(0.0, 0.42), 0.0, 0.88, _dark, 0.0, PI, 1.15)
	_ring(Vector2(0.0, 0.42), 0.0, 0.80, _body, 0.0, PI, 1.15)
	_ring(Vector2(0.0, 0.42), 0.0, 0.44, _hot, 0.0, PI, 1.25)
	_ring(Vector2(0.0, 0.42), 0.0, 0.32, _dim, 0.0, PI, 1.25)
	_ring(Vector2(0.0, 0.42), 0.66, 0.73, _hot, 1.9, 2.8, 1.15)
	for i in 6:
		_ring(Vector2((i - 2.5) * 0.29, 0.42), 0.0, 0.15, _dark, PI, TAU)
		_ring(Vector2((i - 2.5) * 0.29, 0.43), 0.0, 0.10, _body, PI, TAU)


## CONTRAINDICATION: two that must not meet, wound round each other.
func _snakes() -> void:
	var parts: Array = []
	for of: float in [-1.0, 1.0]:
		var at := PackedVector2Array()
		for n in 41:
			var k := n / 40.0
			at.append(Vector2(of * 0.52 * cos(k * TAU * 1.5) * (0.72 + 0.28 * k), -1.45 + 2.45 * k))
		parts.append(at)
	for piece in 5:  # by turns the one and the other lies in front
		for of in ([0, 1] if piece % 2 == 0 else [1, 0]):
			var at: PackedVector2Array = parts[of]
			var tone := _body if of == 0 else Color(_body.b, _body.r * 0.5 + _body.g * 0.5, _body.r)
			_limb(at.slice(piece * 8, piece * 8 + 9), 0.20 + 0.035 * piece, 0.235 + 0.035 * piece, tone, _hot)
	for of in 2:
		var at: PackedVector2Array = parts[of]
		var x := signf(at[at.size() - 1].x)  # they look at each other
		var tone := _body if of == 0 else Color(_body.b, _body.r * 0.5 + _body.g * 0.5, _body.r)
		var head := at[at.size() - 1] + Vector2(x * 0.08, 0.10)
		_ring(head, 0.0, 0.33, _dark, 0.0, TAU, 0.86)
		_ring(head, 0.0, 0.27, tone, 0.0, TAU, 0.84)
		_poly(head + Vector2(-x * 0.10, -0.22), head + Vector2(-x * 0.50, -0.10), head + Vector2(-x * 0.50, 0.04), head + Vector2(-x * 0.10, 0.20), _dark)
		_poly(head + Vector2(-x * 0.12, -0.12), head + Vector2(-x * 0.43, -0.05), head + Vector2(-x * 0.43, 0.01), head + Vector2(-x * 0.12, 0.13), tone)
		_ring(head + Vector2(-x * 0.06, 0.10), 0.0, 0.08, _hot)


## SCAR TISSUE: a lump that was sewn together, and it holds.
func _scar() -> void:
	for lobe: Array in [[-0.42, 0.52, 0.56], [0.40, 0.62, 0.50], [0.46, -0.18, 0.54], [-0.46, -0.30, 0.58], [0.05, -0.78, 0.56], [0.0, 0.1, 0.62]]:
		_ring(Vector2(lobe[0], lobe[1]), 0.0, float(lobe[2]) * 1.08, _dark, 0.0, TAU, 1.12)
	for lobe: Array in [[-0.42, 0.52, 0.56], [0.40, 0.62, 0.50], [0.46, -0.18, 0.54], [-0.46, -0.30, 0.58], [0.05, -0.78, 0.56], [0.0, 0.1, 0.62]]:
		_ring(Vector2(lobe[0], lobe[1]), 0.0, float(lobe[2]), _body if float(lobe[0]) < 0.0 else _body * 0.78, 0.0, TAU, 1.12)
		_ring(Vector2(lobe[0], lobe[1]), float(lobe[2]) * 0.74, float(lobe[2]) * 0.82, _hot, 1.8, 2.9, 1.12)
	for seam: Array in [[Vector2(-0.52, 1.08), Vector2(0.06, 0.28)], [Vector2(0.06, 0.28), Vector2(-0.16, -0.42)], [Vector2(-0.16, -0.42), Vector2(0.40, -1.20)], [Vector2(0.06, 0.28), Vector2(0.92, 0.18)]]:
		var a: Vector2 = seam[0]
		var b: Vector2 = seam[1]
		_line(a, b, 0.15, _dark)
		_line(a, b, 0.05, _hot)
		var over := (b - a).orthogonal().normalized() * 0.17
		for n in 4:
			var on := a.lerp(b, (n + 0.5) / 4.0)
			_line(on - over, on + over, 0.055, _dark)


# --- The racks at a street's end ------------------------------------------------------------------

## SURGICAL SUITE: a lamp with four jointed arms, a blade on each.
func _arms() -> void:
	_rect(Vector2(0.0, _high - 0.10), Vector2(0.22, 0.24), _steel)
	for arm: Array in [[Vector2(-0.95, 0.30), Vector2(-0.80, -0.62)], [Vector2(0.95, 0.30), Vector2(0.80, -0.62)], [Vector2(-0.46, -0.10), Vector2(-0.20, -0.92)], [Vector2(0.46, -0.10), Vector2(0.20, -0.92)]]:
		var root := Vector2(signf((arm[0] as Vector2).x) * 0.22, 0.52)
		var elbow: Vector2 = arm[0]
		var hand: Vector2 = arm[1]
		_line(root, elbow, 0.17, _dark)
		_line(root, elbow, 0.08, _edge)
		_line(elbow, elbow.lerp(hand, 0.55), 0.14, _dark)
		_line(elbow, elbow.lerp(hand, 0.55), 0.06, _edge)
		_ring(elbow, 0.0, 0.13, _dark)
		_ring(elbow, 0.0, 0.07, _body)
		_line(elbow.lerp(hand, 0.50), hand, 0.20, _hot, 0.01)
		_line(elbow.lerp(hand, 0.52) + Vector2(0.05, 0.0), hand, 0.07, _dim, 0.0)
	_ring(Vector2(0.0, 0.52), 0.0, 0.48, _dark)
	_ring(Vector2(0.0, 0.52), 0.0, 0.42, _dim)
	for i in 6:
		_ring(Vector2(0.0, 0.52) + Vector2.from_angle(TAU * i / 6.0) * 0.27, 0.0, 0.105, _hot)
	_ring(Vector2(0.0, 0.52), 0.0, 0.11, _hot)


## STERILE FIELD: a fence of lamps that lets nothing live.
func _tubes() -> void:
	for y: float in [-_high + 0.14, _high - 0.14]:
		_plate(Vector2(0.0, y), Vector2(1.96, 0.26), _steel)
	for i in 5:
		var x := (i - 2.0) * 0.40
		var tall := _high * 2.0 - 0.52
		_rect(Vector2(x, 0.0), Vector2(0.32, tall), _dim)
		_rect(Vector2(x, 0.0), Vector2(0.20, tall), _body)
		_rect(Vector2(x, 0.0), Vector2(0.09, tall), _hot)
		for y: float in [-1.0, 1.0]:
			_rect(Vector2(x, y * (tall * 0.5 - 0.06)), Vector2(0.28, 0.14), _dark)


## DEFIB BANK: cells as large as barrels, charged.
func _batteries() -> void:
	for row in 2:
		for col in 2:
			var mid := Vector2((col - 0.5) * 0.98, (row - 0.5) * _high * 0.98)
			var tall := _high * 0.86
			_rect(mid + Vector2(0.0, tall * 0.5), Vector2(0.26, 0.12), _edge)
			_rect(mid, Vector2(0.88, tall), _dark)
			_rect(mid, Vector2(0.78, tall - 0.10), _steel * 1.4)
			_rect(mid - Vector2(0.0, tall * 0.10), Vector2(0.64, tall * 0.62), _body)
			var s := tall * 0.27
			var on := mid - Vector2(0.0, tall * 0.10)
			_line(on + Vector2(0.12, s), on + Vector2(-0.12, 0.0), 0.10, _dark, 0.15)
			_line(on + Vector2(-0.14, 0.0), on + Vector2(0.16, 0.0), 0.12, _dark)
			_line(on + Vector2(0.12, 0.0), on + Vector2(-0.12, -s), 0.15, _dark, 0.02)
	_line(Vector2(-0.49, _high * 0.98), Vector2(0.49, _high * 0.98), 0.07, _dark)


## ISOLATION UNIT: a ball of glass on a foot, sealed, something small in the middle of it.
func _capsule() -> void:
	_poly(Vector2(-0.80, -_high), Vector2(0.80, -_high), Vector2(0.46, -0.72), Vector2(-0.46, -0.72), _steel)
	_ring(Vector2(0.0, 0.08), 0.0, 0.98, _dark)
	_ring(Vector2(0.0, 0.08), 0.0, 0.86, _dim)
	_ring(Vector2(0.0, 0.08), 0.0, 0.60, _body)
	_ring(Vector2(0.0, 0.08), 0.0, 0.34, _hot)
	for i in 12:
		_ring(Vector2(0.0, 0.08) + Vector2.from_angle(TAU * i / 12.0) * 0.92, 0.0, 0.045, _edge)
	for i in 7:  # a seed with hooks
		var out := Vector2.from_angle(TAU * i / 7.0 + 0.3)
		_line(Vector2(0.0, 0.08), Vector2(0.0, 0.08) + out * 0.30, 0.10, _dark, 0.02)
	_ring(Vector2(0.0, 0.08), 0.0, 0.15, _dark)
	_ring(Vector2(0.0, 0.08), 0.70, 0.78, _hot, 1.9, 2.8)
	_rect(Vector2(0.0, 0.08 - 0.92), Vector2(0.70, 0.17), _dark)
	for i in 4:
		var x := (i - 1.5) * 0.17
		_poly(Vector2(x - 0.07, -0.91), Vector2(x, -0.91), Vector2(x + 0.07, -0.77), Vector2(x, -0.77), _hot)


## DIALYSIS LOOP: one pipe that runs round two pumps and comes back.
func _loop() -> void:
	var at := PackedVector2Array()
	for n in 49:
		var a := TAU * n / 48.0
		at.append(Vector2(sin(a * 2.0) * 0.62, cos(a) * minf(_high * 0.80, 1.0)))
	_limb(at, 0.30, 0.30, _body, _hot)
	for y: float in [-0.5, 0.5]:
		var mid := Vector2(0.0, y * minf(_high * 1.05, 1.24))
		_ring(mid, 0.0, 0.30, _dark)
		_ring(mid, 0.0, 0.23, _steel * 1.5)
		for i in 3:
			_ring(mid + Vector2.from_angle(TAU * i / 3.0 + y) * 0.13, 0.0, 0.075, _hot)
	for i in 6:  # beads of it on their way
		var on := at[4 + i * 8]
		_ring(on, 0.0, 0.055, _hot)


## AUTOCLAVE: the drum everything goes into once, its door shut.
func _drum() -> void:
	for x: float in [-0.62, 0.62]:
		_rect(Vector2(x, -_high + 0.14), Vector2(0.34, 0.30), _steel)
	_ring(Vector2.ZERO, 0.0, 1.0, _dark)
	_ring(Vector2.ZERO, 0.84, 0.96, _steel * 1.3)
	_ring(Vector2.ZERO, 0.74, 0.82, _hot)
	_ring(Vector2.ZERO, 0.0, 0.72, _steel)
	_ring(Vector2.ZERO, 0.50, 0.58, _body)
	for i in 8:
		var out := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		_line(out * 0.80, out * 0.98, 0.16, _edge)
	for i in 3:
		var out := Vector2.from_angle(TAU * i / 6.0 + 0.3)
		_line(-out * 0.46, out * 0.46, 0.10, _dark)
		_line(-out * 0.46, out * 0.46, 0.045, _hot)
	_ring(Vector2.ZERO, 0.38, 0.47, _edge)
	_ring(Vector2.ZERO, 0.0, 0.13, _hot)


## TRAINING WHEEL: a small wheel of twelve on a stand.
func _wheel() -> void:
	_line(Vector2(-0.10, -0.2), Vector2(-0.56, -_high), 0.12, _steel)
	_line(Vector2(0.10, -0.2), Vector2(0.56, -_high), 0.12, _steel)
	_ring(Vector2(0.0, 0.10), 0.0, 0.86, _dark)
	for i in 12:
		_ring(Vector2(0.0, 0.10), 0.34, 0.80, _body if i % 3 == 0 else (_dim if i % 2 == 0 else _steel), TAU * i / 12.0 + 0.03, TAU * (i + 1) / 12.0 - 0.03)
	_ring(Vector2(0.0, 0.10), 0.0, 0.12, _hot)
	_poly(Vector2(-0.12, 1.10), Vector2(0.12, 1.10), Vector2(0.0, 0.82), Vector2(0.0, 0.82), _hot)


# --- Rooms nobody fights in -----------------------------------------------------------------------

## The shop: a board of goods on hooks, a price on each.
func _goods() -> void:
	var w := 1.30
	_plate(Vector2(0.0, 0.0), Vector2(w * 2.0, 1.92), _dark)
	for side: float in [-1.0, 1.0]:
		_rect(Vector2(side * w, 0.0), Vector2(0.07, 1.92), Palette.STICKER_FILL_PINK[0])
	_rect(Vector2(0.0, 0.93), Vector2(w * 2.0, 0.08), Palette.STICKER_FILL_PINK[0])
	var tones: Array[Color] = [Palette.STICKER_FILL_YELLOW[0], _hot, Palette.STICKER_FILL_PINK[0]]
	for i in 3:
		var mid := Vector2((i - 1.0) * 0.80, 0.20)
		_line(mid + Vector2(0.0, 0.62), mid + Vector2(0.0, 0.30), 0.03, _edge)
		if i == 0:
			_ring(mid, 0.0, 0.36, Palette.PAPER)
			_ring(mid, 0.0, 0.29, tones[i])
		elif i == 1:
			_poly(mid + Vector2(0.0, -0.42), mid + Vector2(0.40, 0.0), mid + Vector2(0.0, 0.42), mid + Vector2(-0.40, 0.0), Palette.PAPER)
			_poly(mid + Vector2(0.0, -0.32), mid + Vector2(0.31, 0.0), mid + Vector2(0.0, 0.32), mid + Vector2(-0.31, 0.0), tones[i])
		else:
			_rect(mid, Vector2(0.64, 0.64), Palette.PAPER)
			_rect(mid, Vector2(0.51, 0.51), tones[i])
		_poly(mid + Vector2(-0.22, -0.86), mid + Vector2(0.24, -0.82), mid + Vector2(0.24, -0.54), mid + Vector2(-0.22, -0.58), Palette.KRAFT)
		_line(mid + Vector2(-0.10, -0.71), mid + Vector2(0.14, -0.69), 0.07, Palette.PENCIL_THREAT)


## An event: a screen as large as a door, and it waits for an answer.
func _screen() -> void:
	_rect(Vector2(0.0, -0.84), Vector2(0.60, 0.30), _steel)
	_plate(Vector2(0.0, 0.10), Vector2(2.24, 1.70), _steel)
	_rect(Vector2(0.0, 0.10), Vector2(1.98, 1.44), _dim * 0.55)
	for n in 6:
		_rect(Vector2(0.0, 0.70 - n * 0.24), Vector2(1.98, 0.05), _dim * 0.75)
	_line(Vector2(-0.70, 0.52), Vector2(-0.22, 0.14), 0.17, _hot)
	_line(Vector2(-0.22, 0.14), Vector2(-0.70, -0.24), 0.17, _hot)
	_rect(Vector2(0.30, -0.26), Vector2(0.74, 0.17), _hot)
	_plate(Vector2(0.0, -_high + 0.07), Vector2(1.70, 0.14), _steel)


## A stash: a box, its flaps open, and what is in it shines.
func _box() -> void:
	for i in 5:
		var out := Vector2.from_angle(PI * (0.18 + 0.16 * i))
		_line(Vector2(0.0, 0.0), out * 1.02, 0.12, _dim, 0.26)
	_ring(Vector2(0.0, 0.02), 0.0, 0.46, _hot, 0.0, PI)
	_poly(Vector2(-0.78, 0.10), Vector2(-1.18, 0.44), Vector2(-0.98, 0.56), Vector2(-0.56, 0.16), Palette.KRAFT)
	_poly(Vector2(0.78, 0.10), Vector2(1.18, 0.44), Vector2(0.98, 0.56), Vector2(0.56, 0.16), Palette.KRAFT)
	_rect(Vector2(0.0, -0.42), Vector2(1.66, 1.08), _dark)
	_rect(Vector2(0.0, -0.43), Vector2(1.58, 1.00), Palette.KRAFT)
	_rect(Vector2(0.0, 0.06), Vector2(1.58, 0.07), _hot)
	_rect(Vector2(0.0, -0.43), Vector2(0.24, 1.00), Palette.PAPER)
	_line(Vector2(-0.56, -0.60), Vector2(-0.32, -0.30), 0.09, _dark)
	_line(Vector2(-0.32, -0.60), Vector2(-0.56, -0.30), 0.09, _dark)
