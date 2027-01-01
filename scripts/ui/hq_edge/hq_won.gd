class_name HqWon
extends HqEdge
## H3, the boss is beaten: their lock breaks in two and slides away, behind it the head of THE GENOME CORE; it goes out from there down and we go down
## with the dark, a second of nothing in the street, then our light climbs it length by length, its bridges last, runs through the whole city, and everybody who was ever with us hangs under it. Ends on one verb and stays there.

## The verb under the last picture was pressed: on to their file on us.
signal file_asked
## The camera has left the last room: what the fight lay in may go.
signal room_left

const TAKEN := "TAKEN"
const WORD := "OVERTHROWN"
const VERB := "THEIR FILE"
## The winner's photo in the row against the others.
const WINNER := 1.33
const ROW_MOST := 10

## The ring as the fight left it (square), what hangs before it (papers, cards), and where the ring's hub is (px); without one the door is bare.
var ring: Texture2D
var papers: Texture2D
var hub := Rect2()
## `func(share: float)`: lifts what the way into the fight left over the picture (`EndWorld.fight_lifts`), or not valid.
var lift := Callable()
var button: VinylButton
var _hero: CrewPrint
var _bits: FallingBits
var _hung: TextureRect
var _room: HqLastRoom
var _taken: VinylSticker
var _word_up: VinylSticker
var _row: Array[CrewPrint] = []
var _path: CameraPath
var _core_from_face := 1.0  # how high the Core stands on the screen from the street, and where
var _foot_from_face := Vector2.ZERO


## The last room as the fight has left it, already in the World; before `setup`. Without one it hangs up its own.
func in_room(room: HqLastRoom) -> void:
	_room = room


## The fight as it was, for the first beats; before `setup`.
func from_fight(its_ring: Texture2D, before_it: Texture2D, our_hub: Rect2) -> void:
	ring = its_ring
	papers = before_it
	hub = our_hub


func panel_mode() -> StringName:
	return &"over"


func _build() -> void:
	world.finish_street()
	world.core.set_gate(1.0)
	world.tint_front(LOOK.front_light)
	world.set_won()
	_path = CameraPath.new(HqPose.last(LOOK.room_before)).rest(LOOK.way_through).to(HqPose.crown(), LOOK.way_down.x - LOOK.way_through, &"fall").to(HqPose.face(), LOOK.way_down.y - LOOK.way_down.x).rest(LOOK.way_out.x - LOOK.way_down.y).to(HqPose.far(), LOOK.way_out.y - LOOK.way_out.x)
	world.show_from(HqPose.face().world_pose(world.look.metre))
	_core_from_face = _core_px()
	_foot_from_face = _px(LOOK.hero_up)
	if _room == null:
		_room = HqLastRoom.new(HqPose.last(LOOK.room_before), ring, world.look.metre, size.x / size.y)
		world.add_place(_room)
	elif ring != null:
		_room.lock.face = ring
	if papers != null:
		_hung = _picture(papers, Rect2(Vector2.ZERO, size))
		_bits = FallingBits.new()
		add_child(_bits)
		_bits.setup(papers, Rect2(Vector2.ZERO, size), size.y, LOOK.bit_px)
	var who := facts.row()
	for i in who.size() - 1:
		_row.append(CrewPrint.new(who[i], LOOK.photo, [-3.0, 2.0, -1.5, 3.0][i % 4], who[i].get("lost", false)))
		add_child(_row[i])
	_hero = CrewPrint.new(facts.who, LOOK.hero, -4.0, false)
	add_child(_hero)
	_taken = _word(String(TAKEN), VinylSticker.Fill.YELLOW, LOOK.word_px, LOOK.hero_wall + Vector2(4, LOOK.hero.y * 0.5 + 40.0), -3.0)
	_word_up = _word(String(WORD), VinylSticker.Fill.YELLOW, LOOK.overthrown_px, LOOK.overthrown_at, -4.0)
	button = VinylButton.new(String(VERB), VinylSticker.Fill.PINK, roundi(LOOK.verb_px))
	button.pressed.connect(func() -> void: file_asked.emit())
	add_child(button)
	_knocks = [Vector2(0.02, LOOK.knock_px * 1.6), Vector2(LOOK.leaves.x, LOOK.knock_px), Vector2(LOOK.hero_slap.y, LOOK.knock_px), Vector2(LOOK.taken_slap.y, LOOK.knock_px), Vector2(LOOK.overthrown.y, LOOK.knock_px)]


func _exit_tree() -> void:
	if is_instance_valid(_room):
		_room.queue_free()
	if is_instance_valid(world):
		world.tint_front()


## The papers fall: until then they lie as the fight has left them.
func falls() -> bool:
	return _t >= LOOK.fight_falls.x


func length() -> float:
	return LOOK.verb.y


func _show(t: float) -> void:
	world.show_from((_path.at(t) as HqPose).world_pose(world.look.metre))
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


## Theirs from the top down, each length that still burns as its own beat, then the gate and the street; then ours from the gate up, down the street, and
## over the city.
func _light(t: float) -> void:
	var levels: Array[float] = []
	var beat := LOOK.lengths_out
	var on := facts.burning()
	levels.resize(on.size())
	for i in range(on.size() - 1, -1, -1):
		levels[i] = 0.0
		if on[i]:
			levels[i] = 1.0 - part(t, Vector2(beat, beat + LOOK.length_step))
			beat += LOOK.length_step
	world.core.set_levels(levels)
	world.core.set_ours(part(t, Vector2(LOOK.ours_gate.x, LOOK.ours_climb.y)), part(t, LOOK.bridges))
	world.core.set_gate(1.0 if t < LOOK.gate_out or t >= LOOK.ours_gate.x else 0.0)
	var street := part(t, LOOK.street_ours)
	var power := World.POWER_ALL
	if t >= LOOK.gate_out and street < 1.0:
		power = LOOK.street_far * (1.0 - part(t, Vector2(LOOK.gate_out, LOOK.gate_out + LOOK.dark_seconds)) if t < LOOK.ours_gate.x else street)
	world.set_street_power(power)
	var reach := lerpf(LOOK.street_far, LOOK.foot_far, part(t, LOOK.to_foot)) * street
	if t >= LOOK.front.x:
		var k := part(t, LOOK.front)
		reach = lerpf(LOOK.foot_far, LOOK.city_far, k * k * (1.6 - 0.6 * k))
	world.set_wide_front(facts.theirs(), GenomeCore.SITE, reach)
	# the second of nothing is the darkest picture of the campaign
	world.modulate = Palette.NO_TINT.darkened(LOOK.nothing_dark * part(t, Vector2(LOOK.gate_out, LOOK.gate_out + 0.1)) * (1.0 - part(t, LOOK.ours_gate)))


func _fight(t: float) -> void:
	if _room.visible and t >= LOOK.way_down.x:
		lift = Callable()  # what it lifts goes with the room
		room_left.emit()
	_room.visible = t < LOOK.way_down.x
	if lift.is_valid():
		lift.call(part(t, Vector2(0.0, LOOK.fight_falls.x)))
	var o := part(t, LOOK.leaves)
	_room.put(0.04 * minf(o * 6.0, 1.0) + 0.96 * o * o, part(t, LOOK.hero_out))  # it gives with a jerk, then runs
	if papers == null:
		return
	var k := part(t, LOOK.fight_falls)
	_hung.visible = k <= 0.0
	_bits.visible = k > 0.0 and k < 1.0
	_bits.set_k(k)


func _picture(tex: Texture2D, at: Rect2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.position = at.position
	r.size = at.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## The winner: out of the hub to the left, onto the wall by the gate, there while we go back out, and last in the row.
func _hero_at(t: float) -> void:
	var home := _place(_row.size())
	var last := LOOK.row_at.y
	if t < LOOK.hero_slap.x:
		var k := part(t, LOOK.hero_out)
		var e := 1.0 - pow(1.0 - k, 3.0)
		var from := hub.get_center() if hub.has_area() else LOOK.hero_at
		_hero.slap(from.lerp(LOOK.hero_at, e), 1.0 if k > 0.0 else 0.0, 1.0, lerpf(0.4, 1.0, e))
		return
	if t < last - 0.2:
		var s := part(t, LOOK.hero_slap)
		# it hangs in their street: it goes with the Core as we draw back
		var now := _px(LOOK.hero_up)
		var share := clampf(_core_px() / _core_from_face, 0.0, 1.0)
		var at := LOOK.hero_at.lerp(LOOK.hero_wall, minf(s * 1.6, 1.0))
		if t >= LOOK.way_out.x:
			at = now + (LOOK.hero_wall - _foot_from_face) * share
		_hero.slap(at, s, LOOK.drop_from, share)
		_hero.visible = share > 0.12
		return
	_hero.slap(home, part(t, Vector2(last - 0.2, last)), LOOK.drop_from)


## How high the Core is on the screen (px).
func _core_px() -> float:
	return _px(world.core.top()).distance_to(_px(0.0))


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
