class_name RaidBoardRound
extends RaidBoardPart
## The clock of the raid on the map (boards start_walk and turn_end): START lights the evidence and they set off, every STEP uses up their line and
## our stack, and when the next group is here the board says so, one thing after another, before the hand fills. Its cue lists and numbers are in
## content/config/raid_shots/clock.tres. Everything it holds back is on the board at once after a press (`_finish`).

const START := &"START"
const START_LATER := &"START_LATER"
const STILL := &"STILL"
const TURN_END := &"TURN_END"
const TURN_END_LAST := &"TURN_END_LAST"

var _started := false  # this raid has had its first START
var _setting_off := false  # START was pressed, they have not gone yet
var _turning := false  # the end of a round is being told
var _due := &""  # its list, once the camera is back from an event
var _came: Array[int] = []  # who came while the camera was at an event: seen once it is back
var _pops := -1.0  # seconds since they appear; less than 0: not yet
var _go_waits := false  # STEP comes on once they stand
var _knocks: Dictionary = {}  # raided site -> seconds since its crosshair was knocked; less than 0: not yet
var _go_at := Rect2()  # where the big sticker was
var _counts: Dictionary = {}  # card kind -> how many the round gives, held back
var _heard: RaidBoardCard  # one of the cards whose press is heard
var _held_for := 0.0  # seconds STEP has been held down
var _ran := false  # it walked on by itself: letting go is no press
var _steps := 0  # taken since START
var _left: Dictionary = {}  # corner -> how many streets it is to the nearest raided site
var _arrow: RaidBoardRunOn
var _news := false  # this frame has something to decide
## The rules themselves say when there is something to decide (`decide`), not the frames.
var ruled := false


func opening(_model: RaidBoardModel) -> void:
	_started = false
	_steps = 0
	_left.clear()
	_setting_off = false
	_turning = false
	_go_waits = false
	_came.clear()
	_pops = -1.0
	_ran = false
	_due = &""
	_counts.clear()
	_knocks.clear()


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	var first := _setting_off
	_finish()
	view.marks.crosses.clear()
	_knocks.clear()
	_listen()
	var known: Array = frame.get("groups_known", [])
	if not ruled:
		_news = _asks(before, frame)
	if jump or Settings.reduce_motion or not frame["phase"] in ["crew", "plan", "run"]:
		view._column.show_known(known)
		view._column.ink(0.0)
		view._column.unbar(0.0)
		_burn(frame)
		_started = _started or int(frame["round"]) > 0 or frame["phase"] == "run"
		return
	if frame["did"] == "start":
		view._column.show_known(known)
		_start()
		return
	_burn(frame)
	if before.is_empty() or int(frame["round"]) <= int(before["round"]):
		view._column.show_known(known)
		if frame["did"] == "step":
			_step(before, frame, first)
		return
	_turn(before, frame)


func advance(delta: float) -> void:
	if view.go != null and view.go.visible:
		_go_at = Rect2(view.go.position, view.go.size)
	if _due != &"" and not view.at_event() and (view._in <= 0.0 or view._zoom >= 0):  # the map is at rest, or somebody looks closer
		view.cues.begin(view.look.list(_due))
		view.cues.advance(_n(&"STEP_SEEN"))  # the step itself was told down there
		_due = &""
	_pop(delta)
	var stand := not view.marks.walking()
	if _go_waits and stand:
		_go_waits = false
		_show_go()
	for i: int in _knocks.keys():
		if float(_knocks[i]) == 0.0 and not stand:
			continue
		_knocks[i] = float(_knocks[i]) + delta
		var share := float(_knocks[i]) / _n(&"KNOCK_SECONDS")
		view.marks.crosses[i] = lerpf(_n(&"KNOCK_FROM"), 1.0, clampf(share, 0.0, 1.0))
		if share >= 1.0:
			_knocks.erase(i)
			view.marks.crosses.erase(i)
	_run_on(delta)
	_show_run_on(delta)


func cue(q: Dictionary) -> void:
	match q.get("what", ""):
		"light":
			view.fuse.light(true)
		"set_off":
			_set_off()
		"ring":  # they are here: nobody has to say so any more
			_pops = 0.0
			view.marks.rings = []
			view.marks.lay()
		"order":
			view._column.ink(_n(&"INK_SECONDS"))
		"bar":
			view._column.unbar(_n(&"BAR_SECONDS"))
		"next":
			view.marks.rings = view.marks.to_come(view.marks.frame())
			view.marks.lay()
		"hand":
			_fill(false)
		"go":
			_turning = false
			_show_go()


## A press while the round ends shows all of it, and counts as what it was meant for; one after START sends them off now.
func pressed() -> bool:
	if _ran:
		_ran = false
		return true
	if _setting_off:
		_set_off()
		return true
	_finish()
	return false


# --- START and STEP -------------------------------------------------------------------------

## The button is torn off, the stack catches fire, and the first step comes by itself.
func _start() -> void:
	_steps = 0
	_setting_off = true
	view.go.visible = false
	if _go_at.has_area():
		var old := RaidSticker.new("START", UiTheme.DISPLAY).stamp_only()
		old.position = _go_at.position
		view.go.get_parent().add_child(old)
		old.peel()
		old.visibility_changed.connect(old.queue_free)
	view.cues.begin(view.look.list(START_LATER if _started else START))
	_started = true


## Whether the next frame has something to decide: whoever holds STEP down stops there, and after START nobody takes the first step for the player.
func decide(yes: bool) -> void:
	_news = yes


## They go, unless something can be done before they do: then STEP waits for the player.
func _set_off() -> void:
	if not _setting_off:
		return
	if ruled and _news:
		_setting_off = false
		_show_go()
		return
	view.fuse.light(false)
	view.go_pressed.emit()  # whoever owns the rules answers with their first step


## `first`: the step that START took.
func _step(before: Dictionary, frame: Dictionary, first: bool) -> void:
	_steps += 1
	if view.at_event():
		return
	if first:
		_go_waits = true
		view.go.visible = false
	if not view.marks.walking():
		view.cues.begin(view.look.list(STILL))
		return
	_set_going(frame, {}, _is_plain(before, frame))
	var had := _near(before, view.model.corners.size())
	for i: int in _near(frame):
		if not had.has(i) or int(had[i]) > int(_near(frame)[i]):  # somebody came nearer
			_knocks[i] = 0.0


## They walk, the head of the line first; whoever is in `later` sets off so many seconds after that. `plain`: the last
## of them is there after PLAIN_SECONDS.
func _set_going(frame: Dictionary, later: Dictionary, plain: bool = false) -> void:
	var late := {}
	var ranks := order(frame)
	for i in ranks.size():
		late[ranks[i]] = minf(i * _n(&"APART"), _n(&"APART_MOST")) + float(later.get(ranks[i], 0.0))
	view.marks.set_off(late, (_n(&"PLAIN_SECONDS") - minf((ranks.size() - 1) * _n(&"APART"), _n(&"APART_MOST"))) if plain else view.look.step_seconds - _n(&"APART_MOST"))


## Whether nothing can come of the step to `frame`: not one of the first after START, nobody rams, climbs or is hit, nobody has a trap that
## is ready, or a raided site, close ahead. Then they walk faster.
func _is_plain(before: Dictionary, frame: Dictionary) -> bool:
	if _left.is_empty():
		_left = streets_left(view.model)
	if _steps <= int(_n(&"FIRST_STEPS")) or not RaidBoardHits.between(before, frame).is_empty():
		return false
	var near := near_corners(view.model, frame, int(_n(&"PLAIN_FAR")), _left)
	for f: Dictionary in [before, frame]:
		for u: Dictionary in f["units"]:
			if not u["out"] and (int(u["smash"]) >= 0 or near.has(int(u["corner"]))):
				return false
	return true


## The corners from which a trap that is ready lies `far` streets or fewer ahead, or a raided site is as near. A trap that is behind them does not count.
static func near_corners(model: RaidBoardModel, frame: Dictionary, far: int, left: Dictionary = streets_left(model)) -> Dictionary:
	var out := {}
	for t: Dictionary in frame["traps"]:
		if int(t.get("cool", 0)) == 0:
			out[int(t["corner"])] = true
	for g: Dictionary in model.data["targets"]:
		out[int(g["corner"])] = true
	for i in far:
		var next := {}
		for s: Dictionary in model.data["streets"]:
			for way: Array in [[int(s["a"]), int(s["b"])], [int(s["b"]), int(s["a"])]]:
				if out.has(way[0]) and int(left.get(way[1], 0)) >= int(left.get(way[0], 0)):
					next[way[1]] = true
		out.merge(next)
	return out


## How many streets it is from each corner to the nearest raided site.
static func streets_left(model: RaidBoardModel) -> Dictionary:
	var out := {}
	for g: Dictionary in model.data["targets"]:
		out[int(g["corner"])] = 0
	var more := true
	while more:
		more = false
		for s: Dictionary in model.data["streets"]:
			for way: Array in [[int(s["a"]), int(s["b"])], [int(s["b"]), int(s["a"])]]:
				if out.has(way[0]) and int(out.get(way[1], 1 << 20)) > int(out[way[0]]) + 1:
					out[way[1]] = int(out[way[0]]) + 1
					more = true
	return out


## The units of `frame` on the map, the furthest along their way in first, of two as far the lower number.
static func order(frame: Dictionary) -> Array[int]:
	var far := {}
	var out: Array[int] = []
	for u: Dictionary in frame["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		var id := int(u["id"])
		far[id] = -1
		for way: Array in frame["routes"]:
			far[id] = maxi(far[id], way.find(float(u["corner"])))
		out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return a < b if far[a] == far[b] else far[a] > far[b])
	return out


## The raided sites (their place in `targets`) that the head of a line is NEAR_SITE corners or fewer from (`more`: so many further), and how many it is.
func _near(frame: Dictionary, more: int = 0) -> Dictionary:
	var out := {}
	var targets: Array = view.model.data["targets"]
	for way: Array in frame["routes"]:
		var left := way.size() - 1
		if left < 1 or left > int(_n(&"NEAR_SITE")) + more:
			continue
		for i in targets.size():
			if int(targets[i]["corner"]) == int(way.back()):
				out[i] = mini(left, out.get(i, left))
	return out


## The stack burns while they are on the streets, though no sheet is gone yet.
func _burn(frame: Dictionary) -> void:
	if frame["phase"] == "run":
		view.fuse.light(false)
	elif int(frame["evidence"]) >= int(view.model.data["evidence"]):
		view.fuse.put_out()


# --- STEP held down -------------------------------------------------------------------------

## While STEP is held they walk on, until there is something to decide.
func _run_on(delta: float) -> void:
	var on: bool = view.go != null and view.go.visible and _go_down() and view.phase == RUN
	_held_for = _held_for + delta if on else 0.0
	if view.go == null or not _go_down():
		_ran = false
	if not on or _held_for < _n(&"HOLD_AFTER") or view.cues.running() or view.marks.walking() or view.at_event():
		return
	if _ran and _news:
		return
	_ran = true
	view.go_pressed.emit()


## STEP says that it can be held as long as nobody is near one of our pieces or the site and nothing is asked; it stays pressed in while they walk on.
func _show_run_on(delta: float) -> void:
	if view.go == null:
		return
	if _arrow == null or not is_instance_valid(_arrow) or _arrow.get_parent() != view.go:
		_arrow = RaidBoardRunOn.new(view.go, view.look)
		view.go.add_child(_arrow)
	var frame := view.marks.frame()
	_arrow.visible = view.phase == RUN and not _news and is_quiet(frame) and _near(frame).is_empty()
	_arrow.press_in(_ran and _go_down() and not _news, delta)


## Whether nothing can be decided in frame `f`: none of our pieces would catch somebody, and nobody is asked anything.
static func is_quiet(f: Dictionary) -> bool:
	return not f.is_empty() and f["phase"] == "run" and (f["reaches"] as Array).is_empty() and (f["ask"] as Dictionary).is_empty()


## Whether STEP is held down.
func _go_down() -> bool:
	return view.go.button_pressed


## Whether frame `now` has something to decide that the one before had not: a piece that would catch somebody else, a question, no plain step.
static func _asks(before: Dictionary, now: Dictionary) -> bool:
	if before.is_empty() or now["phase"] != "run" or now["did"] != "step" or not (now["ask"] as Dictionary).is_empty():
		return true
	var had: Array = (before["reaches"] as Array).map(_piece)
	return (now["reaches"] as Array).any(func(q: Dictionary) -> bool: return not had.has(_piece(q)))


static func _piece(q: Dictionary) -> String:
	return "%s %s" % [q.get("trap", ""), q.get("feature", "")]


# --- the end of a round ---------------------------------------------------------------------

## The next group is here: ring, order, next ring and hand wait for their cues.
func _turn(before: Dictionary, frame: Dictionary) -> void:
	_turning = true
	var column := view._column
	var known: Array = frame.get("groups_known", [])
	column.show_known(known, true)
	column.hold_ink()
	view.go.visible = false
	view.marks.missing = [RaidBoardMarks.PLACES]
	view.marks.rings = [int(frame["round"])]
	for kind: String in view.cards:
		var had := _stock(before, kind)
		var has := _stock(frame, kind)
		if has > had:
			_counts[kind] = has
			var off: bool = (view.cards[kind] as RaidBoardCard).disabled
			view.cards[kind].set_count(had)
			view.cards[kind].disabled = off or had < 1
	var fresh := {}
	var at_once: bool = view.at_event()
	for u: Dictionary in frame["units"]:
		if int(u["group"]) == int(frame["round"]):
			fresh[int(u["id"])] = view.look.step_seconds + _n(&"RING_FIRST")
	if not at_once:
		_set_going(frame, fresh)
	else:
		_came.assign(fresh.keys())
		for id in _came:
			view.marks.sizes[id] = 0.0
	view.marks.lay()
	var last := view.marks.to_come(frame).is_empty()
	_due = TURN_END_LAST if last else TURN_END
	if not at_once:
		view.cues.begin(view.look.list(_due))
		_due = &""


static func _stock(frame: Dictionary, kind: String) -> int:
	var stock: Dictionary = frame["stock"]
	return int(stock["roadblocks"]) if kind == "WALL" else int((stock["traps"] as Dictionary).get(kind, 0))


## Who came meanwhile appears where the ring was.
func _pop(delta: float) -> void:
	if _pops < 0.0 or _came.is_empty():
		return
	_pops += delta
	var share := clampf(_pops / _n(&"POP_SECONDS"), 0.0, 1.0)
	for id in _came:
		view.marks.sizes[id] = lerpf(_n(&"POP_FROM"), 1.0, share)
	if share >= 1.0:
		_let_come()


func _let_come() -> void:
	for id in _came:
		view.marks.sizes.erase(id)
	_came.clear()
	_pops = -1.0


## What the round gives lands in the hand, and where it may go lights up.
func _fill(jump: bool) -> void:
	for kind: String in _counts:
		var card: RaidBoardCard = view.cards[kind]
		card.set_count(RaidBoardHands.count(view.marks.frame(), kind), jump)
		card.disabled = not RaidBoardHands.may_take(view.marks.frame(), kind)
	_counts.clear()
	view.marks.missing = []
	view.marks.lay()


## All that is held back is there.
func _finish() -> void:
	_setting_off = false
	_let_come()
	if _go_waits:
		_go_waits = false
		view.go.visible = true
	if not _turning:
		return
	_turning = false
	_due = &""
	view._column.ink(0.0)
	view._column.unbar(0.0)
	view.marks.rings = view.marks.to_come(view.marks.frame())
	_fill(true)
	view.go.visible = true


## A card that is taken while the round still ends shows the rest at once.
func _listen() -> void:
	if view.cards.is_empty() or _heard == view.cards["WALL"]:
		return
	_heard = view.cards["WALL"]
	for card: RaidBoardCard in view.cards.values():
		card.pressed.connect(func() -> void:
			if _turning:
				_finish())


func _show_go() -> void:
	view.go.visible = true
	view.go.modulate.a = 1.0
	view._go_dim = false  # the view would slap it on once more
	if not Settings.reduce_motion:
		view.go.slap()


func _n(key: StringName) -> float:
	return view.look.number(key)
