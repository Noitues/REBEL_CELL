class_name HqApproach
extends HqEdge
## H1, the city to their HQ: down into the street that runs at THE GENOME CORE, up its five lengths (what is dark is our work, what burns is the fight
## to come), and to the gate. The second time short: straight to the gate, where everybody who fell here hangs as an empty frame.

const LINE := "jack --to %s_HQ" # TR
const FALLEN_GAP := 14.0

## Somebody was here before.
var again := false
var _in: CameraPath  # from where the city view stands, in the World's own way
var _path: CameraPath  # from there on
var _line := Label.new()
var _rider: CrewPrint
var _halts: Array[Vector2] = []  # per power: when the look rests on it, until when
var _photos: Array[CrewPrint] = []  # per power
var _frames: Array[CrewPrint] = []
var _slap_at := 0.0
var _end := 0.0
var _going := false
var _on: CameraPath  # from the gate to the first rooms
var _gate_px := 1.0


## Where the city view's camera stands is where it starts.
func _build() -> void:
	again = facts.tries > 0 or not facts.fallen.is_empty()
	world.core.set_ours(0.0)
	world.drop_fronts(HqFacts.everywhere())
	world.core.set_gate(1.0)
	world.set_street_power(World.POWER_ALL)
	_plan()
	_line.text = tr(LINE) % facts.corp_name.to_upper()
	_line.add_theme_font_override(&"font", Palette.mono())
	_line.add_theme_font_size_override(&"font_size", LOOK.line_px)
	_line.add_theme_color_override(&"font_color", Palette.TEXT_HI)
	_line.position = Vector2(LOOK.rider_at.x + 80.0, 648)
	add_child(_line)
	for i in facts.powers.size():
		var p := facts.powers[i]
		var known: bool = String(p.get("by", "")) != "" and p.get("out", false)
		var photo := CrewPrint.new({"name": p.get("by", ""), "class_id": p.get("class_id", &""), "id": p.get("id", &"")}, LOOK.photo, 4.0 if i % 2 else -4.0, false) if known else null
		_photos.append(photo)
		if photo != null:
			photo.visible = false
			add_child(photo)
	for f in facts.fallen:
		var c := CrewPrint.new(f, LOOK.photo, 5.0 - 3.5 * (_frames.size() % 4), true)
		c.visible = false
		add_child(c)
		_frames.append(c)
	_rider = CrewPrint.new(facts.who, LOOK.photo, -4.0, false)
	add_child(_rider)


## On from the gate, once it has `rested` there: back along the street, past every room between us and them, to the first ones, where a run begins
## (`World.first_pose`), or to `to`, where the run's own page has its camera. It rests a second time when it is there.
func go_in(to: WorldPose = null) -> void:
	if not world.has_street(CityViewModel.THEIRS):
		world.finish_street()
	var first := HqPose.of(to if to != null else world.first_pose(), world.look.metre)
	_on = CameraPath.new(HqPose.gate()).to(HqPose.back(first, LOOK.in_high), LOOK.in_seconds * LOOK.in_over, &"fall").to(first, LOOK.in_seconds * (1.0 - LOOK.in_over), &"land")
	_gate_px = _gate_wide()
	_going = true
	play()


func length() -> float:
	return _end + (LOOK.in_seconds if _going else 0.0)


func _plan() -> void:
	_halts.clear()
	var beat := LOOK.again_in if again else LOOK.way_in
	var first := HqPose.gate() if again else HqPose.street()
	var over := lerpf(beat.x, beat.y, LOOK.way_over)
	_in = CameraPath.new(world.shown()).rest(beat.x).to(HqPose.over().world_pose(world.look.metre), over - beat.x, &"fall")
	_path = CameraPath.new(HqPose.over()).to(first, beat.y - over, &"land")
	if again:
		_slap_at = LOOK.again_slap
		_end = LOOK.again_end
		return
	_path.rest(LOOK.up_at - LOOK.way_in.y)
	var t := LOOK.up_at
	for i in facts.powers.size():
		var move := LOOK.up_step if i > 0 else LOOK.up_first
		var halt := LOOK.halt_out if facts.powers[i].get("out", false) else LOOK.halt_red
		_path.to(HqPose.length(world.core, i), move).rest(halt)
		_halts.append(Vector2(t + move, t + move + halt))
		t += move + halt
	_path.to(HqPose.face(), LOOK.up_back).rest(LOOK.count_seconds).to(HqPose.gate(), LOOK.gate_seconds)
	_slap_at = _in.seconds() + _path.seconds()
	_end = _slap_at + LOOK.slap_seconds + LOOK.end_hold


func waits_at() -> float:
	return length() if world.has_street(CityViewModel.THEIRS) else _in.seconds() * LOOK.waits


func _show(t: float) -> void:
	var on := maxf(0.0, t - _end) if _going else 0.0
	var share := 1.0
	var crosses := true
	if on > 0.0:
		var now := _on.at(on) as HqPose
		world.show_from(now.world_pose(world.look.metre))
		crosses = now.at_core() > LOOK.in_least
		share = _gate_wide() / _gate_px if crosses else 0.0
	elif t < _in.seconds():
		world.show_from(_in.at(t))
	else:
		world.show_from((_path.at(t - _in.seconds()) as HqPose).world_pose(world.look.metre))
	_line.visible = not again and t < LOOK.line_goes.y
	_line.visible_ratio = part(t, LOOK.line_types)
	_line.modulate.a = 1.0 - part(t, LOOK.line_goes)
	var levels: Array[float] = []
	var alarm: Array[float] = []
	pencil.begin()
	for i in facts.powers.size():
		if not crosses:
			alarm.append(0.0 if again or facts.powers[i].get("out", false) else 1.0)
			levels.append(0.0 if facts.powers[i].get("out", false) else 1.0)
			continue
		var out: bool = facts.powers[i].get("out", false)
		levels.append(0.0 if out else 1.0)
		alarm.append(0.0)
		if again:
			if out:
				_strike(i, 1.0 if facts.powers[i].get("seen", true) else part(t, Vector2(LOOK.fallen_at - LOOK.strike_seconds * 1.5, LOOK.fallen_at)))
			continue
		var at := _halts[i]
		if out:
			_strike(i, part(t, Vector2(at.x - 0.06, at.x - 0.06 + LOOK.strike_seconds)))
			_beside(i, t, at)
		elif t >= at.x - 0.05:
			var k := 1.0 - part(t, Vector2(at.x - 0.05, at.x - 0.05 + LOOK.flare_seconds))
			levels[i] = lerpf(1.0, LOOK.flare, k) * (0.25 if k > 0.55 and k < 0.72 else 1.0)  # it stutters as we look at it
			alarm[i] = 1.0
			_named(i, t, at)
	pencil.end()
	world.core.set_levels(levels)
	world.core.set_alarm(alarm)
	for i in _frames.size():
		var k := part(t, Vector2(LOOK.fallen_at + LOOK.fallen_step * i, LOOK.fallen_at + LOOK.fallen_step * i + LOOK.slap_seconds))
		_frames[i].slap(_wall(i, share), k if share > LOOK.in_least else 0.0, LOOK.drop_from, share)
	var s := part(t, Vector2(_slap_at, _slap_at + LOOK.slap_seconds))
	if on > 0.0:
		_rider.slap(_wall(-1).lerp(LOOK.rider_at, smoothstep(0.0, 1.0, on / LOOK.in_seconds)) if crosses else LOOK.rider_at, 1.0, 1.0)
	elif s <= 0.0:
		_rider.slap(LOOK.rider_at, 1.0, 1.0)
	else:
		_rider.slap(LOOK.rider_at.lerp(_wall(-1), minf(s * 1.6, 1.0)), s, LOOK.drop_from)
	_knocks = [Vector2(_slap_at + LOOK.slap_seconds, LOOK.knock_px)]


## What power `i`, which still burns, is called, beside it while we look at it.
func _named(i: int, t: float, at: Vector2) -> void:
	var on := part(t, Vector2(at.x - 0.05, at.x + 0.05))
	var off := part(t, Vector2(at.y + 0.02, at.y + LOOK.up_step * 0.8))
	if off >= 1.0:
		return
	var c := _length(i)
	var w := pencil.word("name%d" % i, String(facts.powers[i].get("name", "")), Vector2(maxf(c[1].x, c[2].x) + 90.0, (c[1].y + c[2].y) * 0.5), UiTheme.HEADING, GreasePencilMark.Ink.THREAT, 1.0, on, 0.0, 0.04)
	if w != null:
		w.modulate.a = 1.0 - off


## Who put power `i` out and where, beside it while we look at it.
func _beside(i: int, t: float, at: Vector2) -> void:
	var c := _length(i)
	var on := part(t, Vector2(at.x, at.x + 0.12))
	var off := part(t, Vector2(at.y + 0.02, at.y + LOOK.up_step * 0.7))
	var photo := _photos[i]
	var right := maxf(c[1].x, c[2].x) + 90.0
	var mid := (c[1].y + c[2].y) * 0.5
	if photo != null:
		photo.slap(Vector2(right, mid), on if off < 1.0 else 0.0, LOOK.drop_from)
		photo.modulate.a *= 1.0 - off
	if on > 0.0 and off < 1.0:
		var place := String(facts.powers[i].get("place", ""))
		var under := Vector2(right, mid + LOOK.photo.y * 0.5 + 26.0) if photo != null else Vector2(right + 40.0, mid)
		var w := pencil.word("place%d" % i, place, under, UiTheme.HEADING, GreasePencilMark.Ink.PLAN, 1.0, on, 0.0, -0.05)
		if w != null:
			w.modulate.a = 1.0 - off


## Where photo `i` hangs beside the gate: the fallen to its left in a row, the one who goes in now (-1) to its right.
func _wall(i: int, share := 1.0) -> Vector2:
	var gate := _px(world.core.look.plinth.y * 0.6)
	var wide := (LOOK.photo.x + FALLEN_GAP) * share
	if i < 0:
		return gate + Vector2(wide * 1.15, 30)
	return gate + Vector2(-wide * (1.15 + i % 4), (30 - (LOOK.photo.y + 8.0) * floorf(i / 4.0) + (6.0 if i % 2 else 0.0)) * share)


## How wide the gate is on the screen (px).
func _gate_wide() -> float:
	return maxf(1.0, _px(0.0, 20.0).distance_to(_px(0.0, -20.0)))
