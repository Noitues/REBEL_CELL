class_name RunBridge
extends CanvasLayer
## The flight between the title and the street of a run that is open (storyboards A5, P2): one camera, one city, and the scene changes under the World's own
## living picture while the camera stands. Down, the runner's photo comes along; up, the word SAVED stands at our house. It outlives both screens.

## The camera is at the title and the menu may come.
signal landed
## The scene that was changed to under a standing camera can be seen: it goes on from here (`across`).
signal there

const OVER_ALL := 98
const DRAWN := 2
const COVER := 0.12
const CLEAR := 0.3
## Seconds after which the next screen is shown whatever it says of itself.
const LONGEST := 8.0
## Over the high stand by so much the camera waits for a street that is not built yet.
const WAIT_OVER := 1.12
const PHOTO_SMALL := 0.4
const PHOTO_TILT := Vector2(4.0, -2.0)
const PHOTO_TRANS := Tween.TRANS_CUBIC
const PHOTO_EASE := Tween.EASE_IN_OUT
const WORD_OFF := Vector2(24, -14)
const WORD_EDGE := Vector2(24, 24)
const WORD_OUTLINE := 10
const WORD_IN := 0.2
const WORD_STAYS := 0.5

static var _now: RunBridge

## A run's end that is carried over the change, on the picture; who takes it takes it out of here.
var brings: RunEndStage = null
## The camera stands in a run's street, or before it, and the next scene goes on from there (`across`).
var crosses := false
## The campaign's city that the title goes on with (null: the title's own, nobody's ground).
var model: CityViewModel = null

var _city: TitleCity
var _route: WorldRouteData
var _goal: WorldPose
var _run: CameraRun
var _picture := TextureRect.new()
var _photo: RunnerPhoto
var _word: Label
var _to := ""  # the scene that is waited for
var _then := Callable()
var _waited := 0.0
var _seen := 0
var _clear := -1.0  # seconds the picture has been going
var _leaves: WorldRouteView  # the street whose room is being left
var _take_down := Callable()  # what the page left standing in the street
var _left_light := Palette.NO_TINT
var _left_cut := 0.0
var _left_at := 1.0
var _pressed := false
var _small: Tween  # what moves besides the camera: the photo, the cover, the word


## The bridge that is under way, or null.
static func under_way() -> RunBridge:
	return _now if is_instance_valid(_now) and not _now.is_queued_for_deletion() else null


## The phases of a run that wait in a room of its street.
const IN_ROOM: Array[RunState.Phase] = [RunState.Phase.COMBAT, RunState.Phase.REWARD, RunState.Phase.SHOP, RunState.Phase.EVENT, RunState.Phase.REST,
	RunState.Phase.WORKSHOP]


## True when the open run waits in a street of the World: before a choice, or in a room of it.
static func takes(s: NetrunSession) -> bool:
	return s != null and RunWorld.is_on() and s.run.kind != "boss" and RunManager.corporation != null and s.run.map != null \
		and (s.run.phase == RunState.Phase.MAP or s.run.phase in IN_ROOM and s.run.current_node_id != &"")


## Where the run's page will have its camera (`WorldRouteView`): there the flight ends; before the room, if the run is in one. Null when the run does not fit the World's street.
static func stand_of(route: WorldRouteData, s: NetrunSession, screen: Vector2) -> WorldPose:
	if route.error != "":
		return null
	route.set_picture(screen, StreetRouteView.usable_of(screen))
	var options: Array = []
	for id in s.available_nodes():
		options.append(String(id))
	return route.decision_state(String(s.run.current_node_id), options)["stand"]


## From the title of `city` down to the open run. The photo comes from `from` on the screen. False: not from here, the caller goes the old way.
static func down(screen: Control, city: TitleCity, from: Vector2) -> bool:
	var s := RunManager.netrun
	if not takes(s) or under_way() != null:
		return false
	var route := RunWorld.route(s, RunManager.corporation, screen.size)
	var goal := stand_of(route, s, screen.size)
	if goal == null:
		return false
	var b := _begin(screen, city)
	b._route = route
	b._goal = goal
	RunManager.warm(RunManager.NETRUN_SCENE)
	b._bring({"class_id": s.run.operative.class_id, "name": s.run.operative.name}, from, screen.size)
	b._run = CameraRun.start(b, city.to_run(route.site, goal), b._show_down)
	b._run.ended.connect(func(_skipped: bool) -> void: b._change(RunManager.NETRUN_SCENE, b._clear_up), CONNECT_ONE_SHOT)
	return true


## From the street of `view` home to the title; out of a room of it by the window first. `screen` stands still from now on: it is saved, and nothing
## may change behind the picture. False: the street does not stand here.
static func home(screen: Control, view: StreetRouteView) -> bool:
	var there := view as WorldRouteView
	if there == null or not there.visible or not there.rig.is_prepared() or under_way() != null or not TitleCity.takes():
		return false
	var b := _begin(screen, TitleCity.new())
	b._route = there.data as WorldRouteData
	RunManager.warm(RunManager.TITLE_SCENE)
	b._picture.visible = true
	b._picture.modulate.a = 0.0
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	var owner := screen.get_viewport().gui_get_focus_owner()
	if owner != null:
		owner.release_focus()
	b._small = b.create_tween()
	var t := b._small
	t.tween_property(b._picture, ^"modulate:a", 1.0, COVER if Motion.animating() else 0.0)
	if there.room_now() != null:
		b._leaves = there
		b._left_light = Color(there.modulate, 1.0)
		b._left_cut = there.power_cut_now()
		b._left_at = there.passage_at()
		b._show_leaving(0.0)
		t.tween_method(b._show_leaving, 0.0, 1.0, Motion.seconds(&"room_out") if Motion.animating() else 0.0)
	t.tween_callback(b._in_street.bind(there))
	t.tween_callback(b._change.bind(RunManager.TITLE_SCENE, b._fly_home))
	return true


## From the title of `city` up to the city view of the campaign `facts`, whose scene comes under the standing camera. False: the caller goes the old way.
static func to_city(screen: Control, city: TitleCity, facts: CityViewModel) -> bool:
	if under_way() != null:
		return false
	var b := _begin(screen, city)
	city.take(facts)
	RunManager.warm(RunManager.HQ_SCENE)
	b._run = CameraRun.start(b, city.to_rest(), city.show_from)
	b._run.ended.connect(func(_skipped: bool) -> void: b._change(RunManager.HQ_SCENE, b._across), CONNECT_ONE_SHOT)
	return true


## From the city view of the campaign `facts` home to the title. False: the caller goes the old way.
static func home_from_city(screen: Control, facts: CityViewModel) -> bool:
	if under_way() != null or not TitleCity.takes():
		return false
	var b := _begin(screen, TitleCity.new())
	b.model = facts
	b._change(RunManager.TITLE_SCENE, b._fly_home)
	return true


## The change to `scene` while the camera stands and the World's living picture hides it: `there` says that it can be seen. `end`: a run's end that
## stays on the picture meanwhile. False: one is under way.
static func across(screen: Control, scene: String, end: RunEndStage = null) -> bool:
	if under_way() != null:
		return false
	var b := _begin(screen, TitleCity.new())
	b.crosses = true
	if end != null:
		b.brings = end
		end.carry_to(b)
	b._change(scene, b._across)
	return true


static func _begin(screen: Control, city: TitleCity) -> RunBridge:
	var b := RunBridge.new()
	_now = b
	b.layer = OVER_ALL
	b._city = city
	var world := World.of_session()
	b._picture.texture = world.texture
	b._picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b._picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b._picture.visible = false
	b.add_child(b._picture)
	screen.get_tree().root.add_child(b)
	world.lend(b)
	MotionSkip.register_passive(b)
	Fx.hold_saved(true)  # what is saved is said on the way, or not at all
	return b


## MotionSkip: something small still moves (the camera answers for itself).
func motion_running() -> bool:
	return _clear >= 0.0 or _small != null and _small.is_running()


## MotionSkip: it is where it goes.
func complete_motion() -> void:
	if _small != null and _small.is_running():
		_small.custom_step(LONGEST)
	if _clear >= 0.0:
		queue_free()


## The title is there: this is its city now.
func give(city: TitleCity) -> void:
	_city = city


func _exit_tree() -> void:
	Fx.hold_saved(false)
	_clear_street()


func _clear_street() -> void:
	if _take_down.is_valid():
		_take_down.call()
	_take_down = Callable()


# --- Down ---------------------------------------------------------------------------------------

func _show_down(p: WorldPose) -> void:
	var w := _city.world
	if not w.street.is_done():
		if p.same_as(_goal):  # a press, or no motion at all: the player's own cut
			w.finish_street()
		elif is_instance_valid(_run) and p.wide < _city.look.run_wide * WAIT_OVER * w.look.metre:
			_run.hold()
	_city.show_from(p)


func _bring(who: Dictionary, from: Vector2, screen: Vector2) -> void:
	if not Motion.animating():
		return
	_photo = RunnerPhoto.new(who)
	var card := (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).card_size
	_photo.size = card * (_city.look.photo_high * screen.y / card.y)
	_photo.pivot_offset = _photo.size * 0.5
	add_child(_photo)
	_small = create_tween()
	var t := _small.set_trans(PHOTO_TRANS).set_ease(PHOTO_EASE)
	t.tween_method(_put_photo.bind(from, screen * 0.5, Vector2(PHOTO_SMALL, 1.0), PHOTO_TILT), 0.0, 1.0, _city.look.photo_in)


func _put_photo(k: float, from: Vector2, to: Vector2, big: Vector2, tilt: Vector2) -> void:
	_photo.position = from.lerp(to, k) - _photo.pivot_offset
	_photo.scale = Vector2.ONE * lerpf(big.x, big.y, k)
	_photo.rotation_degrees = lerpf(tilt.x, tilt.y, k)


## The run's page stands under the picture: the picture lets it through, and the photo goes home to the crew.
func _clear_up() -> void:
	_clear = 0.0
	if _photo == null:
		return
	var tab: Rect2 = (get_tree().current_scene.get(&"hud") as HudBar).crew_tab()
	var to := tab.get_center() if tab.has_area() else Vector2(_picture.size.x * 0.5, 0.0)
	_small = create_tween()
	var t := _small.set_trans(PHOTO_TRANS).set_ease(PHOTO_EASE)
	t.tween_method(_put_photo.bind(_photo.position + _photo.pivot_offset, to, Vector2(1.0, tab.size.y / _photo.size.y if tab.has_area() else PHOTO_SMALL), Vector2(PHOTO_TILT.y, 0.0)),
		0.0, 1.0, _city.look.photo_out)


func _across() -> void:
	there.emit()
	if brings != null:  # the photo is the city's from here: the same World is under the picture, nothing to fade
		queue_free()
	else:
		_clear_up()


# --- Home ---------------------------------------------------------------------------------------

## Out by the window, as the way out of a room goes (`RoomPassage`), without the street's page: `t` runs 0..1. It starts where the camera is, on a way
## in or out too.
func _show_leaving(t: float) -> void:
	var cfg := StreetRouteConfigData.shipped().passages
	var plan: Dictionary = cfg[RoomPassage.OUT]
	var near := _left_at * RoomPath.go_out(_part(plan["camera"], t))
	_leaves.passage_camera(near)
	_leaves.passage_light(lerpf(1.0, float(cfg["common"]["arrive_energy"]), near))
	var p := _part(plan["power"], t)
	_leaves.passage_power(_left_cut * (1.0 if p <= 0.0 else (0.5 if p < 1.0 else 0.0)))
	var light := _left_light.lerp(Palette.NO_TINT, _part(plan["pool"], t))
	_picture.modulate = Color(light, _picture.modulate.a)


## The camera is in the street. It stays as it is, the room lit in its window, until the camera is home.
func _in_street(view: WorldRouteView) -> void:
	_take_down = view.ground().leave_standing()


static func _part(span: Array, t: float) -> float:
	return clampf(inverse_lerp(float(span[0]), float(span[1]), t), 0.0, 1.0)


## A press on the way out of a room is for the whole way: the screen that would hear it stands still.
func _input(event: InputEvent) -> void:
	if _leaves == null or not MotionSkip.is_press(event):
		return
	get_viewport().set_input_as_handled()
	_pressed = true
	if _to == "":
		complete_motion()


func _fly_home() -> void:
	_picture.visible = false  # the World itself is under the title
	if not Fx.saved_failed and Motion.animating():
		_word = _saved()
	_run = CameraRun.start(self, _city.from_run(_route.site) if _route != null else _city.to_title(), _show_home)
	_run.ended.connect(_home, CONNECT_ONE_SHOT)
	_leaves = null
	if _pressed and _run.running():
		_run.end()


func _show_home(p: WorldPose) -> void:
	_city.show_from(p)
	if _word == null:
		return
	var w := _city.world
	var screen := _picture.get_viewport_rect()
	var at := w.pixel(w.at(CityViewModel.HOME))
	if not _word.visible and at.is_finite() and screen.has_point(at):
		_word.visible = true
		_word.create_tween().tween_property(_word, ^"visible_ratio", 1.0, WORD_IN)
	if _word.visible and at.is_finite():  # at our house, and at last where quitting says it too
		var near := smoothstep(_city.look.run_pitch, _city.title.pitch, p.pitch)
		_word.position = (at + WORD_OFF).lerp(screen.size * _city.look.quit_says_at, near).clamp(Vector2.ZERO, screen.size - _word.size - WORD_EDGE)


func _home(_skipped: bool) -> void:
	_clear_street()
	if _word != null:
		Fx.saved_queued = false  # it has been said, at our house
	_now = null  # BREACH may be pressed again
	landed.emit()
	if _word == null:
		queue_free()
		return
	_small = create_tween()
	var t := _small
	t.tween_interval(WORD_STAYS)
	t.tween_property(_word, ^"modulate:a", 0.0, WORD_IN)
	t.tween_callback(queue_free)


func _saved() -> Label:
	var l := Label.new()
	l.text = "> SAVED"
	l.add_theme_font_override(&"font", Palette.mono())
	l.add_theme_font_size_override(&"font_size", EdgeLayer.LOOK.said_px)
	l.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	l.add_theme_color_override(&"font_outline_color", Palette.INK)
	l.add_theme_constant_override(&"outline_size", WORD_OUTLINE)
	l.visible_ratio = 0.0
	l.visible = false
	add_child(l)
	return l


# --- The change of scene ------------------------------------------------------------------------

func _change(scene: String, then: Callable) -> void:
	_picture.visible = true
	_picture.modulate = Palette.NO_TINT
	_to = scene
	_then = then
	RunManager.change_scene(scene)
	if not RunManager.scene_switching_enabled:
		queue_free()


func _process(delta: float) -> void:
	if is_instance_valid(_run) and _run.running() and _route != null and _goal != null and _city.world.street.is_done():
		_run.go_on()
	if _to != "":
		_waited += delta
		if not _there():
			return
		_seen += 1
		if _seen > DRAWN:
			_to = ""
			_then.call()
	elif _clear >= 0.0:
		_clear += minf(delta, EdgeLayer.LOOK.longest_step)
		_picture.modulate.a = 1.0 - smoothstep(0.0, CLEAR, _clear)
		if _clear >= maxf(CLEAR, _city.look.photo_out) or not Motion.animating():
			queue_free()


## The next screen is there and ready to be seen.
func _there() -> bool:
	var now := get_tree().current_scene
	if now == null or now.scene_file_path != _to:
		return false
	return _waited > LONGEST or not now.has_method(&"arrival_ready") or now.call(&"arrival_ready")
