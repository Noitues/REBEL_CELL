class_name HqApproach
extends HqEdge
## H1, the city to their HQ: at the tower along the avenue, up its wall board by board (what is out is our work, what burns is the fight to
## come), and to the gate. The second time short: straight to the gate, where everybody who fell here hangs as an empty frame.

const LINE := "jack --to %s_HQ" # TR
const FALLEN_GAP := 14.0

## Somebody was here before.
var again := false
var _slant: HqPose
var _path: CameraPath
var _line := Label.new()
var _rider: CrewPrint
var _halts: Array[Vector2] = []  # per board: when the look rests on it, until when
var _photos: Array[CrewPrint] = []  # per board
var _frames: Array[CrewPrint] = []
var _slap_at := 0.0
var _end := 0.0


## Where the city view's camera stands is where it starts.
func _build() -> void:
	again = not facts.fallen.is_empty()
	_slant = HqPose.of_slant(stage.camera, stage.look.metre)
	hq.set_light(TheirTowerMesher.TOP * 2.0, -1.0)
	hq.set_gate(1.0)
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


func length() -> float:
	return _end


func _plan() -> void:
	_halts.clear()
	_path = CameraPath.new(_slant)
	if again:
		_path.rest(LOOK.again_in.x).to(HqPose.gate(), LOOK.again_in.y - LOOK.again_in.x)
		_slap_at = LOOK.again_slap
		_end = LOOK.again_end
		return
	_path.rest(LOOK.way_in.x).to(HqPose.face(), LOOK.way_in.y - LOOK.way_in.x).rest(LOOK.up_at - LOOK.way_in.y)
	var t := LOOK.up_at
	for i in facts.powers.size():
		var move := LOOK.up_step if i > 0 else LOOK.up_first
		var halt := LOOK.halt_out if facts.powers[i].get("out", false) else LOOK.halt_red
		_path.to(HqPose.board(i), move).rest(halt)
		_halts.append(Vector2(t + move, t + move + halt))
		t += move + halt
	_path.to(HqPose.face(), LOOK.up_back).rest(LOOK.count_seconds).to(HqPose.gate(), LOOK.gate_seconds)
	_slap_at = _path.seconds() + 0.1
	_end = _slap_at + LOOK.slap_seconds + LOOK.end_hold


func _show(t: float) -> void:
	stage.stand_before_hq(_path.at(t))
	_line.visible = not again and t < LOOK.line_goes.y
	_line.visible_ratio = part(t, LOOK.line_types)
	_line.modulate.a = 1.0 - part(t, LOOK.line_goes)
	var levels: Array[float] = []
	pencil.begin()
	for i in facts.powers.size():
		var out: bool = facts.powers[i].get("out", false)
		levels.append(0.0 if out else 1.0)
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
	pencil.end()
	hq.set_levels(levels)
	for i in _frames.size():
		var k := part(t, Vector2(LOOK.fallen_at + LOOK.fallen_step * i, LOOK.fallen_at + LOOK.fallen_step * i + LOOK.slap_seconds))
		_frames[i].slap(_wall(i), k, LOOK.drop_from)
	var s := part(t, Vector2(_slap_at, _slap_at + LOOK.slap_seconds))
	if s <= 0.0:
		_rider.slap(LOOK.rider_at, 1.0, 1.0)
	else:
		_rider.slap(LOOK.rider_at.lerp(_wall(-1), minf(s * 1.6, 1.0)), s, LOOK.drop_from)
	_knocks = [Vector2(_slap_at + LOOK.slap_seconds, LOOK.knock_px)]


## Who put board `i` out and where, beside it while we look at it.
func _beside(i: int, t: float, at: Vector2) -> void:
	var c := _board(i)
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
func _wall(i: int) -> Vector2:
	var gate := _px(Vector3(0, 24, TheirTowerMesher.FOOT))
	var wide := LOOK.photo.x + FALLEN_GAP
	if i < 0:
		return gate + Vector2(wide * 1.15, 30)
	return gate + Vector2(-wide * (1.15 + i % 4), 30 - (LOOK.photo.y + 8.0) * floorf(i / 4.0) + (6.0 if i % 2 else 0.0))
