class_name FxFamilyPlayer
extends Control
## FX2: the player one family option runs on (a full-rect child of its host). It owns the clock (real seconds, the
## option's phases fitted to its budget, its tier's caps and the motion speed), the shake of `ctx.shake` (a
## CanvasItem or an Array of them: their positions go home at the end, on a skip and when freed) and MotionSkip
## (one press: the end state at once). A family script extends it: `_pose()` puts its real pieces where the clock
## says and `_draw()` draws its own marks. Pure timing lives in the statics (`timeline`, `phase_at`), so tests
## check budgets and seeds without a window. View only.

signal finished

## The phases in order (FxEventData's anticipation, hit-stop, impact, settle).
const PHASES: Array[StringName] = [&"ant", &"hit", &"imp", &"set"]

var opt: FxEventData = null
var variant: StringName = &"A"
var ctx: Dictionary = {}
var tier: FxTierData = null
## The fitted phase lengths (s) and `total` (s): see `timeline`.
var times: Dictionary = {}
## Real seconds into the option.
var t: float = 0.0
## True: this player takes the skip press itself.
var own_input: bool = false
var _shakes: Array[CanvasItem] = []
var _rests: Array[Vector2] = []
var _done: bool = false


## The option's phases (s) fitted for play now: its natural length at the motion speed, cut to the budget (`budget_s`,
## <= 0: its budget entry's seconds) and to `beats` times its tier's longest event (a family whose event is two beats
## in a row, e.g. the notebook's slide then flip, says so); the hit-stop held to the tier's. Returns {ant, hit, imp,
## set, total} (s); total 0 when there is no time to play.
static func timeline(o: FxEventData, budget_s: float = -1.0, beats: int = 1) -> Dictionary:
	var out: Dictionary = {&"ant": 0.0, &"hit": 0.0, &"imp": 0.0, &"set": 0.0, &"total": 0.0}
	if o == null:
		return out
	var tr_: FxTierData = FxKit.config().tier(o.tier)
	if tr_ == null:
		return out
	var hit_ms: float = minf(o.hitstop_ms, tr_.hitstop_cap_ms())
	var ms: Array[float] = [o.anticipation_ms, hit_ms, o.impact_ms, o.settle_ms]
	var natural: float = (ms[0] + ms[1] + ms[2] + ms[3]) / FxKit.MS
	if natural <= 0.0:
		return out
	var budget: float = budget_s if budget_s > 0.0 else Motion.seconds(o.budget_motion)
	var fit: float = minf(natural / maxf(Motion.speed, 0.0001), minf(budget, tr_.length_cap_ms() * beats / FxKit.MS))
	if fit <= 0.0:
		return out
	var k: float = fit / natural
	for i in PHASES.size():
		out[PHASES[i]] = ms[i] / FxKit.MS * k
	out[&"total"] = fit
	return out


## The phase at real time `at` of a timeline and its linear progress in it: [phase index 0..3, u 0..1] (past the end:
## [3, 1]). An empty phase is skipped.
static func phase_at(tl: Dictionary, at: float) -> Array:
	var t0: float = 0.0
	for i in PHASES.size():
		var len_: float = float(tl[PHASES[i]])
		if len_ > 0.0 and at < t0 + len_:
			return [i, clampf((at - t0) / len_, 0.0, 1.0)]
		t0 += len_
	return [PHASES.size() - 1, 1.0]


## The start (s) of phase `i` in a timeline.
static func phase_start(tl: Dictionary, i: int) -> float:
	var t0: float = 0.0
	for k in i:
		t0 += float(tl[PHASES[k]])
	return t0


## `u` 0..1 eased with a Tween transition and ease (overshoots allowed: back and elastic spring past their end).
static func eased(u: float, trans: int, ease_: int) -> float:
	return Tween.interpolate_value(0.0, 1.0, clampf(u, 0.0, 1.0), 1.0, trans as Tween.TransitionType, ease_ as Tween.EaseType)


## `u` stepped to the drawn frames of `fps` over `len_s` seconds ("on twos": a stroke is laid in steps, then holds).
static func drawn(u: float, len_s: float, fps: float) -> float:
	if fps <= 0.0 or len_s <= 0.0:
		return clampf(u, 0.0, 1.0)
	var frames: float = maxf(1.0, ceilf(len_s * fps))
	return clampf(floorf(clampf(u, 0.0, 1.0) * frames) / frames, 0.0, 1.0)


## A decaying seeded shake (px) `since` s after its start: two sines at `hz` under exp(-decay * since), cut to zero by
## `end_s`, held to `cap` px.
static func shake_of(seed: int, peak: float, hz: float, decay: float, since: float, end_s: float, cap: float) -> Vector2:
	if since < 0.0 or since >= end_s or peak <= 0.0:
		return Vector2.ZERO
	var amp: float = minf(peak, cap) * exp(-decay * since) * (1.0 - since / end_s)
	var ph: float = FxKit.h(seed, 71) * TAU
	return Vector2(sin(since * hz * TAU + ph), cos(since * hz * TAU * 1.37 + ph * 0.5)) * amp


## Starts option `o` (variant `v`) with `c` on `host` from its first frame; `tl` from `timeline`.
func begin(o: FxEventData, v: StringName, c: Dictionary, host: Control, tl: Dictionary) -> void:
	opt = o
	variant = v
	ctx = c
	times = tl
	tier = FxKit.config().tier(o.tier)
	t = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = FxKit.config().layer_z
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh: Variant = c.get("shake")
	for n in (sh if sh is Array else [sh]):
		if n is CanvasItem and is_instance_valid(n):
			_shakes.append(n)
			_rests.append(n.get("position"))
	_setup()
	if own_input:
		MotionSkip.register(self)
	else:
		MotionSkip.register_passive(self)
	set_process(true)
	_step()


## The seed of the play (ctx.seed, 0 when none).
func seed_n() -> int:
	return FxKit.seed_of(ctx)


## Seconds the option lasts (real).
func total() -> float:
	return float(times.get(&"total", 0.0))


## Moves the option to real time `at` (a lab's scrub, a test).
func seek(at: float) -> void:
	t = clampf(at, 0.0, total())
	_step()


## The shake (px) at real time `at` (a family overrides it; none by default).
func shake_at(_at: float) -> Vector2:
	return Vector2.ZERO


func _process(delta: float) -> void:
	if _done:
		return
	t += delta
	if t >= total():
		complete_motion()
		return
	_step()


func _step() -> void:
	var off: Vector2 = shake_at(t)
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n] + off)
	_pose()
	queue_redraw()


## Family hooks: once before the first frame; each frame (the real pieces' pose); at the end (the real pieces at rest).
func _setup() -> void:
	pass


func _pose() -> void:
	pass


func _rest() -> void:
	pass


func _exit_tree() -> void:
	if not _done:
		_home()


func _home() -> void:
	for n in _shakes.size():
		if is_instance_valid(_shakes[n]):
			_shakes[n].set("position", _rests[n])
	_rest()


func _input(event: InputEvent) -> void:
	if own_input and motion_running():
		MotionSkip.handle(event, self)


## MotionSkip: true while the option plays.
func motion_running() -> bool:
	return not _done and t < total()


## MotionSkip: the end at once: the real pieces at rest, the shaken nodes home, nothing left drawn, `finished`, freed.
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
