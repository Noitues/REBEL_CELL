class_name FightPageAhead
extends Node
## The page of the next fight, made while the camera is still on its way into the room: a piece or two in a picture, in its place in the frame but unseen and deaf,
## so that nothing is left to do in the picture in which it is due. `BStage` starts it, `BGame` takes it. Whoever comes too early gets it whole all the
## same: the pieces that are left are done at once. View only.

## So many things of the page are drawn for the first time in one picture.
const AT_ONCE := 3

## Where pages lie (`BGame`); null: nothing is made ahead.
var body: Control = null

var _page: FwFightScreen = null
var _state: FwState = null
var _left: Array[Callable] = []


func _ready() -> void:
	set_process(false)


## Begins with the page for the fight `state`. Nothing without a picture or with reduced effects: then no camera flies and there is no time for it.
func start(state: FwState, content: FwContent) -> void:
	drop()
	if body == null or not Motion.animating():
		return
	_state = state
	_left = [_papers, _stamp, _bring, _ring.bind(content), _numbers]
	set_process(true)


## The page for the fight `state`, whole, or null when it was not begun.
func take(state: FwState) -> FwFightScreen:
	if _state != state or _left.is_empty() and not is_instance_valid(_page):
		drop()
		return null
	while not _left.is_empty():
		_one()
	var out := _page
	_page = null
	_state = null
	set_process(false)
	if not is_instance_valid(out):
		return null
	out.modulate.a = 1.0
	out.process_mode = Node.PROCESS_MODE_INHERIT
	out.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	body.move_child(out, -1)
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	out.come_on()
	return out


## Nobody goes into that fight any more.
func drop() -> void:
	_left.clear()
	_state = null
	set_process(false)
	if is_instance_valid(_page):
		_page.queue_free()
	_page = null


func _process(_delta: float) -> void:
	var until := Time.get_ticks_usec() + int(RingPicture.TIME_MS * 1000.0)
	while not _left.is_empty() and Time.get_ticks_usec() < until:
		_one()
	if _left.is_empty():
		set_process(false)


func _one() -> void:
	(_left.pop_front() as Callable).call()


## The pictures of the two heaviest pieces are read first, each for itself: the page finds them there.
func _papers() -> void:
	var doc := FwBossDoc.new()
	doc.setup(FwFightView.FRAME.x)
	doc.free()


func _stamp() -> void:
	var stamp := FwEndStamp.new()
	add_child(stamp)
	stamp.free()


func _bring() -> void:
	var page := (load(BGame.FW_FIGHT_PATH) as PackedScene).instantiate() as FwFightScreen
	page.bound = true
	page.ahead = true
	page.visible = false
	page.modulate.a = 0.0
	page.process_mode = Node.PROCESS_MODE_DISABLED
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var takes := body.mouse_filter
	body.add_child(page)
	body.mouse_filter = takes  # a page nobody sees keeps no press off the street
	page.view.wheel.clear = true  # the ring hangs on the room's door
	_page = page


func _ring(content: FwContent) -> void:
	if is_instance_valid(_page):
		_page.bind_ring(_state, content)


## Then what is seen of it is drawn piece after piece: a thing is drawn for the first time when it is shown, be it ever so clear.
func _numbers() -> void:
	if not is_instance_valid(_page):
		return
	_page.refresh()
	var things: Array[CanvasItem] = []
	for thing in _page.view.frame.get_children():
		if thing is CanvasItem and (thing as CanvasItem).visible:
			(thing as CanvasItem).visible = false
			things.append(thing)
	for i in range(0, things.size(), AT_ONCE):
		_left.append(_show.bind(things.slice(i, i + AT_ONCE)))
	_page.visible = true


func _show(things: Array[CanvasItem]) -> void:
	for thing in things:
		if is_instance_valid(thing):
			thing.visible = true
