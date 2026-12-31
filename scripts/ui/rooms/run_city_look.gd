class_name RunCityLook
extends Control
## GRID VIEW out of a run's street: the one camera goes up out of the street to the city view, which is only looked at (no photos, no JACK IN, nothing to
## choose), and a press, Esc or Z dives back to the very stand it left. The street stays as it is below; nothing of the run changes.
##
## Whoever opens it hides what is theirs by `faded` and takes the screen back at `left`.

## How much of the street page's own drawing is still there: 1 in the street, 0 over the city.
signal faded(share: float)
## The camera stands over the city.
signal arrived
## The camera is back where it left; this may go.
signal left

const BACK := "BACK TO THE STREET"
const HERE := "YOUR RUN"

var view: CityView
var world: World
var _street: WorldPose
var _city: WorldPose
var _back: RaidSticker
var _here: RaidSticker
var _going := false


func _init(p_world: World) -> void:
	name = "RunCityLook"
	world = p_world
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	process_priority = 1  # after the camera has moved


## Up from where the camera stands to `facts`, the campaign's city, with the place `site` of the run in the middle of it. Needs its size.
func open(facts: CityCampaign, site: int) -> void:
	_street = world.shown()
	WorldPanels.here(self, &"moving")
	view = CityView.new(world)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	WorldPanels.left(view)  # it is no place of its own: the run goes on below
	_only_seen(view)
	view.set_process_unhandled_key_input(false)
	view.hand.visible = false
	view.line.visible = false  # the run's own bar says the Heat
	var look := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.places))
	view.open(look.city, load(look.districts) as Texture2D, d["from"], d["to"], facts.model)
	view.pick_site(site)
	view.end_motion()
	_city = world.shown()
	_back = _sticker(BACK, RaidSticker.YELLOW, -2.0)
	_back.position = _at("back_at") - _back.size
	_here = _sticker(HERE, RaidSticker.PINK, 2.0)
	_here.position = view.marks.px(site) + _at("here_at") - Vector2(_here.size.x * 0.5, 0.0)
	view.hold(true)  # it stands the camera once more
	world.show_from(_street)
	_going = true
	_fade()
	world.ascend(_city).ended.connect(_stands, CONNECT_ONE_SHOT)
	resized.connect(_end_at_once)


## Down again to the stand it left. A press on the way ends it, as every way.
func go_back() -> void:
	if _going:
		return
	_going = true
	WorldPanels.here(self, &"moving")
	view.hold(true)
	world.go(CameraPath.new(world.shown()).to(_street, world.numbers.down_again)).ended.connect(_over, CONNECT_ONE_SHOT)


## The window has another size: every stand is another one now, so the street has the screen again at once.
func _end_at_once() -> void:
	if is_queued_for_deletion():
		return
	world.go(CameraPath.new(_street))
	_over(true)


func _stands(_skipped: bool) -> void:
	_going = false
	_fade()
	WorldPanels.left(self)
	view.hold(false)
	view.raise_lamps()
	arrived.emit()


func _over(_skipped: bool) -> void:
	if is_queued_for_deletion():
		return
	_going = false
	_fade()
	WorldPanels.left(self)
	left.emit()
	queue_free()


func _process(_delta: float) -> void:
	if _going:
		_fade()


## All the signs go by how wide the picture is, like the rest of the World.
func _fade() -> void:
	var up := 1.0 - World.falls(world.shown().wide / _city.wide, world.numbers.screen_out)
	for c: CanvasItem in [view, _back, _here]:
		c.modulate.a = up
		c.visible = up > 0.0
	view.lamp_share = up
	faded.emit(1.0 - World.falls(_street.wide / world.shown().wide, world.numbers.screen_out))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		go_back()


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_ESCAPE, KEY_Z, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_BACKSPACE]:
		get_viewport().set_input_as_handled()
		go_back()


## Nothing in the city view takes the pointer.
func _only_seen(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		if c is Control:
			_only_seen(c)


func _at(key: String) -> Vector2:
	var at: Array = StreetRouteConfigData.shipped().world[key]
	return Vector2(at[0], at[1])


func _sticker(word: String, fill: StringName, tilt: float) -> RaidSticker:
	var s := RaidSticker.new(word, UiTheme.HEADING, fill, tilt)
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)
	s.reset_size()
	return s
