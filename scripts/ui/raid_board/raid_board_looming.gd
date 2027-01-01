class_name RaidBoardLooming
extends TextureRect
## One of theirs, large over the map: it rises out of its own sign, is struck: its visor goes out, its knees give, it hits the
## ground, and only there it breaks into 0s and 1s. It stands where it hides nothing on the map. The map and its camera stay as they are. Whoever has it (RaidBoardAsh) has the clock. View only.

## The picture is so many heights of a trooper wide and high; its feet stand so far up in it (shares), its chest there.
const ROOM := Vector2(3.4, 2.5)
const FEET := 0.2
const CHEST := 0.5
## How steeply (degrees) it is looked at, and turned from us (city).
const PITCH := 24.0
const TURNED := 0.42
const DISTANCE := 400.0
## The room it takes up (own heights round its feet: to each side, over them, under them), and as it lies, on the side it falls to (`FALLEN`: how far).
const STANDS := Vector3(0.62, 1.35, 0.24)
const FALLEN := 1.35
## Places are tried so far apart (px at 1080p), and sizes from the largest one down.
const TRIED := 30.0
## So many streaks of dust as it hits the ground.
const THUDS := 14
const SIZES: Array[float] = [1.0, 0.85, 0.72, 0.6, 0.5]
## Struck, as its knees give, and on the ground, by kind; the last turn is to its left, for who falls to its right it is the other way.
const JOLTS := {"turn": Vector3(-0.4, 0.15, 0.0), "head": Vector3(-0.5, 0.0, 0.0), "gun": Vector3(-0.7, 0.4, 0.0), "hip": Vector3(0.0, -0.04, -0.08), "free": 1.0, "hand": Vector3(0.6, 1.1, 0.1)}
const KNEES := {"turn": Vector3(0.35, 0.0, 0.0), "head": Vector3(0.6, 0.0, 0.1), "gun": Vector3(0.7, 0.0, 0.0), "hip": Vector3(0.0, -0.4, 0.06), "free": 1.0, "hand": Vector3(0.4, 0.5, 0.1)}
const LIES := {"turn": Vector3(0.1, 0.3, 0.0), "head": Vector3(0.1, 0.2, 0.3), "gun": Vector3(0.2, 0.2, 0.0), "hip": Vector3(0.0, -0.12, 0.0), "free": 1.0, "hand": Vector3(0.5, 1.15, 0.2), "whole": Vector3(0.0, 0.0, 1.5)}
const SAGS := {"TROOPER": [KNEES, LIES], "BIKE": [{"whole": Vector3(0.0, 0.0, 0.25)}, {"whole": Vector3(0.0, 0.0, 1.3)}], "TRUCK": [{"whole": Vector3(0.1, 0.0, 0.05)}, {"whole": Vector3(0.16, 0.0, 0.14)}]}
const SINKS: Array[Dictionary] = [{"hip": Vector3(0.0, -0.14, 0.0), "turn": Vector3(0.2, 0.0, 0.1)}, {"hip": Vector3(0.0, -0.36, 0.0), "turn": Vector3(0.1, 0.0, 0.2)}]

var _look: RaidBoardLookData
var _figures: RaidBoardFigures
var _bits: RaidBoardBits
var _eye := Camera3D.new()
var _room := SubViewport.new()
var _unit: Dictionary = {}
var _tall := 0.0  # of the picture (px)
var _foot := Vector2.ZERO  # of its picture (px)
var _falls := 1.0  # the side it falls to: 1 right, -1 left
var _broken := false
var _floor := Control.new()  # what it throws on the ground, under it
var _lies := 0.0  # 0 it stands to 1 it lies
var _since := INF  # seconds since it hit the ground, less than 0: it has not


## Where (px) the feet of a figure stand that comes out of the sign at `sign_at`, so that it hides none of `keep` (px) and stays within `within`, standing and as it
## lies: {foot, tall: of its picture, side: it falls to}. The largest there is room for, of at most `tall`, the nearest to its sign.
static func place(sign_at: Vector2, tall: float, within: Rect2, keep: Array[Rect2], step: float) -> Dictionary:
	var least := {}
	var hides := INF
	for share in SIZES:
		var near := INF
		var best := {}
		for iy in floori(within.size.y / step) + 1:
			for ix in floori(within.size.x / step) + 1:
				var foot := within.position + Vector2(ix, iy) * step
				for side: float in [1.0, -1.0]:
					var box := room_of(foot, tall * share, side)
					if not within.encloses(box):
						continue
					var over := 0.0
					for q in keep:
						over += q.intersection(box).get_area()
					if over < hides:
						hides = over
						least = {"foot": foot, "tall": tall * share, "side": side}
					if over <= 0.0 and foot.distance_to(sign_at) < near:
						near = foot.distance_to(sign_at)
						best = {"foot": foot, "tall": tall * share, "side": side}
		if not best.is_empty():
			return best
	return least


## What it takes up of the picture (px), from the moment it stands until it lies.
static func room_of(foot: Vector2, tall: float, side: float) -> Rect2:
	var high := tall / ROOM.y
	var out := Rect2(foot - Vector2(STANDS.x, STANDS.y) * high, Vector2(STANDS.x * 2.0, STANDS.y + STANDS.z) * high)
	return out.expand(foot + Vector2(side * FALLEN * high, 0.0))


## Unit `u` comes out of the sign at `sign_at` (px) and stands at `there` (as `place` gives it).
func _init(look: RaidBoardLookData, u: Dictionary, sign_at: Vector2, there: Dictionary) -> void:
	var tall: float = there["tall"]
	_falls = there["side"]
	_look = look.duplicate()  # its own: from so near the digits it breaks into are smaller
	_look.model_bit_high = look.model_bit_high * look.number(&"KILL_DIGIT_HIGH")
	_unit = u.duplicate()
	_unit["out"] = false
	_tall = tall
	name = "Looming"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2(tall * ROOM.x / ROOM.y, tall)
	_foot = there["foot"]
	position = _foot - Vector2(size.x * 0.5, size.y * (1.0 - FEET))
	pivot_offset = sign_at - position
	_room.size = Vector2i(size)
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.msaa_3d = Viewport.MSAA_4X
	add_child(_room)
	_floor.show_behind_parent = true
	_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_HEIGHT
	_eye.size = ROOM.y * look.body_high * look.metre
	_eye.far = DISTANCE * 3.0
	_room.add_child(_eye)
	_eye.rotation.x = -deg_to_rad(PITCH)
	_eye.position = _eye.basis.z * DISTANCE + _eye.basis.y * (0.5 - FEET) * _eye.size
	_figures = RaidBoardFigures.new(_look)
	_bits = RaidBoardBits.new(_look)
	_figures.bits = _bits
	_figures.facing = _eye.basis
	_figures.low = 1.0
	_room.add_child(_bits)
	_room.add_child(_figures)
	texture = _room.get_texture()


## Where on the board (px) its chest is.
func chest() -> Vector2:
	return position + Vector2(size.x * 0.5, size.y * CHEST)


## Its two feet (px), for what ties it to its sign.
func feet() -> PackedVector2Array:
	var high := _tall / ROOM.y
	return PackedVector2Array([_foot + Vector2(-0.35, 0.0) * high, _foot + Vector2(0.35, 0.0) * high])


## It is `rise` (0 to 1, a little over as it springs) of the way out of its sign; `struck` seconds after the blow (less than 0: before it): its visor is out at once, its knees
## give, and after `falls` seconds it lies; after `breaks` it is in pieces for `lasts`.
func play(rise: float, struck: float, falls: float, breaks: float, lasts: float, delta: float) -> void:
	scale = Vector2.ONE * maxf(0.01, rise)
	_lies = pow(clampf((struck - falls * 0.6) / (falls * 0.4), 0.0, 1.0), 2.0)
	_since = struck - falls
	_floor.queue_redraw()
	if _broken:
		_figures.place({}, 1.0, delta)
		modulate.a = 1.0 - smoothstep(0.75, 1.0, (struck - breaks) / lasts)
		return
	var hit := struck >= 0.0
	var tint := _look.enemy.darkened(_look.number(&"KILL_SHADE")) if hit else _look.enemy
	var q := {"unit": _unit, "at": Vector2.ZERO, "tint": tint, "look": Vector2.DOWN.rotated(TURNED), "aims": true, "white": hit and struck < _look.hit_hold}
	if hit:
		_unit["dark"] = true
		q["blind"] = 1.0
		q["lit"] = 1.0  # it is not dark round it: only its own lights are out
		q["pose"] = _struck(struck, falls)
	elif rise > 0.5:
		q["does"] = "DAZZLED"  # it sees it come
		q["since"] = maxf(0.0, _look.number(&"ASH_FLY") + struck)
		q["from"] = Vector2.DOWN * _look.body_high
	_figures.place({int(_unit["id"]): q}, 1.0, delta)
	if struck >= breaks:
		_broken = true
		_figures.break_up(int(_unit["id"]), _unit["kind"], _look.enemy, 1.0, {"bits": int(_look.number(&"KILL_DIGITS")), "takes": lasts * 0.45, "lasts": lasts, "way": [Vector3(0.0, 1.4, 0.0), Vector3.ZERO], "to": Vector2.ZERO})


## Its shadow on the ground, that runs out under it as it falls and is darkest where it lies, and the dust that shoots out flat on both sides as it hits.
func _draw_floor() -> void:
	var high := _tall / ROOM.y
	var foot := _foot - position
	var ends := [foot + Vector2(-_falls * 0.42, 0.03) * high, foot + Vector2(_falls * lerpf(0.42, FALLEN, _lies), 0.03) * high]
	var thin := high * lerpf(0.07, 0.13, _lies)
	var ring := PackedVector2Array()
	for p: Vector2 in [Vector2(0.0, 0.1), Vector2(0.12, -0.9), Vector2(0.88, -1.0), Vector2(1.0, -0.1), Vector2(0.9, 0.9), Vector2(0.1, 1.0)]:
		ring.append((ends[0] as Vector2).lerp(ends[1], p.x) + Vector2(0.0, p.y * thin))
	_floor.draw_colored_polygon(ring, Color(Palette.VINYL_INK, lerpf(0.35, 0.75, _lies) * (0.0 if _broken else 1.0)))
	var t := _since / _look.number(&"KILL_THUD")
	if t < 0.0 or t >= 1.0:
		return
	var out := 1.0 - pow(1.0 - t, 3.0)
	for i in THUDS:
		var side := 1.0 if i % 2 == 0 else -1.0
		var end := 1 if (side > 0.0) == (_falls > 0.0) else 0
		var from := (ends[end] as Vector2).lerp(ends[1 - end], 0.12)
		var way := Vector2(side, -0.32 * RaidBoardEffects.luck(i + 5))
		var far := high * (0.08 + 0.45 * RaidBoardEffects.luck(i * 3 + 1)) * out
		_floor.draw_line(from + way * far, from + way * (far + high * 0.24 * (1.0 - t)), Color(Palette.STICKER_DIE_CUT, 1.0 - t), high * 0.034 * (1.0 - t * 0.6), true)


## Its pose `t` seconds after the blow, when it lies after `falls`: back from it, down on its knees, over.
func _struck(t: float, falls: float) -> Dictionary:
	var sags: Array = SAGS.get(_unit["kind"], SINKS)
	var jolt := JOLTS if _unit["kind"] == "TROOPER" else {}
	var out := {}
	if t < falls * 0.22:
		out = RaidBoardActs.blend({}, jolt, 1.0 - pow(1.0 - t / (falls * 0.22), 3.0))
	elif t < falls * 0.6:
		out = RaidBoardActs.blend(jolt, sags[0], pow((t - falls * 0.22) / (falls * 0.38), 2.0))
	else:
		out = RaidBoardActs.blend(sags[0], sags[1], minf(1.0, pow((t - falls * 0.6) / (falls * 0.4), 2.0)))
	if out.has("whole"):
		out["whole"] = (out["whole"] as Vector3) * Vector3(1.0, 1.0, -_falls)
	return out
