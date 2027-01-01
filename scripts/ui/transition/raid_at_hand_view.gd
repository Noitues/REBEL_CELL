class_name RaidAtHandView
extends Control
## A raid comes to hand over the city (F1, F7): their line, the crosshair with the place's name, their order and the verb TO THE POSTS. It knows the city only
## as `pixel`, a function from city metres to a point of the screen, so it lies over whatever shows the city. What the city itself must do comes with `moved`.
## A press ends it at once and does nothing else; an open panel holds it; reduce effects and headless show the end. It stays until it is freed: the order and the
## line go on into the raid (F2: `laid`).

const LOOK: RaidAtHandLook = preload("res://content/config/raid_at_hand_look.tres")
const EDGE: EdgeLook = preload("res://content/config/edge_look.tres")
const GO := "TO THE POSTS"

## What the city shows now: `near`, `won`, `heat`, `dark`, `room`, each 0 to 1 (`RaidAtHandPlan.at`).
signal moved(state: Dictionary)
## All stands and waits for the player.
signal ready_to_go
## The player pressed the verb.
signal to_the_posts

## `func(metres: Vector2) -> Vector2`.
var pixel := Callable()
## The raid's mark on the Heat line (px), or nowhere.
var mark_at := Vector2.INF
## The city has shown this raid and its way before: the line that is there goes solid, no other is drawn.
var said := false
## How far the line has gone down into the streets (F2).
var laid := 0.0
var order: RaidPaper
var verb := RaidSticker.new(GO, UiTheme.DISPLAY, RaidSticker.PINK, LOOK.verb_tilt)
var _targets: Array[Dictionary] = []
var _lines: Array[RaidLine] = []
## Whose name stands over the crosshair.
var _over: Array[bool] = []
var _plan: RaidAtHandPlan
var _pencil: PencilSet
var _state: Dictionary = {}
var _t := 0.0
var _on := false


func _init() -> void:
	name = "RaidAtHand"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	verb.name = "ToThePosts"
	verb.focus_mode = Control.FOCUS_NONE
	verb.visible = false
	verb.pressed.connect(func() -> void: to_the_posts.emit())


func _ready() -> void:
	WorldPanels.here(self, &"city")


## They come from `start` (metres) for `targets` = [{at: Vector2 in metres, name, way: PackedVector2Array of metres, may be empty}], in their order.
## `p_order`: their paper, without its stamp.
func set_raid(start: Vector2, targets: Array[Dictionary], p_order: RaidPaper) -> void:
	_targets = targets
	_lines.clear()
	for q in targets:
		_lines.append(RaidLine.new(start, q["at"], q.get("way", PackedVector2Array()), said or targets.size() > 1))
	order = p_order
	order.visible = false
	_pencil = PencilSet.under(self)
	add_child(order)
	add_child(verb)


## Plays it: `first` the campaign's first raid; `after_run` straight from a run, whose winnings light up first.
func play(first: bool, after_run: bool = false) -> void:
	set_plan(first, after_run)
	_t = 0.0
	_on = true
	if not Motion.animating():
		_finish()
		return
	MotionSkip.register(self)
	show_at(0.0)


## Prepares the plan without playing it (`show_at` shows any second of it).
func set_plan(first: bool, after_run: bool = false) -> void:
	_plan = RaidAtHandPlan.new(LOOK, first, _targets.size(), after_run)


## The plan's length in seconds.
func seconds() -> float:
	return _plan.seconds()


## The picture `t` seconds in.
func show_at(t: float) -> void:
	_state = _plan.at(t)
	moved.emit(_state)
	redraw()


## Draws all again where the city stands now.
func redraw() -> void:
	if _state.is_empty():
		return
	var big: float = _state["order"]
	order.visible = big > 0.0
	order.reset_size()  # it was laid out before it had its own letters
	order.position = LOOK.order_at
	order.pivot_offset = order.size * 0.5
	order.scale = Vector2.ONE * maxf(big, 0.01)
	order.stamp_word = RaidPaper.STAMP_INTERCEPTED if _state["stamp"] else ""
	big = _state["verb"]
	verb.visible = big > 0.0
	verb.reset_size()
	verb.position = LOOK.verb_at - Vector2(verb.size.x, verb.size.y * 0.5)
	verb.pivot_offset = verb.size * 0.5
	verb.scale = Vector2.ONE * maxf(big, 0.01)
	_draw_pencil()
	queue_redraw()


## MotionSkip: it runs.
func motion_running() -> bool:
	return _on


## MotionSkip: a press ends it.
func complete_motion() -> void:
	if _on:
		_finish()


func _process(delta: float) -> void:
	if not _on or MotionSkip.pause_open(self):
		return
	_t += minf(delta, EDGE.longest_step)
	if _t >= _plan.seconds():
		_finish()
	else:
		show_at(_t)


func _input(event: InputEvent) -> void:
	if _on:
		MotionSkip.handle(event, self)


func _finish() -> void:
	_on = false
	show_at(_plan.seconds())
	ready_to_go.emit()


func _draw_pencil() -> void:
	_pencil.begin()
	_over.clear()
	for i in _targets.size():
		var px := PackedVector2Array()
		for p in _lines[i].at(laid):
			px.append(pixel.call(p))
		var big := 1.0
		if _targets.size() > 1:
			var thin := RaidLine.dashes(px, _state["lines"][i], LOOK.clear, LOOK.thin_dash, LOOK.thin_head)
			for k in thin.size():
				var one: Array[PackedVector2Array] = []
				one.assign(thin[k])
				_pencil.stroke("thin%d_%d" % [k, i], one, GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5, true)
			_over.append(thin.any(func(one: Array) -> bool: return RaidLine.meets(one, _name_at(i, LOOK.name_under).grow(4.0))))
			big = LOOK.last_cross if i == _targets.size() - 1 else 1.0
			_aim(i, big)
			continue
		var parts := RaidLine.strokes(px, _state["lines"][i], LOOK.clear, LOOK.dash, LOOK.head)
		for key: String in parts:
			var drawn: Array[PackedVector2Array] = []
			drawn.assign(parts[key])
			if key == "come":
				_over.append(RaidLine.meets(drawn, _name_at(i, LOOK.name_under).grow(LOOK.bold * 4.0)))
			_pencil.stroke("%s_%d" % [key, i], drawn, GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5, true).width_share = lerpf(LOOK.bold, 1.0, laid)
		_aim(i, big)
		if _over.size() <= i:
			_over.append(false)
	var rung: float = _state["knock"]
	if rung > 0.0 and rung < 1.0 and mark_at != Vector2.INF:
		_pencil.circle("knock", mark_at, Vector2.ONE * lerpf(LOOK.ring.x, LOOK.ring.y, rung), GreasePencilMark.Ink.THREAT, 3, 1.0, true)
	_pencil.end()


## The crosshair on target `i`, `big` times as large as most.
func _aim(i: int, big: float) -> void:
	var shut: float = _state["aims"][i]
	if shut > 0.0:
		_pencil.stroke("aim_%d" % i, _cross(pixel.call(_targets[i]["at"]), big * lerpf(LOOK.cross.x, LOOK.cross.y, ease(shut, 0.4))), GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5)


## Where the name of target `i` is written (px), its foot `under` px below the place.
func _name_at(i: int, under: float) -> Rect2:
	var wide := Palette.display().get_string_size(String(_targets[i]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.name_px).x
	if _targets.size() > 1 and i == _targets.size() - 1 and under > 0.0:
		under += LOOK.last_name
	return Rect2((pixel.call(_targets[i]["at"]) as Vector2) + Vector2(-wide * 0.5, under - LOOK.name_px), Vector2(wide, LOOK.name_px + 4.0))


## Four arcs and four ticks round `c`.
static func _cross(c: Vector2, r: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i in 4:
		var a := TAU * i / 4.0
		var arc := PackedVector2Array()
		for k in 9:
			arc.append(c + Vector2.from_angle(a + 0.22 + (TAU / 4.0 - 0.44) * k / 8.0) * r)
		out.append(arc)
		out.append(PackedVector2Array([c + Vector2.from_angle(a) * r * 0.85, c + Vector2.from_angle(a) * r * 1.25]))
	return out


func _draw() -> void:
	if _state.is_empty() or _targets.is_empty():
		return
	RaidBoardGlyphs.unit(self, "TROOPER", pixel.call(_lines[0].at(laid)[0]), LOOK.start_sign, Palette.PENCIL_THREAT)
	var font := Palette.display()
	for i in _targets.size():
		if _state["aims"][i] <= 0.0:
			continue
		var says := String(_targets[i]["name"])
		var at := _name_at(i, LOOK.name_over if _over[i] else LOOK.name_under).position + Vector2(0, LOOK.name_px)
		draw_string_outline(font, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.name_px, LOOK.name_edge, Palette.VINYL_EXTRUDE)
		draw_string(font, at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.name_px, Palette.TEXT_HI)
