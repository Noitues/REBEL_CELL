class_name FxPlayer
extends Control
## ART-FX1 (FX1a): plays one FxKit plan over its parent (full rect, takes no mouse): draws its effects on real time,
## moves ctx.shake by the plan's shake and puts it back, and frees itself at the end. MotionSkip: one press shows the
## end at once (`complete_motion`); with `own_input` it takes presses itself (a card play), otherwise it completes
## with whichever helper takes the press (the SEND IT playback: register_passive). Grain: the spray and glow draw on a
## child under the zine grain shader (FxConfigData.grain), which turns their soft inks into speckle; bodies, flashes,
## pen and paper stay clean. It sits at FxConfigData.layer_z over its host's other pieces.
## FX4: the one player of every 2D effect family too. The family-kind play hook (FxKit.play_event's `hooks`): `draw_fn`
## draws the effects whose kind FxDrawKit does not know, `frame_fn` returns FxFamPrims primitives drawn each frame,
## `pose_fn` poses ctx.press (a pressed control, put back at the end). A family that moves real pieces (a panel, a
## book) extends this class and overrides `_setup`, `_pose`, `_rest` and `shake_offset`; `begin` starts it. A shake
## target that holds this player (its host or above) is swapped for the host's `_wheel` layer when it has one:
## moving the node the FX layer lives under blanked the layer for a frame at contact (FX3-A).

signal finished

const GRAIN_SHADER := preload("res://shaders/kit/fx_zine_grain.gdshader")

## The plan playing (FxKit.plan) and its context.
var plan: Dictionary = {}
var ctx: Dictionary = {}
## Real seconds into the plan.
var t: float = 0.0
## True: this player takes the skip press itself.
var own_input: bool = false
## FX4: the event resource playing (null for a bare plan), its tier, and the plan's phase lengths (s): {ant, hit, imp,
## set, total} (FxFamPrims.times_of).
var opt: FxEventData = null
var tier: FxTierData = null
var times: Dictionary = {}
## FX4 family-kind play hook (see the class notes; empty Callables: the kit's own drawing only).
var draw_fn: Callable = Callable()
var frame_fn: Callable = Callable()
var pose_fn: Callable = Callable()
var _press: Control = null
var _press_rest: Array = []
var _shakes: Array[CanvasItem] = []
var _rests: Array[Vector2] = []
var _done: bool = false
var _grain: Control = null


## Starts `p` with `c` from its first frame.
func start(p: Dictionary, c: Dictionary) -> void:
	plan = p
	ctx = c
	t = 0.0
	times = FxFamPrims.times_of(p)
	if opt != null:
		tier = FxKit.config().tier(opt.tier)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cfg: FxConfigData = FxKit.config()
	z_index = cfg.layer_z  # over whatever its host builds after it (a view's rebuild adds its pieces later)
	# the grained inks (FxDrawKit.GRAINED: spray, glow) draw on a child under the zine grain; the rest stay clean
	_grain = Control.new()
	_grain.name = "Grain"
	_grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	if cfg.grain > 0.0:
		var m := ShaderMaterial.new()
		m.shader = GRAIN_SHADER
		m.set_shader_parameter("grain", cfg.grain)
		m.set_shader_parameter("grain_px", cfg.grain_px)
		_grain.material = m
	_grain.draw.connect(_draw_layer.bind(_grain, true))
	add_child(_grain)
	var sh: Variant = c.get("shake")
	for n in (sh if sh is Array else [sh]):
		if n is CanvasItem and is_instance_valid(n):
			var tgt: CanvasItem = _shake_target(n)
			_shakes.append(tgt)
			_rests.append(tgt.get("position"))
	var pr: Variant = c.get("press")
	if pr is Control and is_instance_valid(pr):
		_press = pr
		_press_rest = [_press.position, _press.scale, _press.pivot_offset]
		_press.pivot_offset = _press.size * 0.5
	_setup()
	if own_input:
		MotionSkip.register(self)
	else:
		MotionSkip.register_passive(self)
	set_process(true)
	_apply_shake()
	_redraw()


## FX4: starts event `o` on `host` (a family that extends this player): its plan (FxKit.plan_event with `c`) from the
## first frame. False (and nothing added) when it has no time to play.
func begin(o: FxEventData, c: Dictionary, host: Control) -> bool:
	var p: Dictionary = FxKit.plan_event(o, c)
	if p.is_empty() or host == null:
		return false
	opt = o
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start(p, c)
	return true


## The seed of the play (ctx.seed, 0 when none).
func seed_n() -> int:
	return FxKit.seed_of(ctx)


## The shake (px) at real time `at`: the plan's (a family that shakes its own way overrides it).
func shake_offset(at: float) -> Vector2:
	return FxKit.shake_at(plan, at)


## Family hooks: once before the first frame; each frame (the real pieces' pose); at the end (the real pieces at rest).
func _setup() -> void:
	pass


func _pose() -> void:
	pass


func _rest() -> void:
	pass


## The node a shake request moves: `n`, unless `n` holds this player (then its `_wheel` layer when it has one).
func _shake_target(n: CanvasItem) -> CanvasItem:
	if n is Node and (n as Node).is_ancestor_of(self):
		var w: Variant = n.get("_wheel")
		if w is CanvasItem and is_instance_valid(w) and not (w as Node).is_ancestor_of(self):
			return w
	return n


## Seconds the plan lasts (real): its end, the step plus any overlap tail its bits run on into (FX1b).
func total() -> float:
	return float(plan.get("end", plan.get("total", 0.0)))


## Moves the plan to real time `at` (a lab's scrub, a test).
func seek(at: float) -> void:
	t = clampf(at, 0.0, total())
	_apply_shake()
	_redraw()


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	if t >= total():
		complete_motion()
		return
	_apply_shake()
	_redraw()


func _redraw() -> void:
	queue_redraw()
	if _grain != null:
		_grain.queue_redraw()


func _apply_shake() -> void:
	var off: Vector2 = shake_offset(t)
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n] + off)
	if _press != null and is_instance_valid(_press) and pose_fn.is_valid():
		var ps: Dictionary = pose_fn.call(plan, t, ctx)
		_press.position = Vector2(_press_rest[0]) + Vector2(ps.get("offset", Vector2.ZERO))
		_press.scale = Vector2(_press_rest[1]) * Vector2(ps.get("scale", Vector2.ONE))
	_pose()


## Every moved node home: the shaken ones, the pressed control, the family's real pieces.
func _home() -> void:
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n])
	if _press != null and is_instance_valid(_press):
		_press.position = _press_rest[0]
		_press.scale = _press_rest[1]
		_press.pivot_offset = _press_rest[2]
	_rest()


## Freed with its host mid-play (a playback that ended first): the shaken nodes go home all the same.
func _exit_tree() -> void:
	if not _done:
		_home()


func _input(event: InputEvent) -> void:
	if own_input and motion_running():
		MotionSkip.handle(event, self)


func _draw() -> void:
	_draw_layer(self, false)


func _draw_layer(ci: CanvasItem, grained: bool) -> void:
	if _done:
		return
	for f in plan.get("fx", []):
		var kind: StringName = f["kind"]
		if kind in FxDrawKit.KINDS:
			if (kind in FxDrawKit.GRAINED) == grained:
				FxDrawKit.draw(ci, plan, f, t, ctx)
		elif not grained and draw_fn.is_valid():
			draw_fn.call(ci, plan, f, t, ctx)
	if not grained and frame_fn.is_valid():
		FxFamPrims.render(ci, frame_fn.call(plan, t, ctx))


## MotionSkip: true while the plan plays.
func motion_running() -> bool:
	return not _done and t < total()


## MotionSkip: the end at once: the shake target home, nothing left drawn, `finished`, freed.
func complete_motion() -> void:
	if _done:
		return
	_done = true
	t = total()
	_home()
	set_process(false)
	_redraw()
	finished.emit()
	queue_free()
