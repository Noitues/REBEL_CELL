class_name FxPlayer
extends Control
## ART-FX1 (FX1a): plays one FxKit plan over its parent (full rect, takes no mouse): draws its effects on real time,
## moves ctx.shake by the plan's shake and puts it back, and frees itself at the end. MotionSkip: one press shows the
## end at once (`complete_motion`); with `own_input` it takes presses itself (a card play), otherwise it completes
## with whichever helper takes the press (the SEND IT playback: register_passive). Grain: the zine grain shader turns
## its soft inks into spray speckle (FxConfigData.grain).

signal finished

const GRAIN_SHADER := preload("res://shaders/kit/fx_zine_grain.gdshader")

## The plan playing (FxKit.plan) and its context.
var plan: Dictionary = {}
var ctx: Dictionary = {}
## Real seconds into the plan.
var t: float = 0.0
## True: this player takes the skip press itself.
var own_input: bool = false
var _shake: CanvasItem = null
var _rest: Vector2 = Vector2.ZERO
var _done: bool = false


## Starts `p` with `c` from its first frame.
func start(p: Dictionary, c: Dictionary) -> void:
	plan = p
	ctx = c
	t = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cfg: FxConfigData = FxKit.config()
	if cfg.grain > 0.0:
		var m := ShaderMaterial.new()
		m.shader = GRAIN_SHADER
		m.set_shader_parameter("grain", cfg.grain)
		m.set_shader_parameter("grain_px", cfg.grain_px)
		material = m
	var sh: Variant = c.get("shake")
	if sh is CanvasItem and is_instance_valid(sh):
		_shake = sh
		_rest = _shake.get("position")
	if own_input:
		MotionSkip.register(self)
	else:
		MotionSkip.register_passive(self)
	set_process(true)
	queue_redraw()


## Seconds the plan lasts (real).
func total() -> float:
	return float(plan.get("total", 0.0))


## Moves the plan to real time `at` (a lab's scrub, a test).
func seek(at: float) -> void:
	t = clampf(at, 0.0, total())
	_apply_shake()
	queue_redraw()


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	if t >= total():
		complete_motion()
		return
	_apply_shake()
	queue_redraw()


func _apply_shake() -> void:
	if _shake != null and is_instance_valid(_shake):
		_shake.set("position", _rest + FxKit.shake_at(plan, t))


func _input(event: InputEvent) -> void:
	if own_input and motion_running():
		MotionSkip.handle(event, self)


func _draw() -> void:
	if _done:
		return
	for f in plan.get("fx", []):
		FxDrawKit.draw(self, plan, f, t, ctx)


## MotionSkip: true while the plan plays.
func motion_running() -> bool:
	return not _done and t < total()


## MotionSkip: the end at once: the shake target home, nothing left drawn, `finished`, freed.
func complete_motion() -> void:
	if _done:
		return
	_done = true
	t = total()
	if _shake != null and is_instance_valid(_shake):
		_shake.set("position", _rest)
	set_process(false)
	queue_redraw()
	finished.emit()
	queue_free()
