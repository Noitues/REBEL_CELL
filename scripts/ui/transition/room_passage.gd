class_name RoomPassage
extends Control
## Plays the way into a room and the way out of it (storyboard group "rooms": C1, C3, C5, C6, C8, D2) over a kept `StreetRouteView`:
## the camera, the street's power, the room's answer, the pencil, and the room's back door (`RoomDoor`) that opens onto the page.
## Its keyframes are `StreetRouteConfigData.passages`, its length is the passage's `ui_motion.tres` entry. The scene that owns both
## swaps the page when `page_due` comes: behind the shut door on the way in, and on the way out when the room has closed over it.
##
## Presses. In: any press ends it and is used up (it must not play a card unseen). Out: a number key ends it AND picks that room, so
## leaving a room and picking the next one is one movement; any other press only ends it. A press for the pause menu never ends a
## way out: the camera stands while the menu is open and goes on after it (docs/storyboards/transitions/group_panels.md, 5).
## Reduce effects, headless, the entry switched off: `page_due` and `ended` at once. View only: it changes no game state.

## The page has to be swapped now (once per passage, on every path).
signal page_due
## The passage is over (`skipped`: by a press).
signal ended(skipped: bool)
## How much of the street page's own windows shows (0..1).
signal ui_changed(k: float)
## The door stands open: what is behind it may begin (a fight deals its hand). Once, on a way in with a door that was not skipped.
signal opened
## An elite stands in the open door: its wheel `foe` times its size, everything else at `level` of its light (1, 1 = the fight).
signal elite_stands(foe: float, level: float)
## The elite's word lands on the fight.
signal elite_named
## How far the leaving page has dropped out of the picture (0..1).
signal page_drops(k: float)

enum Way { IN, OUT }
## The passage per room kind (derive kinds) on the way in; an elite's own is `in_elite`. A terminal has none: its event is paper laid
## on the street (edge C4, not this group's).
const IN_OF := {"router": "in_fight", "server_rack": "in_rack", "mainframe": "in_shop", "rest": "in_still",
	"workshop": "in_still", "cache": "in_still"}
const OUT := "out"
## The leaves fall shut: slow off the frame, fastest where they meet.
const SHUT_POWER := 1.4
const OUT_WON := "out_won"

var view: StreetRouteView = null
var room := ""
var way: int = Way.IN
var id := ""
var playing := false
var door: RoomDoor = null
## Returns true while the page behind the door is not ready to be seen (the door stays shut for it, at most `common.wait_s`).
var page_waits: Callable = Callable()
## The controls whose press leaves a way out running (the top bar: its menus open over a standing camera).
var hold_for: Control = null

var _plan: Dictionary = {}
var _common: Dictionary = {}
var _t := 0.0
var _scale := 1.0
var _total := 0.0
var _waited := 0.0
var _page_sent := false
var _opened := false
var _named := false
## The camera has stood at the wall for a frame: the street's picture shows the shut door the leaves are cut from.
var _at_wall := false
var _kind := RoomDoor.Kind.NONE
var _light := Color.WHITE


func _init() -> void:
	name = "RoomPassage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(self)


## The passage into a room of derive kind `kind` ("" = none).
static func way_in_of(kind: String, elite: bool) -> String:
	return "in_elite" if elite and kind == "router" else String(IN_OF.get(kind, ""))


## True when passage `p_id` would play now (it animates, and the city can be drawn).
static func plays(p_id: String) -> bool:
	return p_id != "" and Motion.live(StringName(StreetRouteConfigData.shipped().passages[p_id]["motion"]))


## Plays `p_id` for room `p_room` on `p_view` (awake). `top_px` is the top bar's band, kept free of the door.
func start(p_view: StreetRouteView, p_room: String, p_id: String, top_px: float) -> void:
	view = p_view
	room = p_room
	id = p_id
	way = Way.OUT if id.begins_with(OUT) else Way.IN
	var cfg := StreetRouteConfigData.shipped()
	_plan = cfg.passages[id]
	_common = cfg.passages["common"]
	var kind := String(view.data.rooms()[room]["kind"])
	if _plan.has("door") or _plan.has("shut"):
		_kind = int((cfg.rooms["doors"] as Dictionary).get(kind, 0)) as RoomDoor.Kind
	var rgb: Array = cfg.rooms["walked_light"] if way == Way.OUT else cfg.rooms["colors"][kind]
	_light = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	door = RoomDoor.new()
	door.top_px = top_px
	add_child(door)
	view.passage_begin(room, way == Way.IN)
	if not plays(id):
		_finish(false)
		return
	_total = Motion.seconds(StringName(_plan["motion"]))
	_scale = _total / maxf(Motion.entry(StringName(_plan["motion"])).duration, 0.001)  # keyframes are at 1x speed
	playing = true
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
	# The page is built behind the shut door; the door opens on it, never on an empty screen.
	if _page_sent and _plan.has("door") and _t >= _at("door", 0) and page_waits.is_valid() and _waited < float(_common["wait_s"]) and bool(page_waits.call()):
		_waited += delta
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
	# The page that is leaving works nothing any more, and nothing on the one behind the door has been seen yet.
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
	if not _page_sent and _t >= _at("page", 0) and way == Way.IN and not _at_wall:
		_at_wall = true
	elif not _page_sent and _t >= _at("page", 0):
		_send_page()
		if not playing or not is_instance_valid(view):
			return
	if way == Way.IN:
		_apply_in()
	else:
		_apply_out()


func _apply_in() -> void:
	var ui := _span("ui")
	ui_changed.emit(1.0 if _page_sent else 1.0 - ui)  # the same host holds the street's windows and then the room's page
	view.passage_marks(1.0 - ui, 1.0, 1.0)
	if not _page_sent or _kind == RoomDoor.Kind.NONE:
		var u := 1.0 if _at_wall else RoomPath.go_in(_span("camera"))
		view.passage_camera(u)
		view.passage_power(lerpf(1.0, float(_common["push_power"]), minf(1.0, u * 3.0)))
		view.passage_light(lerpf(float(_common["answer_energy"]), float(_common["arrive_energy"]), NetrunCameraRig.ease(u)))
	if _plan.has("dim"):
		var d := _span("dim")
		var level := 1.0 if d <= 0.0 else (0.6 if d < 0.5 else float(_common["still_level"]))
		view.modulate = Color(level, level, level)
	if _plan.has("floors") and not _page_sent:
		# The building goes on floor by floor from the street up, in hard steps.
		view.passage_floors(_span("floors"))
	if door.visible:
		if _plan.has("dark"):
			_apply_elite()
		var o := NetrunCameraRig.ease(_span("door"))
		var through := clampf((_t - _at("door", 0)) / maxf(_total - _at("door", 0), 0.0001), 0.0, 1.0)
		door.set_open(o, float(_common["door_open"]), lerpf(1.0, float(_common["door_zoom"]), NetrunCameraRig.ease_out(through)), 1.0 if o > 0.0 else 0.0)
		if (o >= 1.0 if not _plan.has("hand") else _t >= _at("hand", 0)) and not _opened:
			_opened = true
			opened.emit()


## The elite's heartbeat: the light goes out, a red slit with the crown stands in the seam; then the leaves are thrown open with one
## knock and its wheel stands there alone, too big; it settles, our side lights up in two steps, its word lands.
func _apply_elite() -> void:
	var dark := _t >= _at("dark", 0) and _t < _at("dark", 1)
	door.set_dark(float(_plan["dark_level"]) if dark else 1.0, 1.0 if dark else 0.0, Palette.HARM)
	var kick := _span("knock")
	door.position = Vector2(0.0, float(_plan["knock_px"]) * (1.0 - kick) * cos(kick * TAU * 2.0)) if kick > 0.0 and kick < 1.0 else Vector2.ZERO
	var lit := _span("light")
	var rest := float(_plan["rest_level"])
	elite_stands.emit(lerpf(float(_plan["foe_scale"]), 1.0, NetrunCameraRig.ease_out(_span("settle"))), rest if lit <= 0.0 else (lerpf(rest, 1.0, 0.5) if lit < 1.0 else 1.0))
	if not _named and _t >= _at("sticker", 0):
		_named = true
		elite_named.emit()


func _apply_out() -> void:
	if not _page_sent:
		# The door closes over the page (it stood open, out of the picture).
		if _plan.has("shut"):
			if not door.visible and _t > 0.0:
				door.show_from(view, _kind if _kind != RoomDoor.Kind.NONE else RoomDoor.Kind.LEAVES, _light, view.passage_boost())
			var s := _span("shut")
			door.set_open(1.0 - pow(s, SHUT_POWER), float(_common["door_open"]), lerpf(1.06, 1.0, s), 1.0 - s)
		ui_changed.emit(1.0)
		if _plan.has("drop"):
			var d := _span("drop")
			page_drops.emit(d * d)
		view.passage_power(float(_common["push_power"]))
		view.passage_light(float(_common["leave_energy"]))
		return
	door.visible = false
	var near := RoomPath.go_out(_span("camera"))
	view.passage_camera(near)
	view.passage_light(lerpf(1.0, float(_common["leave_energy"]), near))
	# The street's power comes back in two hard steps.
	var p := _span("power")
	view.passage_power(float(_common["push_power"]) * (1.0 if p <= 0.0 else (0.5 if p < 1.0 else 0.0)))
	ui_changed.emit(_span("ui"))
	var pop := _span("pop")
	view.passage_marks(1.0 if _t >= _at("ring", 0) else 0.0, _span("link"), 0.0 if pop <= 0.0 else minf(1.0, pop * 1.6) * (1.0 + 0.25 * sin(PI * pop)))


func _send_page() -> void:
	if _page_sent:
		return
	_page_sent = true
	if way == Way.IN:
		if _kind != RoomDoor.Kind.NONE and playing:
			door.show_from(view, _kind, _light, view.passage_boost())
			door.set_open(0.0, float(_common["door_open"]), 1.0, 0.0)
	page_due.emit()
	if way == Way.OUT and is_instance_valid(view):
		view.passage_find_street()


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
	if door != null:
		door.visible = false
	_send_page()
	if view != null and is_instance_valid(view):
		view.passage_end()
	ui_changed.emit(1.0)
	ended.emit(skipped)
	queue_free()
