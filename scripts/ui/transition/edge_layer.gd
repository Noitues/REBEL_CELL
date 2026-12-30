class_name EdgeLayer
extends ColorRect
## Covers a change of screen and carries what the eye follows across it (docs/storyboards/SHARED.md 2). A child of the `Fx` autoload,
## so it outlives the scene; asked through `Fx.cross`. View only: it never saves, loads or changes state.
##
## OUT: the cover closes. HELD: it is a finished still picture; the scene changes under it, exactly once, and builds. IN: it lifts.
## The parts advance first and are drawn after, so a fault in the look never keeps the scene from changing.
##
## A press: while OUT or HELD it reaches no screen (`Fx.transitioning`, the input gate) and ends the edge: the new screen is simply
## there. In IN the house rule (`MotionSkip`) decides whether it also acts, unless the plan keeps it. **A panel's key or sticker**
## (`MotionSkip.opens_panel`) at any moment ends the edge at once and opens the panel on the new screen.

const LOOK: EdgeLook = preload("res://content/config/edge_look.tres")
const SHADER := preload("res://shaders/edge_haze.gdshader")
## The motion entries of every edge without its own (`edge_<id>_out`, `edge_<id>_in`).
const OUT_MOTION := &"edge_out"
const IN_MOTION := &"edge_in"
const LANDING := &"edge_landing"
const OPEN := &"edge_open"
const DONE := &"edge_done"

## The edge is over; `skipped`: by a press.
signal finished(skipped: bool)

## RIDE: the jack covers (`COLLAPSE`), only the carried things are this layer's.
enum Part { IDLE, OUT, HELD, IN, RIDE }

var plan: EdgePlan
var part := Part.IDLE
## The things that fly, above every cover (Fx places it over the jack's).
var carries := EdgeCarryView.new()
var says := Label.new()
var _t := 0.0
var _frames := 0
var _switch := Callable()
var _switched := false
var _skip := false
var _panel: InputEvent
var _sheet: Control


func _init() -> void:
	name = "EdgeLayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m
	says.name = "EdgeSays"
	says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	says.visible = false
	add_child(says)


func _ready() -> void:
	MotionSkip.register(self)
	set_look(LOOK)
	says.add_theme_font_override(&"font", Palette.mono())
	says.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN))


## Gives the haze its numbers.
func set_look(look: EdgeLook) -> void:
	var m := material as ShaderMaterial
	for i in 3:
		m.set_shader_parameter("haze_%d" % (i + 1), look.haze[i])
	for key: StringName in [&"hides", &"step_gap", &"billow", &"billow_px", &"spray", &"grain_px", &"grain", &"ink_wide", &"ink", &"windows",
			&"bank_high", &"bank_spray", &"slide", &"still_hides", &"neon", &"neon_seen", &"neon_high", &"roof", &"window",
			&"roof_px", &"roof_high", &"window_px", &"window_lit", &"wisps", &"wisp_px", &"wisp_high"]:
		m.set_shader_parameter(key, look.get(key))


## Starts `p_plan`; `on_switch` runs once under the full cover. Asked by `Fx.cross` only.
func begin(p_plan: EdgePlan, on_switch: Callable) -> void:
	plan = p_plan
	_switch = on_switch
	_switched = false
	_skip = false
	_panel = null
	_t = 0.0
	_frames = 0
	part = Part.OUT
	_dress()
	_paint()


## The carried things of `p_plan` over the jack's own cover, until `land`.
func ride(p_plan: EdgePlan) -> void:
	plan = p_plan
	_skip = false
	_t = 0.0
	part = Part.RIDE
	_dress()
	_paint()


## The jack's cover lifts: the carried things fly in.
func land() -> void:
	part = Part.IN
	_t = 0.0
	ask(plan, OPEN)


## True from the first frame of an edge to its last.
func running() -> bool:
	return part != Part.IDLE


## True while the new screen comes out of the cover.
func opening() -> bool:
	return part == Part.IN


## Ends the edge as a press does: OUT and HELD go on to the switch and skip what follows; IN is over now.
func end() -> void:
	if part == Part.IN:
		_finish(true)
	elif part == Part.OUT or part == Part.HELD:
		_skip = true


## A press while no screen may have it (the input gate). A panel's is kept and given to the new screen.
func keep(event: InputEvent) -> void:
	if MotionSkip.opens_panel(event):
		_panel = event
	elif not MotionSkip.pressed(event):
		return
	end()


## Hands a kept panel press on. `Fx` calls it once the screen may have presses again.
func give_back() -> void:
	if _panel == null:
		return
	var event := _panel
	_panel = null
	get_tree().root.push_input(event, true)  # it was taken in the screen's own px
	if event is InputEventMouseButton and is_inside_tree():
		var up := event.duplicate() as InputEventMouseButton
		up.pressed = false
		get_tree().root.push_input(up, true)


## The input gate asks first while IN: true when the press is used up.
func take(event: InputEvent) -> bool:
	if part != Part.IN:
		return false
	if MotionSkip.opens_panel(event):
		end()
		return false
	if plan.keep_press and MotionSkip.is_press(event):
		MotionSkip.consume(self, event)
		return true
	return MotionSkip.handle(event, self) == MotionSkip.Verdict.CONSUME


## MotionSkip: the edge's own motion that a press completes.
func motion_running() -> bool:
	return part == Part.IN


## MotionSkip: completes it.
func complete_motion() -> void:
	end()


## The edge without any motion (headless): the switch now, the new screen's calls once it is there.
func at_once(p_plan: EdgePlan, on_switch: Callable) -> void:
	on_switch.call()
	for i in LOOK.show_frames:
		if _host(p_plan) != null:
			break
		await get_tree().process_frame
	ask(p_plan, OPEN)
	ask(p_plan, DONE)


## Tells the arriving screen `what` (`edge_open`, `edge_done`), when it listens.
func ask(p_plan: EdgePlan, what: StringName) -> void:
	var host := _host(p_plan)
	if host != null and host.has_method(what):
		host.call(what, p_plan.id)


func _process(delta: float) -> void:
	if part == Part.IDLE:
		return
	_t += minf(delta, LOOK.longest_step)
	match part:
		Part.OUT:
			if _skip or plan.cover == EdgePlan.Cover.NONE or _t >= _seconds("out", OUT_MOTION):
				part = Part.HELD
				_t = 0.0
				_frames = 0
				Fx.edge_covered(true)
		Part.HELD:
			_frames += 1
			if not _switched:
				if plan.cover == EdgePlan.Cover.NONE:
					_switched = true
					_switch.call()
					_open()
				elif _frames >= LOOK.show_frames:
					_switched = true
					_frames = 0
					_t = 0.0
					_switch.call()
			elif _frames >= LOOK.show_frames and _arrived():
				_open()
		Part.IN:
			if _t >= _seconds("in", IN_MOTION):
				_finish(false)
	if part != Part.IDLE:
		_paint()


func _open() -> void:
	part = Part.IN
	_t = 0.0
	Fx.edge_covered(false)
	ask(plan, OPEN)
	if _skip:
		_finish(true)


func _finish(skipped: bool) -> void:
	var over := plan
	part = Part.IDLE
	visible = false
	says.visible = false
	(material as ShaderMaterial).set_shader_parameter(&"still_tex", null)
	if is_instance_valid(_sheet):
		_sheet.queue_free()
	_sheet = null
	carries.carry([])
	finished.emit(skipped)
	ask(over, DONE)
	give_back()


func _arrived() -> bool:
	var host := _host(plan)
	if _t >= Motion.seconds(Fx.ARRIVAL_WAIT_MOTION):
		return true
	return host != null and (not host.has_method(Fx.ARRIVAL_READY_METHOD) or bool(host.call(Fx.ARRIVAL_READY_METHOD)))


func _host(p_plan: EdgePlan) -> Object:
	if p_plan.host != null and is_instance_valid(p_plan.host):
		return p_plan.host
	return get_tree().current_scene


## The seconds of this edge's `half`: its own entry, else every edge's.
func _seconds(half: String, general: StringName) -> float:
	var own := StringName("edge_%s_%s" % [plan.id, half])
	return Motion.seconds_live(own if Motion.has(own) else general)


func _share(half: String, general: StringName) -> float:
	var long := _seconds(half, general)
	return 1.0 if long <= 0.0 else clampf(_t / long, 0.0, 1.0)


## Lays out what the plan needs before its first frame.
func _dress() -> void:
	var haze := plan.cover == EdgePlan.Cover.HAZE or plan.cover == EdgePlan.Cover.STILL
	var m := material as ShaderMaterial
	visible = haze
	var screen := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = screen
	carries.position = Vector2.ZERO
	carries.size = screen
	m.set_shader_parameter(&"screen", screen)
	m.set_shader_parameter(&"from_side", plan.from_side)
	m.set_shader_parameter(&"still", 0.0)
	says.text = "> " + plan.says
	says.add_theme_font_size_override(&"font_size", roundi((LOOK.said_px if plan.says_on_the_way else LOOK.says_px) * screen.y / 720.0))
	says.reset_size()
	says.position = screen * (Vector2.ONE * 0.5 if plan.says_on_the_way else LOOK.says_at) - says.size * 0.5
	carries.carry(plan.carry)
	if plan.cover == EdgePlan.Cover.STILL:
		_take_still()
	elif plan.cover == EdgePlan.Cover.PAPER and plan.sheet.is_valid():
		_sheet = plan.sheet.call()
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_parent().add_child(_sheet)
		get_parent().move_child(_sheet, get_index())
		_sheet.size = screen


## The picture of the leaving screen without its panels, which stay out (they are leaving), and without what is carried. It is drawn
## now, beside the screen's own frames, so nothing is seen to blink.
func _take_still() -> void:
	for c in plan.without:
		if is_instance_valid(c):
			c.visible = false
	if DisplayServer.get_name() == "headless":
		return
	carries.visible = false
	visible = false
	RenderingServer.force_draw(false)
	var frame := get_viewport().get_texture().get_image()
	visible = true
	carries.visible = true
	if frame != null and not frame.is_empty():
		var m := material as ShaderMaterial
		m.set_shader_parameter(&"still_tex", ImageTexture.create_from_image(frame))
		m.set_shader_parameter(&"still", 1.0)


func _paint() -> void:
	var out := CameraPath.eased(&"fall", _share("out", OUT_MOTION)) if part == Part.OUT else 1.0
	var back := _share("in", IN_MOTION) if part == Part.IN else 0.0
	# The haze comes up evenly from its first frame, while the camera still gathers speed.
	var front := _share("out", OUT_MOTION) if part == Part.OUT else 1.0 - CameraPath.eased(&"land", back)
	(material as ShaderMaterial).set_shader_parameter(&"front", front)
	if is_instance_valid(_sheet):
		_sheet.position = plan.from_side * size * (1.0 - CameraPath.eased(&"answer", _share("out", OUT_MOTION)) if part == Part.OUT else 0.0)
		_sheet.visible = part != Part.IN
	carries.lifted = front if plan.cover != EdgePlan.Cover.NONE else sin(back * PI)
	for c in plan.carry:
		if part == Part.IN:
			c.fly(CameraPath.eased(&"travel", back), _landing(c.key))
		elif part == Part.OUT or part == Part.RIDE:
			c.lift(out)
	carries.refresh()
	says.visible = plan.says != "" and (part == Part.OUT and plan.says_on_the_way or part == Part.HELD and (plan.says_at_once or plan.says_on_the_way or (_switched and _t >= LOOK.says_after)))


func _landing(key: StringName) -> Rect2:
	var host := _host(plan)
	return host.call(LANDING, key) if host != null and host.has_method(LANDING) else Rect2()
