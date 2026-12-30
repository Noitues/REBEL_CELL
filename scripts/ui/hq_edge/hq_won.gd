class_name HqWon
extends HqEdge
## H3, the boss is beaten: the fight falls apart before their tower, the tower goes out from the top, a second of nothing, then our light
## climbs it, runs through the whole city, and everybody who was ever with us hangs under it. Ends on one verb and stays there.

## The verb under the last picture was pressed: on to their file on us.
signal file_asked

const TAKEN := "TAKEN" # TR
const WORD := "OVERTHROWN" # TR
const VERB := "THEIR FILE" # TR
## The winner's photo in the row against the others.
const WINNER := 1.33
const ROW_MOST := 10
const WALL_AT := Vector3(-66, 40, 0)

## The last picture of the fight, and where our own wheel's hub is in it (px); without one the fight's part is left out.
var fight: Texture2D
var hub := Rect2()
var button: VinylButton
var _hero: CrewPrint
var _bits: FallingBits
var _whole: TextureRect
var _taken: VinylSticker
var _word_up: VinylSticker
var _row: Array[CrewPrint] = []
var _path: CameraPath


## The fight as it was, for the first beats; before `setup`.
func from_fight(picture: Texture2D, our_hub: Rect2) -> void:
	fight = picture
	hub = our_hub


func _build() -> void:
	hq.set_gate(1.0)
	_path = CameraPath.new(HqPose.face()).rest(LOOK.way_out.x).to(HqPose.far(), LOOK.way_out.y - LOOK.way_out.x)
	if fight != null:
		_bits = FallingBits.new()
		add_child(_bits)
		_bits.setup(fight, Rect2(Vector2.ZERO, size), size.y, LOOK.bit_px)
		_whole = TextureRect.new()
		_whole.texture = fight
		_whole.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_whole.size = size
		_whole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_whole)
	var who := facts.row()
	for i in who.size() - 1:
		_row.append(CrewPrint.new(who[i], LOOK.photo, [-3.0, 2.0, -1.5, 3.0][i % 4], who[i].get("lost", false)))
		add_child(_row[i])
	_hero = CrewPrint.new(facts.who, LOOK.hero, -4.0, false)
	add_child(_hero)
	_taken = _word(tr(TAKEN), VinylSticker.Fill.YELLOW, LOOK.word_px, LOOK.hero_wall + Vector2(4, LOOK.hero.y * 0.5 + 40.0), -3.0)
	_word_up = _word(tr(WORD), VinylSticker.Fill.YELLOW, LOOK.overthrown_px, LOOK.overthrown_at, -4.0)
	button = VinylButton.new(tr(VERB), VinylSticker.Fill.PINK, roundi(LOOK.verb_px))
	button.pressed.connect(func() -> void: file_asked.emit())
	add_child(button)
	_knocks = [Vector2(0.02, LOOK.knock_px * 1.6), Vector2(LOOK.hero_slap.y, LOOK.knock_px), Vector2(LOOK.taken_slap.y, LOOK.knock_px), Vector2(LOOK.overthrown.y, LOOK.knock_px)]


func length() -> float:
	return LOOK.verb.y


func _show(t: float) -> void:
	stage.stand_before_hq(_path.at(t))
	_light(t)
	_fight(t)
	_hero_at(t)
	_slap(_taken, part(t, LOOK.taken_slap), part(t, LOOK.taken_peel))
	_slap(_word_up, part(t, LOOK.overthrown))
	_row_at(t)
	var v := part(t, LOOK.verb)
	button.visible = v > 0.0
	button.modulate.a = v
	button.disabled = v < 1.0
	button.position = LOOK.verb_at - button.size * 0.5


## Theirs from the top down, board by board, each as its own beat; then ours from the gate up, down the street, and over the city.
func _light(t: float) -> void:
	var top := TheirTowerMesher.FIRST + TheirTowerMesher.STEP * TheirTowerMesher.STOREYS
	var out := floorf((t - LOOK.boards_out) / LOOK.board_step) + 1.0
	var theirs := 99999.0 if t < LOOK.boards_out else maxf(top - TheirTowerMesher.STEP * out, 24.0)
	if t >= LOOK.gate_out:
		theirs = -1.0
	var ours := -1.0
	if t >= LOOK.ours_gate.x:
		ours = lerpf(1.0, 60.0, part(t, LOOK.ours_gate))
	if t >= LOOK.ours_climb.x:
		ours = maxf(ours, lerpf(60.0, top + 60.0, part(t, LOOK.ours_climb)))
	hq.set_light(theirs, ours, t >= LOOK.roof_at)
	var street := part(t, LOOK.street_ours)
	var dark := LOOK.all_out if t >= LOOK.gate_out else 0.0
	var reach := LOOK.street_far * street
	if t >= LOOK.front.x:
		var k := part(t, LOOK.front)
		reach = LOOK.city_far * 2.0 if k >= 1.0 else lerpf(LOOK.street_far, LOOK.city_far, k * k * (1.6 - 0.6 * k))
	stage.set_front(dark, reach)
	# the second of nothing is the darkest picture of the campaign
	stage.modulate = Palette.NO_TINT.darkened(LOOK.nothing_dark * part(t, Vector2(LOOK.gate_out, LOOK.gate_out + 0.1)) * (1.0 - part(t, LOOK.ours_gate)))


func _fight(t: float) -> void:
	if fight == null:
		return
	var k := part(t, LOOK.fight_falls)
	_whole.visible = k <= 0.0
	_bits.visible = k > 0.0 and k < 1.0
	_bits.set_k(k)
	_whole.modulate = Palette.NO_TINT.darkened(0.25 * part(t, LOOK.hero_out))


## The winner: out of the hub to the left, onto the wall by the gate, there while we go back out, and last in the row.
func _hero_at(t: float) -> void:
	var home := _place(_row.size())
	var last := LOOK.row_at.y
	if t < LOOK.hero_slap.x:
		var k := part(t, LOOK.hero_out)
		var e := 1.0 - pow(1.0 - k, 3.0)
		var from := hub.get_center() if fight != null else LOOK.hero_at
		_hero.slap(from.lerp(LOOK.hero_at, e), 1.0 if k > 0.0 else 0.0, 1.0, lerpf(0.4, 1.0, e))
		return
	if t < last - 0.2:
		var s := part(t, LOOK.hero_slap)
		# it hangs on their wall: it goes with the tower as we draw back
		var wall := _px(WALL_AT + Vector3(0, 0, TheirTowerMesher.FOOT))
		var start := HqPose.face()
		var share := clampf(start.reach() / (_path.at(t) as HqPose).reach() * tan(deg_to_rad(start.lens * 0.5)) / tan(deg_to_rad((_path.at(t) as HqPose).lens * 0.5)), 0.0, 1.0)
		var at := LOOK.hero_at.lerp(LOOK.hero_wall, minf(s * 1.6, 1.0))
		if t >= LOOK.way_out.x:
			at = wall + (LOOK.hero_wall - _px_from(start, WALL_AT + Vector3(0, 0, TheirTowerMesher.FOOT))) * share
		_hero.slap(at, s, LOOK.drop_from, share)
		_hero.visible = share > 0.12
		return
	_hero.slap(home, part(t, Vector2(last - 0.2, last)), LOOK.drop_from)


## Where tower point `p` is on the screen when the camera stands at `pose`; the camera stays where it is now.
func _px_from(pose: HqPose, p: Vector3) -> Vector2:
	var now: HqPose = _path.at(_t)
	stage.stand_before_hq(pose)
	var out := _px(p)
	stage.stand_before_hq(now)
	return out


func _row_at(t: float) -> void:
	var n := _row.size()
	var step := minf(LOOK.row_step, (LOOK.row_at.y - LOOK.row_at.x - 0.5) / maxf(n, 1.0))
	for i in n:
		var from := LOOK.row_at.x + step * i
		_row[i].slap(_place(i), part(t, Vector2(from, from + 0.18)), LOOK.drop_from, _small())


## The middle of place `i` in the row; the winner stands after the last. More than ten: two rows.
func _place(i: int) -> Vector2:
	var n := _row.size()
	if i >= n:
		var right := LOOK.row_left + LOOK.photo.x * 0.5 + _gap() * minf(n, ROW_MOST) + (LOOK.hero.x - LOOK.photo.x) * 0.5
		return Vector2(right, LOOK.row_foot - LOOK.hero.y * 0.5)
	var row := i / ROW_MOST
	return Vector2(LOOK.row_left + LOOK.photo.x * 0.5 + _gap() * (i % ROW_MOST), LOOK.row_foot - LOOK.photo.y * (0.5 * _small() + row * 1.05 * _small()) + (3.0 if i % 2 else -3.0))


func _gap() -> float:
	return minf(LOOK.photo.x + 10.0, (LOOK.row_right - LOOK.row_left - LOOK.hero.x) / maxf(minf(_row.size(), ROW_MOST), 1.0))


func _small() -> float:
	return clampf(_gap() / (LOOK.photo.x + 4.0), 0.6, 1.0)
