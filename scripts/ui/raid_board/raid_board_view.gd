class_name RaidBoardView
extends Control
## The slow-burn raid screen (look B2, art ruling A-164): the real city, dimmed, under a blueprint of the raid's own
## streets, with the raid written on it. The papers stand at the sides, so the map keeps the full height. It draws
## frames (RaidBoardModel) and emits what the player does; whoever owns the rules answers with the next frame.

## START in planning, one step while they walk.
signal go_pressed
## The player did something on the map: RaidBoardHands says what a move is.
signal played(move: Dictionary)
## Somebody was pressed who is bound to their post: why, and where their photo ends.
signal stays(why: String, at: Vector2)
## What the frame shows has all played out: whoever plays a raid by itself may show the next one.
signal played_out
## The board is left: only the city, what stands in it and the marks are in the picture. What the city needs to know of the raid.
signal left(record: RaidOverRecord)

## An event is looked at this long at least (seconds), even when everyone has left it.
const LOOKED := 1.2
## A jam is told sooner than the rest.
const JAM_STAY := 0.6
## The camera does not move for less than this (metres).
const NUDGE := 5.0
const LOOK := preload("res://content/config/raid_board_look.tres")
const ORDER := "RAID ORDER"
const CARDS := [["WALL", "ROADBLOCK"], ["JAM", "JAM"], ["FOAM", "FOAM"], ["ORDERS", "FALSE ORDERS"], ["FIRE", "CAR FIRE"], ["DARK", "BLACKOUT"]]
const WALL_SAYS := "Nobody walks through it. A truck rams it open."
## Under a container and at a JAM it begins when the camera is this far on its way (0 to 1), so no street lies empty.
const EARLY := 0.7
## What can be in hand besides, and what explains it: [kind, name, its place in `extras`, group and entry of the book].
const EXTRAS := [["DOUBLE", "DOUBLE UP", "double", "upgrades", "DOUBLE"], ["WIRE", "TRIPWIRES", "wire", "upgrades", "WIRES"], ["YARD", "CONTAINER", "yard", "sites", "FREIGHT"], ["REROUTE", "REROUTE", "reroute", "cards", "REWIRE"]]
const EDGE := 18.0
const PAPER_W := 196.0
const FUSE_W := 560.0
const HAND_GAP := 9
## So many cards to burn can lie at the lower edge.
const BURN_MOST := 3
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
## Which frame is an event, and what of it is shown.
var event: RaidBoardEvent
var report := RaidBoardReport.new()
var choice := RaidBoardChoice.new()
var crew: RaidBoardCrew
var pick: RaidBoardPick
var page: RaidBoardPage
var page_tab: RaidBoardPageTab
var tip := RaidBoardTip.new()
var burn := RaidBurnRow.new()
var _hand_at := Vector2.ZERO  # where the cards in hand begin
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
var _stand := Vector2.ZERO  # how the camera comes to stand (RaidBoardStage.stand), and how it stood before
var _stand_was := Vector2.ZERO
var _in_takes := 1.0  # seconds from the map to there, or back
## What the frame that is shown does when.
var cues := RaidBoardCues.new()
var _what: Dictionary = {}  # what the frame at hand is about (RaidBoardEvent.of)
var _scene := false  # it is an event with a cue list, not a plain step
var _event_rect := Rect2()  # the event as the board frames it by itself
var _trap := -1  # the corner of the trap that goes off in it
var _idle := 0.0  # seconds since the camera is (nearly) back on the map and nobody walks
var _rests := 0.0  # seconds since the last frame played out
var _wipes := 0.0  # seconds until the pencil is wiped and the camera may go
var _go_dim := false
## The campaign's first raid: the roadblock asks first.
var first_raid := false
var _was_there := false  # the pointer has been to START
var _in := 0.0  # how far it is there
var _goal := 0.0
## Where what stands before the event is cut away (city metres), INF: nowhere.
var _open_on := Vector2.INF
var _open_wide := 0.0  # how far round it; 0: as the look says
var _peopled := false  # someone is, or was, in the picture of this event
var _stay := 0.0  # seconds until it goes back (INF: the player looks)
var _combo_open := false  # the camera stays for the second half of a combo
var _index := 0
var _waits := false  # a frame to show once the camera is there
## Their stamp on each line of the order; none when they go for one site only.
var stamps: Array[RaidLostStamp] = []
var _leaving := -1.0  # seconds since the board is left; INF: it is; less than 0: it is not
var _report_in := INF  # seconds until the report on the raid comes
var _arrived := 1.0  # how far the way in from the map is done
var framing: RaidBoardFraming  # what the picture from above is about
var _zoom := -1  # the step of look_steps the player looks at, -1 = not looking
var _door := false  # the camera is at the site, where the raid ends
var _drag := Vector2.INF  # where the player holds the map
var _known: Array[String] = []  # the combos that are on the page
var _looked: Array[String] = []  # those the player has seen there
var _carried: VBoxContainer
## What the board is doing now (RaidBoardPart.PHASES), and whether a panel holds it.
var phase := &""
var held := false
var _parts: Array[RaidBoardPart] = []
var _shown: RaidBoardModel  # the raid the marks have shown a frame of
var _dimmed := -1.0  # how light the order is drawn
var _stirred := &""  # the phase the map was stirred for last
var _rested := false  # the camera has come to rest in this phase
var _over_waits := false  # the raid is over, and its last event is still seen
var _ending_due := false  # the raid is over; how it ended is shown once the camera is there
var _event := false  # the camera is at an event of its own accord: the panels make way
var _away := 0.0  # how far they are gone
var _homes: Dictionary = {}  # panel -> where it stands
## The order, the evidence and the big sticker rest at so much of their light: a part turns them down while they have no say.
var hushed := 1.0
## Where the pointer was when a piece went down of which there is another one.
var _carries := Vector2.INF
var _lands_in := 0.0  # seconds until the frame at hand is on the board (a part's `waits`); 0: it is


func _init(p_look: RaidBoardLookData = LOOK) -> void:
	look = p_look
	name = "RaidBoard"
	UiTheme.apply(self)
	stage = RaidBoardStage.new(look)
	marks = RaidBoardMarks.new(look, stage)
	event = RaidBoardEvent.new(look)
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
	choice.weighed.connect(weigh)
	add_child(tip)
	pick.picked.connect(func(id: String, drop_id: String) -> void: played.emit({"do": "pick", "id": id, "drop": drop_id}))
	pick.told.connect(_tell)
	burn.told.connect(_tell)
	burn.burned.connect(func(id: String) -> void: played.emit({"do": "burn", "card": id}))
	page.closed.connect(close_page)
	for c: Control in [page, tip]:  # what is told over the board goes on while the board is held
		c.process_mode = Node.PROCESS_MODE_ALWAYS
	join(RaidBoardEndings.new())
	for part: RaidBoardPart in [RaidBoardHold.new(), RaidBoardRams.new(), RaidBoardGates.new(), RaidBoardRough.new(), RaidBoardBridge.new(), RaidBoardOpening.new(), RaidBoardRound.new(), RaidBoardPlacing.new(), RaidBoardSlam.new(), RaidBoardPosting.new(), RaidBoardRigs.new(), RaidBoardAsh.new(), RaidBoardAlarm.new(), RaidBoardPowers.new(), RaidBoardVoice.new(), RaidBoardDark.new(), RaidBoardPinch.new(), RaidBoardBoomerang.new(), RaidBoardShy.new(), RaidBoardMutiny.new(), RaidBoardPanic.new(), RaidBoardBlast.new(), RaidBoardBusy.new(), RaidBoardBackfire.new(), RaidBoardSpill.new(), RaidBoardForGood.new(), RaidBoardMarket.new(), RaidBoardSites.new(), RaidBoardBoat.new(), RaidBoardStall.new(), RaidBoardRadio.new()]:
		join(part)
	join(RaidBoardPress.new())
	marks.raid_over.connect(_over)


## Opens the raid `p_model` at frame `at`; `arrive` comes from the city map, whose camera looks from the side.
## `near`: its houses and streets, built before.
## `seen`: the names and traps this campaign has shown before (`event.seen`, from the save).
func open(p_model: RaidBoardModel, at: int = 0, arrive: bool = false, seen: Array = [], near: CityNear = null) -> void:
	model = p_model
	marks.model = model
	_enter(&"")
	event.open(model, marks.out_from_under, seen)
	_frame = {}
	_lands_in = 0.0
	_in = 0.0
	_pan = 1.0
	_goal = 0.0
	_waits = false
	_zoom = -1
	_door = false
	marks.at_door = false
	_event = false
	_away = 0.0
	_in_takes = look.zoom_seconds
	_stop()
	_looked.clear()
	_leaving = -1.0
	marks.modulate.a = 1.0
	marks.houses.clear()
	marks.parts = _parts
	for p in _parts:
		p.opening(model)
	marks.own_pyre = not _taken(RaidBoardPart.PYRE)  # after `opening`: whether a part can depends on the raid
	marks.own_plays = not _taken(RaidBoardPart.KEEP)
	stage.show_raid(model, size, near)
	framing = RaidBoardFraming.new(look, stage)
	for p in _parts:
		p.built(stage)
	_build_hud()
	show_frame(at, true)
	_arrived = 0.0 if arrive and not Settings.reduce_motion else 1.0
	if _arrived < 1.0:
		_come(0.0)


## Part `p` belongs to the board from now on: before a raid is opened.
func join(p: RaidBoardPart) -> void:
	for old: RaidBoardPart in _parts.filter(func(q: RaidBoardPart) -> bool: return q.get_script() == p.get_script()):  # one of a kind: the new one takes its place
		_parts.erase(old)
		remove_child(old)
		old.queue_free()
	p.view = self
	var called := String((p.get_script() as Script).get_global_name())
	if called != "":
		p.name = called
	_parts.append(p)
	add_child(p)


## A panel is open over the board (`on`): every clock below the view stands still, the city is not drawn anew, no press gets through; when it is
## closed all goes on from the same moment. One switch for all: no part, tween or timer of the board runs outside this node.
func hold(on: bool) -> void:
	held = on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	stage.freeze(on)


## Whoever watches how a raid ends wants its result now: the camera is at the door, all of it is told.
func tell_now() -> void:
	if _report_in == INF:
		return
	_in = _goal
	_pan = 1.0
	stage.push(_close, _in)
	_report(true)


## The raid's last picture stands: nothing comes after it but the way back.
func at_end() -> bool:
	return _index >= model.frames.size() - 1


## The raid is over and nothing is left to choose: the board goes, the city stays, and the camera stays where the ending has left it: at the house, or over
## the whole raid. `left` says when.
func leave_board() -> void:
	if _leaving >= 0.0:
		return
	finish(false)
	settle()
	tip.drop()
	choice.clear()
	pick.clear()
	go.hide()
	_report_in = INF
	_ending_due = false
	_over_waits = false
	_leaving = 0.0
	_homes.clear()
	_stay = INF
	for p in _parts:
		p.leaves_board()
	if Settings.reduce_motion:
		leave_now()


## The part of the city (metres) the camera is on when it is close.
func closest() -> Rect2:
	return _close


## What stands between the camera and `at` (city metres) sinks to its foot while the camera is close; INF: nothing does.
func open_on(at: Vector2) -> void:
	_open_on = at


## The camera, close already, comes closer: `share` of the picture `area` (metres) is left.
func come_closer(area: Rect2, share: float) -> void:
	_close = Rect2(area.get_center() - area.size * share * 0.5, area.size * share)
	_was = _close
	stage.push(_close, _in)


## Whether the board is just being left.
func leaving() -> bool:
	return _leaving >= 0.0 and _leaving < INF


## All of the board is gone at once.
func leave_now() -> void:
	if not leaving():
		return
	_in = _goal
	_pan = 1.0
	stage.push(_close, _in)
	_leaving = RaidBoardEndings.LOOK.leave_over
	_go_from_board(0.0)


## The board as it is `delta` later on its way out: the panels the way they came, then the blueprint, from the edge to the site.
func _go_from_board(delta: float) -> void:
	var times := RaidBoardEndings.LOOK
	if report.paper != null:
		report.position.y += size.y * delta / times.leave_report
		report.lighten(clampf(report.position.y / size.y, 0.0, 1.0))
		if report.position.y >= size.y or delta <= 0.0:
			report.clear()
			report.position.y = 0.0
	if _in != _goal or _pan < 1.0:
		return
	_leaving += delta
	var out := smoothstep(0.0, times.leave_panels, _leaving)
	for c: Control in [_paper, fuse, _hand, crew, page_tab, _carried, _extra]:
		if c == null:
			continue
		if not _homes.has(c):
			_homes[c] = c.position
		var from: Vector2 = _homes[c]
		var to := Vector2(size.x + EDGE, from.y)
		if c == crew:
			to = Vector2(-crew.covers().x - EDGE * 2.0, from.y)
		elif c in [_paper, fuse]:
			to = Vector2(from.x, -c.size.y - EDGE * 2.0)
		c.position = from.lerp(to, out)
	var dark := smoothstep(times.leave_plan, times.leave_planned, _leaving) if _goal <= 0.0 else out  # at the house there is no blueprint to wait for
	marks.modulate.a = 1.0 - dark
	var all := PencilShapes.bounds(PackedVector2Array(model.corners))
	stage.plan_within(model.target_at((model.data["targets"] as Array).size() - 1), lerpf(all.size.length() + times.leave_soft, 0.0, dark), times.leave_soft)
	if _leaving < (times.leave_over if _goal <= 0.0 else times.leave_panels):
		return
	_leaving = INF
	var middles := {}
	for i: int in marks.houses:
		middles[i] = marks.houses[i]["middle"]
	var record := RaidOverRecord.of(model, middles)
	var centre := stage.city_point(size * 0.5)
	record.pose = {"centre": centre, "wide": size.x / stage.px(1.0), "yaw": stage.camera.yaw_deg, "pitch": stage.camera.pitch_deg}
	for q in record.marks:
		if q["kind"] != RaidOverRecord.Mark.NONE:
			q["half"] = marks.mark_size(q["kind"] == RaidOverRecord.Mark.LOOP) * 720.0 / size.y
			q["under"] = q["at"]
	for p in _parts:
		p.hands_over(record)
	left.emit(record)


## NEXT may be there now (for a part whose `lets_next` said no before).
func show_next() -> void:
	go.show()
	if not Settings.reduce_motion:
		go.slap()


## Whether nobody stands on the right of screen pixel `at`, or fewer than on its left: there is room.
func right_is_free(at: Vector2) -> bool:
	var more := 0
	for id: int in marks.spots():
		more += 1 if stage.pixel(marks.spots()[id]).x > at.x else -1
	return more < 0


func _taken(what: StringName) -> bool:
	return _parts.any(func(p: RaidBoardPart) -> bool: return p.takes(what))


## What the frame at hand is about (RaidBoardEvent.of).
func what() -> Dictionary:
	return _what


func _lets_next(to: StringName) -> bool:
	return _parts.all(func(p: RaidBoardPart) -> bool: return p.lets_next(to))


## The board is in phase `to` (RaidBoardPart.PHASES; empty: none) from now on.
func _enter(to: StringName, jump: bool = false) -> void:
	if phase == to:
		return
	var was := phase
	phase = to
	_rested = false
	for p in _parts:
		if was != &"":
			p.leave(was)
		if to != &"":
			p.enter(to, _frame, jump)


## Shows frame `i`; `jump` without the walk from the one before.
func show_frame(i: int, jump: bool = false) -> void:
	finish(false)
	settle()
	land()
	tip.drop()
	close_page()
	var before := _frame
	report.clear()
	choice.clear()
	_report_in = INF
	_index = clampi(i, 0, model.frames.size() - 1)
	_frame = model.frames[_index]
	_know(i, jump)
	_frame_map(jump)
	pick.clear()
	_over_waits = false
	_stop()
	var ends: bool = _frame["phase"] in ["stay", "done"]
	_ending_due = false
	if ends and not (_frame["result"] as Dictionary).get("late", false):
		_enter(RaidBoardPart.DOOR, jump)
		_go_to_the_door(jump)  # with their last step
		_put(jump)
		return
	if _door and not ends and not (String(_frame["phase"]).begins_with("gain") and _taken(RaidBoardPart.GAIN)):
		_door = false
		marks.at_door = false
		_goal = 0.0
		if jump:
			_in = 0.0
			stage.push(_close, 0.0)
	if _frame["phase"] in RaidBoardMarks.AFTER:
		_enter(RaidBoardPart.GAIN if String(_frame["phase"]).begins_with("gain") else RaidBoardPart.KEEP, jump)
		_put(true)  # the raid is over: its pieces are gone, they do not go
		if _frame.has("offer") and not _taken(RaidBoardPart.GAIN):
			pick.open(model.book, _frame, jump)
		for p in _parts:
			p.aftermath(_frame, jump)
		return
	var q := event.of(before, _frame) if not jump else {}
	if not q.is_empty() and q["dives"] and not Settings.reduce_motion and (q["what"] != RaidBoardEvent.WALL or _zoom < 0):
		var n := int(q["trap"])
		var box := RaidBoardMarks.fresh_box(before, _frame)
		var jam := RaidBoardEvent.is_jam(_frame, n)
		_open_wide = 0.0
		_open_on = model.corners[n] if jam else (q["place"] if box >= 0 and n < 0 else Vector2.INF)  # a highway over it is cut away
		event.took(q, _frame)
		_begin(q, event.room(q, _frame))
		stage.stickers.only = _stickers_of(q, before)
		if _stay != INF:
			_stay = look.ram_stay if q["what"] == RaidBoardEvent.WALL else look.close_seconds * (JAM_STAY if jam else 1.0)
		return
	_what = q
	if not at_event():
		_enter(StringName(_frame["phase"]) if not ends else RaidBoardPart.DOOR, jump)
	if not q.is_empty():
		event.took(q, _frame)
		marks.name_seconds = look.name_seconds[int(q["length"])]
	if not jump:
		if at_event() and _combo_open and (not _frame["did"] in ["step", "trap_sprung"] or _frame["phase"] == "plan"):  # it waited for the second trap, and the player does something else, or a round begins
			_leave(look.zoom_seconds)
		var down := _event and _goal > 0.0
		if down and _stay == INF:  # the list that would have sent the camera back is over
			_stay = look.close_seconds
		cues.begin(look.list(&"HELD" if down else (q["list"] if q.get("length", 0) == RaidBoardEvent.Length.AGAIN else &"STEP")))
		cues.know("sprung")
		_idle = 0.0
	_put(jump, not jump and not ends and not Settings.reduce_motion)


## The corner of the trap that was sprung between frames `before` and `now`, or -1 (RaidBoardEvent).
static func sprung_corner(before: Dictionary, now: Dictionary) -> int:
	return RaidBoardEvent.sprung_corner(before, now)


# --- the cue list ---------------------------------------------------------------------------

## The corners whose stickers event `q` is about, `before` = the frame before it: any other would only lie in the picture.
func _stickers_of(q: Dictionary, before: Dictionary) -> Array[int]:
	var out: Array[int] = [int(q["corner"])]
	for hit in RaidBoardHits.between(before, _frame):
		if hit.has("corner") and not out.has(int(hit["corner"])):
			out.append(int(hit["corner"]))
	return out


## Plays event `q` of the frame at hand, which the board would frame as `area`.
func _begin(q: Dictionary, area: Rect2) -> void:
	_combo_open = false
	var list := look.list(q["list"])
	_what = q
	_enter(RaidBoardPart.EVENT)
	_scene = true
	_trap = int(q["trap"])
	_event_rect = area
	_waits = true
	marks.point_at(RaidBoardHands.NOTHING)  # the press is made: whom it would catch is seen now
	marks.expect(marks.frame(), _frame)
	stage.effects.expect(_frame)
	marks.drop_combo()
	marks.name_seconds = look.name_seconds[int(q["length"])]
	if not list.any(func(c: Dictionary) -> bool: return c["do"] == "hush"):
		stage.unhush()
	cues.begin(list)
	_stay = INF if list.any(func(c: Dictionary) -> bool: return c["do"] == "leave") else 0.0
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
			"name":
				marks.name_now()
			"part":
				for p in _parts:
					p.cue(q)
			"hush":
				if float(q["by"]) > 0.0:
					stage.hush_round(_middle_of(q["look"]), q["round"], q["by"])
				else:
					stage.unhush()
			"leave":
				_stay = 0.0
				if _event and not _waits_for_more():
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
	marks.cued = look.list(_what["list"]).any(func(q: Dictionary) -> bool: return q["do"] == "name")
	_put(false)
	marks.cued = false
	_tell_facts()


## When it reaches whom it catches, and what comes of it.
func _tell_facts() -> void:
	if not _scene or not cues.is_so("sprung"):
		return
	var due := marks.facts()
	for p in _parts:
		due.merge(p.facts(), true)
	for fact: String in due:
		cues.know(fact, due[fact])
	if cues.is_so("last") and not marks.named():
		cues.know("read")


func _see_if_there() -> void:
	if _waits and (_in >= 1.0 and _pan >= 1.0 or _trap >= 0 and _open_on != Vector2.INF and minf(_in, _pan) > EARLY) and not cues.is_so("there"):
		cues.know("there")
		if _trap >= 0:
			stage.stickers.glint(_trap)


## The camera goes where cue `q` looks.
func _go_look(q: Dictionary) -> void:
	var takes: float = q.get("to", look.zoom_seconds)
	if q.has("until"):
		takes = maxf(0.0, cues.until(q["until"], takes))
	stage.safe = look.event_safe
	var stand := _stand_of(q)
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
	_stands(stand)


## What a cue shows (city metres).
func _area_of(q: Dictionary) -> Rect2:
	if q.get("look", "") == "same":
		return Rect2(_close.get_center() - _close.size * float(q["share"]) * 0.5, _close.size * float(q["share"]))
	var pts := _points_of(q.get("look", "event"))
	var off := marks.held_at() + marks.sticker_round(_trap)
	for t: Dictionary in marks.frame().get("traps", []):  # the ones that only lie there too
		off.append_array(marks.sticker_round(int(t["corner"])))
	return _event_rect if pts.is_empty() else stage.area_round(pts, q["wide"], q["at"], off, Rect2(go.position, go.size).grow(look.go_clear * size.y / 1080.0), _stand_of(q))


## How the camera stands for look `q`: turned to the side its part asks for.
func _stand_of(q: Dictionary) -> Vector2:
	var stand: Vector2 = q.get("stand", Vector2.ZERO)
	for p in _parts:
		if q.has("behind") and p.behind() != INF:
			return Vector2(p.behind(), stand.y)
		if stand.x != 0.0 and p.turns() != 0:
			return Vector2(stand.x * p.turns(), stand.y)
	return stand


## The camera comes to stand as `stand` says (RaidBoardStage.stand): at once from the map, on its way when it is down already.
func _stands(stand: Vector2) -> void:
	_stand_was = stage.stand if _in > 0.0 else stand
	_stand = stand
	stage.stand = _stand_was


## The city points of look `what`; several, joined with "+".
func _points_of(what: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for one in what.split("+"):
		match one:
			"held":
				out.append_array(marks.held_at().slice(0, 1))
			"trap":
				if _trap >= 0:
					out.append(model.corners[_trap])
			"both":
				out.append_array(_points_of("held+trap"))
			"all":
				out.append_array(marks.held_at())
			"rest":  # all but the first, whom the camera has seen
				var at := marks.held_at()
				out.append_array(at.slice(mini(1, at.size() - 1)) if not at.is_empty() else at)
			"place", "cause":
				out.append(_what[one])
			"near":
				if _trap >= 0:
					out.append_array(marks.near_to(_trap, look.number(&"NEAR")))
			"victim", "maker":
				for p in _parts:
					out.append_array(p.looks(one, marks.coming()))
			_:
				for p in _parts:
					out.append_array(p.points(one))
	return out


func _middle_of(what: String) -> Vector2:
	var pts := _points_of(what)
	return _event_rect.get_center() if pts.is_empty() else PencilShapes.bounds(pts).get_center()


## Whether the player has seen what the event is about, though it still plays: its name is there, or, when it has none, it has reached all it
## catches. Then a press anywhere goes on; STEP itself comes back with the map.
func told() -> bool:
	if not _scene or _waits:
		return false
	var named := look.list(_what["list"]).any(func(q: Dictionary) -> bool: return q["do"] == "name")
	return cues.last_of("name").is_empty() if named else cues.is_so("last")


## Whether the camera is at an event, or on its way there.
func at_event() -> bool:
	return _event and _goal > 0.0


## Where the camera is now (city metres), on its way or there.
func _seen() -> Rect2:
	var share := RaidBoardCues.eased(_pan, _ease)
	return Rect2(_was.position.lerp(_close.position, share), _was.size.lerp(_close.size, share))


func _leave(seconds: float) -> void:
	if _frame["phase"] == "done" and not _door:  # not over the map: from the last event straight to the door, once the raid is over
		if _over_waits:
			_to_the_end(false)
		return
	_combo_open = false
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
		_go_look(last if last.get("look", "") != "rest" else last.merged({"look": "all", "at": Vector2(0.5, 0.5)}, true))  # nobody has seen the first yet
	_in = _goal
	_pan = 1.0
	stage.stand = _stand
	stage.push(_close, _in)
	marks.finish()
	for p in _parts:
		p.finishes()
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
	for p in _parts:
		p.coming(_arrived)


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


## The traps that are laid, and ready, within reach of the one that went off here (city points): a combo is set up.
func _set_up() -> PackedVector2Array:
	var out := PackedVector2Array()
	if not _event or _trap < 0 or _frame["phase"] != "run":
		return out
	var reach := {}
	for what: String in ["foams", "fires", "jams"]:
		for z: Dictionary in _frame[what]:
			if int(z["at"]) == _trap:
				for c: float in z["area"]:
					reach[int(c)] = true
	for t: Dictionary in _frame["traps"]:
		if reach.has(int(t["corner"])) and int(t.get("cool", 0)) == 0:
			out.append(model.corners[int(t["corner"])])
	return out


## Whether the camera stays down for the second half of a combo; then it draws back until both are in the picture.
func _waits_for_more() -> bool:
	var pts := _set_up()
	if pts.is_empty():
		return false
	pts.append(model.corners[_trap])
	var area := stage.area_round(pts, look.number(&"SET_UP_WIDE"), Vector2(0.5, 0.52))
	if not _close.is_equal_approx(area):
		_was = _seen()
		_close = area
		_pan = 0.0
		_pan_takes = look.number(&"SET_UP_TAKES")
		_ease = "both"
	stage.unhush()
	_stay = INF
	_combo_open = true
	return true


func _go_close(area: Rect2, event: bool = true) -> void:
	_event = event
	if not event:
		stage.stickers.only.clear()
	_peopled = false
	stage.safe = look.event_safe if event else look.safe
	if not (event and _scene and not _waits):  # an event that is on the board before the camera goes keeps the name that is still to come
		marks.drop_combo()
	_was = _seen() if _in > 0.0 else area
	_pan = 0.0 if _in > 0.0 and not _close.is_equal_approx(area) else 1.0
	_pan_takes = look.zoom_seconds
	_in_takes = look.zoom_seconds
	_ease = "both"
	_close = area
	_wipes = 0.0
	_goal = 1.0
	_stands(Vector2.ZERO)


## The picture from above goes where the frame at hand wants it (RaidBoardFraming).
func _frame_map(jump: bool = false) -> void:
	framing.heed(model, _frame, marks.to_come(_frame), jump)
	if not framing.moves() and _in < 1.0 and _arrived >= 1.0:
		stage.push(_seen(), smoothstep(0.0, 1.0, _in))


## The player looks closer at the city under screen pixel `p`, or back at the whole raid.
func look_closer(p: Vector2, closer: bool) -> void:
	finish(false)
	_stop()
	settle()
	var to := _zoom + (1 if closer else -1)
	if _zoom < 0 and _goal <= 0.0 and framing.whole != not closer:  # over the map: the whole raid, and back
		framing.whole = not closer
		_frame_map()
		return
	while closer and to < look.look_steps.size() and look.look_steps[to] > stage.home_wide() * look.look_worth:
		to += 1
	if not closer and to >= 0 and look.look_steps[to] > stage.home_wide() * look.look_worth:
		to = -1
	if to >= look.look_steps.size():
		return
	_zoom = maxi(-1, to)
	_door = false
	marks.at_door = false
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


## Down in the street the houses before city point `at` sink, `wide` metres round it; INF: none.
func sink_before(at: Vector2, wide: float) -> void:
	_open_on = at
	_open_wide = wide


## Where a raid ends: the camera goes to the site, with room beside it for what is asked and for the report.
func _go_to_the_door(jump: bool) -> void:
	if _door:
		return
	_door = true
	marks.at_door = true
	_zoom = -1
	var target: int = (_frame["ask"] as Dictionary).get("target", (model.data["targets"] as Array).size() - 1)
	var site := model.target_at(target)  # it and the lot beside it, where our things burn
	var where := {}
	for p in _parts:
		where.merge(p.door(target))
	sink_before(Vector2.INF, 0.0)
	if not where.is_empty():
		_go_close(stage.area_with(where["at"], where["wide"], where["to"]))
	else:
		_go_close(stage.area_with(site.lerp(marks.lot_by(int(model.data["targets"][target]["corner"])), 0.7), look.door_wide, look.door_at))
	_stay = INF
	if jump or Settings.reduce_motion:
		_in = 1.0
		_pan = 1.0
		stage.push(_close, 1.0)


## Whether a part had a use for this press.
func _part_pressed() -> bool:
	for p in _parts:
		if p.pressed():
			return true
	return false


## The raid is over: the camera goes to the door, when the last event has been told (`_over_waits`).
func _over(jump: bool) -> void:
	_over_waits = not jump and _scene and cues.running()
	if not _over_waits:
		_to_the_end(jump)


func _to_the_end(jump: bool) -> void:
	_over_waits = false
	_go_to_the_door(jump)
	var at_once := jump or Settings.reduce_motion
	var takes := look.report_seconds
	for p in _parts:
		var its := p.ending_seconds(_frame)
		if its >= 0.0:
			takes = its
	_report_in = 0.0 if at_once else takes
	_ending_due = true
	if at_once:
		_end(true)
	if _report_in <= 0.0:
		_report(at_once)


## The camera is so many times as fast on the way it goes now.
func hurry(pace: float) -> void:
	_in_takes /= pace
	_pan_takes /= pace


## How it ended is shown, once the camera is at the door.
func _end(jump: bool) -> void:
	_ending_due = false
	_enter(RaidBoardPart.ENDING, jump)


## Asks whether the one at the door stays, once the camera is there.
func _ask() -> void:
	var q: Dictionary = _frame["ask"]
	if q.is_empty() or phase == RaidBoardPart.CHOICE or _in < _goal or _pan < 1.0:
		return
	_enter(RaidBoardPart.CHOICE, false)
	if _taken(RaidBoardPart.CHOICE):
		return
	choice.open(stage.pixel(model.target_at(int(q["target"]))) - Vector2(CHOICE_GAP, look.beacon_px * 0.6) * size.y / 1080.0)
	weigh(false)


## The player weighs staying: what it would burn, and who is lost.
func weigh(yes: bool) -> void:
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
	if _lands_in > 0.0:
		_lands_in -= delta
		if _lands_in <= 0.0:
			_lands_in = 0.0
			_lay_down(false)
	_ask()
	var there := _in == _goal and _pan >= 1.0
	if there and _ending_due:
		_end(false)
	if there and not _rested:
		_rested = true
		for p in _parts:
			p.arrived(phase)
	for p in _parts:
		p.advance(delta)
	stage.open_up(_open_on, _open_wide if _open_wide > 0.0 else look.open_wide, smoothstep(0.4, 1.0, _in) if _open_on != Vector2.INF else 0.0)
	_light_panels(delta)
	_make_way(delta)
	_dim_go(delta)
	_move_camera(delta)
	if leaving():
		_go_from_board(delta)
	if cues.running() or _waits or _scene or _lands_in > 0.0 or phase != _stirred or leaving():
		_stirred = phase
		marks.stir()
	marks.still = _in == _goal and _pan >= 1.0 and not framing.moves()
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
	if _over_waits and not (_scene and cues.running()):
		_to_the_end(false)


func _move_camera(delta: float) -> void:
	if _goal > 0.0 and _in >= 1.0 and not _waits:
		_stay -= delta
		var here := _event and stage.figures.any_in(_close)
		var left := _peopled and not here and _stay < look.close_seconds - LOOKED  # they have gone: so does the camera
		_peopled = _event and (_peopled or here) and (_frame["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["back"]) > 0)
		if (left or _stay <= 0.0) and not _waits_for_more():
			if marks.named():  # the pencil is wiped before the city moves under it
				marks.end_combo()
				_wipes = look.wipe_seconds
			_wipes -= delta
			if _wipes <= 0.0:
				_leave(look.zoom_seconds)
	var framed := framing.advance(delta)
	if _in == _goal and _pan >= 1.0:
		if framed and _in < 1.0:
			stage.push(_seen(), 0.0)
		if _in <= 0.0 and _event:
			_event = false
			stage.stickers.only.clear()
			stage.safe = look.safe
			if phase == RaidBoardPart.EVENT:
				_enter(StringName(_frame["phase"]))
		return
	_in = move_toward(_in, _goal, delta / maxf(_in_takes, 0.001)) if not Settings.reduce_motion else _goal
	_pan = minf(1.0, _pan + delta / maxf(_pan_takes, 0.001))
	stage.stand = _stand_was.lerp(_stand, RaidBoardCues.eased(_pan, _ease))
	stage.push(_seen(), smoothstep(0.0, 1.0, _in))


## Whether the camera is so near an event that the cards, the crew and STEP make way for it.
func is_down() -> bool:
	return _event and (_goal > 0.0 or _in > look.yield_until)


## STEP rests while a frame plays on the map, is gone while the camera is down in the street, and is slapped on again when it is the player's turn.
func _dim_go(delta: float) -> void:
	if go == null or not go.visible:
		return
	var gone := is_down() and not _door and not _combo_open  # at the door it is NEXT, and it comes when all is told; over a combo that is set up there is a choice
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE if gone else Control.MOUSE_FILTER_STOP
	if gone:
		_rests = 0.0
		_go_dim = true
		go.modulate.a = 0.0 if Settings.reduce_motion else move_toward(go.modulate.a, 0.0, delta / look.go_fade)
		return
	var plays: bool = _frame["phase"] == "run" and (cues.running() or _waits) and not told()
	_rests = 0.0 if plays else _rests + delta
	var dim := plays or _go_dim and _rests < look.go_back
	if _go_dim and not dim:
		go.modulate.a = 1.0
		if not Settings.reduce_motion:
			go.slap()
	_go_dim = dim
	if dim:
		go.modulate.a = move_toward(go.modulate.a, 0.0 if _event and _goal > 0.0 and not _door and not _combo_open else look.go_rest, delta / look.go_fade)  # none down in the street


## The order and the candle rest dimmer than the board, and light up under the pointer.
func _light_panels(delta: float) -> void:
	var mouse := get_global_mouse_position()
	for c: Control in [_paper, fuse]:
		var to := 1.0 if c.get_global_rect().has_point(mouse) else look.rest_light * hushed
		c.modulate.v = move_toward(c.modulate.v, to, delta * 4.0)
	if _paper.modulate.v != _dimmed:
		_dimmed = _paper.modulate.v
		_paper.paper.dim(_dimmed)
	_tell_first()
	if not _go_dim:
		go.modulate.a = move_toward(go.modulate.a, 1.0 if go.is_hovered() or marks.hands.held != "" else maxf(hushed, look.go_rest), delta * 4.0)


## Before anything has been placed START is white and the cards that can be taken carry the sign of a choice. Whoever goes to START may go all the same:
## from then on it is as always. In the campaign's `first_raid` it is the roadblock alone; once one stands the traps carry the sign, the next roadblock in hand or not, until one lies there.
func _tell_first() -> void:
	var bare := _is_bare()
	_was_there = _was_there or bare and go.is_hovered()
	_say_go(go.text)
	var traps: bool = first_raid and not bare and _frame["phase"] == "plan" and (_frame["traps"] as Array).is_empty() and not _was_there
	for kind: String in cards:
		var asks: bool = traps and kind != RaidBoardHands.WALL or bare and (not first_raid or kind == RaidBoardHands.WALL)
		(cards[kind] as RaidBoardCard).awaited = asks and (marks.hands.held == "" or traps and marks.hands.held == RaidBoardHands.WALL)


## Nothing has been placed on the board yet.
func _is_bare() -> bool:
	return _frame["phase"] == "plan" and (_frame["roadblocks"] as Array).is_empty() and (_frame["traps"] as Array).is_empty()


## While the camera is at an event the cards and the crew slide off and the order up, all but its head; they are back with the map.
func _make_way(delta: float) -> void:
	if _leaving >= 0.0:
		return
	var to := 1.0 if is_down() or report.paper != null else 0.0  # nor do they lie under the report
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
			by = Vector2(-crew.covers().x - EDGE * 2.0, 0)
		elif c == _extra:
			by.x = size.x - (_homes[c] as Vector2).x + EDGE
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


## `may_wait`: a part may hold it back until what brings it about has happened.
func _put(jump: bool, may_wait: bool = false) -> void:
	fuse.set_alight(0)
	marks.strike("")
	if jump or _frame["did"] != "step" or _frame["phase"] == "done" or marks.hands.held == RaidBoardHands.REROUTE:  # whoever goes on is through with it
		var on := marks.carried
		_hold("" if jump else _next_in_hand())
		_carries = on if marks.hands.held != "" else Vector2.INF
	var words := {"plan": "START", "run": "STEP", "done": "NEXT", "gain": "SKIP", "gained": "NEXT", "keep": "KEEP NOTHING", "kept": "NEXT"}
	_say_go(words.get(_frame["phase"], "START"))
	go.visible = words.has(_frame["phase"]) and not _frame["phase"] == "done" and _lets_next(phase)  # before the marks: at the end of a raid they call the report, which shows it
	var before := marks.frame() if not marks.frame().is_empty() and _shown == model else {}
	for p in _parts:
		p.shows(before, _frame, jump)
	_shown = model
	var may: Variant = RaidBoardHands.extra(_frame, "cards")
	burn.show_cards(model.book, may if may is Array else [], jump)
	_keep_clear()
	marks.line_waits = 0.0
	for p in _parts if may_wait else ([] as Array[RaidBoardPart]):
		var wait := p.waits(before, _frame)
		marks.line_waits = maxf(marks.line_waits, wait.get("line", 0.0))
		_lands_in = maxf(_lands_in, wait.get("all", 0.0))
	if _lands_in <= 0.0:
		_lay_down(jump)


## What is in hand after this frame: the same piece again while a round is planned and there is another one of it.
func _next_in_hand() -> String:
	var it := marks.hands.held
	if _frame["phase"] != "plan" or not _frame["did"] in ["roadblock", "trap", "taken_back"]:
		return ""
	var stock: Dictionary = _frame["stock"]
	if it == RaidBoardHands.WALL:
		return it if int(stock["roadblocks"]) > 0 and not _frame["used_up"]["roadblock"] and not (_frame["open_streets"] as Array).is_empty() else ""
	return it if RaidBoardHands.has_trap(_frame, it) and not marks.hands.corners(_frame).is_empty() else ""


## The frame that was held back is on the board now, if one was.
func land() -> void:
	if _lands_in > 0.0:
		_lands_in = 0.0
		_lay_down(false)


func _lay_down(jump: bool) -> void:
	marks.show_frame(model, _frame, jump)
	fuse.lost = model.lost(_frame).has((model.data["targets"] as Array).size() - 1)
	fuse.show_evidence(int(_frame["evidence"]), int(model.data["evidence"]), model.data["bands"], look.rush_seconds if not jump and not Settings.reduce_motion and (_frame["result"] as Dictionary).get("late", false) else 0.0)
	_column.show_units(_frame["units"], int(_frame["round"]), 0.0 if jump or Settings.reduce_motion else marks.hits.due())
	for kind: String in cards:
		var card: RaidBoardCard = cards[kind]
		card.set_count(RaidBoardHands.count(_frame, kind), jump)
		card.disabled = not RaidBoardHands.may_take(_frame, kind)
	_show_extras(jump)
	for c: Control in [_paper, fuse, _hand, crew, page_tab, _carried, _extra]:
		c.visible = not _frame.has("offer") and (c != page_tab or _known.size() > 0) and (c == fuse or not _frame["phase"] in ["keep", "kept"])  # there: only what may stay
	if _frame.has("built"):
		var b: Dictionary = _frame["built"]
		for q: Array in b["all"]:
			stage.works.add(b["kind"], int(q[0]), int(q[1]))
	crew.show_frame(model, _frame)
	for p in _parts:
		p.shown(marks.frame_before(), _frame, jump)
	if _carries != Vector2.INF:
		carry(_carries)
		_carries = Vector2.INF
	if jump:
		_ask()


## The extra pieces that are in hand now, and the cards that can be burned. Whatever a card gives comes to hand at once.
func _show_extras(jump: bool) -> void:
	var seen := 0
	for q: Array in EXTRAS:
		var it: Variant = RaidBoardHands.extra(_frame, q[2])
		var card: RaidBoardCard = extra_cards[q[0]]
		var left := int(it["left"]) if it is Dictionary else 0
		card.set_count(left, jump)
		card.disabled = left < 1 or (it.get("corners", it.get("streets", it.get("from", []))) as Array).is_empty()
		card.visible = not card.disabled
		seen += int(card.visible)
	_extra.columns = clampi(seen, 1, 2)  # from the right edge on, so that they do not reach into the map
	_extra.size = Vector2.ZERO
	var x := size.x - EDGE - (RaidBoardCard.SIZE.x + HAND_GAP) * _extra.columns + HAND_GAP
	if _homes.has(_extra):  # they are out of the way, or on it: their place has moved, they have not come back
		_extra.position.x += x - (_homes[_extra] as Vector2).x
		_homes[_extra] = Vector2(x, (_homes[_extra] as Vector2).y)
	else:
		_extra.position.x = x
	if (extra_cards[RaidBoardHands.REROUTE] as RaidBoardCard).visible and not jump and _frame["did"] in ["burned", "rerouted"]:
		_hold(RaidBoardHands.REROUTE)
	var fast: Variant = RaidBoardHands.extra(_frame, "fast")
	fuse.set_fast(fast != null and int(fast) > 0)
	_keep_clear()


## Their report on the raid, in the half of the map the site is not in.
func _report(jump: bool) -> void:
	_report_in = INF
	if _ending_due:
		_end(jump)
	_enter(RaidBoardPart.REPORT, jump)
	go.visible = _lets_next(RaidBoardPart.REPORT)  # read it, then on
	if _taken(RaidBoardPart.REPORT):
		return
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
		_paper.add_row("FROM", model.data["start"])
	stamps.clear()
	var targets: Array = model.data["targets"]
	if targets.size() > 1:  # then the order says all of them, and what became of each so far
		_paper.title_label.text = ORDER
		for g: Dictionary in targets:
			var stamp := RaidLostStamp.new()
			var line := _paper.add_row(g["name"], "")
			line.custom_minimum_size = stamp.custom_minimum_size
			line.add_child(stamp)
			stamps.append(stamp)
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
		card.gui_input.connect(_drag_card.bind(card))
		cards[c[0]] = card
		_explain(card, String(c[1]), String((model.data.get("trap_words", {}) as Dictionary).get(c[0], WALL_SAYS if c[0] == "WALL" else "")))
		hand.add_child(card)
	hand.position = Vector2(size.x - EDGE - RaidBoardCard.SIZE.x * 2 - HAND_GAP, EDGE)
	_hand_at = hand.position
	_hud.add_child(hand)
	page_tab = RaidBoardPageTab.new()
	page_tab.position = hand.position + Vector2(0, (RaidBoardCard.SIZE.y + HAND_GAP) * 3 + HAND_GAP)
	page_tab.pressed.connect(open_page)
	_hud.add_child(page_tab)
	_show_carried(page_tab.position + Vector2(RaidBoardCard.SIZE.x + HAND_GAP, 0))
	_extra = GridContainer.new()
	_extra.columns = 2
	_extra.layout_direction = Control.LAYOUT_DIRECTION_RTL  # the first one at the edge
	_extra.add_theme_constant_override("h_separation", HAND_GAP)
	_extra.add_theme_constant_override("v_separation", HAND_GAP)
	extra_cards.clear()
	for q: Array in EXTRAS:
		var card := RaidBoardCard.new(q[0], q[1], look.piece_color(q[0]))
		card.pressed.connect(func() -> void: _hold(card.kind if card.button_pressed else ""))
		card.gui_input.connect(_drag_card.bind(card))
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
	crew.stays.connect(func(sign: String) -> void:
		var photo: Control = crew.rows[sign]
		stays.emit(RaidBoardCrew.bound(model, sign), photo.global_position - global_position + Vector2(photo.size.x, photo.size.y * 0.5)))
	crew.picked.connect(func(sign: String) -> void: _hold(RaidBoardHands.POST, -1, "" if marks.hands.person == sign else sign))
	crew.size = Vector2.ZERO
	crew.position = Vector2(EDGE, size.y - EDGE - crew.covers().y)
	_hud.add_child(crew)
	go = null
	_keep_clear()


## What of the screen the panels take: nothing of the map is set down under them. The cards to burn count while there are any, and so do the extra pieces; the row
## under the hand they come to is kept free of the plate before they are there.
func _keep_clear() -> void:
	marks.keep_clear = [Rect2(fuse.position, fuse.size), Rect2(_hand_at, Vector2(RaidBoardCard.SIZE.x * 2 + HAND_GAP, RaidBoardCard.SIZE.y * 3 + HAND_GAP * 2)),
		Rect2(0, 0, PAPER_W + EDGE * 2, size.y)]
	for c: Control in [page_tab, _carried]:
		if c.visible and c.get_combined_minimum_size().y > 0.0 and (c != page_tab or _known.size() > 0):
			marks.keep_clear.append(Rect2(_homes.get(c, c.position), c.size.max(c.get_combined_minimum_size())))
	var extra := extra_cards.values().filter(func(c: RaidBoardCard) -> bool: return c.visible).size()
	var wide_of := func(n: int) -> float: return (RaidBoardCard.SIZE.x + HAND_GAP) * n - HAND_GAP
	var row := page_tab.position.y + CARRIED * 2 + CARRIED_GAP + HAND_GAP * 2
	if extra > 0 and _extra.visible:
		var high := (RaidBoardCard.SIZE.y + HAND_GAP) * ceili(extra * 0.5) - HAND_GAP
		marks.keep_clear.append(Rect2(size.x - EDGE - wide_of.call(mini(2, extra)), row, wide_of.call(mini(2, extra)), high))
	marks.soon = Rect2(_hand_at.x, row, wide_of.call(2), RaidBoardCard.SIZE.y)
	var most := BURN_MOST * (RaidBurnCard.SIZE.x + RaidBurnRow.GAP)
	marks.later = Rect2((size.x - most) * 0.5, size.y - RaidBurnRow.OUT.z, most, RaidBurnRow.OUT.z)
	var wide := burn.cards.size() * (RaidBurnCard.SIZE.x + RaidBurnRow.GAP)
	if wide > 0.0:
		marks.keep_clear.append(Rect2((size.x - wide) * 0.5, size.y - RaidBurnRow.OUT.z, wide, RaidBurnRow.OUT.z))


func _place_go() -> void:
	go.position = Vector2(size.x - EDGE - maxf(RaidBoardCard.SIZE.x + HAND_GAP * 0.5 + go.size.x * 0.5, go.size.x), size.y - EDGE * 1.5 - go.size.y)


## Words of the big sticker that take nothing: white and smaller (ONE HAND).
const WAYS: Array[String] = ["SKIP", "KEEP NOTHING"]
## How big they are (px): smaller than the act, larger than a page's other ways.
const WAY_SIZE := 54


## The big sticker's word, in our pink where it is the page's act (red is theirs): a sticker is printed once, so another word is another sticker.
func _say_go(word: String) -> void:
	var fill := RaidSticker.WHITE if word in WAYS or _is_bare() and not _was_there else RaidSticker.PINK
	if go != null and go.text == word and (go.fill == fill or go.button_pressed):  # never taken away under a press
		return
	var shows := go == null or go.visible or go.text != word
	var light := go.modulate.a if go != null and _go_dim else 1.0
	if go != null:
		go.queue_free()
	go = RaidSticker.new(word, WAY_SIZE if word in WAYS else UiTheme.DISPLAY, fill)
	go.visible = shows
	go.modulate.a = light
	go.name = "Go"
	go.pressed.connect(func() -> void:
		if _part_pressed():
			return
		if _scene and (cues.running() or _waits) and not told():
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
		tip.clear = Rect2(fuse.position, fuse.size)
		tip.signs = Rect2(PanelLayer.LOOK.tabs_at.position - global_position, PanelLayer.LOOK.tabs_at.size)
		var at := Rect2(on.global_position - global_position, on.size)
		if on.get_parent() == crew:  # beside all the photos, so that it lies on none
			at.position.x = crew.position.x
			at.size.x = crew.covers().x
		tip.tell(at, String(title), String(words))


## Where the places they come for are on the map (px): their signs, and their names and hearts.
func _places() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if stage.near() > RaidBoardMarks.OVER_MAP:
		return out
	for i in (model.data["sites"] as Array).size():
		if marks.aimed_at(i) >= 0:
			var at := marks.site_pixel(i)
			out.append(Rect2(at, Vector2.ZERO).grow(marks.site_r(i)))
			out.append(marks.heaps.name_box(at, model.data["sites"][i]["name"]))
	return out


## With nothing in hand: whoever stands under the pointer, or the site a person could go to.
func _tell_map(p: Vector2) -> void:
	tip.off = _places()
	var on := Rect2(p - Vector2.ONE * look.unit_px, Vector2.ONE * look.unit_px * 2.0)
	var u := marks.unit_at(p) if marks.hands.held == "" else {}
	if not u.is_empty():
		var q := model.book.of("units", String(u["kind"]))
		tip.tell(on, String(q.get("name", "")), unit_words(u), true)
		return
	if marks.pointed["what"] == "site":
		var site: Dictionary = model.data["sites"][int(marks.pointed["id"])]
		var q := model.book.of("sites", String(site["kind"]))
		on = Rect2(marks.site_pixel(int(marks.pointed["id"])), Vector2.ZERO).grow(maxf(look.unit_px, marks.site_r(int(marks.pointed["id"]))))  # beside the whole sign
		tip.tell(on, String(q.get("name", "")), String(q.get("says", "")), true)
		return
	if marks.pointed["what"] == "play":
		var q := model.book.of("works", String(_frame["keep"][int(marks.pointed["id"])]["kind"]))
		tip.tell(on, String(q.get("name", "")), String(q.get("says", "")), true)
		return
	tip.drop()


## What pointing at unit `u` tells: on the map who stands on its corner, that it walks the wrong way, and what its kind does.
func unit_words(u: Dictionary) -> String:
	var lines := PackedStringArray()
	var here := marks.heaps.who(int(u["corner"]))
	if stage.near() < 0.5 and (here.size() > 1 or int(here.get(u["kind"], 0)) > 1):
		var each := PackedStringArray()
		for kind: String in here:
			each.append("%dx %s" % [here[kind], String(model.book.of("units", kind).get("name", ""))])
		lines.append(", ".join(each))
	if marks.turned_round(u):
		lines.append("Walks the wrong way.")
	lines.append(String(model.book.of("units", String(u["kind"])).get("says", "")))
	return "\n".join(lines)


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
	hold(true)
	page.open(model.book, _known, _fresh(), _frame.get("carried", model.data.get("carried", [])), false)
	_looked.assign(_known)
	page_tab.show_count(_known.size(), model.book.combos.size(), 0, true)


func close_page() -> void:
	if page.visible:
		hold(false)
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


## Whoever is in hand goes back to where they were.
func put_back() -> void:
	if marks.hands.held == RaidBoardHands.POST:
		_hold("")


## The parts on the board.
func parts() -> Array[RaidBoardPart]:
	return _parts


## The pointer is on screen pixel `p`, with what is in hand: a yellow circle where a click does something, a red slash where it may not go.
func carry(p: Vector2) -> void:
	marks.pointer = p
	marks.carried = p if marks.hands.held != "" else Vector2.INF
	marks.point_at(marks.hands.aim(p))
	_tell_map(p)


## A piece is dragged too, as cards are in a fight: it is in hand from the press on, and let go over the board it goes there. Where it may not, it stays in hand.
func _drag_card(e: InputEvent, card: RaidBoardCard) -> void:
	var mouse := e as InputEventMouse
	if mouse == null or held or marks.hands.held != card.kind:
		return
	var p := get_global_transform().affine_inverse() * (card.get_global_transform() * mouse.position)
	if e is InputEventMouseMotion and mouse.button_mask & MOUSE_BUTTON_MASK_LEFT:
		carry(p)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not e.is_pressed() and not Rect2(Vector2.ZERO, card.size).has_point(mouse.position):
		press(p)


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
		if hands.held != "" and at["what"] != "":
			for part in _parts:
				part.refused(at)
		if hands.held == RaidBoardHands.POST:  # no post there
			put_back()
			return true
		return false
	var more: Dictionary = {"lift": RaidBoardHands.DRIVE, "instead": RaidBoardHands.YARD, "from": RaidBoardHands.REROUTE}
	if more.has(move["do"]):
		_hold(more[move["do"]], int(move.get("street", move.get("corner", -1))))
		carry(p)
	else:
		played.emit(move)
	return true


## What a click on screen pixel `p` is meant for while something still plays: a trap that can go off, or a place for what is in hand.
func wanted(p: Vector2) -> Dictionary:
	if _waits:
		return RaidBoardHands.NOTHING
	var at := marks.hands.aim(p)
	if marks.missing.has(RaidBoardMarks.PIECES) and at["what"] != "corner":  # the traps lie there from the start, the rest is not drawn yet
		return RaidBoardHands.NOTHING
	var springs: bool = marks.hands.move(at).get("do", "") in ["spring", "again"]
	return at if springs or (marks.hands.held != "" and at["what"] != "") else RaidBoardHands.NOTHING


## All that played is there now: the same click takes what it was meant for (`wanted`), wherever that is on the screen by now.
func take(meant: Dictionary) -> void:
	if meant["what"] == "":
		return
	var p := marks.spot_of(meant)
	var at := marks.hands.aim(p)
	if at["what"] == meant["what"] and int(at["id"]) == int(meant["id"]):
		press(p)


func _gui_input(e: InputEvent) -> void:
	if model == null or held:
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
		var meant := wanted(b.position) if b.pressed else RaidBoardHands.NOTHING
		if not b.pressed:
			_drag = Vector2.INF
		elif _part_pressed():
			take(meant)
		elif _lands_in > 0.0:
			land()
			marks.finish()
			take(meant)
		elif told() and marks.named() and meant["what"] == "" and _frame["phase"] == "run":
			go_pressed.emit()  # it has been read: on with the raid
		elif _scene and (cues.running() or _waits):
			finish()
			take(meant)
		elif not press(b.position) and marks.hands.held == "":
			if at_event() and _frame["phase"] == "run":  # through with it
				_leave(look.zoom_seconds)
			else:
				_drag = b.position
	elif b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
		_hold("")
	elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		look_closer(b.position, b.button_index == MOUSE_BUTTON_WHEEL_UP)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and page.visible:
		close_page()
		accept_event()
