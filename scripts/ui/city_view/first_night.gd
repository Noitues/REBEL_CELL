class_name FirstNight
extends Control
## A new campaign begins (docs/storyboards/transitions/A3_first_night.md), one take over the one city: the lights go out, our house comes on, our
## districts, then all the rest is theirs; up to REST, where the first upgrade is chosen; then the first ways out, the end of the way, the crew.
##
## Use: put it over an opened `CityView` on the `World`, `begin`; on `asks` open the choice; `chosen` with what was picked; on `ended` the view is live. Its words
## stay until the first place is picked, then it frees itself. A press ends the part that runs. It changes nothing but the picture.
##
## In the game the choice is a page of its own, so the take is played by two of these: `rise` over the World alone (`RunBridge.first_night`), up to `asks`;
## then the first operative is chosen; then the map opens, and `over` plays the morning on it.

## Our house waits for the first upgrade: open the choice.
signal asks
## The city is the player's; `skipped`: a press ended it.
signal ended(skipped: bool)

enum Part { NONE, NIGHT, CHOICE, MORNING, WORDS }

const US := "US"
const THEIRS := "THEIRS"
const BEGIN := "START HERE"
const END := "END THERE"
const POWERS := 5
## Farther than any district (metres).
const FAR := 9000.0
const HAND_UNDER := 210.0
## How an arrow to a place may be bent, the first that runs over no name.
const BENDS: Array[float] = [1.0, 2.0, 0.0, -1.0]

## Tests and labs: played whatever the look data says.
static var forced := false
## A campaign was started and its map has not been shown yet; whether it is the profile's first one.
static var waits := false
## The night of that campaign has been seen: its map opens with the morning.
static var risen := false
static var _is_first := true

var look: FirstNightLookData = load(FirstNightLookData.CONFIG_PATH)
var part := Part.NONE

var _view: CityView
var _stage: World
## Its room is the light that comes on first.
var _house: OurHouse
var _model: CityViewModel
var _first := true
var _path: CameraPath
var _t := 0.0
var _rest: WorldPose
var _home := Vector2.ZERO
var _tower := Vector2.ZERO
var _pencil: PencilSet
var _sign: Dictionary = {}
var _sign_from := Vector2.ZERO
var _border := 0.0
var _skipped := false


func _init() -> void:
	name = "FirstNight"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## True when START leads into the first night (`FirstNightLookData.on`).
static func is_on() -> bool:
	return forced or (load(FirstNightLookData.CONFIG_PATH) as FirstNightLookData).on


## START was pressed: the next map that opens on the World begins with it. `first`: the profile's first campaign.
static func expect(first: bool) -> void:
	waits = is_on()
	risen = false
	_is_first = first


## No campaign waits for its first map any more: another one is played.
static func forget() -> void:
	waits = false
	risen = false


## The map `view` has opened and the camera stood at `from` before: the first night plays over it if a new campaign waits for it (else null).
## The choice is opened on the panels of the scene; where none waits it goes on by itself. Once the night is over (`rise`) only the morning is played.
static func over(view: CityView, from: WorldPose) -> FirstNight:
	if not waits or not view.stage is World or from == null:
		return null
	waits = false
	var night := FirstNight.new()
	view.add_sibling(night)
	if risen:
		risen = false
		night.dawn(view, _is_first)
		return night
	night.asks.connect(night._offer.bind(WorldPanels.layer()))
	night.begin(view, from, _is_first)
	return night


## The one that plays over the map in `holder`, or null.
static func under_way(holder: Node) -> FirstNight:
	return holder.get_node_or_null(^"FirstNight") as FirstNight


func _offer(panels: PanelLayer) -> void:
	if WorldPanels.place() == null or WorldPanels.read(&"city").choice.get("of", &"") != &"upgrade":
		chosen({}, Vector2.ZERO)
		return
	panels.picked.connect(_offered.bind(panels), CONNECT_ONE_SHOT)
	panels.open(&"hq", &"upgrade")


func _offered(_of: StringName, _at: Variant, id: String, panels: PanelLayer) -> void:
	panels.close()
	if panels.standing():
		await panels.closed
	chosen({"of": "upgrade", "id": id} if id != "" else {}, look.picked_at)


## Starts over `view` with the camera at `from`; `first`: the profile's first campaign, with words; later ones are short.
func begin(view: CityView, from: WorldPose, first: bool) -> void:
	_put_over(view)
	_rises(view.stage as World, view.model, from, first)


## The night alone, over `world` with the ground of `model` and no map yet: it ends with `asks`, and the camera stands where the map will have it.
func rise(world: World, model: CityViewModel, from: WorldPose, first: bool) -> void:
	_is_first = first
	waits = true
	risen = true
	_rises(world, model, from, first)


## The morning alone, over the map `view` that has just opened after the first choice.
func dawn(view: CityView, first: bool) -> void:
	_put_over(view)
	_know(view.stage as World, view.model, first)
	_go(Part.MORNING)


func _know(world: World, model: CityViewModel, first: bool) -> void:
	_stage = world
	_model = model
	_first = first
	_pencil = PencilSet.under(self)
	_home = _stage.at(CityViewModel.HOME)
	_tower = _stage.at(CityViewModel.THEIRS)


## The map stands still until all is told.
func _put_over(view: CityView) -> void:
	_view = view
	view.end_motion()
	view.news = true
	view.process_mode = Node.PROCESS_MODE_DISABLED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.marks.veiled = view.model.places()
	for c: Control in [view.marks, view.hand, view.line]:
		c.visible = false


func _rises(world: World, model: CityViewModel, from: WorldPose, first: bool) -> void:
	_know(world, model, first)
	_house = _stage.build_house()
	for id in _model.ours:
		_border = maxf(_border, _stage.reach(id, _home))
	_rest = _stage.on_slant(_stage.rest(_model))
	_path = CameraPath.new(from)
	if first:
		_path.to(before_us(), look.back_seconds).rest(look.stand_seconds).to(_rest, look.up_seconds)
	else:
		_path.to(_rest, look.later_seconds)
	_stage.set_spots([])
	_stage.set_fires([])
	_stage.show_from(from)  # `rest` moves the camera to measure
	_go(Part.NIGHT)


## Low before our house, their tower behind it.
func before_us() -> WorldPose:
	return TitleCity.new().title


## The upgrade was picked: `sign` as PanelKit draws it, `from` where it lay on the screen (px).
func chosen(sign: Dictionary, from: Vector2) -> void:
	if part != Part.CHOICE:
		return
	_sign = sign
	_sign_from = from
	_go(Part.MORNING)


func _go(next: Part) -> void:
	part = next
	_t = 0.0
	if Motion.animating() and Motion.camera_moves_allowed():
		MotionSkip.register(self)
		_show()
	else:
		_finish.call_deferred(false)


func _length() -> float:
	if part == Part.NIGHT:
		return _path.seconds() + look.ask_after
	return maxf(look.hand.y + look.hand_step * _model.crew.size(), look.line_in.y)


func _process(dt: float) -> void:
	if part == Part.WORDS and (_view.choice.site != CityViewModel.NOWHERE or _view.model != _model):
		part = Part.NONE
		_pencil.wipe_all()
		get_tree().create_timer(1.0).timeout.connect(queue_free)
	if not motion_running() or MotionSkip.pause_open(self):
		return
	_t += minf(dt, CameraRun.LOOK.longest_step) * (look.later_faster if part == Part.MORNING and not _first else 1.0)
	if _t >= _length():
		_finish(false)
	else:
		_show()


## MotionSkip: a part runs.
func motion_running() -> bool:
	return part == Part.NIGHT or part == Part.MORNING


## MotionSkip: a press ends it.
func complete_motion() -> void:
	if motion_running():
		_finish(true)


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


func _finish(skipped: bool) -> void:
	if not motion_running():
		return
	_t = _length()
	_show()
	_skipped = _skipped or skipped
	if part == Part.NIGHT:
		part = Part.CHOICE
		asks.emit()
		return
	part = Part.WORDS
	_view.marks.veiled = []
	_view.news = false
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.process_mode = Node.PROCESS_MODE_INHERIT
	_view.end_motion()
	_stage.air_from = 0.0
	_stage.end_of_lights(0.0)
	_stage.set_smoke(1.0)
	ended.emit(_skipped)


## All as it is `_t` seconds into the part.
func _show() -> void:
	_pencil.begin()
	if part == Part.NIGHT:
		var pose := _path.at(_t)
		# the lens closes on the way up and the eye goes back for it: the air thins with it, or the whole city would lie deep in it
		_stage.air_from = _far_off(pose) / pow(clampf(pose.lens / look.air_lens, 0.1, 1.0), 4.0) if pose.lens > 0.0 else 0.0
		_stage.show_from(pose)
		if _first:
			_lights(look.dark, look.ours, look.theirs)
			_say_whose()
		else:
			_lights(look.later_dark, look.later_ours, look.later_theirs)
		if _view != null:
			_view.marks.visible = _t >= _path.seconds()
			_view.marks.queue_redraw()
	else:
		_ways_out()
		_ends_there()
		_people()
	_pencil.end()
	queue_redraw()


## How far (0 to 1) `span` has gone.
func _gone(span: Vector2, late: float = 0.0) -> float:
	return clampf((_t - late - span.x) / (span.y - span.x), 0.0, 1.0)


func _lights(dark: Vector2, ours: Vector2, theirs: Vector2) -> void:
	var out := _gone(dark)
	_stage.set_end_front(FAR * out * out if out < 1.0 else 0.0)
	var up := smoothstep(0.0, 1.0, _gone(Vector2(_path.seconds() - look.up_seconds, _path.seconds())))
	var ground := {}
	var lit := lerpf(look.house_lit, _border + _stage.look.front_edge, _gone(ours)) if _house_on() else 0.0
	for id: int in _model.sites:
		var is_ours := id in _model.ours
		if out < 1.0:
			ground[id] = Vector4(1, 0, 0, 0)
			_stage.run_front(id, _home, 1e7)
			continue
		if is_ours:
			ground[id] = Vector4(0, 0, 1, 0)
			_stage.run_front(id, _home, lit)
		elif up <= 0.0:
			ground[id] = Vector4(0, 0, 1, 0)
			_stage.run_front(id, _tower, FAR * _gone(theirs), true)
		else:  # ground that is not in play yet grows darker as we rise: so the city view has it
			ground[id] = Vector4(0, 0, 0.0 if id in _model.near or _model.free.has(id) else up, 0)
			_stage.run_front(id, _tower, 0.0)
	_stage.set_cut((1.0 - up) if out >= 1.0 else 0.0)
	_stage.set_ground(ground)
	_stage.end_of_lights(lerpf(1.0, look.shut_dark, _gone(theirs)))  # near houses on ground that is not ours
	_stage.set_smoke(up * up)  # it belongs to the view from above
	_stage.set_home_light(look.house_reach, (look.house_strength * (1.0 - up)) if _house_on() else 0.0)
	_house.set_light(1.0 if _house_on() or FAR * out * out < _home.distance_to(_tower) else 0.0)
	var span := look.tower if _first else theirs
	var run := _gone(span) * POWERS
	var levels: Array[float] = []
	for i in POWERS:  # a length after the other, from the foot up
		levels.append((1.0 if out < 0.05 else clampf(run - i, 0.0, 1.0)) if _model.powers[i] else 0.0)
	_stage.core.set_levels(levels)


## Metres up to the top of their HQ.
func _tall() -> float:
	return _stage.core.top()


func _house_on() -> bool:
	if not _first:
		return _t >= look.later_ours.x
	return _t >= look.house[2] or (_t >= look.house[0] and _t < look.house[1])


func _our_window() -> Vector2:
	var w := _house.window() / _stage.look.metre
	return _stage.pixel(Vector2(w.x, w.z), w.y)


static func _far_off(pose: CityPose) -> float:
	return pose.wide * 0.5 / tan(deg_to_rad(pose.lens) * 0.5)


func _say_whose() -> void:
	var us := _our_window() + look.us_word_at
	var them := _stage.pixel(_tower, _tall() * 0.5) + look.theirs_word_at
	for w: Array in [["us", US, us, look.us_word, GreasePencilMark.Ink.PLAN], ["theirs", THEIRS, them, look.theirs_word, GreasePencilMark.Ink.THREAT]]:
		var span: Vector4 = w[3]
		if _t > span.x and _t < span.w:
			_pencil.word(w[0], w[1], w[2], UiTheme.DISPLAY, w[4], look.whose_size, _gone(Vector2(span.x, span.y)), _gone(Vector2(span.z, span.w)))


## The ring over our ground, and where it crosses the border a lamp each, with a line to it.
func _ways_out() -> void:
	var lamps := []
	var veiled: Array[int] = []
	var home := _stage.pixel(_home)
	for id in _model.places():
		var lit := clampf((_t - _crossed(id)) / look.lamp_seconds, 0.0, 1.0)
		if lit <= 0.0:
			veiled.append(id)
		var k := lit * _stage.look.lamp_rest
		_view.moves.put("lamp%d" % id, k)
		lamps.append(Vector4(_stage.at(id).x, _stage.at(id).y, _stage.look.lamp_reach, k))
		var to := _stage.pixel(_stage.at(id))
		if _gone(look.lines) > 0.0:
			_pencil.stroke("way%d" % id, [_way(home, to, _view.marks.names())], GreasePencilMark.Ink.PLAN, _gone(look.lines), 0.0, false, id)
	_view.marks.veiled = veiled
	_view.marks.visible = true
	_view.marks.queue_redraw()
	_stage.set_spots(lamps)
	if _first and _gone(look.start_word) > 0.0:
		_pencil.word("begin", BEGIN, home + look.start_word_at, UiTheme.DISPLAY, GreasePencilMark.Ink.PLAN, 1.0, _gone(look.start_word))
		if _gone(look.lines) > 0.0:  # it ends on our house, as the ring ends on theirs
			var from := home + look.start_word_at - Vector2(PencilSet.word_size(BEGIN, UiTheme.DISPLAY).x * 0.5 + look.start_line_gap, 0)
			_pencil.stroke("begins", [_arrow(from, home + look.start_line_to, 1.0)], GreasePencilMark.Ink.PLAN, _gone(look.lines))


## When the ring reaches place `id`.
func _crossed(id: int) -> float:
	return lerpf(look.ring.x, look.ring.y, clampf(_home.distance_to(_stage.at(id)) / _ring_end(), 0.0, 1.0))


func _ring_end() -> float:
	var far := 1.0
	for id in _model.places():
		far = maxf(far, _home.distance_to(_stage.at(id)))
	return far


## The arrow from our house at `home` to the place at `to`. A place's name stands to its right: from there it comes in over it, or else under it, bent so
## that it runs over none of the `names` if it can.
func _way(home: Vector2, to: Vector2, names: Array[Rect2]) -> PackedVector2Array:
	var way := home.direction_to(to)
	var a := home + way * look.line_off
	var ends: Array[Vector2] = [to - way * look.line_off]
	if way.x <= 0.0:
		ends = [to + look.line_over, to + look.line_over * Vector2(1, -1)]
	var first := PackedVector2Array()
	for b in ends:
		for bend in BENDS:
			var out := _arrow(a, b, bend)
			if not names.any(func(n: Rect2) -> bool: return Array(out).any(func(p: Vector2) -> bool: return n.has_point(p))):
				return out
			if first.is_empty():
				first = out
	return first


## An arrow from `a` to `b`, bent upwards, `bend` times as far as the look data says (below 0: downwards).
func _arrow(a: Vector2, b: Vector2, bend: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).orthogonal() * look.line_bend
	if side.y > 0.0:  # upwards, off the names
		side = -side
	side *= bend
	for i in 13:
		var k := i / 12.0
		out.append(a.lerp(b, k) + side * sin(k * PI))
	var back := (out[10] - b).normalized() * 13.0
	out.append_array([b + back.rotated(0.55), b, b + back.rotated(-0.55)])
	return out


func _ends_there() -> void:
	if not _first:
		return
	var foot := _stage.pixel(_tower)
	var top := _stage.pixel(_tower, _tall())
	var tall := (foot.y - top.y) * 0.5
	var mid := (foot + top) * 0.5
	if _gone(look.loop) > 0.0:
		_pencil.circle("end", mid, Vector2(tall * 0.3, tall) + look.loop_room, GreasePencilMark.Ink.THREAT, 7, _gone(look.loop))
	if _gone(look.end_word) > 0.0:
		_pencil.word("end_word", END, mid + look.end_word_at, UiTheme.DISPLAY, GreasePencilMark.Ink.THREAT, 1.0, _gone(look.end_word))


func _people() -> void:
	var hand := _view.hand
	hand.visible = _t > look.hand.x
	hand.position.y = HAND_UNDER * (1.0 - CameraPath.eased(&"answer", _gone(Vector2(look.hand.x, look.hand.x + 0.2))))
	for i in _model.in_hand().size():
		_view.moves.put("p%d" % i, CameraPath.eased(&"answer", _gone(look.hand, i * look.hand_step)))
	hand.arrange()
	_view.line.visible = _t > look.line_in.x
	_view.line.position.y = -90.0 * (1.0 - CameraPath.eased(&"answer", _gone(look.line_in)))
	_view.line.queue_redraw()


func _draw() -> void:
	var home := _stage.pixel(_home) if _stage != null else Vector2.ZERO
	var seat := home + Vector2(24, -22)
	if _view != null and (part == Part.CHOICE or (part == Part.NIGHT and _t >= _path.seconds())):  # here you may choose
		ChoiceMark.draw(self, seat)
	if part != Part.MORNING:
		return
	var out := _gone(look.ring)
	if out > 0.0 and out < 1.0:
		_ring(_ring_end() * out, 1.0 - out * 0.6)
	if not _sign.is_empty() and out < 0.5:
		var k := CameraPath.eased(&"travel", _gone(look.fly))
		var slap := 1.0 + 0.25 * sin(clampf((_t - look.fly.y) / 0.1, 0.0, 1.0) * PI)
		var at := _sign_from.lerp(seat, k) - Vector2(0, sin(k * PI) * 40.0)
		PanelKit.sign(self, _sign, at, lerpf(look.fly_size.x, look.fly_size.y, k) * slap)


## A circle on the ground round our house, `metres` wide, its edge torn.
func _ring(metres: float, strong: float) -> void:
	var line := PackedVector2Array()
	for i in 97:
		var turn := TAU * (i % 96) / 96.0
		var torn := 1.0 + 0.05 * (RaidBoardEffects.luck(i % 96 + 11) - 0.5)
		line.append(_stage.pixel(_home + Vector2.from_angle(turn) * metres * torn))
	draw_polyline(line, Palette.VINYL_EXTRUDE, 9.0 * strong, true)
	draw_polyline(line, Palette.CELL_PINK, 5.0 * strong, true)
