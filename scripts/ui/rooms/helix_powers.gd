class_name HelixPowers
extends Control
## The boss's five powers on the climb (docs/storyboards/transitions/H1b_the_climb.md, shots 6 and 7): the five lengths of THE GENOME CORE. The length we
## climb in has its name beside it; does it still burn, it stutters and goes to alarm red. From afar (OVERVIEW) all five have theirs, and what we have put out
## has our cross beside it. It is told the facts and changes none; without any (`facts` empty) the Core shines as ever. View only.

const LENGTHS := 5
const FADE_S := 0.2
## So many places up and down are tried for a name that would lie on a window.
const SHIFTS := 25

var rig: HelixRouteRig
var facts: HqFacts = null
## False while the names are written elsewhere (the boss's memo).
var names := true:
	set(value):
		names = value
		lay()
var _pencil: PencilSet = null
var _core: GenomeCore = null
var _here := -1
var _all := false
var _since := 0.0


func _init(p_rig: HelixRouteRig) -> void:
	name = "Powers"
	rig = p_rig
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_core = rig.world.core
	_pencil = PencilSet.under(self)
	rig.pose_changed.connect(lay)
	rig.left_standing.connect(func() -> void: _core = null)  # the city lights it now


## The next choice is on `floor` of the Core (-1: none); `all`: the whole Core is in the picture.
func look_at(floor: float, all: bool) -> void:
	var i := -1 if floor < 0.0 or not _known() else length_at(floor)
	if i == _here and all == _all:
		return
	_here = i
	_all = all
	_since = 0.0 if Motion.animating() else INF
	set_process(true)
	lay()


## The length (0 the lowest) that `floor` is in.
func length_at(floor: float) -> int:
	var core := rig.climb().core
	var up := core.strand(floor, 0, GenomeCore.WINDOW_UP).y
	for i in LENGTHS:
		if up < core.length_of(i).y:
			return i
	return LENGTHS - 1


## Whether power `i` still burns.
func burns(i: int) -> bool:
	return not facts.powers[i].get("out", false)


func _known() -> bool:
	return facts != null and facts.powers.size() == LENGTHS


func _process(delta: float) -> void:
	_since += delta
	lay()
	if _since > maxf(_look()["stutter"], FADE_S):
		set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_core):  # the rig may be gone before us
		_core.set_levels([1.0, 1.0, 1.0, 1.0, 1.0])
		_core.set_alarm([0.0, 0.0, 0.0, 0.0, 0.0])


static func _look() -> Dictionary:
	return HelixRouteData.helix()["powers"]


## Lays light, names and strikes for the camera as it stands.
func lay() -> void:
	if not _known() or _pencil == null or not rig.is_prepared():
		return
	var levels: Array[float] = []
	var alarm: Array[float] = []
	_pencil.begin()
	for i in LENGTHS:
		var seen := _all or i == _here
		levels.append(_level(i, seen))
		alarm.append(1.0 if seen and burns(i) else 0.0)
		if seen and visible and names:
			_name(i)
	_pencil.end()
	rig.world.core.set_levels(levels)
	rig.world.core.set_alarm(alarm)


func _level(i: int, seen: bool) -> float:
	if not burns(i):
		return 0.0
	if not seen or _since >= float(_look()["stutter"]):
		return 1.0
	var k := 1.0 - _since / float(_look()["stutter"])
	return lerpf(1.0, float(_look()["flare"]), k) * (0.25 if k > 0.55 and k < 0.72 else 1.0)


func _name(i: int) -> void:
	var core := rig.climb().core
	var l := core.length_of(i)
	var side := rig.world.camera.right() * core.look.wide * float(_look()["beside"])
	var foot := Vector3(GenomeCore.SITE.x, 0.0, GenomeCore.SITE.y)
	var at := _px(foot + Vector3.UP * (l.x + l.y) * 0.5 + side)
	if not at.is_finite():
		return
	if _all:
		_in_column(i, at)
		return
	var free: Array = _look()["free"]
	var text := String(facts.powers[i].get("name", ""))
	var half := PencilSet.word_size(text, UiTheme.HEADING) * 0.5
	at = at.clamp(Vector2(free[0], free[1]) * size + half + Vector2(half.y * 2.0, 0.0), Vector2(free[2], free[3]) * size - half)
	at = _off_windows(at, half)
	var k := clampf(_since / FADE_S, 0.0, 1.0)
	_pencil.word("power%d" % i, text, at, UiTheme.HEADING, GreasePencilMark.Ink.THREAT if burns(i) else GreasePencilMark.Ink.PLAN, 1.0, k, 0.0, 0.04)
	if not burns(i):
		var r := half.y * 0.55
		_pencil.cross("out%d" % i, Rect2(at - Vector2(half.x + r * 3.2, r), Vector2.ONE * r * 2.0), GreasePencilMark.Ink.PLAN)


## `at`, or the place nearest above or below it where a word `half` large to each side touches no window of a room.
func _off_windows(at: Vector2, half: Vector2) -> Vector2:
	var windows: Array[Rect2] = []
	for id: String in rig.climb().rooms():
		var box := rig.room_box_px(id)
		if box.has_area() and box.position.is_finite() and box.size.is_finite():
			windows.append(box.grow(half.y * 0.4))
	for i in SHIFTS:
		var to := at + Vector2(0.0, half.y * 0.5 * ceilf(i * 0.5) * (1.0 if i % 2 == 0 else -1.0))
		var word := Rect2(to - half, half * 2.0)
		if not windows.any(func(w: Rect2) -> bool: return w.intersects(word)):
			return to
	return at


## From afar the names stand under each other right of the Core, each with a thin line to its length: over it they would lie on the rooms and on each other.
func _in_column(i: int, length: Vector2) -> void:
	var look: Dictionary = _look()["column"]
	var text := String(facts.powers[i].get("name", ""))
	var ink := GreasePencilMark.Ink.THREAT if burns(i) else GreasePencilMark.Ink.PLAN
	var half := PencilSet.word_size(text, UiTheme.BODY) * float(look["size"]) * 0.5
	var y := clampf(length.y, (float(look["from"]) + float(look["apart"]) * (LENGTHS - 1 - i)) * size.y, float(_look()["free"][3]) * size.y - (float(look["apart"]) * i) * size.y)
	var left := float(look["at"]) * size.x
	var air := float(look["air"])
	var k := clampf(_since / FADE_S, 0.0, 1.0)
	var from := left
	if not burns(i):
		from = left - half.y * 1.6
		_pencil.cross("out%d" % i, Rect2(from, y - half.y * 0.5, half.y, half.y), ink)
	_pencil.word("power%d" % i, text, Vector2(left + half.x, y), UiTheme.BODY, ink, float(look["size"]), k, 0.0, 0.0)
	_pencil.stroke("to%d" % i, [PackedVector2Array([length, Vector2(from - air, y)])], ink, k, 0.0, false, i + 1, false, float(look["line"]))


func _px(metres: Vector3) -> Vector2:
	var p := metres * rig.world.look.metre
	return rig.to_screen([p.x, p.y, p.z])
