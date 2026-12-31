class_name RaidBoardArcs
extends Node3D
## Current in the open air, seen from close: thin white threads with a faint blue seam that fork and run out, and the hard shadow that their light
## throws on the road. Whoever draws them says every frame where they are; no clock in here.

const HALVES := 4
const FORKS := 3
const SEAM := 3.2
const SEAM_SEEN := 0.34
const SHADE := 0.62

var _threads := RaidBoardTrails.new()
var _shadow := RaidBoardTrails.new()


func _init() -> void:
	name = "Arcs"
	_threads.over = true
	_shadow.on_street = true
	add_child(_shadow)
	add_child(_threads)


func clear() -> void:
	_threads.clear()
	_shadow.clear()


## Thread `key` from `from` to `to` (world), `wide` at its root (world units), bent by up to `bends` of its length, otherwise for every `shape`, with
## `forks` side threads. `seen` 0: it is gone.
func thread(key: String, from: Vector3, to: Vector3, wide: float, bends: float, shape: int, tone: Color, eye: Vector3, seen: bool, forks: int = FORKS) -> void:
	var pts := torn(from, to, bends, shape) if seen else PackedVector3Array()
	_lit(key, pts, wide, tone, eye)
	for i in forks:
		var fork := PackedVector3Array()
		if seen:
			var at := pts[2 + int(RaidBoardEffects.luck(shape * 7 + i * 13) * (pts.size() - 4))]
			var way := (to - from).rotated(eye.normalized(), (0.5 + 0.6 * RaidBoardEffects.luck(shape + i * 5)) * (1.0 if i % 2 == 0 else -1.0))
			fork = torn(at, at + way * (0.18 + 0.2 * RaidBoardEffects.luck(shape * 3 + i)), bends, shape + i * 17, HALVES - 1)
		_lit("%s fork %d" % [key, i], fork, wide * 0.5, tone, eye)


## Current that runs along `line` (world, its head first), fraying to both sides by up to `frays` (world units). Fewer than two points: it is gone.
func along(key: String, line: PackedVector3Array, wide: float, frays: float, shape: int, tone: Color, eye: Vector3) -> void:
	var pts := PackedVector3Array()
	for i in line.size():
		var on := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		pts.append(line[i] + on.cross(Vector3.UP).normalized() * (RaidBoardEffects.luck(shape * 31 + i * 7) - 0.5) * 2.0 * frays)
	_lit(key, pts, wide, tone, eye)


func _lit(key: String, pts: PackedVector3Array, wide: float, tone: Color, eye: Vector3) -> void:
	_threads.draw(key + " seam", pts, wide * SEAM, Color(tone, SEAM_SEEN), eye)
	_threads.draw(key, pts, wide, Palette.STICKER_DIE_CUT, eye, 1)


## A line from `from` to `to` that is torn aside at its middle, and so on in each half, `halves` times.
static func torn(from: Vector3, to: Vector3, bends: float, shape: int, halves: int = HALVES) -> PackedVector3Array:
	var out := PackedVector3Array([from, to])
	var far := from.distance_to(to) * bends
	for h in halves:
		var next := PackedVector3Array([out[0]])
		for i in out.size() - 1:
			var side := (out[i + 1] - out[i]).cross(Vector3(0.3, 1.0, 0.2)).normalized()
			var up := (out[i + 1] - out[i]).cross(side).normalized()
			var a := RaidBoardEffects.luck(shape * 31 + h * 101 + i * 7) - 0.5
			var b := RaidBoardEffects.luck(shape * 57 + h * 83 + i * 11) - 0.5
			next.append((out[i] + out[i + 1]) * 0.5 + (side * a + up * b) * 2.0 * far)
			next.append(out[i + 1])
		out = next
		far *= 0.5
	return out


## The shadow on the road, `ground` high, of a limb through `joints` (world), `wide`, by a light at `lamp`; `strong` 0 to 1.
func shadow(key: String, lamp: Vector3, joints: PackedVector3Array, wide: float, ground: float, strong: float) -> void:
	var pts := PackedVector3Array()
	if strong > 0.02:
		for p in joints:
			pts.append(cast(lamp, p, ground))
	_shadow.draw(key, pts, wide, Color(Palette.VINYL_INK, SHADE * strong), Vector3.UP)


## Where the shadow of `p` by a light at `lamp` lies on ground so high; no further than six times its height.
static func cast(lamp: Vector3, p: Vector3, ground: float) -> Vector3:
	var over := maxf(lamp.y - p.y, (lamp.y - ground) * 0.2)
	var share := clampf((lamp.y - ground) / over, 1.0, 4.0)
	var on := lamp + (p - lamp) * share
	return Vector3(on.x, ground, on.z)
