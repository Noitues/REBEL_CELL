class_name FxFamPlayer
extends Control
## FX2-B (ART-FX2): plays one family plan over its parent, as FxPlayer does for FxKit events (full rect, takes no
## mouse, frees itself at the end): it draws the family's primitives for real time `t` (`frame`), shakes ctx.shake by
## the plan's shake, and may press a real control (ctx.press: `pose` gives its offset and scale) and puts it back.
## MotionSkip: one press shows the end at once (`complete_motion`); `own_input` takes presses itself, otherwise it
## completes with whichever helper takes the press.

signal finished

## The plan playing and its context.
var plan: Dictionary = {}
var ctx: Dictionary = {}
## Real seconds into the plan.
var t: float = 0.0
var own_input: bool = false
## Callable(plan, t, ctx) -> Array of FxFamPrims primitives.
var frame: Callable
## Callable(plan, t, ctx) -> {"offset": Vector2, "scale": Vector2} for ctx.press (empty Callable: none).
var pose: Callable
var _shakes: Array[CanvasItem] = []
var _rests: Array[Vector2] = []
var _press: Control = null
var _press_rest: Array = []
var _done: bool = false


## Starts `p` with `c`, drawn by `frame_fn` (and `pose_fn` for ctx.press).
func start(p: Dictionary, c: Dictionary, frame_fn: Callable, pose_fn: Callable = Callable()) -> void:
	plan = p
	ctx = c
	frame = frame_fn
	pose = pose_fn
	t = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = FxKit.config().layer_z
	var sh: Variant = c.get("shake")
	for n in (sh if sh is Array else [sh]):
		if n is CanvasItem and is_instance_valid(n):
			_shakes.append(n)
			_rests.append(n.get("position"))
	var pr: Variant = c.get("press")
	if pr is Control and is_instance_valid(pr):
		_press = pr
		_press_rest = [_press.position, _press.scale, _press.pivot_offset]
		_press.pivot_offset = _press.size * 0.5
	if own_input:
		MotionSkip.register(self)
	else:
		MotionSkip.register_passive(self)
	set_process(true)
	_apply()


## Seconds the plan lasts (real), its overlap tail included.
func total() -> float:
	return float(plan.get("end", plan.get("total", 0.0)))


## Moves the plan to real time `at` (a lab's fixed clock, a test).
func seek(at: float) -> void:
	t = clampf(at, 0.0, total())
	_apply()


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	if t >= total():
		complete_motion()
		return
	_apply()


func _apply() -> void:
	var off: Vector2 = FxKit.shake_at(plan, t)
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n] + off)
	if _press != null and is_instance_valid(_press) and pose.is_valid():
		var ps: Dictionary = pose.call(plan, t, ctx)
		_press.position = Vector2(_press_rest[0]) + Vector2(ps.get("offset", Vector2.ZERO))
		_press.scale = Vector2(_press_rest[1]) * Vector2(ps.get("scale", Vector2.ONE))
	queue_redraw()


func _home() -> void:
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n])
	if _press != null and is_instance_valid(_press):
		_press.position = _press_rest[0]
		_press.scale = _press_rest[1]
		_press.pivot_offset = _press_rest[2]


func _exit_tree() -> void:
	if not _done:
		_home()


func _input(event: InputEvent) -> void:
	if own_input and motion_running():
		MotionSkip.handle(event, self)


func _draw() -> void:
	if _done or not frame.is_valid():
		return
	FxFamPrims.render(self, frame.call(plan, t, ctx))


## MotionSkip: true while the plan plays.
func motion_running() -> bool:
	return not _done and t < total()


## MotionSkip: the end at once: shaken and pressed nodes home, nothing left drawn, `finished`, freed.
func complete_motion() -> void:
	if _done:
		return
	_done = true
	t = total()
	_home()
	set_process(false)
	queue_redraw()
	finished.emit()
	queue_free()
