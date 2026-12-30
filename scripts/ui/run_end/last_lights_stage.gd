class_name LastLightsStage
extends Control
## How a campaign ends when we are the ones who stop (storyboard H5), over the city view. NOBODY LEFT: the
## last empty photo finds the others, the city comes up under them, our ground goes dark from the outside in. WE STOP: the living
## walk out, then we turn our own lights off. A function of one clock (`seek`), like RunEndStage. View only.

## Our last window is out and the edge is at rest: the lock (NOBODY LEFT) or the case file (WE STOP) takes over from this picture.
signal rested

const LAST := &"last"
const STOP := &"stop"
## What the lock says after NOBODY LEFT (`RansomLock.reason`): no server fell.
const REASON := "nobody is left to answer." # TR

var edge: StringName = LAST
var row: PeopleRow = null
var ground: LastGround = null
## The case file (WE STOP), or null: it comes up from below and stays.
var paper: Control = null
## The end of the lost run under the row (NOBODY LEFT), or null: it sinks away as the city comes up.
var before: RunEndStage = null
var _look: RunEndLookData = null
var _window: Control = null
var _t := 0.0
var _playing := false


## `p_ground`: our ground in the city that stands under this view. `people`: the lost in the order they went (NOBODY LEFT) or the
## living (WE STOP), as PeopleRow takes them.
func setup(p_edge: StringName, p_ground: LastGround, people: Array[Dictionary], p_before: RunEndStage = null, p_paper: Control = null) -> void:
	name = "LastLightsStage"
	edge = p_edge
	ground = p_ground
	before = p_before
	paper = p_paper
	_look = RunEndLookData.shipped()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MotionSkip.register(self)
	_window = Control.new()
	_window.name = "LastWindow"
	_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.draw.connect(_draw_window)
	add_child(_window)
	row = PeopleRow.new()
	add_child(row)
	row.setup(people, edge == LAST, _look)
	if paper != null:
		add_child(paper)
	if before != null:
		before.photo.visible = false  # the row carries it on from here, on the same spot
		before.word.visible = false
	seek(0.0)


## Plays the edge; at once at its end under reduce effects or headless.
func play() -> void:
	if not Motion.animating():
		complete_motion()
		return
	_playing = true
	set_process(true)


## True while the edge plays (MotionSkip).
func motion_running() -> bool:
	return _playing


## The end state at once: our ground black, nobody on the screen.
func complete_motion() -> void:
	_playing = false
	seek(_look.length(edge))
	rested.emit()


## Shows the edge at `t` seconds.
func seek(t: float) -> void:
	_t = t
	if edge == LAST:
		if _k(&"drop") > 0.0:
			row.drop(_k(&"drop"))
		else:
			row.gather(_k(&"row"), _look.down_photo_at)
	else:
		row.leave(_k(&"leave"))
	_seek_city()
	if paper != null:
		var p := _k(&"paper")
		paper.visible = p > 0.0
		paper.position.y = size.y * (1.0 - p) * (1.0 - p)
	_window.queue_redraw()


## Seconds into the edge.
func clock() -> float:
	return _t


func _ready() -> void:
	set_process(_playing)


func _process(delta: float) -> void:
	if not _playing:
		return
	if _t + delta >= _look.length(edge):
		complete_motion()
	else:
		seek(_t + delta)


func _input(event: InputEvent) -> void:
	if _playing:
		MotionSkip.handle(event, self)


## Out of the street, straight up: the street sinks and fades while the city opens round our HQ; then our ground goes dark.
func _seek_city() -> void:
	if ground == null:
		return
	var up := _k(&"rise") if edge == LAST else 1.0
	ground.rise(smoothstep(0.0, 1.0, up), smoothstep(0.1, 0.45, up))
	ground.set_out(_k(&"ground"))
	if before != null and is_instance_valid(before):
		before.modulate.a = 1.0 - smoothstep(0.1, 0.45, up)
		before.visible = up < 0.45


func _k(part: StringName) -> float:
	return _look.part(edge, part, _t)


## The one lamp still on over our HQ, until somebody puts it out.
func _draw_window() -> void:
	var on := smoothstep(0.75, 1.0, _k(&"ground")) * (1.0 - _k(&"window"))
	if on <= 0.0 or ground == null:
		return
	var px := size.y / 1080.0
	var at := ground.home()
	var warm := _look.door_color
	for i in 3:
		_window.draw_circle(at, _look.last_halo_px * px * (1.0 - 0.3 * i), Color(warm, 0.07 * on))
	var pane := _look.last_window_px * px
	_window.draw_rect(Rect2(at - pane * 0.5 - Vector2.ONE * 2.0 * px, pane + Vector2.ONE * 4.0 * px), Color(Palette.DESK_DARK, on))
	_window.draw_rect(Rect2(at - pane * 0.5, pane), Color(warm.lightened(0.35), on))
