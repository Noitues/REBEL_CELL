class_name RaidBoardLooming
extends TextureRect
## One of theirs, large over the map: it rises out of its own sign, is struck, its light goes out and it breaks into 0s and 1s. The map and its
## camera stay as they are. Whoever has it (RaidBoardAsh) has the clock. View only.

## The picture is so many heights of a trooper wide and high; its feet stand so far up in it (shares), its chest there.
const ROOM := Vector2(3.4, 2.5)
const FEET := 0.2
const CHEST := 0.5
## How steeply (degrees) it is looked at, and turned from us (city).
const PITCH := 24.0
const TURNED := 0.42
const DISTANCE := 400.0

var _look: RaidBoardLookData
var _figures: RaidBoardFigures
var _bits: RaidBoardBits
var _eye := Camera3D.new()
var _room := SubViewport.new()
var _unit: Dictionary = {}
var _tall := 0.0  # of the picture (px)
var _foot := Vector2.ZERO
var _broken := false


## Unit `u` stands on `foot` (px), so large that the picture round it is `tall` px high; the whole of it stays within `within`.
func _init(look: RaidBoardLookData, u: Dictionary, foot: Vector2, tall: float, within: Rect2) -> void:
	_look = look.duplicate()  # its own: from so near the digits it breaks into are smaller
	_look.model_bit_high = look.model_bit_high * look.number(&"KILL_DIGIT_HIGH")
	_unit = u.duplicate()
	_unit["out"] = false
	_tall = tall
	name = "Looming"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2(tall * ROOM.x / ROOM.y, tall)
	_foot = foot
	position = (foot - Vector2(size.x * 0.5, size.y * (1.0 - FEET))).clamp(within.position, within.end - size)
	pivot_offset = foot - position
	_room.size = Vector2i(size)
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.msaa_3d = Viewport.MSAA_4X
	add_child(_room)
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


## It is `rise` (0 to 1, a little over as it springs) of the way out of its sign; `struck` seconds after the blow (less than 0: before it), from then on
## without light for `dark` seconds; then it is in pieces for `lasts`.
func play(rise: float, struck: float, dark: float, lasts: float, delta: float) -> void:
	scale = Vector2.ONE * maxf(0.01, rise)
	if _broken:
		_figures.place({}, 1.0, delta)
		modulate.a = 1.0 - smoothstep(0.75, 1.0, (struck - dark) / lasts)
		return
	var hit := struck >= 0.0
	var tint := _look.enemy.darkened(_look.number(&"KILL_SHADE")) if hit else _look.enemy
	var q := {"unit": _unit, "at": Vector2.ZERO, "tint": tint, "look": Vector2.DOWN.rotated(TURNED), "aims": true, "white": hit and struck < _look.hit_hold}
	if hit:
		_unit["dark"] = struck >= _look.hit_hold
		q["does"] = "THROWN"
		q["since"] = struck
		q["from"] = Vector2.DOWN * _look.body_high
	elif rise > 0.5:
		q["does"] = "DAZZLED"  # it sees it come
		q["since"] = maxf(0.0, _look.number(&"ASH_FLY") + struck)
		q["from"] = Vector2.DOWN * _look.body_high
	_figures.place({int(_unit["id"]): q}, 1.0, delta)
	if struck >= dark:
		_broken = true
		_figures.break_up(int(_unit["id"]), _unit["kind"], _look.enemy, 1.0, {"bits": int(_look.number(&"KILL_DIGITS")), "takes": lasts * 0.45, "lasts": lasts, "way": [Vector3(0.0, 1.4, 0.0), Vector3.ZERO], "to": Vector2.ZERO})
