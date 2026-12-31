class_name RaidBoardOpening
extends RaidBoardPart
## The board arrives (board raid_open): the city turns into their table with only the raided site marked, then one thing after another says who
## comes, on which way, for which site and what they are after. The crew and the hand slide in with the order: a click on them shows all and takes it. Its cue lists and numbers are in
## content/config/raid_shots/clock.tres. A press shows the end state, and does nothing else. It plays when the board is opened with `arrive`, or
## after `from_city`; else the board is simply there.

const OPENING := &"OPENING"
const OPENING_LATER := &"OPENING_LATER"
const OPENING_LAST := &"OPENING_LAST"
const FROM_CITY := &"FROM_CITY"
const FROM_CITY_LATER := &"FROM_CITY_LATER"
const ALL: Array[StringName] = [RaidBoardMarks.ROUTES, RaidBoardMarks.RINGS, RaidBoardMarks.PLACES, RaidBoardMarks.PIECES, RaidBoardMarks.POSTS]
const EVERY_SITE := -1

## The next raid that is opened (without `arrive`) goes on where the way here from the city ended: the camera is there, and the order with its
## stamp, their line, the crosshair and the site's name are on the board already.
var from_city := false
## Where the camera of the city stood before `open(…, true)`; null: as the look says. Used once.
var from_pose: CityIsoCamera
var _playing := false
var _stands := false  # the first frame of this raid is on the board
var _continues := false  # it goes on from the city's own way here
var _pressed := false  # its end state was asked for while the camera was on its way
var _light := false  # the order is what counts: it is not dimmed yet
var _t: Dictionary = {}  # what plays -> seconds since it began
var _takes: Dictionary = {}  # what plays -> seconds it takes
var _knocks: Dictionary = {}  # raided site -> seconds since its crosshair was knocked
var _them: Array[int] = []  # the units that stand at their start, in the order they appear
var _seen: Dictionary = {}  # panel -> whether it is there at the end
var _homes: Dictionary = {}  # panel -> where it stands
var _tilt := 0.0
var _sheets := RaidBoardSheets.new()
var _shield := Control.new()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:  # no raid was opened: the layers never came on the board
		if is_instance_valid(_sheets) and _sheets.get_parent() == null:
			_sheets.free()
		if is_instance_valid(_shield) and _shield.get_parent() == null:
			_shield.free()


## Its two layers over the map. Not in `_ready`: the board that joins its own parts is still being set up then and takes no children.
func _lay() -> void:
	if _sheets.get_parent() != null:
		return
	view.add_child(_sheets)
	_sheets.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shield.name = "Shield"
	_shield.visible = false
	_shield.gui_input.connect(_on_shield)
	view.add_child(_shield)
	_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func opening(_model: RaidBoardModel) -> void:
	_lay()
	_playing = false
	_stands = false
	_clear()
	_continues = from_city and not Settings.reduce_motion
	from_city = false
	view.stage.arrive_pose = from_pose
	from_pose = null
	if _continues:  # nothing is wiped that was never there
		view.marks.missing = ALL.filter(func(what: StringName) -> bool: return what != RaidBoardMarks.ROUTES)
		view.marks.route.drawn = 1.0


## Whether the raid is still being laid out: the hand is not there yet.
func plays() -> bool:
	return _playing


func shown(_before: Dictionary, _frame: Dictionary, _jump: bool) -> void:
	_stands = true
	if _playing:  # the raid goes on before it was all there; the view has put the panels where they are now
		_seen.clear()
		_finish()
	elif _continues:
		_continues = false
		_hide([view._paper])
		view._paper.modulate.v = view.look.rest_light
		_begin(FROM_CITY if _is_first() else FROM_CITY_LATER)


func coming(share: float) -> void:
	if not _stands:  # the way in of the raid before is over
		return
	if not _playing:
		_hide([])
	view.marks.modulate.a = 1.0
	view._hud.modulate.a = 1.0
	view.marks._pencil.visible = false
	if share < 1.0 or _pressed:
		return
	view.marks._pencil.visible = true
	var last := (view.model.data["targets"] as Array).size() > 1
	_begin(OPENING_LAST if last else (OPENING if _is_first() else OPENING_LATER))


func advance(delta: float) -> void:
	if not _playing:
		return
	if _light:
		view._paper.modulate.v = 1.0
	_sheets.advance(delta)
	for what: String in _t.keys():
		_t[what] = float(_t[what]) + delta
		var share := clampf(float(_t[what]) / maxf(float(_takes[what]), 0.001), 0.0, 1.0)
		_move(what, share)
		if share >= 1.0:
			_t.erase(what)
	for i: int in _knocks.keys():
		_knocks[i] = float(_knocks[i]) + delta
		var share := clampf(float(_knocks[i]) / _n(&"OPEN_KNOCK_SECONDS"), 0.0, 1.0)
		view.marks.crosses[i] = lerpf(_n(&"OPEN_KNOCK_FROM"), 1.0, share)
		if share >= 1.0:
			_knocks.erase(i)
			view.marks.crosses.erase(i)


func cue(q: Dictionary) -> void:
	if not _playing:
		return
	match q.get("what", ""):
		"paper":
			view._paper.visible = true
			_light = true
			_start("paper", _n(&"SLAP_SECONDS"))
		"stamp":
			view._paper.paper.stamp_slot.visible = true
			_start("stamp", _n(&"STAMP_SECONDS"))
		"them":
			_light = false
			_start("them", _n(&"POP_SECONDS") + _n(&"POP_APART") * maxi(0, _them.size() - 1))
		"line":
			_light = false
			view.marks.missing.erase(RaidBoardMarks.ROUTES)
			view.marks.route.drawn = 0.0
			_start("line", float(q["takes"]))
		"knock":
			var only := int(q.get("site", EVERY_SITE))
			for i in (view.model.data["targets"] as Array).size():
				if only == EVERY_SITE or only == i:
					_knocks[i] = 0.0
					view.marks.crosses[i] = _n(&"OPEN_KNOCK_FROM")
		"stack":
			_send_sheets(float(q["takes"]))
		"crew":
			for c: Control in _sliding():
				c.visible = _seen.get(c, false)
			_start("crew", _n(&"SLIDE_SECONDS"))
		"post":  # the one at the raided site; the others lie elsewhere
			view.marks.missing.erase(RaidBoardMarks.POSTS)
		"sites":
			view.marks.missing.clear()
			view.marks.lay()
		"ready":
			_finish()


## A press while it plays shows all of it, and is not for anybody else.
func pressed() -> bool:
	if not _playing:
		return false
	_pressed = true
	view.settle()
	_finish()
	view.cues.stop()
	view.played_out.emit()
	return true


func _input(e: InputEvent) -> void:
	if _playing and e is InputEventKey and not e.is_echo() and e.is_action_pressed(&"ui_accept"):
		pressed()
		get_viewport().set_input_as_handled()


## Whether this campaign has not opened a raid before; from now on it has.
func _is_first() -> bool:
	var known := view.event.seen.has(String(OPENING))
	if not known:
		view.event.seen.append(String(OPENING))
	return view.event.force == RaidBoardEvent.Length.FIRST if view.event.force >= 0 else not known


func _begin(list: StringName) -> void:
	view.cues.begin(view.look.list(list))


## Nothing is on the board but the raided sites, and `stays` of the panels.
func _hide(stays: Array[Control]) -> void:
	_playing = true
	_pressed = false
	_shield.visible = true
	_shield.move_to_front()
	if not stays.has(view._paper):
		view.marks.missing = ALL.duplicate()
	_them.clear()
	view.marks.sizes.clear()
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["corner"]) >= 0 and not u["out"]:
			_them.append(int(u["id"]))
			view.marks.sizes[int(u["id"])] = 0.0
	_them = appearing(view.marks.frame())
	_seen.clear()
	_homes.clear()
	for c: Control in [view._paper, view.fuse, view.go] + _sliding():
		_seen[c] = c.visible
		_homes[c] = c.position
		c.visible = c.visible and stays.has(c)
	_tilt = view._paper.rotation
	view._paper.paper.stamp_slot.visible = stays.has(view._paper)
	view.marks.lay()


## The units of `frame` on the map as they appear: the scout first.
static func appearing(frame: Dictionary) -> Array[int]:
	var scouts: Array[int] = []
	var others: Array[int] = []
	for u: Dictionary in frame["units"]:
		if int(u["corner"]) >= 0 and not u["out"]:
			(scouts if u["kind"] == "SCOUT" else others).append(int(u["id"]))
	IdSort.sort_ids(scouts)
	IdSort.sort_ids(others)
	scouts.append_array(others)
	return scouts


func _start(what: String, takes: float) -> void:
	_t[what] = 0.0
	_takes[what] = takes
	_move(what, 0.0)


## `what` is `share` (0 to 1) of its way there.
func _move(what: String, share: float) -> void:
	match what:
		"paper":  # it comes down flat, and stays where it lands
			view._paper.scale = Vector2.ONE * lerpf(_n(&"SLAP_FROM"), 1.0, share * share)
			view._paper.rotation = _tilt + (1.0 - share * share) * _n(&"SLAP_TILT")
		"stamp":
			var slot := view._paper.paper.stamp_slot
			slot.pivot_offset = slot.size * 0.5
			slot.scale = Vector2.ONE * lerpf(_n(&"STAMP_FROM"), 1.0, share * share)
		"them":
			var t := share * float(_takes[what])
			for i in _them.size():
				var s := (t - i * _n(&"POP_APART")) / _n(&"POP_SECONDS")
				if s >= 1.0 or share >= 1.0:
					view.marks.sizes.erase(_them[i])
				elif s >= 0.0:
					view.marks.sizes[_them[i]] = lerpf(_n(&"POP_FROM"), 1.0, s)
		"line":
			view.marks.route.drawn = share
			view.marks.lay()
		"stack":
			var from := _n(&"SHEET_SECONDS") / float(_takes[what])
			view.fuse.fill(clampf((share - from) / maxf(1.0 - from, 0.001), 0.0, 1.0))
		"crew":
			var off := pow(1.0 - share, 2.0)
			for c: Control in _sliding():
				var by: float = -view.crew.covers().x - RaidBoardView.EDGE * 2.0 if c == view.crew else view.size.x - view._hand_x() + RaidBoardView.EDGE
				c.position = (_homes[c] as Vector2) + Vector2(by * off, 0)


## What they are after leaves the raided sites, sheet by sheet, and builds the stack from its left.
func _send_sheets(takes: float) -> void:
	view.fuse.visible = _seen.get(view.fuse, false)
	view.fuse.fill(0.0)
	_start("stack", takes)
	var many := int(_n(&"SHEETS"))
	var each := _n(&"SHEET_SECONDS")
	for g: Dictionary in view.model.data["targets"]:
		var from := view.stage.pixel(view.model.corners[int(g["corner"])])
		for i in many:
			var share := float(i) / maxi(1, many - 1)
			_sheets.fly(from, view.fuse.position + view.fuse.place_of(share), share * (takes - each), each)


## The panels that come in from the sides at the end.
func _sliding() -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in [view.crew, view._hand, view.page_tab, view._carried, view._extra]:
		if c != null:
			out.append(c)
	return out


## All of it is on the board.
func _finish() -> void:
	if not _playing:
		return
	_playing = false
	_clear()
	view.marks._pencil.visible = true
	view._paper.paper.stamp_slot.visible = true
	view._paper.paper.stamp_slot.scale = Vector2.ONE
	view._paper.scale = Vector2.ONE
	view._paper.rotation = _tilt
	view.fuse.fill(1.0)
	for c: Control in _homes:
		if is_instance_valid(c) and c != view.go:
			c.position = _homes[c]
	for c: Control in _seen:
		if is_instance_valid(c):
			if c == view.go and _seen[c] and not c.visible and not _pressed and not Settings.reduce_motion:
				view.go.slap()
			c.visible = _seen[c]
	_seen.clear()
	_homes.clear()
	view.marks.route.drawn = 1.0  # written: from here on it is as any other line
	view.marks.lay()
	view.marks.route.drawn = -1.0
	if _pressed:  # nor does the pencil write on after a press
		for mark: Node2D in view.marks._pencil.shown():
			mark.call(&"complete_motion")


func _clear() -> void:
	_t.clear()
	_knocks.clear()
	_light = false
	_sheets.clear()
	_shield.visible = false
	view.marks.missing = []
	view.marks.sizes.clear()
	view.marks.crosses.clear()
	view.marks.route.drawn = -1.0


## Any button of the mouse, or the wheel: a press.
func _on_shield(e: InputEvent) -> void:
	if view.held or not e is InputEventMouseButton or not (e as InputEventMouseButton).pressed:
		return
	var left := (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var meant := view.wanted((e as InputEventMouseButton).position) if left else RaidBoardHands.NOTHING
	pressed()
	if not left:
		return
	for c in _sliding():  # somebody who knows what they want takes it with the same click
		for b: BaseButton in c.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point((e as InputEventMouseButton).global_position):
				if b.toggle_mode:
					b.set_pressed_no_signal(not b.button_pressed)
				b.pressed.emit()
				return
	view.take(meant)


func _n(key: StringName) -> float:
	return view.look.number(key)
