class_name BFightCine
extends Control
## PCN2: the fight's two cinematics on the fight view (b_fight_view.gd), as one overlay child of the view.
## ENTER (NR13, after the room's camera has landed; the room sticker's bits have flown to the wheel center under BRoomFx):
##   1. the wheel un-dissolves from the center out (shaders/fight_wheel_unfold, `pcn2_unfold`);
##   2. bits run along the rim to the top segment (`pcn2_rim_run`);
##   3. they cascade down, filling every owned segment in our color, the top first (`pcn2_cascade`);
##   4. the notebook rises CLOSED from the bottom (`pcn2_nb_rise`, the kit's ClosedNotebook) and flips open to page 1 (the page
##      flip, taken from a still of the closed book);
##   5. SEND IT slaps down as the rig and the corp panel appear (`pcn2_send_slap`); interaction on.
## WIN (CB27): the TAKEN sticker slaps onto the wheel (`pcn2_taken_slap`), the wheel shakes a little (`pcn2_taken_shake`), a pause
## (`pcn2_win_pause`), then `finished` (the game's reward page rises from the bottom).
## One press skips (MotionSkip): the end state at once. Headless / reduce effects: the caller never starts it (`play` returns false).
## View only. Values in ui_motion.

signal finished

enum Mode { ENTER, WIN }
enum Phase { UNFOLD, RIM, CASCADE, RISE, FLIP, SLAP, TAKEN, SHAKE, PAUSE, DONE }

## The bits' glyphs and the count that run the rim; the bits that fall down each segment.
const GLYPHS: Array[String] = ["0", "1"]
const RIM_BITS := 30
const FALL_BITS := 5
const BIT_PX := 15
## The rim's radius for the bits (px beyond R_OUT) and the share of the cascade the segments start in (the rest is the last fall).
const RIM_GAP := 10.0
const START_SHARE := 0.6
## The wheel un-dissolve: the cells (px) and the radius where its thresholds end (px beyond R_OUT).
const CELL_PX := 9.0
const REACH_PAD := 16.0
## The slap's pop: the share of its time the sticker fades in over.
const FADE_SHARE := 0.4
## The wheel un-dissolve's shader.
const SHADER_PATH := "res://shaders/fight_wheel_unfold.gdshader"

var mode: Mode = Mode.ENTER
var phase: Phase = Phase.UNFOLD
var view: Control = null
var _t: float = 0.0
var _mat: ShaderMaterial = null
var _book: ClosedNotebook = null
var _owned: Array[int] = []
var _ended: bool = false
var _flip_wait: bool = false
var _k: Dictionary = {}


## Starts `m` on the fight `v`. False (nothing added; the caller shows the end state) when motion is not live.
func play(v: Control, m: Mode) -> bool:
	if not Motion.animating() or v == null or not v.is_inside_tree():
		return false
	view = v
	mode = m
	name = "FightCine"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_k = (v.get_script() as Script).get_script_constant_map()
	MotionSkip.register(self)
	v.add_child(self)
	if mode == Mode.ENTER:
		phase = Phase.UNFOLD
		_owned = _owned_order()
		_hold_ours(true)
		_apply_enter()
	else:
		phase = Phase.TAKEN
		_apply_win()
	set_process(true)
	return true


func _centre() -> Vector2:
	return _k["CENTER"]


func _r_out() -> float:
	return float(_k["R_OUT"])


func _r_in() -> float:
	return float(_k["R_IN"])


## The owned segments in the order the cascade fills them: nearest the top (by the slots' angle), ties by index.
func _owned_order() -> Array[int]:
	var out: Array[int] = []
	var segs: Array = view.get("fs").s.segs
	for i in segs.size():
		if (segs[i] as TakeoverSegmentState).is_ours():
			out.append(i)
	var key := func(i: int) -> int:
		var slot: int = int(view.call("slot_of", i))
		return mini(slot, TakeoverState.N - slot)
	out.sort_custom(func(a: int, b: int) -> bool:
		var ka: int = key.call(a)
		var kb: int = key.call(b)
		return ka < kb if ka != kb else a < b)
	return out


func _sec(id: StringName) -> float:
	return maxf(Motion.seconds_live(id), 0.001)


func _durations() -> Dictionary:
	return {Phase.UNFOLD: _sec(&"pcn2_unfold"), Phase.RIM: _sec(&"pcn2_rim_run"), Phase.CASCADE: _sec(&"pcn2_cascade"),
		Phase.RISE: _sec(&"pcn2_nb_rise"), Phase.SLAP: _sec(&"pcn2_send_slap"), Phase.TAKEN: _sec(&"pcn2_taken_slap"),
		Phase.SHAKE: _sec(&"pcn2_taken_shake"), Phase.PAUSE: _sec(&"pcn2_win_pause")}


func _process(delta: float) -> void:
	if _ended or _flip_wait:
		return
	_t += delta * maxf(Motion.speed, Motion.SPEED_MIN)
	var d: Dictionary = _durations()
	var cur: float = float(d.get(phase, 0.0))
	if _t >= cur:
		_t -= cur
		_next()
		return
	if mode == Mode.ENTER:
		_apply_enter()
	else:
		_apply_win()
	queue_redraw()


func _next() -> void:
	match phase:
		Phase.UNFOLD:
			phase = Phase.RIM
		Phase.RIM:
			phase = Phase.CASCADE
		Phase.CASCADE:
			phase = Phase.RISE
			_start_book()
		Phase.RISE:
			_flip()
			return
		Phase.FLIP:
			phase = Phase.SLAP
		Phase.SLAP:
			_end()
			return
		Phase.TAKEN:
			phase = Phase.SHAKE
		Phase.SHAKE:
			phase = Phase.PAUSE
		Phase.PAUSE:
			_end()
			return
	if mode == Mode.ENTER:
		_apply_enter()
	else:
		_apply_win()
	queue_redraw()


## The parts of the fight view the entry moves (resolved each call: a rebuild replaces them).
func _parts() -> Dictionary:
	return {"wheel": view.get("_wheel"), "stickers": view.get("_stickers"), "pencil": view.get("_pencil"), "page": view.get("_page"),
		"commit": view.get("_commit"), "rig": view.get_node_or_null("Rig"), "corp": view.get_node_or_null("Corp"),
		"fx": view.get("_fx")}


func _hold_ours(on: bool) -> void:
	var h: Dictionary = {}
	if on:
		for i in _owned:
			h[i] = true
	view.call("set_enter_hold", h)


func _share(id: StringName) -> float:
	return clampf(_t / _sec(id), 0.0, 1.0)


func _set_vis(n: Variant, on: bool) -> void:
	if n != null and is_instance_valid(n):
		(n as CanvasItem).visible = on


## The entry's state at the current phase and time.
func _apply_enter() -> void:
	var p: Dictionary = _parts()
	var wheel: Control = p["wheel"]
	if wheel != null and is_instance_valid(wheel):
		var shown: float = 0.0
		match phase:
			Phase.UNFOLD:
				shown = _share(&"pcn2_unfold")
			_:
				shown = 1.0
		if shown >= 1.0:
			wheel.material = null
		else:
			if _mat == null:
				_mat = ShaderMaterial.new()
				_mat.shader = load(SHADER_PATH) as Shader
				_mat.set_shader_parameter("centre", _centre())
				_mat.set_shader_parameter("reach", _r_out() + REACH_PAD)
				_mat.set_shader_parameter("cell_px", CELL_PX)
			_mat.set_shader_parameter("shown", shown)
			wheel.material = _mat
	var wheel_up: bool = phase != Phase.UNFOLD
	_set_vis(p["stickers"], wheel_up and phase >= Phase.RISE)
	_set_vis(p["pencil"], wheel_up and phase >= Phase.RISE)
	_set_vis(p["page"], phase >= Phase.FLIP)
	_set_vis(p["rig"], phase >= Phase.SLAP)
	_set_vis(p["corp"], phase >= Phase.SLAP)
	var commit: Control = p["commit"]
	if commit != null and is_instance_valid(commit):
		commit.visible = phase >= Phase.SLAP
		if phase == Phase.SLAP:
			var a: float = Motion.amplitude(&"pcn2_send_slap")
			var s: float = _share(&"pcn2_send_slap")
			var e: float = CityZoomMotion.eased(s, Tween.TRANS_BACK, Tween.EASE_OUT)
			commit.pivot_offset = commit.size * 0.5
			commit.scale = Vector2.ONE * lerpf(maxf(a, 1.0), 1.0, e)
			commit.modulate.a = clampf(s / FADE_SHARE, 0.0, 1.0)
		else:
			commit.scale = Vector2.ONE
			commit.modulate.a = 1.0
	# the cascade: a segment fills (is ours) once its fall has landed
	if phase >= Phase.CASCADE:
		var h: Dictionary = {}
		var span: float = 1.0 if phase > Phase.CASCADE else _share(&"pcn2_cascade")
		for r in _owned.size():
			if span < 1.0 and _seg_land(r) > span:
				h[_owned[r]] = true
		view.call("set_enter_hold", h)
	if _book != null and is_instance_valid(_book):
		var rise: float = 1.0 if phase > Phase.RISE else _share(&"pcn2_nb_rise")
		var rest: float = _book_rest().position.y
		_book.position.y = lerpf(float((view as Control).size.y), rest, CityZoomMotion.eased(rise, Tween.TRANS_CUBIC, Tween.EASE_OUT))


## The share of the cascade at which owned segment number `r` (in fill order) has landed.
func _seg_land(r: int) -> float:
	var n: int = maxi(_owned.size() - 1, 1)
	return START_SHARE * float(r) / float(n) + (1.0 - START_SHARE)


func _book_rest() -> Rect2:
	return view.call("_flip_rect")


func _start_book() -> void:
	if _book != null:
		return
	var r: Rect2 = _book_rest()
	_book = ClosedNotebook.new(tr("SLAP STACK"))
	_book.fit(r.size, 1.0)
	_book.rotation_degrees = 0.0
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.position = Vector2(r.position.x, view.size.y)
	add_child(_book)


## The closed book has risen: a still of it is taken, the book goes and the page flips open over page 1.
func _flip() -> void:
	_flip_wait = true
	phase = Phase.FLIP
	_apply_enter()
	_t = 0.0
	await RenderingServer.frame_post_draw
	if _ended or not is_instance_valid(view):
		return
	var still: Image = _still(_book_rest())
	if _book != null:
		_book.queue_free()
		_book = null
	_set_vis(_parts()["page"], true)
	view.call("_start_flip", still)
	var f: Variant = view.get("_flip")
	_flip_wait = false
	if f != null and is_instance_valid(f):
		_flip_wait = true
		(f as PageFlip).finished.connect(_flip_done, CONNECT_ONE_SHOT)
	else:
		phase = Phase.SLAP
		_t = 0.0


func _flip_done() -> void:
	_flip_wait = false
	if _ended:
		return
	phase = Phase.SLAP
	_t = 0.0
	_apply_enter()
	queue_redraw()


## The viewport's pixels over `r` (view px), or null.
func _still(r: Rect2) -> Image:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var k: Vector2 = Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	var xf: Transform2D = view.get_global_transform_with_canvas()
	var a: Vector2 = (xf * r.position) * k
	var b: Vector2 = (xf * r.end) * k
	var region: Rect2i = Rect2i(Vector2i(a), Vector2i(b - a)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if region.size.x < 2 or region.size.y < 2:
		return null
	var still: Image = img.get_region(region)
	still.convert(Image.FORMAT_RGB8)
	return still


## The win's state at the current phase and time.
func _apply_win() -> void:
	var p: Dictionary = _parts()
	var slap: float = 1.0
	if phase == Phase.TAKEN:
		slap = _share(&"pcn2_taken_slap")
	view.call("set_win_slap", slap)
	var shake: Vector2 = Vector2.ZERO
	if phase == Phase.SHAKE:
		var s: float = _share(&"pcn2_taken_shake")
		var amp: float = Motion.amplitude(&"pcn2_taken_shake")
		shake = Vector2(sin(s * TAU * 5.0), cos(s * TAU * 4.0)) * amp * (1.0 - s)
	for key in ["wheel", "stickers", "pencil", "fx"]:
		var n: Variant = p[key]
		if n != null and is_instance_valid(n):
			(n as Control).position = shake


func _end() -> void:
	if _ended:
		return
	_ended = true
	_land()
	finished.emit()
	if is_inside_tree():
		queue_free()


## The end state: everything shown, nothing held, no offsets.
func _land() -> void:
	if view == null or not is_instance_valid(view):
		return
	var p: Dictionary = _parts()
	if mode == Mode.ENTER:
		view.call("set_enter_hold", {})
		var wheel: Control = p["wheel"]
		if wheel != null and is_instance_valid(wheel):
			wheel.material = null
		for key in ["stickers", "pencil", "page", "rig", "corp", "commit"]:
			_set_vis(p[key], true)
		var commit: Control = p["commit"]
		if commit != null and is_instance_valid(commit):
			commit.scale = Vector2.ONE
			commit.modulate.a = 1.0
		if _book != null and is_instance_valid(_book):
			_book.queue_free()
			_book = null
		var f: Variant = view.get("_flip")
		if f != null and is_instance_valid(f):
			(f as PageFlip).complete_motion()
	else:
		view.call("set_win_slap", 1.0)
		for key in ["wheel", "stickers", "pencil", "fx"]:
			var n: Variant = p[key]
			if n != null and is_instance_valid(n):
				(n as Control).position = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return not _ended


## MotionSkip: the end state at once.
func complete_motion() -> void:
	_end()


# ---------------------------------------------------------------- the bits

func _draw() -> void:
	if _ended or mode != Mode.ENTER:
		return
	var font: Font = Palette.mono()
	if phase == Phase.RIM:
		_draw_rim(font, _share(&"pcn2_rim_run"))
	elif phase == Phase.CASCADE:
		_draw_rim(font, 1.0)
		_draw_fall(font, _share(&"pcn2_cascade"))


## The bits on the rim run to the top segment, each from its own angle by the short way round (staggered).
func _draw_rim(font: Font, k: float) -> void:
	var c: Vector2 = _centre()
	var r: float = _r_out() + RIM_GAP
	for i in RIM_BITS:
		var a0: float = TAU * float(i) / float(RIM_BITS)
		var from: float = wrapf(a0 - PI * 0.5 + PI, -PI, PI)  # the angle from the top
		var lag: float = BRoomFx.hash01(i, 21) * 0.4
		var u: float = CityZoomMotion.eased((k - lag) / (1.0 - lag), Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		var a: float = -PI * 0.5 + from * (1.0 - u)
		var col: Color = Palette.TERMINAL_TEXT
		col.a = 1.0 if k < 1.0 else 0.0
		draw_string(font, c + Vector2.from_angle(a) * r - Vector2(BIT_PX * 0.3, -BIT_PX * 0.35), GLYPHS[i % GLYPHS.size()],
			HORIZONTAL_ALIGNMENT_LEFT, -1, BIT_PX, col)


## The bits fall down each owned segment from the rim to the hub as its turn comes (segments in fill order).
func _draw_fall(font: Font, k: float) -> void:
	var fall: float = 1.0 - START_SHARE
	for r in _owned.size():
		var land: float = _seg_land(r)
		var u: float = (k - (land - fall)) / fall
		if u <= 0.0 or u >= 1.0:
			continue
		var e: float = CityZoomMotion.eased(u, Tween.TRANS_QUAD, Tween.EASE_IN)
		for b in FALL_BITS:
			var along: float = clampf(e * (1.0 + 0.3 * BRoomFx.hash01(b, 30)) - 0.3 * BRoomFx.hash01(b, 31), 0.0, 1.0)
			var rr: float = lerpf(_r_out() + RIM_GAP, _r_in(), along)
			var side: float = (BRoomFx.hash01(b, 32) - 0.5) * 18.0
			var at: Vector2 = view.call("seg_point", _owned[r], rr) + Vector2(side, 0.0).rotated(deg_to_rad(float(b)))
			draw_string(font, at - Vector2(BIT_PX * 0.3, -BIT_PX * 0.35), GLYPHS[(b + r) % GLYPHS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1,
				BIT_PX, Palette.TERMINAL_TEXT)
