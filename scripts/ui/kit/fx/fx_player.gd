class_name FxPlayer
extends Control
## ART-FX1 (FX1a): plays one FxKit plan over its parent (full rect, takes no mouse): draws its effects on real time,
## moves ctx.shake by the plan's shake and puts it back, and frees itself at the end. MotionSkip: one press shows the
## end at once (`complete_motion`); with `own_input` it takes presses itself (a card play), otherwise it completes
## with whichever helper takes the press (the SEND IT playback: register_passive). Grain: the spray and glow draw on a
## child under the zine grain shader (FxConfigData.grain), which turns their soft inks into speckle; bodies, flashes,
## pen and paper stay clean. It sits at FxConfigData.layer_z over its host's other pieces.

signal finished

const GRAIN_SHADER := preload("res://shaders/kit/fx_zine_grain.gdshader")

## The plan playing (FxKit.plan) and its context.
var plan: Dictionary = {}
var ctx: Dictionary = {}
## Real seconds into the plan.
var t: float = 0.0
## True: this player takes the skip press itself.
var own_input: bool = false
var _shakes: Array[CanvasItem] = []
var _rests: Array[Vector2] = []
var _done: bool = false
var _grain: Control = null


## Starts `p` with `c` from its first frame.
func start(p: Dictionary, c: Dictionary) -> void:
	plan = p
	ctx = c
	t = 0.0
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
			_shakes.append(n)
			_rests.append(n.get("position"))
	if own_input:
		MotionSkip.register(self)
	else:
		MotionSkip.register_passive(self)
	set_process(true)
	_redraw()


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
	var off: Vector2 = FxKit.shake_at(plan, t)
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n] + off)


## Freed with its host mid-play (a playback that ended first): the shaken nodes go home all the same.
func _exit_tree() -> void:
	if not _done:
		for n in _shakes.size():
			if is_instance_valid(_shakes[n]):
				_shakes[n].set("position", _rests[n])


func _input(event: InputEvent) -> void:
	if own_input and motion_running():
		MotionSkip.handle(event, self)


func _draw() -> void:
	_draw_layer(self, false)


func _draw_layer(ci: CanvasItem, grained: bool) -> void:
	if _done:
		return
	for f in plan.get("fx", []):
		if (StringName(f["kind"]) in FxDrawKit.GRAINED) == grained:
			FxDrawKit.draw(ci, plan, f, t, ctx)


## MotionSkip: true while the plan plays.
func motion_running() -> bool:
	return not _done and t < total()


## MotionSkip: the end at once: the shake target home, nothing left drawn, `finished`, freed.
func complete_motion() -> void:
	if _done:
		return
	_done = true
	t = total()
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n])
	set_process(false)
	_redraw()
	finished.emit()
	queue_free()
