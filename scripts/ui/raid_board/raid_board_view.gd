class_name RaidBoardView
extends Control
## The slow-burn raid screen (look B2, art ruling A-164): the real city, dimmed, under a blueprint of the raid's own
## streets, with the raid written on it. The papers stand at the sides, so the map keeps the full height. It draws
## frames (RaidBoardModel) and emits what the player does; whoever owns the rules answers with the next frame.

## START in planning, one step while they walk.
signal go_pressed
## The player did something on the map: RaidBoardHands says what a move is.
signal played(move: Dictionary)
## What the frame shows has all played out: whoever plays a raid by itself may show the next one.
signal played_out

## A combo's close look may be this much wider: it is about more than one of them.
const COMBO_ROOM := 1.35
## An event is looked at this long at least (seconds), even when everyone has left it.
const LOOKED := 1.2
## A jam is told sooner than the rest.
const JAM_STAY := 0.6
## The camera does not move for less than this (metres).
const NUDGE := 5.0
const LOOK := preload("res://content/config/raid_board_look.tres")
const CARDS := [["WALL", "ROADBLOCK"], ["JAM", "JAM"], ["FOAM", "FOAM"], ["ORDERS", "FALSE ORDERS"], ["FIRE", "CAR FIRE"], ["DARK", "BLACKOUT"]] # TR
const WALL_SAYS := "Nobody walks through it. A truck rams it open." # TR
## What can be in hand besides, and what explains it: [kind, name, its place in `extras`, group and entry of the book].
## A crowd that turns round is seen from so much further off than others: its circle stays under the bar.
const CROWD_ROOM := 1.15
## Under a container and at a JAM it begins when the camera is this far on its way (0 to 1), so no street lies empty.
const EARLY := 0.7
## The close look aims so far (metres) above what it is about, as the turn bar covers the top of the picture.
const UNDER_BAR := 14.0
const EXTRAS := [["DOUBLE", "DOUBLE UP", "double", "upgrades", "DOUBLE"], ["WIRE", "TRIPWIRES", "wire", "upgrades", "WIRES"], ["YARD", "CONTAINER", "yard", "sites", "FREIGHT"], ["REROUTE", "REROUTE", "reroute", "cards", "REWIRE"]] # TR
const EDGE := 18.0
const PAPER_W := 196.0
const FUSE_W := 560.0
const HAND_GAP := 9
## An upgrade you carry, beside the map (px).
const CARRIED := 40.0
const CARRIED_GAP := 6
## The share of the way in from the map at which the marks begin to show.
const MARKS_FROM := 0.7
## Room between the site and the two stickers of the choice (px).
const CHOICE_GAP := 320.0

var look: RaidBoardLookData = LOOK
var stage: RaidBoardStage
var marks: RaidBoardMarks
var fuse: RaidBoardFuse
var go: RaidSticker
var cards: Dictionary = {}  # kind -> RaidBoardCard
var model: RaidBoardModel
var report := RaidBoardReport.new()
var choice := RaidBoardChoice.new()
var crew: RaidBoardCrew
var pick: RaidBoardPick
var page: RaidBoardPage
var page_tab: RaidBoardPageTab
var tip := RaidBoardTip.new()
var burn := RaidBurnRow.new()
var extra_cards: Dictionary = {}  # kind -> RaidBoardCard
var _extra: GridContainer
var _hud := Control.new()
var _hand: GridContainer
var _column: RaidBoardColumn
var _paper: RaidPaper
var _frame: Dictionary = {}
var _close := Rect2()  # the part of the city (metres) the camera is on, or goes to
var _was := Rect2()  # where it pans from, when it is close already
var _pan := 1.0
var _pan_takes := 1.0  # seconds
var _ease := "both"
var _in_takes := 1.0  # seconds from the map to there, or back
## What the frame that is shown does when.
var cues := RaidBoardCues.new()
var _scene := false  # it is an event with a cue list, not a plain step
var _event_rect := Rect2()  # the event as the board frames it by itself
var _trap := -1  # the corner of the trap that goes off in it
var _idle := 0.0  # seconds since the camera is (nearly) back on the map and nobody walks
var _rests := 0.0  # seconds since the last frame played out
var _wipes := 0.0  # seconds until the pencil is wiped and the camera may go
var _go_dim := false
var _in := 0.0  # how far it is there
var _goal := 0.0
## Where what stands before the event is cut away (city metres), INF: nowhere.
var _open_on := Vector2.INF
var _peopled := false  # someone is, or was, in the picture of this event
var _stay := 0.0  # seconds until it goes back (INF: the player looks)
var _index := 0
var _waits := false  # a frame to show once the camera is there
var _report_in := INF  # seconds until the report on the raid comes
var _arrived := 1.0  # how far the way in from the map is done
var _zoom := -1  # the step of look_steps the player looks at, -1 = not looking
var _door := false  # the camera is at the site, where the raid ends
var _drag := Vector2.INF  # where the player holds the map
var _known: Array[String] = []  # the combos that are on the page
var _looked: Array[String] = []  # those the player has seen there
var _carried: VBoxContainer
var _broken_round := -1  # the turn in which a roadblock breaking had its close look
var _event := false  # the camera is at an event of its own accord: the panels make way
var _away := 0.0  # how far they are gone
var _homes: Dictionary = {}  # panel -> where it stands
var _seen_round := -1  # the turn whose first trap has had its close look


func _init(p_look: RaidBoardLookData = LOOK) -> void:
	look = p_look
	name = "RaidBoard"
	UiTheme.apply(self)
	stage = RaidBoardStage.new(look)
	marks = RaidBoardMarks.new(look, stage)
	pick = RaidBoardPick.new(look)
	page = RaidBoardPage.new(look)
	for c: Control in [stage, marks, burn, pick, _hud, report, choice, page]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in marks.get_children():
		if c is Control:
			(c as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.name = "Hud"
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice.chosen.connect(func(yes: bool) -> void: played.emit({"do": "stay", "yes": yes}))
	choice.weighed.connect(_weigh)
	add_child(tip)
	pick.picked.connect(func(id: String, drop_id: String) -> void: played.emit({"do": "pick", "id": id, "drop": drop_id}))
	pick.told.connect(_tell)
	burn.told.connect(_tell)
	burn.burned.connect(func(id: String) -> void: played.emit({"do": "burn", "card": id}))
	page.closed.connect(close_page)
	marks.raid_over.connect(func(jump: bool) -> void:
		_go_to_the_door(jump)
		_report_in = 0.0 if jump or Settings.reduce_motion else look.report_seconds
		if _report_in <= 0.0:
			_report(true))


## Opens the raid `p_model` at frame `at`; `arrive` comes from the city map, whose camera looks from the side.
func open(p_model: RaidBoardModel, at: int = 0, arrive: bool = false) -> void:
	model = p_model
	_frame = {}
	_in = 0.0
	_pan = 1.0
	_goal = 0.0
	_waits = false
	_zoom = -1
	_door = false
	_event = false
	_away = 0.0
	_seen_round = -1
	_broken_round = -1
	_in_takes = look.zoom_seconds
	_stop()
	_looked.clear()
	stage.show_raid(model, size)
	_build_hud()
	show_frame(at, true)
	_arrived = 0.0 if arrive and not Settings.reduce_motion else 1.0
	if _arrived < 1.0:
		_come(0.0)


## Shows frame `i`; `jump` without the walk from the one before.
func show_frame(i: int, jump: bool = false) -> void:
	finish(false)
	settle()
	tip.drop()
	close_page()
	var before := _frame
	report.clear()
	choice.clear()
	_report_in = INF
	_index = clampi(i, 0, model.frames.size() - 1)
	_frame = model.frames[_index]
	_know(i, jump)
	pick.clear()
	_stop()
	var ends: bool = _frame["phase"] in ["stay", "done"]
	if ends and not (_frame["result"] as Dictionary).get("late", false):
		_go_to_the_door(jump)  # with their last step
		_put(jump)
		return
	if _door and not ends:
		_door = false
		_goal = 0.0
		if jump:
			_in = 0.0
			stage.push(_close, 0.0)
	if _frame["phase"] in RaidBoardMarks.AFTER:
		_put(true)  # the raid is over: its pieces are gone, they do not go
		if _frame.has("offer"):
			pick.open(model.book, _frame, jump)
		return
	var sprung := sprung_corner(before, _frame) if not jump else -1
	var box := RaidBoardMarks.fresh_box(before, _frame) if not jump and not (_frame["combos"] as Array).is_empty() else -1
	if (sprung >= 0 or box >= 0) and not Settings.reduce_motion and wants_close_look(_frame, _seen_round):
		_seen_round = int(_frame["round"])
		_open_on = model.corners[sprung] if _is_jam(sprung) else (model.middle(box)[0] if box >= 0 and sprung < 0 else Vector2.INF)  # a highway over it is cut away
		if box >= 0:
			marks.empty_street(box)
		_begin(_shots_of(before, _frame, sprung), _event_area(model.corners[sprung] if sprung >= 0 else model.middle(box)[0], sprung), sprung)
		if _stay != INF:
			_stay = look.close_seconds * (JAM_STAY if _is_jam(sprung) else 1.0)
		return
	elif not jump and not Settings.reduce_motion and _zoom < 0:
		for q in RaidBoardHits.between(before, _frame):
			if q["kind"] != "WALL" or _broken_round == int(_frame["round"]):
				continue
			_broken_round = int(_frame["round"])
			_open_on = Vector2.INF
			_begin(&"TRAP", Rect2(model.middle(int(q["street"]))[0] - look.ram_look * 0.5, look.ram_look), -1)
			_stay = look.ram_stay
			return
	if not jump:
		var down := _event and _goal > 0.0
		if down and _stay == INF:  # the list that would have sent the camera back is over
			_stay = look.close_seconds
		cues.begin(look.shots[&"HELD" if down else &"STEP"])
		cues.know("sprung")
		_idle = 0.0
		_look_ahead()
	_put(jump)
	marks.closing = false


# --- the cue list ---------------------------------------------------------------------------

## The list of an event: that of its combo's name, else of the trap's kind when it caught somebody, else the one of any trap.
func _shots_of(before: Dictionary, now: Dictionary, sprung: int) -> StringName:
	if sprung < 0 or _is_jam(sprung):
		return &"TRAP"
	for c: Dictionary in now["combos"]:
		if String(c["word"]) != "":
			return StringName(c["word"]) if look.shots.has(StringName(c["word"])) and not marks.caught_in(before, now).is_empty() else &"TRAP"
	for t: Dictionary in before["traps"]:
		if int(t["corner"]) == sprung and look.shots.has(StringName(t["kind"])) and not marks.caught_in(before, now).is_empty():
			return StringName(t["kind"])
	return &"TRAP"


## Plays list `key` for the frame at hand: an event the board would frame as `area`, of the trap of corner `trap` (-1: none).
func _begin(key: StringName, area: Rect2, trap: int) -> void:
	_scene = true
	_trap = trap
	_event_rect = area
	_waits = true
	marks.expect(marks.frame(), _frame)
	marks.drop_combo()
	if not (look.shots[key] as Array).any(func(q: Dictionary) -> bool: return q["do"] == "hush"):
		stage.unhush()
	cues.begin(look.shots[key])
	_stay = INF if (look.shots[key] as Array).any(func(q: Dictionary) -> bool: return q["do"] == "leave") else 0.0
	_run_cues()
	_see_if_there()
	_run_cues()


func _stop() -> void:
	cues.stop()
	_scene = false
	if not _event or _goal <= 0.0:  # as long as the camera is at an event the city stays back
		stage.unhush()


## Does what is due.
func _run_cues() -> void:
	var q := cues.take()
	while not q.is_empty():
		match q["do"]:
			"look":
				_go_look(q)
			"spring":
				_spring()
			"hush":
				if float(q["by"]) > 0.0:
					stage.hush_round(_middle_of(q["look"]), q["round"], q["by"])
				else:
					stage.unhush()
			"leave":
				_stay = 0.0
				if _event and not _more_to_see():
					_leave(q.get("to", look.zoom_seconds))
			"out":
				_rests = 0.0
				played_out.emit()
				if not cues.running():
					return  # whoever listens may have begun the next one; the rest of this one goes on
		q = cues.take()


## The trap goes off: what waited for the camera is on the board.
func _spring() -> void:
	if not _waits:
		return
	_waits = false
	cues.know("sprung")
	_put(false)
	_tell_facts()


## When it reaches whom it catches.
func _tell_facts() -> void:
	if not _scene or not cues.is_so("sprung"):
		return
	var due := marks.reaches()
	cues.know("contact", due.x)
	cues.know("last", due.y)
	if cues.is_so("last") and not marks.named():
		cues.know("read")


func _see_if_there() -> void:
	if _waits and (_in >= 1.0 and _pan >= 1.0 or _open_on != Vector2.INF and minf(_in, _pan) > EARLY) and not cues.is_so("there"):
		cues.know("there")
		if _trap >= 0:
			stage.stickers.glint(_trap)


## The camera goes where cue `q` looks.
func _go_look(q: Dictionary) -> void:
	var takes: float = q.get("to", look.zoom_seconds)
	if q.has("until"):
		takes = maxf(0.0, cues.until(q["until"], takes))
	stage.safe = look.event_safe
	var area := _area_of(q)
	if _event and _goal >= 1.0 and area.position.distance_to(_close.position) < NUDGE and absf(area.size.x - _close.size.x) < NUDGE * 0.5:
		return  # it is there, but for a step
	if _goal < 1.0 or not _event:
		_go_close(area)
		_in_takes = takes
	else:
		_was = _seen()
		_close = area
		_pan = 0.0
	_pan_takes = takes
	_ease = q.get("ease", "both")


## What a cue shows (city metres).
func _area_of(q: Dictionary) -> Rect2:
	var pts := _points_of(q.get("look", "event"))
	return _event_rect if pts.is_empty() else stage.area_round(pts, q["wide"], q["at"])


func _points_of(what: String) -> PackedVector2Array:
	var trap := PackedVector2Array([model.corners[_trap]] if _trap >= 0 else [])
	match what:
		"held":
			return marks.held_at().slice(0, 1)
		"trap":
			return trap
		"both":
			return marks.held_at().slice(0, 1) + trap
		"all":
			return marks.held_at()
	return PackedVector2Array()


func _middle_of(what: String) -> Vector2:
	var pts := _points_of(what)
	return _event_rect.get_center() if pts.is_empty() else PencilShapes.bounds(pts).get_center()


## With the last step before an event the camera is on its way there already, so it is down when they arrive.
func _look_ahead() -> void:
	if _goal > 0.0 or _in > 0.0 or _zoom >= 0 or Settings.reduce_motion or not _more_to_see():
		return
	var next: Dictionary = model.frames[_index + 1]
	var n := sprung_corner(_frame, next)
	var key := _shots_of(_frame, next, n)
	if not look.shots.has(key) or key == &"TRAP":
		return
	_trap = n
	marks.expect(_frame, next)
	marks.closing = true
	for q: Dictionary in look.shots[key]:
		if q["do"] == "look":
			_go_look(q)
			break
	_stay = look.close_seconds


## Whether the camera is at an event, or on its way there.
func at_event() -> bool:
	return _event and _goal > 0.0


## Where the camera is now (city metres), on its way or there.
func _seen() -> Rect2:
	var share := RaidBoardCues.eased(_pan, _ease)
	return Rect2(_was.position.lerp(_close.position, share), _was.size.lerp(_close.size, share))


func _leave(seconds: float) -> void:
	_goal = 0.0
	_in_takes = seconds
	marks.end_combo()
	stage.unhush()


## Someone presses while an event plays: all of it has happened, and the camera is where it would have been last. `tell`: whoever plays the raid may go on.
func finish(tell: bool = true) -> void:
	if not _scene or not (cues.running() or _waits):
		return
	var last := cues.last_of("look")
	settle()
	_tell_facts()
	if last.is_empty():
		last = cues.last_of("look")
	if not last.is_empty():
		_go_look(last)
	_in = _goal
	_pan = 1.0
	stage.push(_close, _in)
	marks.finish()
	_stay = minf(_stay, LOOKED)
	_stop()
	_rests = 0.0
	if tell:
		played_out.emit()


## On the way in from the map: the city first, then what is written on it.
func _come(delta: float) -> void:
	_arrived = minf(1.0, _arrived + delta / look.arrive_seconds)
	stage.arrive(_arrived)
	marks.modulate.a = smoothstep(MARKS_FROM, 1.0, _arrived)
	_hud.modulate.a = marks.modulate.a


## The camera is where it goes, and what waited for it is on the board.
func settle() -> void:
	if _arrived < 1.0:
		_come(look.arrive_seconds)
	if _waits:
		_in = _goal
		_pan = 1.0
		stage.push(_close, _in)
		cues.know("there")
		_spring()


## Whether the very next thing that happens is seen from close too: then the camera stays down for it, and does not go out and in again.
func _more_to_see() -> bool:
	if _index + 1 >= model.frames.size():
		return false
	var next: Dictionary = model.frames[_index + 1]
	return sprung_corner(_frame, next) >= 0 and wants_close_look(next, _seen_round)


## Whether the trap sprung at corner `n` jams it with traffic.
func _is_jam(n: int) -> bool:
	return n >= 0 and (_frame["jams"] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == n)


## The corner of the trap that was sprung between frames `before` and `now`, or -1.
static func sprung_corner(before: Dictionary, now: Dictionary) -> int:
	if before.is_empty() or now["did"] != "trap_sprung":
		return -1
	var left := {}
	for t: Dictionary in now["traps"]:
		left[int(t["corner"])] = true
	for t: Dictionary in before["traps"]:
		if not left.has(int(t["corner"])):
			return int(t["corner"])
	return -1


## The camera goes in only for the first trap of a turn and for combos (designer 2026-12-29), so it stays an event.
static func wants_close_look(now: Dictionary, seen_round: int) -> bool:
	return int(now["round"]) != seen_round or not (now["combos"] as Array).is_empty()


## What a close look at the event at city point `at` shows (metres): the place and whom it meets, never the place alone. The units of a
## named combo come first, else the nearest one it caught, else the nearest one there is; more of them, and the reach of the trap of corner
## `n` in a combo, as long as the look stays close. Under a container (`n` = -1) lie the units it met: the place says it all.
func _event_area(at: Vector2, n: int) -> Rect2:
	var box := Rect2(at, Vector2.ZERO)
	var most := look.event_most
	if n >= 0:
		var named := {}
		for c: Dictionary in _frame["combos"]:
			if String(c["word"]) != "":
				for id: Variant in c["us"]:
					named[int(id)] = true
		var met: Array[Array] = []  # [how much it matters, metres away, id, where]
		for u: Dictionary in _frame["units"]:
			if not u["out"] and int(u["corner"]) >= 0:
				var there := marks.out_from_under(model.corners[int(u["corner"])], int(u["corner"]))  # where it will be seen
				var caught: bool = int(u["hold"]) > 0 or int(u["back"]) > 0 or u["dark"]
				met.append([0 if named.has(int(u["id"])) else (1 if caught else 2), there.distance_to(at), int(u["id"]), there])
		met.sort()
		if (_frame["units"] as Array).any(func(u: Dictionary) -> bool: return named.has(int(u["id"])) and int(u["back"]) > 0):
			return _roomy(_crowd_area(), look.close_least * CROWD_ROOM)
		var jam := (_frame["jams"] as Array).any(func(z: Dictionary) -> bool: return int(z["at"]) == n) and named.is_empty()  # there the traffic is what happens
		if jam:
			most = look.close_most
		elif not met.is_empty() and int(met[0][0]) < 2:  # whom it caught, then the place itself if it is near enough
			box = Rect2(met[0][3], Vector2.ZERO)
		for q in (met.slice(0, 1) if not jam else [] as Array[Array]) + met.filter(func(m: Array) -> bool: return int(m[0]) == 0) + [[0, 0, 0, at]] + met.filter(func(m: Array) -> bool: return int(m[0]) == 1):
			box = _with(box, q[3], most if int(q[0]) != 1 else (look.close_most if named.is_empty() else most * COMBO_ROOM))
		for z: Dictionary in ((_frame["foams"] as Array) + (_frame["fires"] as Array)) if not (_frame["combos"] as Array).is_empty() else []:
			if int(z["at"]) == n:
				for c: float in z["area"]:
					box = _with(box, model.corners[int(c)], look.close_most)
	return _roomy(box, look.close_least if n >= 0 else look.drop_least)


## Where the most of those who turn round can be seen as one crowd (metres).
func _crowd_area() -> Rect2:
	var at := PackedVector2Array()
	for u: Dictionary in _frame["units"]:
		if int(u["back"]) > 0 and not u["out"] and int(u["corner"]) >= 0:
			at.append(marks.out_from_under(model.corners[int(u["corner"])], int(u["corner"])))
	var best := Rect2()
	var seen := 0
	for first in at:
		var box := Rect2(first, Vector2.ZERO)
		var near := Array(at)
		near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(first) < b.distance_squared_to(first))
		for p: Vector2 in near:
			box = _with(box, p, look.turn_most)
		var n := near.filter(func(p: Vector2) -> bool: return box.grow(0.1).has_point(p)).size()
		if n > seen:
			seen = n
			best = box
	return best


## `box` with room round it, and never smaller than `least`.
func _roomy(box: Rect2, least: Vector2 = look.close_least) -> Rect2:
	box = Rect2(box.position - look.close_grow, box.size + look.close_grow * 2.0)
	var more := (least - box.size).max(Vector2.ZERO)
	box = Rect2(box.position - more * 0.5, box.size + more)
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	return Rect2(box.position + Vector2(-cos(yaw), sin(yaw)) * -UNDER_BAR, box.size)  # a little further up the picture is seen: nobody stands behind the turn bar


## `box` with point `p` in it, or as it was if it would be larger than `most`.
static func _with(box: Rect2, p: Vector2, most: Vector2) -> Rect2:
	var wide := box.expand(p)
	return wide if wide.size.x <= most.x and wide.size.y <= most.y else box


func _go_close(area: Rect2, event: bool = true) -> void:
	_event = event
	_peopled = false
	stage.safe = look.event_safe if event else look.safe
	marks.drop_combo()
	_was = _seen() if _in > 0.0 else area
	_pan = 0.0 if _in > 0.0 and not _close.is_equal_approx(area) else 1.0
	_pan_takes = look.zoom_seconds
	_in_takes = look.zoom_seconds
	_ease = "both"
	_close = area
	_wipes = 0.0
	_goal = 1.0


## The player looks closer at the city under screen pixel `p`, or back at the whole raid.
func look_closer(p: Vector2, closer: bool) -> void:
	finish(false)
	_stop()
	settle()
	var to := _zoom + (1 if closer else -1)
	if to >= look.look_steps.size():
		return
	_zoom = maxi(-1, to)
	_door = false
	if _zoom < 0:
		_goal = 0.0
		return
	var wide := Vector2(look.look_steps[_zoom], look.look_steps[_zoom] * size.y / size.x)
	var mid := stage.room_centre()
	var on := stage.city_point(p)
	_go_close(Rect2(_over_raid(on + (mid - on) * minf(1.0 if closer else INF, wide.x / stage.room_wide())) - wide * 0.5, wide), false)
	_stay = INF


## `mid` (city metres), or the nearest point to it that is over the raid.
func _over_raid(mid: Vector2) -> Vector2:
	var raid := PencilShapes.bounds(model.corners)
	return mid.clamp(raid.position, raid.end)


## The map is pulled along by `by` (px), when the camera is close; it stays over the raid.
func drag(by: Vector2) -> void:
	if _in < 1.0 or _pan < 1.0 or _goal < 1.0:
		return
	_close.position = _over_raid(_close.get_center() + stage.city_point(Vector2.ZERO) - stage.city_point(by)) - _close.size * 0.5
	_was = _close
	_stay = INF
	stage.push(_close, 1.0)


## Where a raid ends: the camera goes to the site, with room beside it for what is asked and for the report.
func _go_to_the_door(jump: bool) -> void:
	if _door:
		return
	_door = true
	_zoom = -1
	var target: int = (_frame["ask"] as Dictionary).get("target", (model.data["targets"] as Array).size() - 1)
	var site := model.target_at(target)  # it and the lot beside it, where our things burn
	_go_close(stage.area_with(site.lerp(marks.lot_by(int(model.data["targets"][target]["corner"])), 0.7), look.door_wide, look.door_at))
	_stay = INF
	if jump or Settings.reduce_motion:
		_in = 1.0
		_pan = 1.0
		stage.push(_close, 1.0)


## Asks whether the one at the door stays, once the camera is there.
func _ask() -> void:
	var q: Dictionary = _frame["ask"]
	if q.is_empty() or choice.stay != null or _in < _goal or _pan < 1.0:
		return
	choice.open(stage.pixel(model.target_at(int(q["target"]))) - Vector2(CHOICE_GAP, look.beacon_px * 0.6) * size.y / 1080.0)
	_weigh(false)


## The player weighs staying: what it would burn, and who is lost.
func _weigh(yes: bool) -> void:
	var q: Dictionary = _frame["ask"]
	if q.is_empty():
		return
	fuse.set_alight(int(q["burns"]) if yes else 0)
	marks.strike(q["who"] if yes or q["lost_anyway"] else "")


func _process(delta: float) -> void:
	if model == null:
		return
	stage.position = marks.hits.kick
	stage.pivot_offset = size * 0.5  # a jolt never shows what is beyond the picture
	stage.scale = Vector2.ONE * (1.0 + 2.0 * marks.hits.kick.abs()[marks.hits.kick.abs().max_axis_index()] / minf(size.x, size.y))
	marks.position = marks.hits.kick
	if _arrived < 1.0:
		_come(delta)
		return
	if _report_in != INF:
		_report_in -= delta
		if _report_in <= 0.0:
			_report(false)
	_ask()
	stage.open_up(_open_on, look.open_wide, smoothstep(0.4, 1.0, _in) if _open_on != Vector2.INF else 0.0)
	_light_panels(delta)
	_make_way(delta)
	_dim_go(delta)
	_move_camera(delta)
	marks.still = _in == _goal and _pan >= 1.0
	_play(delta)


## One moment of the cue list.
func _play(delta: float) -> void:
	cues.advance(delta)
	if _scene:
		_see_if_there()
		_tell_facts()
	elif cues.running() and (_goal > 0.0 or _in <= 0.5) and not marks.walking():
		_idle += delta
		if marks.walked() or _idle >= look.tick_seconds:
			cues.know("walked")
	_run_cues()


func _move_camera(delta: float) -> void:
	if _goal > 0.0 and _in >= 1.0 and not _waits:
		_stay -= delta
		var here := _event and stage.figures.any_in(_close)
		var left := _peopled and not here and _stay < look.close_seconds - LOOKED  # they have gone: so does the camera
		_peopled = _event and (_peopled or here) and (_frame["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["back"]) > 0)
		if left or _stay <= 0.0 and (not _event or _stay < -look.linger or not _more_to_see()):
			if marks.named():  # the pencil is wiped before the city moves under it
				marks.end_combo()
				_wipes = look.wipe_seconds
			_wipes -= delta
			if _wipes <= 0.0:
				_leave(look.zoom_seconds)
	if _in == _goal and _pan >= 1.0:
		if _in <= 0.0 and _event:
			_event = false
			stage.safe = look.safe
		return
	_in = move_toward(_in, _goal, delta / maxf(_in_takes, 0.001)) if not Settings.reduce_motion else _goal
	_pan = minf(1.0, _pan + delta / maxf(_pan_takes, 0.001))
	stage.push(_seen(), smoothstep(0.0, 1.0, _in))


## STEP rests while a frame plays, and is slapped on again when it is the player's turn.
func _dim_go(delta: float) -> void:
	if go == null or not go.visible:
		return
	var plays: bool = _frame["phase"] == "run" and (cues.running() or _waits)
	_rests = 0.0 if plays else _rests + delta
	var dim := plays or _go_dim and _rests < look.go_back
	if _go_dim and not dim:
		go.modulate.a = 1.0
		if not Settings.reduce_motion:
			go.slap()
	_go_dim = dim
	if dim:
		go.modulate.a = move_toward(go.modulate.a, look.go_rest, delta / look.go_fade)


## The order and the candle rest dimmer than the board, and light up under the pointer.
func _light_panels(delta: float) -> void:
	for c: Control in [_paper, fuse]:
		var to := 1.0 if c.get_global_rect().has_point(get_global_mouse_position()) else look.rest_light
		c.modulate.v = move_toward(c.modulate.v, to, delta * 4.0)


## While the camera is at an event the cards and the crew slide off and the order up, all but its head; they are back with the map.
func _make_way(delta: float) -> void:
	var to := 1.0 if (_event and _goal > 0.0) or report.paper != null else 0.0  # nor do they lie under the report
	if _away == to and (to > 0.0 or not _homes.is_empty()):
		return
	_away = to if Settings.reduce_motion else move_toward(_away, to, delta / look.yield_seconds)
	var share := smoothstep(0.0, 1.0, _away)
	for c: Control in [_paper, _hand, crew, page_tab, _carried, _extra]:
		if c == null:
			continue
		if not _homes.has(c):
			_homes[c] = c.position
		var by := Vector2(size.x - _hand_x() + EDGE, 0)
		if c == crew:
			by = Vector2(-RaidBoardCrew.ROW.x - EDGE * 2.0, 0)
		elif c == _paper:
			by = Vector2(0, look.order_peek - EDGE - _paper.size.y)
		c.position = (_homes[c] as Vector2) + by * share
	marks.set_event(share)
	if share > 0.0:
		tip.drop()
	else:
		_homes.clear()


func _hand_x() -> float:
	return size.x - EDGE - RaidBoardCard.SIZE.x * 2 - HAND_GAP


func _put(jump: bool) -> void:
	fuse.set_alight(0)
	marks.strike("")
	if jump or _frame["did"] != "step" or _frame["phase"] == "done":
		_hold("")
	marks.show_frame(model, _frame, jump)
	fuse.show_evidence(int(_frame["evidence"]), int(model.data["evidence"]), model.data["bands"], look.rush_seconds if not jump and not Settings.reduce_motion and (_frame["result"] as Dictionary).get("late", false) else 0.0)
	_column.show_units(_frame["units"], int(_frame["round"]), 0.0 if jump or Settings.reduce_motion else marks.hits.due())
	var plan: bool = _frame["phase"] == "plan"
	var used: Dictionary = _frame["used_up"]
	for kind: String in cards:
		var stock: Dictionary = _frame["stock"]
		var card: RaidBoardCard = cards[kind]
		card.set_count(int(stock["roadblocks"]) if kind == "WALL" else int((stock["traps"] as Dictionary).get(kind, 0)))
		card.disabled = card.disabled or used["roadblock" if kind == "WALL" else "trap"] or not (plan or _frame["phase"] == "run")
	_show_extras(jump)
	for c: Control in [_paper, fuse, _hand, crew, page_tab, _carried, _extra]:
		c.visible = not _frame.has("offer") and (c != page_tab or model.book.combos.size() > 0)
	var words := {"plan": "START", "run": "STEP", "done": "NEXT", "gain": "SKIP", "gained": "NEXT", "keep": "KEEP NONE", "kept": "NEXT"} # TR
	_say_go(words.get(_frame["phase"], "START"))
	go.visible = words.has(_frame["phase"]) and not _frame["phase"] == "done"
	if _frame.has("built"):
		var b: Dictionary = _frame["built"]
		for q: Array in b["all"]:
			stage.works.add(b["kind"], int(q[0]), int(q[1]))
	crew.show_frame(model, _frame)
	if jump:
		_ask()


## The extra pieces that are in hand now, and the cards that can be burned. Whatever a card gives comes to hand at once.
func _show_extras(jump: bool) -> void:
	var seen := 0
	for q: Array in EXTRAS:
		var it: Variant = RaidBoardHands.extra(_frame, q[2])
		var card: RaidBoardCard = extra_cards[q[0]]
		var left := int(it["left"]) if it is Dictionary else 0
		card.set_count(left)
		card.disabled = left < 1 or (it.get("corners", it.get("streets", it.get("from", []))) as Array).is_empty()
		card.visible = not card.disabled
		seen += int(card.visible)
	_extra.columns = maxi(2, seen)  # they grow over the map, not down to the big sticker
	_extra.size = Vector2.ZERO
	_extra.position.x = size.x - EDGE - (RaidBoardCard.SIZE.x + HAND_GAP) * _extra.columns + HAND_GAP
	if (extra_cards[RaidBoardHands.REROUTE] as RaidBoardCard).visible and not jump and _frame["did"] in ["burned", "rerouted"]:
		_hold(RaidBoardHands.REROUTE)
	var may: Variant = RaidBoardHands.extra(_frame, "cards")
	burn.show_cards(model.book, may if may is Array else [], jump)
	var fast: Variant = RaidBoardHands.extra(_frame, "fast")
	fuse.set_fast(fast != null and int(fast) > 0)


## Their report on the raid, in the half of the map the site is not in.
func _report(jump: bool) -> void:
	_report_in = INF
	go.show()  # read it, then on
	var g: Dictionary = (model.data["targets"] as Array).back()
	var room := Rect2(look.safe.x, look.safe.y, 0, 0)
	room.end = Vector2(1920.0 - look.safe.z, 1080.0 - look.safe.w)
	var k := size.y / 1080.0
	var site := stage.pixel(model.corners[int(g["corner"])])
	var mid := Vector2(size.x * 0.5, room.get_center().y * k)
	report.open(look.corporation, g["name"], _frame["result"], Vector2(mid.x + room.size.x * k * (-0.47 if _door else 0.22 if site.x < mid.x else -0.22), mid.y), jump)


func _build_hud() -> void:
	for c in _hud.get_children():
		_hud.remove_child(c)
		c.queue_free()
	cards.clear()
	_paper = RaidPaper.new(look.corporation, (model.data["targets"] as Array).map(func(g: Dictionary) -> String: return g["name"]).front())
	_paper.custom_minimum_size = Vector2(PAPER_W, 0)
	_paper.position = Vector2(EDGE, EDGE)
	if String(model.data["start"]) != "":
		_paper.add_row("FROM", model.data["start"]) # TR
	_column = RaidBoardColumn.new(look)
	_paper.body.add_child(_column)
	_hud.add_child(_paper)
	fuse = RaidBoardFuse.new()
	fuse.size = Vector2(FUSE_W, fuse.custom_minimum_size.y)
	fuse.position = Vector2((size.x - FUSE_W) * 0.5, EDGE)
	_hud.add_child(fuse)
	var hand := GridContainer.new()
	_hand = hand
	hand.name = "Hand"
	hand.columns = 2
	hand.add_theme_constant_override("h_separation", HAND_GAP)
	hand.add_theme_constant_override("v_separation", HAND_GAP)
	for c: Array in CARDS:
		var card := RaidBoardCard.new(c[0], c[1], look.border if c[0] == "WALL" else look.trap_color(c[0]))
		card.pressed.connect(func() -> void: _hold(card.kind if card.button_pressed else ""))
		cards[c[0]] = card
		_explain(card, String(c[1]), String((model.data.get("trap_words", {}) as Dictionary).get(c[0], WALL_SAYS if c[0] == "WALL" else "")))
		hand.add_child(card)
	hand.position = Vector2(size.x - EDGE - RaidBoardCard.SIZE.x * 2 - HAND_GAP, EDGE)
	_hud.add_child(hand)
	page_tab = RaidBoardPageTab.new()
	page_tab.position = hand.position + Vector2(0, (RaidBoardCard.SIZE.y + HAND_GAP) * 3 + HAND_GAP)
	page_tab.pressed.connect(open_page)
	_hud.add_child(page_tab)
	_show_carried(page_tab.position + Vector2(RaidBoardCard.SIZE.x + HAND_GAP, 0))
	_extra = GridContainer.new()
	_extra.columns = 2
	_extra.add_theme_constant_override("h_separation", HAND_GAP)
	_extra.add_theme_constant_override("v_separation", HAND_GAP)
	extra_cards.clear()
	for q: Array in EXTRAS:
		var card := RaidBoardCard.new(q[0], q[1], look.piece_color(q[0]))
		card.pressed.connect(func() -> void: _hold(card.kind if card.button_pressed else ""))
		extra_cards[q[0]] = card
		var words := String(model.book.of(q[3], q[4]).get("says", "")) if q[3] != "upgrades" else model.book.upgrade_words(q[4], RaidBoardBook.rank_in(model.data.get("carried", []), q[4]))
		_explain(card, String(q[1]), words)
		_extra.add_child(card)
	_extra.position = page_tab.position + Vector2(0, CARRIED * 2 + CARRIED_GAP + HAND_GAP * 2)
	_hud.add_child(_extra)
	crew = RaidBoardCrew.new(look)
	crew.open(model)
	for q: Dictionary in model.data["crew"]:
		var cls := model.book.of("classes", String(q["cls"]))
		_explain(crew.rows[q["sign"]], String(cls.get("name", "")), String(cls.get("says", "")))
	crew.picked.connect(func(sign: String) -> void: _hold(RaidBoardHands.POST, -1, "" if marks.hands.person == sign else sign))
	crew.size = Vector2.ZERO
	crew.position = Vector2(EDGE, size.y - EDGE - (RaidBoardCrew.ROW.y + 2.0) * crew.rows.size())
	_hud.add_child(crew)
	go = null
	marks.keep_clear = [Rect2(fuse.position, fuse.size), Rect2(hand.position, Vector2(RaidBoardCard.SIZE.x * 2 + HAND_GAP, RaidBoardCard.SIZE.y * 3 + HAND_GAP * 2)),
		Rect2(0, 0, PAPER_W + EDGE * 2, size.y)]


func _place_go() -> void:
	go.position = Vector2(size.x - EDGE - maxf(RaidBoardCard.SIZE.x + HAND_GAP * 0.5 + go.size.x * 0.5, go.size.x), size.y - EDGE * 1.5 - go.size.y)


## The big sticker's word: a sticker is printed once, so another word is another sticker.
func _say_go(word: String) -> void:
	if go != null and go.text == word:
		return
	if go != null:
		go.queue_free()
	go = RaidSticker.new(word, UiTheme.DISPLAY)
	go.name = "Go"
	go.pressed.connect(func() -> void:
		if _scene and (cues.running() or _waits):
			finish()  # first all of it, then the next step
		else:
			go_pressed.emit())
	_hud.add_child(go)
	go.resized.connect(_place_go)
	_place_go()


## The upgrades this crew carries, small, two in a row from `at`.
func _show_carried(at: Vector2) -> void:
	_carried = VBoxContainer.new()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", CARRIED_GAP)
	grid.add_theme_constant_override("v_separation", CARRIED_GAP)
	_carried.add_child(grid)
	for q: Dictionary in model.data.get("carried", []):
		var b := RaidUpgradeSticker.new(look, model.book, q["id"], int(q["rank"]))
		b.had = int(q["rank"])
		b.custom_minimum_size = Vector2.ONE * CARRIED
		_explain(b, b.accessibility_name, model.book.upgrade_words(q["id"], int(q["rank"])))
		grid.add_child(b)
	_carried.position = at
	_hud.add_child(_carried)


## Pointing at `on` tells what it is and does.
func _explain(on: Control, title: String, words: String) -> void:
	for s: Signal in [on.mouse_entered, on.focus_entered]:
		s.connect(func() -> void: _tell(on, title, words))
	for s: Signal in [on.mouse_exited, on.focus_exited]:
		s.connect(func() -> void: _tell(null, "", ""))


func _tell(on: Control, title: String, words: String) -> void:
	if on == null:
		tip.drop()
	else:
		tip.tell(Rect2(on.global_position - global_position, on.size), tr(title), tr(words))


## With nothing in hand: whoever stands under the pointer, or the site a person could go to.
func _tell_map(p: Vector2) -> void:
	var on := Rect2(p - Vector2.ONE * look.unit_px, Vector2.ONE * look.unit_px * 2.0)
	var u := marks.unit_at(p) if marks.hands.held == "" else {}
	if not u.is_empty():
		var q := model.book.of("units", String(u["kind"]))
		tip.tell(on, tr(String(q.get("name", ""))), tr(String(q.get("says", ""))), true)
		return
	if marks.pointed["what"] == "site":
		var site: Dictionary = model.data["sites"][int(marks.pointed["id"])]
		var q := model.book.of("sites", String(site["kind"]))
		tip.tell(on, tr(String(q.get("name", ""))), tr(String(q.get("says", ""))), true)
		return
	if marks.pointed["what"] == "play":
		var q := model.book.of("works", String(_frame["keep"][int(marks.pointed["id"])]["kind"]))
		tip.tell(on, tr(String(q.get("name", ""))), tr(String(q.get("says", ""))), true)
		return
	tip.drop()


## Which combos are on the page at frame `i`: those of raids before, and those landed so far.
func _know(i: int, jump: bool) -> void:
	var before: Array = model.data.get("known", [])
	_known.assign(before)
	for f in clampi(i, 0, model.frames.size() - 1) + 1:
		for c: Dictionary in model.frames[f]["combos"]:
			if String(c["word"]) != "" and not _known.has(c["kind"]):
				_known.append(c["kind"])
	if jump and _looked.is_empty():
		_looked.assign(before)
	page_tab.show_count(_known.size(), model.book.combos.size(), _fresh().size(), jump)


func _fresh() -> Array:
	return _known.filter(func(id: String) -> bool: return not _looked.has(id))


## The page of combos over the board; the new ones come down on it.
func open_page() -> void:
	tip.drop()
	page.open(model.book, _known, _fresh(), _frame.get("carried", model.data.get("carried", [])), false)
	_looked.assign(_known)
	page_tab.show_count(_known.size(), model.book.combos.size(), 0, true)


func close_page() -> void:
	page.clear()


## Takes `what` in hand ("" = nothing): a card's kind, a roadblock that stood on street `from`, or `person` for a post.
func _hold(what: String, from: int = -1, person: String = "") -> void:
	if what == RaidBoardHands.POST and person == "":
		what = ""
	marks.hands.hold(what, from, person)
	burn.put_back()
	for c: RaidBoardCard in cards.values() + extra_cards.values():
		c.set_pressed_no_signal(c.kind == what)
		c.queue_redraw()
	if crew != null and not _frame.is_empty():
		crew.show_frame(model, _frame, person)
	marks.carried = Vector2.INF
	marks.point_at(RaidBoardHands.NOTHING)


## The pointer is on screen pixel `p`, with what is in hand: a yellow circle where a click does something, a red slash where it may not go.
func carry(p: Vector2) -> void:
	marks.carried = p if marks.hands.held != "" else Vector2.INF
	marks.point_at(marks.hands.aim(p))
	_tell_map(p)


## A click on screen pixel `p`: false when there is nothing to do there.
func press(p: Vector2) -> bool:
	var hands := marks.hands
	var at := hands.aim(p)
	if hands.held == RaidBoardHands.DRIVE and at["what"] == "street" and int(at["id"]) == hands.from:
		_hold("")  # back where it stood
		return true
	if hands.held in [RaidBoardHands.REROUTE, RaidBoardHands.YARD] and hands.from >= 0 and int(at["id"]) == hands.from:
		_hold(hands.held)  # another one
		return true
	var move := hands.move(at)
	if move.is_empty():
		return false
	var more: Dictionary = {"lift": RaidBoardHands.DRIVE, "instead": RaidBoardHands.YARD, "from": RaidBoardHands.REROUTE}
	if more.has(move["do"]):
		_hold(more[move["do"]], int(move.get("street", move.get("corner", -1))))
		carry(p)
	else:
		played.emit(move)
	return true


func _gui_input(e: InputEvent) -> void:
	if model == null:
		return
	if e is InputEventMouseMotion:
		if _drag != Vector2.INF:
			drag((e as InputEventMouseMotion).position - _drag)
			_drag = (e as InputEventMouseMotion).position
		else:
			carry((e as InputEventMouseMotion).position)
		return
	var b := e as InputEventMouseButton
	if b == null:
		return
	if b.button_index == MOUSE_BUTTON_LEFT:
		if not b.pressed:
			_drag = Vector2.INF
		elif _scene and (cues.running() or _waits):
			finish()
		elif not press(b.position) and marks.hands.held == "":
			_drag = b.position
	elif b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
		_hold("")
	elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		look_closer(b.position, b.button_index == MOUSE_BUTTON_WHEEL_UP)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and page.visible:
		close_page()
		accept_event()
