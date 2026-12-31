class_name RunEndStage
extends Control
## The last picture of a netrun, over the street the run went through (storyboards D3, D4). The whole edge is a function of one
## clock (`seek`), so a press, reduce effects and headless all land on the same end state (`complete`). View only: it is told who
## ran, how it ended and what the Heat was, and says when its verb is pressed; it never touches the run.

## The verb was pressed (after the edge is at rest).
signal verb_pressed
## The edge is at rest.
signal rested
## Nothing is left of the lost fight: its page can go.
signal fell
## The photo is about to come out of the wheel: the owner answers with `lay_fight` (the screen still shows the drained fight alone).
signal photo_due

const TAKEN := &"taken"
## Lost in a fight: the photo comes out of the wheel's hub and waits for the player before the fight falls away.
const DOWN := &"down"
## Lost outside a fight (caught, an event, giving up): the street goes dark at once.
const DOWN_STREET := &"down_street"

## Lost in a fight, but the safety net catches the runner: as DOWN up to CONTINUE, then photo and word fall with the fight, the word goes on
## falling and the photo is pulled back up. Nobody is lost, their lights stay on. The port says it with an offer `K_LOST` that is `saved`.
const NET := &"net"
## The edges that begin over a lost fight.
const FROM_FIGHT: Array[StringName] = [DOWN, NET]

const WORDS := {TAKEN: "TAKEN", DOWN: "DOWN", DOWN_STREET: "DOWN", NET: "DOWN"} # TR
## What is there instead of the word once somebody was caught.
const CAUGHT := "SAFETY NET USED"
const VERB := "TO THE CITY" # TR
const WORD_OFF := Tween.TRANS_QUAD
const WORD_OFF_EASE := Tween.EASE_IN
const VERB_WAIT := "CONTINUE" # TR

var edge: StringName = TAKEN
## The street behind it, or null: the picture behind then only goes dark.
var place: EndPlace = null
var photo: RunnerPhoto = null
var word: VinylSticker = null
## Only of the edge NET: the word at rest.
var caught: VinylSticker = null
var gauge: CityHeatLine = null
var verb: VinylButton = null
## The page that leaves first (the loot sheet of the last fight); the stage moves it, its owner frees it.
var sheet: Control = null
## Where the photo comes from (global px): the hub of the runner's own wheel. Empty: it lands from the front.
var hub := Rect2()
## The lost fight as a still picture, over the street and under the photo; falls as bits. Null outside a fight.
var fight: FallingBits = null
## The lost fight itself; it stands until its picture falls.
var fight_page: CanvasItem = null
var _look: RunEndLookData = null
var _heat: Dictionary = {}
var _t := 0.0
var _playing := false
var _shade: ColorRect = null
var _go: VinylButton = null
var _waiting := false
var _asked := false
var _left := false
var _called := false
var _fell := false
var _late := false
var _sheet_at := 0.0
## A page of its own comes over this edge once it is at rest: there is no verb, and the edge is read a moment first.
var page_next := false
## The campaign has seen a run end before: the same beats, more of them at once.
var again := false
## How far photo, word and Heat line have made room for a page (`step_aside`), and the dark over the street meanwhile.
var _aside := 0.0
var _under: ColorRect = null


## Builds the edge `p_edge` over `p_place`, which stands at the run's last room (null: no street). `who`: `class_id`, `id`, `name` of the
## runner. `heat`: `from`, `to`, `max`, `marks` (what the run did to it). `p_corp`: the corporation's name. `loot`: the page that drops away first, or null.
func setup(p_edge: StringName, p_place: EndPlace, who: Dictionary, heat: Dictionary, p_corp: String = "", loot: Control = null) -> void:
	name = "RunEndStage"
	edge = p_edge
	place = p_place
	_heat = heat
	sheet = loot
	_sheet_at = loot.position.y if loot != null else 0.0
	_look = RunEndLookData.shipped()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	MotionSkip.register(self)
	if place == null and edge != TAKEN and edge != NET:
		# No street under this run (an HQ run, or it could not be drawn): the picture behind still goes dark.
		_shade = ColorRect.new()
		_shade.color = Palette.DESK_DARK
		_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shade)
	if place != null:
		place.begin(self, edge, p_corp, _look)
		if place.stands():
			place.build()
		else:
			place.came.connect(_place_came, CONNECT_ONE_SHOT)
	_build_person(who)
	_build_words()
	resized.connect(_lay)
	_lay()
	seek(0.0)


## The lost fight under the photo: `page` is its live page, `picture` the screen as it stands, `p_hub` the runner's wheel hub
## (global px). Answers `photo_due`.
func lay_fight(page: CanvasItem, picture: Texture2D, p_hub: Rect2) -> void:
	hub = p_hub
	fight_page = page
	fight = FallingBits.new()
	fight.name = "FightFalls"
	add_child(fight)
	move_child(fight, 0)
	if picture == null:
		picture = PlaceholderTexture2D.new()  # headless: nothing to see, the clock still runs
	fight.setup(picture, Rect2(Vector2.ZERO, size), size.y, _look.fight_cell_px * _px())
	fight.visible = false


## The player has read the lost fight already, and went on from it: the photo comes and the fight falls in one move.
func has_read() -> void:
	_asked = true


## Plays the edge; at once at its end under reduce effects or headless.
func play() -> void:
	if _instant():
		complete_motion()
		return
	_playing = true
	set_process(true)


## True while the edge plays (MotionSkip).
func motion_running() -> bool:
	return _playing


## The end state at once (MotionSkip: any press while it plays).
func complete_motion() -> void:
	if _wait_at() > _t and not _asked:
		_hold()
		return
	_call_photo(_wait_at())
	_rest()


## True while the lost fight stands behind the photo and the player has not gone on.
func waiting() -> bool:
	return _waiting


## The player goes on from the lost fight (CONTINUE).
func go_on() -> void:
	if not _waiting:
		return
	if place != null and not place.stands():
		_late = true  # the fight stands until there is a street to fall on
		_go.disabled = true
		return
	_waiting = false
	_asked = true
	_go.visible = false
	if _instant():
		_rest()
		return
	_playing = true
	set_process(true)


## Where the edge waits for the player (s); 0 = nowhere.
func _wait_at() -> float:
	var row: Dictionary = _look.times[String(_row())]
	return float(row["wait"][0]) if row.has("wait") else 0.0


## Asks the owner for the picture of the lost fight, once, just before the photo shows.
func _call_photo(next: float) -> void:
	if edge in FROM_FIGHT and not _called and next >= float(_look.times[String(_row())]["photo"][0]):
		_called = true
		photo_due.emit()


func _place_came() -> void:
	place.build()
	_lay()
	seek(_t)
	if _late:
		go_on()


func _hold() -> void:
	_call_photo(_wait_at())
	_playing = false
	_waiting = true
	seek(_wait_at())
	_go.visible = true


func _rest() -> void:
	_playing = false
	_asked = true
	seek(_end_at())
	HeatPoster.remember(heat_before())  # the city counts from the old Heat
	rested.emit()


## Makes room for a page over the street, 0 .. 1: photo and word go out at their side, the Heat line fades, the street goes darker.
func step_aside(k: float) -> void:
	_aside = k
	if _under == null:
		_under = ColorRect.new()
		_under.name = "Under"
		_under.color = Palette.DESK_DARK
		_under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_under)
		move_child(_under, 0)
	_under.color.a = _look.aside_dark * k
	_under.visible = k > 0.0
	_lay()
	gauge.modulate.a = _k(&"heat") * (1.0 - k)


## Where our mark is on the house just taken (px of this stage); empty without one.
func mark_box() -> Rect2:
	return place.mark_box()


## Where the photo hangs when nothing pushes it aside.
func photo_rest() -> Rect2:
	return Rect2(_photo_at(photo.size, _px()), photo.size)


## What of the picture `on` the photo leaves free beside `mark`.
func beside_photo(on: Rect2, mark: Rect2) -> Rect2:
	if not photo.visible:
		return on
	var box := photo.get_transform() * Rect2(Vector2.ZERO, photo.size)
	if box.position.x >= mark.get_center().x:
		on.end.x = minf(on.end.x, box.position.x)
	else:
		var end := on.end.x
		on.position.x = maxf(on.position.x, box.end.x)
		on.size.x = end - on.position.x
	return on


## The stage goes with the way back to the city, 0 .. 1: its photo and words fade, the street gets its own light back.
func leave(k: float) -> void:
	modulate.a = 1.0 - k
	if place != null:
		place.leave(k)


## Enter and space press the one button there is (no control takes focus: FOCUS1).
static func _accept() -> Shortcut:
	var key := InputEventAction.new()
	key.action = &"ui_accept"
	var out := Shortcut.new()
	out.events = [key]
	return out


## Goes on under `parent`, with all its lights: the next screen takes it along.
func carry_to(parent: Node) -> void:
	var there := place as EndWorld
	if there != null:
		there.carried = true
	reparent(parent)
	if there != null:
		there.carried = false


## The city takes the photo and the Heat line over, now and where they are: returns the photo's middle (px), its size as a `CityHandPhoto` and its tilt.
## The word falls off; the verb is gone with its press. `heat` false: nobody takes the Heat line, it falls off too.
func hand_over(heat: bool = true) -> Vector4:
	var c := photo.position + photo.size * 0.5
	var out := Vector4(c.x, c.y, photo.size.y / photo.card_size().y, photo.rotation_degrees)
	photo.visible = false
	gauge.visible = gauge.visible and not heat and not _instant()
	var said := caught if caught != null else word
	if _instant():
		said.visible = false
		return out
	var away := create_tween().set_parallel()
	if gauge.visible:
		away.tween_property(gauge, "position:y", gauge.position.y + size.y * 1.5, _look.word_off_s * 1.5).set_trans(WORD_OFF).set_ease(WORD_OFF_EASE)
	away.tween_property(said, "position:y", said.position.y + size.y, _look.word_off_s).set_trans(WORD_OFF).set_ease(WORD_OFF_EASE)
	away.tween_property(said, "rotation_degrees", _look.word_tilt * 4.0, _look.word_off_s)
	return out


## Nobody takes the photo over (the campaign is over): word, photo and Heat line fall off, the place stays until `leave`. Without motion they are gone.
func fall_off() -> void:
	verb.visible = false
	var said: Array[Control] = [caught if caught != null else word, photo, gauge]
	if _instant():
		for c in said:
			c.visible = false
		return
	var away := create_tween().set_parallel()
	for i in said.size():
		away.tween_property(said[i], "position:y", said[i].position.y + size.y * 1.5, _look.word_off_s * (1.0 + 0.25 * i)).set_trans(WORD_OFF).set_ease(WORD_OFF_EASE)
	away.tween_property(said[0], "rotation_degrees", _look.word_tilt * 4.0, _look.word_off_s)


## Shows the edge at `t` seconds.
func seek(t: float) -> void:
	_t = t
	if place != null:
		place.show_at(_k)
	if _shade != null:
		_shade.modulate.a = 1.0 - lerpf(1.0, _look.dark_first, _k(&"dim")) * lerpf(1.0, _look.dark_last / _look.dark_first, _k(&"dark"))
	_seek_sheet()
	_seek_person()
	_seek_words()


## Seconds into the edge.
func clock() -> float:
	return _t


func _ready() -> void:
	WorldPanels.here(self, &"run")
	set_process(_playing)


func _process(delta: float) -> void:
	if not _playing:
		return
	var next := _t + delta
	_call_photo(next)
	if not _asked and _wait_at() > 0.0 and next >= _wait_at():
		_hold()
	elif next >= _end_at():
		_rest()
	else:
		seek(next)


func _input(event: InputEvent) -> void:
	if _playing:
		MotionSkip.handle(event, self)


## The timetable: the edge's own, or the one its place needs (a run that ends in a room has a way out of it).
func _row() -> StringName:
	var row := place.row() if place != null else edge
	return _look.row_again(row) if again else row


## When the edge is at rest (s).
func _end_at() -> float:
	return _look.length(_row()) + ((_look.page_after_again if again else _look.page_after) if page_next else 0.0)


func _instant() -> bool:
	return not Motion.animating()


func _k(part: StringName) -> float:
	return _look.part(_row(), part, _t)


## Screen px of the 1080-line board.
func _px() -> float:
	return size.y / 1080.0


## The last fight's loot sheet drops away.
func _seek_sheet() -> void:
	if sheet == null or not is_instance_valid(sheet):
		return
	var s := _k(&"sheet")
	sheet.position.y = _sheet_at + size.y * 1.1 * s * s
	sheet.rotation_degrees = 5.0 * s
	sheet.visible = s < 1.0


# --- The person -------------------------------------------------------------------------------

func _build_person(who: Dictionary) -> void:
	photo = RunnerPhoto.new(who)
	photo.name = "RunnerPhoto"
	add_child(photo)
	word = VinylSticker.new()
	word.name = "RunEndWord"
	word.text = tr(WORDS[edge])
	word.fill = VinylSticker.Fill.YELLOW if edge == TAKEN else VinylSticker.Fill.RED
	word.font_step = roundi(_look.word_px)
	word.tilt_deg = _look.word_tilt
	add_child(word)
	if edge == NET:
		caught = VinylSticker.new()
		caught.name = "Caught"
		caught.text = CAUGHT
		caught.fill = VinylSticker.Fill.WHITE
		caught.font_step = roundi(_look.caught_px)
		caught.tilt_deg = _look.word_tilt
		add_child(caught)


## A landing: big and clear, then flat on the wall. `k` 0 .. 1.
func _slap(node: Control, k: float, tilt: float, from: float) -> void:
	node.visible = k > 0.0
	var fall := k * k
	node.scale = Vector2.ONE * lerpf(from, 1.0, fall)
	node.rotation_degrees = tilt * lerpf(2.2, 1.0, fall)
	node.modulate.a = clampf(k * 3.0, 0.0, 1.0)


func _seek_person() -> void:
	if edge in FROM_FIGHT and hub.has_area():
		_rise(_k(&"photo"))
	else:
		_slap(photo, _k(&"photo"), _look.photo_tilt, _look.drop_from)
	if edge != TAKEN:
		photo.crossed = _k(&"cross")
	if fight != null:
		var gone := _k(&"fall")
		fight.set_k(gone)
		fight.visible = gone > 0.0 and gone < 1.0
		if fight_page != null and is_instance_valid(fight_page):
			fight_page.visible = gone <= 0.0
		if gone > 0.0 and not _fell:
			_fell = true
			fell.emit()
	_slap(word, _k(&"word"), _look.word_tilt, _look.drop_from)
	if caught != null:
		_slap(caught, _k(&"caught"), _look.word_tilt, _look.drop_from)
		_fall_and_back()
	var shift := _knock(&"photo") + _knock(&"word")
	position = shift
	if place != null:
		place.shift(shift)


## The photo slips off its place with the word on it, and is pulled back up past its place and into it; the word goes on down.
func _fall_and_back() -> void:
	var slip := _k(&"slip")
	var pull := _k(&"pull")
	var deep := size.y * _look.slip_deep
	if slip <= 0.0:
		_lay_word()
		if not hub.has_area():
			photo.position = _photo_at(photo.size, _px())
		return
	var back := 1.0 - pow(1.0 - pull, 3.0) + sin(pull * PI) * _look.pull_over
	photo.position = _photo_at(photo.size, _px()) + Vector2.DOWN * deep * slip * slip * (1.0 - back)
	photo.rotation_degrees = _look.photo_tilt + _look.slip_tilt * slip * (1.0 - back)
	_lay_word()
	word.position.y += deep * slip * slip + size.y * pull
	word.rotation_degrees += _look.slip_tilt * (slip + 2.0 * pull)
	word.visible = word.visible and pull < 1.0


## The photo out of the hub of the runner's own wheel to its place.
func _rise(k: float) -> void:
	photo.visible = k > 0.0
	var e := 1.0 - pow(1.0 - k, 3.0)
	var rest := _photo_at(photo.size, _px())
	var from := hub.get_center() - photo.size * 0.5
	photo.position = from.lerp(rest, e)
	photo.scale = Vector2.ONE * lerpf(hub.size.y / photo.size.y, 1.0, e)
	photo.rotation_degrees = _look.photo_tilt * e
	photo.modulate.a = clampf(k * 6.0, 0.0, 1.0)


## The knock of the landing of `part`: down, then back.
func _knock(part: StringName) -> Vector2:
	var row: Dictionary = _look.times[String(_row())]
	if not row.has(String(part)):
		return Vector2.ZERO
	var since := (_t - float(row[String(part)][1])) / _look.knock_s
	if since < 0.0 or since >= 1.0:
		return Vector2.ZERO
	return Vector2(0.0, _look.knock_px * _px() * cos(since * PI * 1.5) * (1.0 - since))


# --- The words round it -----------------------------------------------------------------------

func _build_words() -> void:
	# The city's own Heat line, on its own place: it stays where it is when the city takes over.
	gauge = CityHeatLine.new(load(CityViewLookData.CONFIG_PATH) as CityViewLookData)
	gauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gauge.lines.assign(_heat.get("marks", []))
	gauge.heat = heat_before()
	gauge.add = int(_heat.get("to", 0)) - heat_before()
	gauge.drawn = 1.0  # it does not count here: this run's part hangs on it hatched, and the city fills it
	gauge.next = int(_heat.get("max", 100))
	for line in gauge.lines:
		if line > gauge.heat:
			gauge.next = line
			break
	gauge.over = gauge.add > 0 and gauge.heat + gauge.add >= gauge.next
	add_child(gauge)
	verb = VinylButton.new(VERB, VinylSticker.Fill.PINK, UiTheme.TITLE)
	verb.name = "ToTheCity"
	verb.shortcut = _accept()
	verb.pressed.connect(_leave_by_verb)
	add_child(verb)
	verb.sticker.fit_fold_room(verb.sticker.text)  # (in the tree only) its corner lifts under the focus: never over a letter
	_go = VinylButton.new(VERB_WAIT, VinylSticker.Fill.WHITE, UiTheme.HEADING)
	_go.name = "GoOn"
	_go.visible = false
	_go.shortcut = _accept()
	_go.pressed.connect(go_on)
	add_child(_go)
	_go.sticker.fit_fold_room(_go.sticker.text)


## Home: the way starts with the press, while the sticker slams down and falls apart.
func _leave_by_verb() -> void:
	if _left:
		return
	_left = true
	var bits := BinaryBits.new()
	bits.name = "VerbBits"
	add_child(bits)
	var at := verb.get_global_rect().get_center()
	verb.slam_away(bits, Vector2(at.x, size.y), _look.press_lift_s, _look.press_slam_s, _look.press_grow)
	verb_pressed.emit()


func _seek_words() -> void:
	var h := _k(&"heat")
	gauge.visible = h > 0.0
	gauge.modulate.a = h
	var v := 0.0 if page_next else _k(&"verb")
	verb.visible = v > 0.0
	verb.modulate.a = v
	verb.disabled = v < 1.0


## The Heat the city last showed (a run that cooled us shows the new one: there is nothing to pay).
func heat_before() -> int:
	return mini(int(_heat.get("from", 0)), int(_heat.get("to", 0)))


func _lay() -> void:
	if photo == null or verb == null:
		return
	var px := _px()
	photo.size = _look.photo_px * px
	photo.pivot_offset = photo.size * 0.5
	photo.position = _photo_at(photo.size, px)
	_lay_word()
	if _aside > 0.0:
		var right := photo.position.x + photo.size.x * 0.5 > size.x * 0.5
		var way := (size.x - photo.position.x + photo.size.x * 0.5) if right else -photo.position.x - photo.size.x * 1.5
		photo.position.x += way * _aside * _aside
		word.position.x += way * _aside * _aside
	_go.position = Vector2(photo.position.x + (photo.size.x - _go.size.x) * 0.5, size.y - _look.verb_margin_px.y * px - _go.size.y)
	verb.position = size - _look.verb_margin_px * px - verb.size


func _lay_word() -> void:
	var under := _photo_at(photo.size, _px()) + Vector2(photo.size.x * 0.5, photo.size.y + _look.word_under_px * _px())
	word.place_center(under)
	if caught != null:
		caught.place_center(under)


## Beside our door, on the side with more room.
func _photo_at(ps: Vector2, px: float) -> Vector2:
	if edge != TAKEN:
		return Vector2((size.x - ps.x) * 0.5, size.y * _look.down_photo_at - ps.y * 0.5)
	var box := place.home_box() if place != null else Rect2()
	if not box.has_area():
		return Vector2((size.x - ps.x) * 0.5, size.y * _look.down_photo_at - ps.y * 0.5)  # no house to stand beside
	var gap := _look.photo_gap_px * px
	var x := box.end.x + gap if box.get_center().x < size.x * 0.55 else box.position.x - gap - ps.x
	return Vector2(clampf(x, gap, size.x - gap - ps.x), clampf(box.end.y - ps.y * 1.25, size.y * 0.12, size.y - ps.y * 1.55))
