class_name RoomPassage
extends Control
## Plays the way into a room and the way out of it (storyboard group "rooms": C1, C3, C5, C6, C8, D2) over the run's `StreetRouteView`:
## the camera, the street's power, the room's answer and the pencil. NO CUT (designer, 2026-12-30): the camera flies in at the window
## and stops in the room, and whatever the room is for (a fight, loot, a shop, a rest) lies over that room; it leaves by the same
## window, and what lay there stays in the room behind it (`carry`). Its keyframes are `StreetRouteConfigData.passages`, its length
## is the passage's `ui_motion.tres` entry. The scene that owns both changes the page over the room when `page_due` comes.
##
## Presses. In: any press ends it and is used up (it must not play a card unseen). Out: a number key ends it AND picks that room, so
## leaving a room and picking the next one is one movement; any other press only ends it. A press for the pause menu never ends a
## way out: the camera stands while the menu is open and goes on after it (docs/storyboards/transitions/group_panels.md, 5).
## Reduce effects, the entry switched off: `page_due` and `ended` at once, the camera in the room. View only: it changes no game state.

## The page has to be changed now (once per passage, on every path).
signal page_due
## The passage is over (`skipped`: by a press).
signal ended(skipped: bool)
## How much of the street page's own windows shows (0..1).
signal ui_changed(k: float)
## The camera stands: what the room is for may begin (a fight deals its hand). Once, on a way in with a `hand` that was not skipped.
signal opened
## The door of a fight's room: 0 it stands open, 1 it is shut and the ring on it is the lock (`shut` of a passage).
signal door_shuts(k: float)
## The page of the room comes over it: `k` of it is there (`show` of a passage).
signal page_shows(k: float)
## The page that lies over the street slides in from below it: `k` of its way (`slide` of a passage).
signal page_slides(k: float)
## An elite's room beats once: `k` 1 all of its light is red, 0 it is its own again.
signal beats(k: float)
## The light comes back on an elite: its wheel `foe` times its size, everything else at `level` of its light (1, 1 = the fight).
signal elite_stands(foe: float, level: float)
## The elite's word lands on the fight.
signal elite_named
enum Way { IN, OUT }
## The passage per room kind (derive kinds) on the way in; an elite's own is `in_elite`. A terminal has none: its event is paper laid
## on the street (edge C4, not this group's).
const IN_OF := {"router": "in_fight", "server_rack": "in_rack", "mainframe": "in_shop", "rest": "in_still",
	"workshop": "in_still", "cache": "in_still"}
const OUT := "out"

var view: StreetRouteView = null
var room := ""
var way: int = Way.IN
var id := ""
var playing := false
## The controls whose press leaves a way out running (the top bar: its menus open over a standing camera).
var hold_for: Control = null

## How much of the pencil was there when it began (none behind a page).
var _left_marks := 1.0
## The light the room was left in (a way out starts from it).
var _left_light := 1.0
## How far the room was ours when we left it: a won fight's already, any other turns ours when the camera is out of its window.
var _left_walked := 0.0
## The page that slides off the street as we go on.
var _slides: Control = null
## How much of the street's power was gone when we left.
var _left_cut := 0.0
var _plan: Dictionary = {}
var _common: Dictionary = {}
var _t := 0.0
var _scale := 1.0
var _total := 0.0
var _page_sent := false
var _opened := false
var _named := false
## What lay in the room when we left it, and where it lay on the room's back wall.
var _left: Control = null
var _left_at := Vector2.ZERO
var _left_wall := Rect2()


func _init() -> void:
	name = "RoomPassage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(self)


## The passage into a room of derive kind `kind` ("" = none). In the World (`in_world`) a terminal has one too: its page lies over the street, the
## camera stays where it is (`stays`), only this room keeps its light.
static func way_in_of(kind: String, elite: bool, in_world: bool = false) -> String:
	if in_world and kind == "terminal":
		return "in_page"
	return "in_elite" if elite and kind == "router" else String(IN_OF.get(kind, ""))


## True when passage `p_id` would play now (it animates, and the city can be drawn).
static func plays(p_id: String) -> bool:
	return p_id != "" and Motion.live(StringName(StreetRouteConfigData.shipped().passages[p_id]["motion"]))


## Plays `p_id` for room `p_room` on `p_view` (awake).
func start(p_view: StreetRouteView, p_room: String, p_id: String) -> void:
	view = p_view
	room = p_room
	id = p_id
	way = Way.OUT if id.begins_with(OUT) else Way.IN
	var cfg := StreetRouteConfigData.shipped()
	_plan = cfg.passages[id]
	_common = cfg.passages["common"]
	_left_light = view.light_now()
	_left_walked = clampf(view.rig.room_walked_of(room) / float(cfg.rooms["walked_k"]), 0.0, 1.0)
	_left_cut = view.power_cut_now()
	_left_marks = view.overlay.modulate.a
	view.passage_begin(room, way == Way.IN, _plan)
	if not plays(id):
		_finish(false)
		return
	_total = Motion.seconds(StringName(_plan["motion"]))
	_scale = _total / maxf(Motion.entry(StringName(_plan["motion"])).duration, 0.001)  # keyframes are at 1x speed
	playing = true
	WorldPanels.here(self, &"moving")  # it goes with this node
	_apply()


## Seconds played so far, and the whole length.
func elapsed() -> float:
	return _t


func total_seconds() -> float:
	return _total


## True while the camera stands because a panel is open over a way out.
func held() -> bool:
	return playing and MotionSkip.pause_open(self)


func _process(delta: float) -> void:
	if not playing or held():
		return
	_t += delta
	if _t >= _total:
		_finish(false)
	else:
		_apply()


func _input(event: InputEvent) -> void:
	if not playing or not MotionSkip.is_press(event) or MotionSkip.pause_open(self):
		return
	if motion_passes(event):
		return
	if event.is_action(&"open_settings") or way == Way.OUT and _picks(event):
		MotionSkip.complete_all(self, event)  # the screen it was going to is there; the key goes on to it
		return
	if way == Way.OUT and _page_sent:
		if MotionSkip.handle(event, self) != MotionSkip.Verdict.PASS:
			get_viewport().set_input_as_handled()
		return
	# The page that is leaving works nothing any more, and nothing on the one that comes has been seen yet.
	MotionSkip.consume(self, event)


## A number key that has a next room.
func _picks(event: InputEvent) -> bool:
	var k := event as InputEventKey
	return k != null and StreetRouteRules.option_for_key(k.keycode, options()) != ""


## The rooms that can be picked next: the run's, as the street view will show them.
var options_source: Callable = Callable()


func options() -> Array:
	return options_source.call() if options_source.is_valid() else view.run_state()["options"]


## MotionSkip: the helper contract. Whoever saw the press first, a press for the menu leaves a way out running.
func motion_running() -> bool:
	return playing


func motion_passes(event: InputEvent) -> bool:
	if way != Way.OUT:
		return false
	if event.is_action(&"open_settings"):
		return true
	var mb := event as InputEventMouseButton
	return mb != null and hold_for != null and is_instance_valid(hold_for) and hold_for.is_visible_in_tree() and hold_for.get_global_rect().has_point(mb.global_position)


func complete_motion() -> void:
	if playing:
		_finish(true)


## Keyframe `key` as a share 0..1 of its span now (0 before it, 1 after it; 1 when the passage has no such span).
func _span(key: String) -> float:
	if not _plan.has(key):
		return 1.0
	var a := _at(key, 0)
	var b := _at(key, 1)
	return clampf((_t - a) / maxf(b - a, 0.0001), 0.0, 1.0)


func _at(key: String, i: int) -> float:
	var v: Variant = _plan[key]
	return (float((v as Array)[i]) if v is Array else float(v)) * _scale


func _apply() -> void:
	if not _page_sent and _t >= _at("page", 0):
		_send_page()
		if not playing or not is_instance_valid(view):
			return
	if way == Way.IN:
		_apply_in()
	else:
		_apply_out()


func _apply_in() -> void:
	var ui := _span("ui")
	# The same host holds the street's windows and then the room's page; the bar comes with it.
	ui_changed.emit((_span("show") if _plan.has("show") else 1.0) if _page_sent else 1.0 - ui)
	view.passage_marks(minf(_left_marks, 1.0 - ui), 1.0, 1.0)
	var u := RoomPath.go_in(_span("camera"))
	view.passage_camera(u)
	# The street loses its power behind us; a room that is a place of its own (`cut`) stands in all of its colour in the end.
	var push := float(_common["push_power"])
	view.passage_power(lerpf(lerpf(1.0, push, minf(1.0, u * 3.0)), float(_plan.get("cut", push)), smoothstep(0.6, 1.0, u)))
	# A room that is lit for the page on its wall (the shop) shines on the way there (`shine` times), so that its window is no dark hole.
	view.passage_light(lerpf(float(_common["answer_energy"]), float(_common["arrive_energy"]), NetrunCameraRig.ease(u)))
	if _plan.has("shine"):
		view.passage_shine(lerpf(float(_plan["shine"]), 1.0, smoothstep(0.6, 1.0, u)))
	if _page_sent and _plan.has("slide"):
		page_slides.emit(_span("slide"))
	if _plan.has("floors"):
		# The building goes on floor by floor from the street up, in hard steps.
		view.passage_floors(_span("floors"))
	if _plan.has("shut"):
		door_shuts.emit(_span("shut"))
	if _page_sent and _plan.has("show"):
		page_shows.emit(_span("show"))
	var d := _span("dim")
	var still := float(_plan.get("still_level", _common["still_level"]))
	# From a page over the street the light comes back as the camera sets off.
	var whole := lerpf(_left_light, 1.0, minf(1.0, u * 3.0))
	var level := whole if d <= 0.0 else (lerpf(whole, still, 0.6) if d < 0.5 else still)
	view.stand_in_light(level)
	view.passage_pool(d if _plan.has("ring") else 0.0)
	if _plan.has("beat"):
		_apply_elite()
	if _plan.has("hand") and _t >= _at("hand", 0) and not _opened:
		_opened = true
		opened.emit()


## The elite's heartbeat: as the door shuts all of the room's light turns red and goes back in steps, and nothing goes dark; then its wheel, too big; it settles,
## our side lights up in two steps, its word lands.
func _apply_elite() -> void:
	beats.emit(0.0 if _t < _at("beat", 0) else snappedf(1.0 - _span("beat"), 0.25))
	if not _page_sent:
		return
	var lit := _span("light")
	var rest := float(_plan["rest_level"])
	elite_stands.emit(lerpf(float(_plan["foe_scale"]), 1.0, NetrunCameraRig.ease_out(_span("settle"))), rest if lit <= 0.0 else (lerpf(rest, 1.0, 0.5) if lit < 1.0 else 1.0))
	if not _named and _t >= _at("sticker", 0):
		_named = true
		elite_named.emit()


func _apply_out() -> void:
	var near := RoomPath.go_out(_span("camera"))
	view.passage_camera(near)
	view.passage_light(lerpf(1.0, float(_common["leave_energy"]), near))
	_lay_left(near)
	view.passage_ours(lerpf(_left_walked, 1.0, _span("ours")))
	if is_instance_valid(_slides):
		_slides.call(&"lay_in", 1.0 - _span("slide"))
	view.passage_pool(minf(view.passage_pool_now(), 1.0 - _span("pool")))
	# The room stood dimmed behind its page: its light comes back as the camera sets off.
	view.stand_in_light(lerpf(_left_light, 1.0, _span("pool")))
	# The street's power comes back in two hard steps.
	var p := _span("power")
	view.passage_power(_left_cut * (1.0 if p <= 0.0 else (0.5 if p < 1.0 else 0.0)))
	ui_changed.emit(_span("ui"))
	var pop := _span("pop")
	view.passage_marks(1.0 if _t >= _at("ring", 0) else 0.0, _span("link"), 0.0 if pop <= 0.0 else minf(1.0, pop * 1.6) * (1.0 + 0.25 * sin(PI * pop)))


## Takes `page` over from the scene: it stays lying in the room while the camera leaves, and goes with this passage.
func carry(page: Control) -> void:
	_left = page
	page.reparent(self)
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	page.pivot_offset = Vector2.ZERO
	_left_at = page.position
	_left_wall = view.passage_wall()


## Takes a page that lies over the street (it has `lay_in`) over from the scene: it slides off as the camera sets off, and goes with this passage.
func slide_off(page: Control) -> void:
	_slides = page
	page.reparent(self)
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	page.set_process_unhandled_key_input(false)
	page.set_process_input(false)


## Keeps what we left where it lay on the room's wall; from `left_out` of the way on it is too small to be seen and goes.
func _lay_left(near: float) -> void:
	if _left == null or not is_instance_valid(_left) or _left_wall.size.x <= 0.0:
		return
	var wall := view.passage_wall()
	var k := wall.size.x / _left_wall.size.x
	var out: Array = _common["left_out"]
	_left.scale = Vector2(k, k)
	_left.position = wall.position + (_left_at - _left_wall.position) * k
	_left.modulate.a = smoothstep(float(out[1]), float(out[0]), near)


## The page of the room has been asked for.
func has_sent_page() -> bool:
	return _page_sent


func _send_page() -> void:
	if _page_sent:
		return
	_page_sent = true
	page_due.emit()
	if way == Way.OUT and is_instance_valid(view):
		view.passage_find_street()


## It goes no further: the camera stays where it is, for somebody else to take it from there.
func stop_here() -> void:
	playing = false


## Ends it as if it had never played: no signal, no page (another page is taking over).
func drop() -> void:
	playing = false
	_page_sent = true
	if view != null and is_instance_valid(view):
		view.passage_end()
	queue_free()


func _finish(skipped: bool) -> void:
	playing = false
	_t = _total
	if way == Way.IN and _plan.has("shut"):
		door_shuts.emit(1.0)
	_send_page()
	if way == Way.IN and _plan.has("show"):
		page_shows.emit(1.0)
	if way == Way.IN and _plan.has("slide"):
		page_slides.emit(1.0)
	if view != null and is_instance_valid(view):
		if way == Way.IN:
			var still := float(_plan.get("still_level", _common["still_level"]))
			view.stand_in_light(still)
			view.passage_pool(1.0 if _plan.has("ring") else 0.0)
			# A press may end the way in anywhere: the room stands in the light it would have had.
			view.passage_power(float(_plan.get("cut", _common["push_power"])))
			view.passage_light(float(_common["arrive_energy"]))
			beats.emit(0.0)
		else:
			view.passage_ours(1.0)
		view.passage_end()
	ui_changed.emit(1.0)
	ended.emit(skipped)
	queue_free()
