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
var _look: RunEndLookData = null
var _window: Control = null
var _t := 0.0
var _playing := false


## `p_ground`: our ground in the city that stands under this view. `people`: the lost in the order they went (NOBODY LEFT) or the
## living (WE STOP), as PeopleRow takes them.
func setup(p_edge: StringName, p_ground: LastGround, people: Array[Dictionary], p_paper: Control = null) -> void:
	name = "LastLightsStage"
	edge = p_edge
	ground = p_ground
	if ground != null:
		ground.stage.lend(self)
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
		row.high = lerpf(_look.row_at, _look.last_row_at, smoothstep(0.0, 1.0, _k(&"rise")))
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


## One take in one city: up from where the run ended to the pose at rest, then our ground goes dark. Nothing is faded over.
func _seek_city() -> void:
	if ground == null:
		return
	ground.rise(smoothstep(0.0, 1.0, _k(&"rise")) if edge == LAST else 1.0)
	ground.set_out(_k(&"ground"))


func _k(part: StringName) -> float:
	return _look.part(edge, part, _t)


## The one lamp still on over our HQ, until somebody puts it out.
func _draw_window() -> void:
	var on := smoothstep(0.75, 1.0, _k(&"ground")) * (1.0 - _k(&"window"))
	if on <= 0.0 or ground == null:
		return
	var px := size.y / 1080.0
	var foot := ground.home()
	var w := _look.last_house_px.x * px
	var h := _look.last_house_px.y * px
	var side := Vector2(w, -w * 0.5)  # a street of this city runs two across for one up
	var warm := _look.door_color
	# Its light lies flat on the streets round it.
	_window.draw_set_transform(foot, 0.0, Vector2(1.0, 0.5))
	for i in 3:
		_window.draw_circle(Vector2.ZERO, _look.last_halo_px * px * (1.0 - 0.3 * i), Color(warm, _look.last_halo * on))
	_window.draw_set_transform(Vector2.ZERO)
	var up := Vector2(0.0, -h)
	var left := foot + Vector2(-side.x, side.y)
	var right := foot + side
	_window.draw_colored_polygon(PackedVector2Array([left, foot, foot + up, left + up]), Color(warm.lightened(0.45), on))
	_window.draw_colored_polygon(PackedVector2Array([foot, right, right + up, foot + up]), Color(warm.darkened(0.15), on))
	_window.draw_colored_polygon(PackedVector2Array([left + up, foot + up, right + up, foot + up + Vector2(0.0, side.y * 2.0)]), Color(Palette.DESK_DARK, on))
