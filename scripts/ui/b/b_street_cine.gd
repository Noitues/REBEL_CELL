class_name BStreetCine
extends Control
## PCN1 (designer playtest 2026-11-24, CY5 beats 8-12 and NR14 beats 1-3): the swap between the landed 3D street and the
## netrun plate (the N3D stage's picture), as an overlay of the street view. View only (Signal Up: `done`).
## ARRIVE (after the jack-in's dive lands): the 3D street holds on its facades alone (`pcn1_land_hold`); the facades break into
## binary bits that reveal the plate with its rooms (`pcn1_land_dissolve`, the n3d_bits_dissolve cells, BRoomFx bits off each
## room); the grease pen traces every room and path from the street's start to its end (`pcn1_pen_trace`); the stickers slap on
## the rooms open now (`pcn1_sticker_stagger` apart); then `done` (the view turns interaction on).
## DEPART (a street left, won or lost): the pen wipes and the stickers peel (`pcn1_end_wipe`); every room's wall seals, rising
## with a line of bits (`pcn1_end_seal`); the plate breaks back into the 3D street (`pcn1_end_dissolve`); then `done` (the
## jack-out's zoom plays on the 3D city). One press (MotionSkip) lands the end state; no animation (headless, reduce effects):
## nothing plays, the end state at once.
## PZ2F (PZ2 plan S6-S7, the netrun lot, zr_pz2_on): with `walls` set (CityNetrunLot: set_walls) there is no plate: ARRIVE's
## dissolve beat opens the 3D walls in front of the rooms (their bit cells, start to boss), DEPART's seal closes them (no 2D
## rising walls) and its last beat has nothing left to dissolve; `stage` is then the lot's NetrunN3dMarks (the same pen and
## sticker calls).

## The sequence ended (played or skipped): its kind.
signal done(kind: StringName)

const K_ARRIVE := &"arrive"
const K_DEPART := &"depart"
const SHADER := preload("res://shaders/netrun3d/n3d_bits_dissolve.gdshader")
## The beats' ui_motion entries.
const HOLD := &"pcn1_land_hold"
const DISSOLVE := &"pcn1_land_dissolve"
const TRACE := &"pcn1_pen_trace"
const STAGGER := &"pcn1_sticker_stagger"
const WIPE := &"pcn1_end_wipe"
const SEAL := &"pcn1_end_seal"
const UNDISSOLVE := &"pcn1_end_dissolve"
## The glyphs a rising wall's bits draw.
const GLYPHS: Array[String] = ["0", "1"]

var kind: StringName = &""
## Seconds into the sequence.
var t: float = 0.0
## Captures: the clock stands still (`seek` drives it).
var hold: bool = false
## True when the last sequence was ended by a press.
var skipped: bool = false
## The plate's picture (the stage's TextureRect), the stage (set_reveal / slap_stickers / peel_stickers), the bits overlay.
var plate: CanvasItem = null
var stage: Object = null
var fx: BRoomFx = null
## PZ2F: the netrun lot whose room walls the beats open and seal (null: the plate path).
var walls: Object = null
## Returns the rooms' rects in this overlay's px (Array[Rect2]).
var rooms_of: Callable = Callable()
var _beats: PackedFloat32Array = PackedFloat32Array()
var _phase: int = -1
var _rects: Array[Rect2] = []
var _mat: ShaderMaterial = null


func _init() -> void:
	name = "StreetCine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(self)


## The beats of `k` in seconds (ARRIVE: hold, dissolve, trace, slap; DEPART: wipe, seal, dissolve); 0 each with no animation.
static func beats(k: StringName) -> PackedFloat32Array:
	if k == K_ARRIVE:
		return PackedFloat32Array([Motion.seconds_live(HOLD), Motion.seconds_live(DISSOLVE), Motion.seconds_live(TRACE),
			Motion.seconds_live(VinylSticker.SLAP)])
	if k == K_DEPART:
		return PackedFloat32Array([Motion.seconds_live(WIPE), Motion.seconds_live(SEAL), Motion.seconds_live(UNDISSOLVE)])
	return PackedFloat32Array()


## True while a sequence plays.
func playing() -> bool:
	return kind != &""


## The playing sequence's length (s).
func length() -> float:
	var s: float = 0.0
	for b in _beats:
		s += b
	return s


## The arrival (see the class comment). With no animation it lands at once (`done` still comes).
func arrive() -> void:
	_start(K_ARRIVE)


## The departure (see the class comment). With no animation it lands at once (`done` still comes).
func depart() -> void:
	_start(K_DEPART)


func _start(k: StringName) -> void:
	if playing():
		complete_motion()
	kind = k
	t = 0.0
	skipped = false
	_phase = -1
	_beats = beats(k)
	_rects = _rooms()
	if not BStreetMotion.animates() or length() <= 0.0:
		_finish()
		return
	_lay()


## Captures: the sequence at `sec` seconds.
func seek(sec: float) -> void:
	if playing():
		t = clampf(sec, 0.0, length())
		_lay()


func _process(delta: float) -> void:
	if not playing() or hold:
		return
	t += delta
	if t >= length():
		_finish()
	else:
		_lay()


func _input(event: InputEvent) -> void:
	if playing() and not hold:
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing()


## MotionSkip: a press lands the end state.
func complete_motion() -> void:
	if playing():
		skipped = true
		_finish()


## Re-asserts the plate's look for the time now (the view laid its stage again mid-sequence).
func relay() -> void:
	if playing():
		_rects = _rooms()
		_lay()


func _rooms() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if rooms_of.is_valid():
		for r: Variant in rooms_of.call():
			out.append(r as Rect2)
	return out


## The phase at time `sec` and its share 0..1.
func _at(sec: float) -> Vector2:
	var t0: float = 0.0
	for i in _beats.size():
		if sec < t0 + _beats[i] or i == _beats.size() - 1:
			return Vector2(i, clampf((sec - t0) / maxf(_beats[i], 0.001), 0.0, 1.0))
		t0 += _beats[i]
	return Vector2(0, 0)


func _lay() -> void:
	var a: Vector2 = _at(t)
	var ph: int = int(a.x)
	var k: float = a.y
	var entered: bool = ph != _phase
	_phase = ph
	if kind == K_ARRIVE:
		match ph:
			0:
				_plate(0.0)
				_walls(0.0)
				_reveal(0.0, 0.0, false)
			1:
				_plate(k)
				_walls(k)
				_reveal(0.0, 0.0, false)
				if entered:
					_bits(false)
			2:
				_plate(1.0)
				_walls(1.0)
				_reveal(k, 0.0, false)
			3:
				_plate(1.0)
				_walls(1.0)
				if entered:
					_reveal(1.0, 0.0, true)
					if stage != null and stage.has_method("slap_stickers"):
						var d: float = float(stage.call("slap_stickers", Motion.seconds_live(STAGGER)))
						_beats[3] = maxf(d, _beats[3])
	else:
		match ph:
			0:
				_plate(1.0)
				_walls(1.0)
				_reveal(1.0, k, true)
				if entered and stage != null and stage.has_method("peel_stickers"):
					stage.call("peel_stickers")
			1:
				_plate(1.0)
				_walls(1.0 - k)
				_reveal(1.0, 1.0, true)
				if entered:
					_bits(true)
			2:
				_plate(1.0 - k)
				_walls(0.0)
	queue_redraw()


func _finish() -> void:
	var k: StringName = kind
	kind = &""
	t = 0.0
	if k == K_ARRIVE:
		_reveal(-1.0, 0.0, true)
		if stage != null and stage.has_method("land_stickers"):
			stage.call("land_stickers")
		_plate(1.0)
		_walls(1.0)
		_drop_mat()
	elif k == K_DEPART:
		_reveal(-1.0, 1.0, true)
		_plate(0.0)
		_walls(0.0)
		_drop_mat()
	queue_redraw()
	done.emit(k)


## The plate's picture shown `share` through the bits dissolve (1: whole, no material; 0: hidden).
func _plate(share: float) -> void:
	if plate == null or not is_instance_valid(plate):
		return
	if share >= 1.0:
		_drop_mat()
		plate.modulate.a = 1.0
		return
	if share <= 0.0:
		_drop_mat()
		plate.modulate.a = 0.0
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		var cell: float = maxf(Motion.amplitude(DISSOLVE), 1.0)
		_mat.set_shader_parameter(&"grid", (size / cell).max(Vector2.ONE).floor() if size.x > 2.0 else Vector2(96.0, 54.0))
		_mat.set_shader_parameter(&"edge_color", Palette.NET_CYAN)
		plate.material = _mat
	plate.modulate.a = 1.0
	_mat.set_shader_parameter(&"shown", share)


## PZ2F: the lot's room walls opened to share `k` (no lot: nothing).
func _walls(k: float) -> void:
	if walls != null and is_instance_valid(walls) and walls.has_method("set_walls"):
		walls.call("set_walls", k)


func _drop_mat() -> void:
	if plate != null and is_instance_valid(plate) and plate.material == _mat and _mat != null:
		plate.material = null
	_mat = null


func _reveal(pen: float, wiped: float, stickers: bool) -> void:
	if stage != null and is_instance_valid(stage) and stage.has_method("set_reveal"):
		stage.call("set_reveal", pen, wiped, stickers)


## BRoomFx bits off (`closing` false) or into (true) every room.
func _bits(closing: bool) -> void:
	if fx == null or not is_instance_valid(fx):
		return
	for r in _rects:
		fx.front(r.get_center(), closing)


## NR14 beat 2: during the seal every room's wall rises from its floor with a line of bits on its top edge; through the plate's
## dissolve the sealed walls go with it.
func _draw() -> void:
	if kind != K_DEPART or _phase < 1 or (walls != null and is_instance_valid(walls)):
		return  # PZ2F: on the lot the 3D walls seal themselves
	var a: Vector2 = _at(t)
	var rise: float = 1.0 if _phase > 1 else CityZoomMotion.eased(a.y, Tween.TRANS_QUAD, Tween.EASE_OUT)
	var alpha: float = 1.0 - a.y if _phase == 2 else 1.0
	var font: Font = get_theme_default_font()
	var fpx: int = UiTheme.font_px(UiTheme.CAPTION)
	for i in _rects.size():
		var r: Rect2 = _rects[i]
		var h: float = r.size.y * rise
		var wall := Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h))
		draw_rect(wall, Color(Palette.NIGHT_BLOCK, alpha))
		if rise >= 1.0:
			continue
		draw_line(wall.position, Vector2(wall.end.x, wall.position.y), Color(Palette.NET_CYAN, alpha), 2.0)
		var n: int = maxi(int(r.size.x / float(fpx)), 1)
		for j in n:
			var x: float = r.position.x + (float(j) + 0.5) * r.size.x / float(n)
			var lift: float = BRoomFx.hash01(i * 97 + j, 21) * float(fpx) * 1.5
			draw_string(font, Vector2(x, wall.position.y - lift), GLYPHS[(i + j + int(t / BinaryBits.FLIP_SECONDS)) % 2], HORIZONTAL_ALIGNMENT_CENTER,
				-1, fpx, Color(Palette.TERMINAL_TEXT, alpha * (1.0 - rise)))
