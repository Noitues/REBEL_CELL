class_name RaidBoardCues
extends RefCounted
## The cue list of what one frame of a raid shows: when the camera moves, when the trap goes off, how far the city steps back, when it has
## all played out. The lists are look data (`RaidBoardLookData.shots`); every cue hangs on a fact, not on a clock: the view tells which facts
## came true, or in how many seconds they will, and asks what is due. No node and no camera in here.

## The frame was asked for; the camera is there; the trap goes off; it reaches the first unit it catches; the last one; the first one has come to
## rest (thrown, boxed, stuck); the first one has turned round; the container is down; its name is down again; nobody walks any more.
const FACTS: Array[String] = ["called", "there", "sprung", "contact", "last", "settled", "turned", "landed", "read", "walked"]
## Move the camera; let the trap go off; the name comes down; the city steps back; the camera leaves; the frame has played out;
## a part of the board does something (RaidBoardPart.cue).
const DOES: Array[String] = ["look", "spring", "name", "hush", "leave", "out", "part"]
## The event as the board frames it by itself; whom it caught first; the trap; the two of them; all it caught; where it happens; what did it (the
## trap that went off, else that place); the nearest one on its way to the trap, when it is not far. Several, joined with "+", are seen together.
## "same": the middle stays, `share` of what is in the picture is seen. "victim", "maker": what a part says (RaidBoardPart.looks). "ahead": where those who run will be, "squad": those next to the sign that turns them, "press": a crowd and what it stands against, "box": what blows before one of them, "gropes": that one, "pinch": one between two cars, "fooled": our siren and those it fools (RaidBoardPart.points). With "behind" the camera stands behind them (RaidBoardPart.behind).
## A look with "stand": Vector2(turned by, lower by) (degrees) is seen from there, not from where the camera stands else.
const LOOKS: Array[String] = ["event", "held", "trap", "both", "all", "rest", "place", "cause", "near", "same", "victim", "maker", "ahead", "squad", "press", "box", "gropes", "pinch", "fooled", "caught"]
## A name never comes before what it names has come to rest.
const NAMED_AFTER: Array[String] = ["settled", "last", "turned", "landed", "walked"]
const EASES: Array[String] = ["both", "in", "out", "line"]
const EASE_POWER := 2.0

var _left: Array[Dictionary] = []
var _at: Dictionary = {}  # fact -> the second it comes true
var _t := 0.0
var _runs := false


## A new list; what was left of the one before is forgotten.
func begin(list: Array) -> void:
	_left.assign(list)
	_at = {"called": 0.0}
	_t = 0.0
	_runs = not list.is_empty()


func stop() -> void:
	_left.clear()
	_runs = false


## Until the frame has played out.
func running() -> bool:
	return _runs


## Fact `fact` comes true `in_seconds` from now (less than 0: it was that long ago).
func know(fact: String, in_seconds: float = 0.0) -> void:
	if not _at.has(fact) or float(_at[fact]) > _t:  # what is past stays as it was
		_at[fact] = _t + in_seconds


## Whether `fact` has come true.
func is_so(fact: String) -> bool:
	return _at.has(fact) and float(_at[fact]) <= _t


## Seconds until `fact` comes true, `otherwise` when nobody knows.
func until(fact: String, otherwise: float) -> float:
	return float(_at[fact]) - _t if _at.has(fact) else otherwise


func advance(delta: float) -> void:
	_t += delta


## The next cue that is due, taken off the list; empty when none is.
func take() -> Dictionary:
	for i in _left.size():
		var q := _left[i]
		if _at.has(q["on"]) and float(_at[q["on"]]) + float(q.get("after", 0.0)) <= _t:
			_left.remove_at(i)
			if q["do"] == "out":
				_runs = false
			return q
	return {}


## The last cue left that does `what` (empty: none), for one who wants to see the end at once.
func last_of(what: String) -> Dictionary:
	for i in range(_left.size() - 1, -1, -1):
		if _left[i]["do"] == what:
			return _left[i]
	return {}


## How far a move is after `share` of its time.
static func eased(share: float, how: String) -> float:
	var s := clampf(share, 0.0, 1.0)
	match how:
		"in":
			return pow(s, EASE_POWER)
		"out":
			return 1.0 - pow(1.0 - s, EASE_POWER)
		"line":
			return s
	return smoothstep(0.0, 1.0, s)


## What is wrong with `lists` (name -> cues), by name; empty when all is well.
static func faults(lists: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: StringName in lists:
		var ends := 0
		var names := 0
		for q: Dictionary in lists[key]:
			if not q.get("on", "") in FACTS or not q.get("do", "") in DOES:
				out.append("%s: a cue hangs on one of %s and does one of %s" % [key, FACTS, DOES])
			if not Array(String(q.get("look", "event")).split("+")).all(func(l: String) -> bool: return l in LOOKS) or not q.get("ease", "both") in EASES or not q.get("until", "last") in FACTS:
				out.append("%s: no such look, ease or fact" % key)
			ends += int(q.get("do", "") == "out")
			if q.get("do", "") == "name":
				names += 1
				if not q.get("on", "") in NAMED_AFTER:
					out.append("%s: the name comes after the movement: on one of %s" % [key, NAMED_AFTER])
		if ends != 1:
			out.append("%s: it plays out once" % key)
		if names > 1:
			out.append("%s: one name" % key)
	return out
