class_name RaidBoardSpoils
extends Control
## What stays of a raid: the plays that did most come back on the map as the stickers they were, each turns over into the work it would
## leave, and one of them is kept. Under each stands what it does; while one is pointed at, under that one only, and a yellow pencil goes round every place it would take. It knows where things are from
## who opens it, draws over the map, and changes nothing itself.

## Play `i` is pointed at (-1 = none).
signal pointed_at(i: int)
## The player keeps play `i`.
signal chosen(i: int)
## All stickers lie there: KEEP NOTHING may come.
signal dealt
## What was kept stands there, or nothing was: it goes on.
signal over

const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
## What closes a street by hand, drawn as the barrier it was.
const BARRIERS := ["BLOCK", "GATE", "BRIDGE"]
## How wide a sticker is, in its radius.
const WIDE := 2.4
const RING_GROWS := 0.85
## The page's heading, and where it stands (px).
const HEAD := "KEEP ONE"
const HEAD_AT := Vector2(40, 22)
## What a work does to them, under its name.
const DOES := {"DEAD": "Walls up\ntwo streets", "STEEL": "Two streets\nstart shut", "ONEWAY": "Nobody walks\nit backwards", "RUBBLE": "Holds everybody\n%d steps",
	"GRID": "Holds everybody\n%d steps a corner"}
const DUST_LUMPS := 11
## Works that hold whoever comes through: their sign carries one of them with a bead for every step, as on the board. Where it is and how large, in the sticker's
## radius.
const HELD_AT := Vector2(1.5, -0.78)
const HELD_R := 0.34
const BEAD_R := 0.13
const RULES: RaidBData = preload("res://content/config/raid_b.tres")
## From what size a sticker comes down, and how large it is while it is pointed at.
const LAND_FROM := 1.7
const POINTED := 1.12
## A free place is looked for in rings round its own, so far apart (shares of a sticker's half), so many of them, in so many directions.
const FREE_STEP := 0.4
const FREE_RINGS := 16
const FREE_TURNS := 16
const STEM := 3.0

var plays: Array = []
## What the works are called: kind -> name.
var names: Dictionary = {}
## Play -> true when it has gone.
var gone: Dictionary = {}
var pointed := -1
var _look: RaidBoardLookData
var _wax: PencilSet
var _stickers: Array[Control] = []
var _where: Callable
## What no sticker may lie under or on (px): `() -> Array[Rect2]`; the first is all there is room in.
var clear_of := Callable()
var _seats: Array[Vector2] = []
var _seats_of: Array[Vector2] = []  # the places they were found for
var _age := INF
var _went := INF
var _kept := -1
var _more := false
var _quick := false
## So many times as fast they are dealt.
var pace := 1.0
var _told := false


func _init(look: RaidBoardLookData) -> void:
	_look = look
	name = "Spoils"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wax = PencilSet.under(self)
	hide()


func _enter_tree() -> void:
	MotionSkip.register(self)


## Takes all of it away.
func clear() -> void:
	for c in _stickers:
		c.hide()  # it may still be asked to draw this frame
		c.queue_free()
	_stickers.clear()
	plays = []
	gone.clear()
	pointed = -1
	_age = INF
	_went = INF
	_kept = -1
	hide()
	_pencil()


## Offers `p_plays` ([{kind, piece, corner, street, all: [[id, from], ...]}]). `where` gives the pixel of a corner (GRID) or of the middle of a street:
## where(kind, id). `quick`: the player knows it, the trap and what it leaves come in one move. A play without `piece` comes as its work.
func open(p_plays: Array, where: Callable, jump: bool, quick: bool = false) -> void:
	clear()
	plays = p_plays
	_where = where
	_seats_of = []
	_quick = quick
	_told = false
	show()
	for i in plays.size():
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(_draw_face.bind(c, i))
		add_child(c)
		_stickers.append(c)
	move_child(_wax, 0)  # the pencil goes round a sticker, never over its name
	_age = LOOK.keep_dealt if jump or Settings.reduce_motion else 0.0
	if _age > 0.0:
		_tell_dealt()
	_show()


## Where the sticker of play `i` lies: at its place, or as near to it as nothing covers it, 1.5 widths beside one that lies there already.
func seat(i: int) -> Vector2:
	var at_: Array[Vector2] = []
	for q: Dictionary in plays:
		at_.append(_where.call("GRID", int(q["corner"])) if int(q["corner"]) >= 0 else _where.call("", int(q["street"])))
	if at_ != _seats_of:
		_seats_of = at_
		_seats.clear()
		var shut: Array[Rect2] = []
		if clear_of.is_valid():
			shut.assign(clear_of.call())
		for on in at_:
			_seats.append(_free(on, shut))
	return _seats[i]


## The place nearest to `on` where a sticker with its words lies clear of `shut` and of those that have their place; beside them when there is none.
func _free(on: Vector2, shut: Array[Rect2]) -> Vector2:
	var apart := LOOK.keep_px * WIDE * LOOK.keep_apart
	var tall := maxf(apart, _box(on).size.y)
	var alone := func(p: Vector2) -> bool: return not _seats.any(func(o: Vector2) -> bool: return absf(o.x - p.x) < apart - 1.0 and absf(o.y - p.y) < tall - 1.0)
	for ring in FREE_RINGS:
		for turn in (1 if ring == 0 else FREE_TURNS):
			var p := on + Vector2.RIGHT.rotated(TAU * turn / FREE_TURNS) * ring * LOOK.keep_px * FREE_STEP
			var box := _box(p)
			var free: bool = alone.call(p)
			for i in shut.size():
				free = free and (shut[i].encloses(box) if i == 0 else not shut[i].intersects(box))
			if free:
				return p
	while not alone.call(on):
		on.x += apart * 0.25
	return on


## What a sticker at `p` takes with its words (px).
static func _box(p: Vector2) -> Rect2:
	var half := Vector2(maxf(LOOK.keep_px * WIDE * 0.6, LOOK.keep_line_wide * 0.5), LOOK.keep_px)
	return Rect2(p - half, half * 2.0).grow_side(SIDE_BOTTOM, LOOK.keep_word_air + LOOK.keep_word_px * 1.2 + LOOK.keep_line_px * 2.6)


## Where the heading stands (px).
static func head_room() -> Rect2:
	return Rect2(HEAD_AT, Palette.display().get_string_size(HEAD, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.keep_head_px))


## The play whose sticker is at pixel `p` (-1 = none).
func at(p: Vector2) -> int:
	for i in plays.size():
		if not gone.has(i) and Rect2(seat(i), Vector2.ZERO).grow(LOOK.keep_px * WIDE * 0.6).grow_side(SIDE_BOTTOM, LOOK.keep_word_px + LOOK.keep_line_px * 2.0).has_point(p):
			return i
	return -1


## Points at play `i` (-1 = none).
func point(i: int) -> void:
	if i == pointed or motion_running() or gone.has(i):
		return
	pointed = i
	pointed_at.emit(i)
	for c in _stickers:
		c.queue_redraw()  # only that one says what it does
	_pencil()
	_show()


## Play `i` is kept: its sticker goes flat and it stands there; the others go too, unless one `more` may be kept.
func keep(i: int, more: bool = false) -> void:
	_kept = i
	_leave(more)


## None is kept: all peel off together.
func keep_none() -> void:
	_kept = -1
	_leave(false)


## MotionSkip: true while stickers are dealt, or go.
func motion_running() -> bool:
	return visible and (_age < LOOK.keep_dealt or _went != INF)


## MotionSkip: all lie there, or all have gone. It never chooses.
func complete_motion() -> void:
	if _went != INF:
		_end()
	elif _age < LOOK.keep_dealt:
		_age = LOOK.keep_dealt
		_tell_dealt()
	_show()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if motion_running():
		MotionSkip.handle(event, self)
	elif event is InputEventMouseMotion:
		point(at((event as InputEventMouseMotion).position))
		if pointed >= 0:
			get_viewport().set_input_as_handled()  # the map under it is not pointed at
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var i := at((event as InputEventMouseButton).position)
		if i >= 0:
			get_viewport().set_input_as_handled()
			chosen.emit(i)


func _process(delta: float) -> void:
	if not motion_running():
		return
	if _went != INF:
		_went += delta
		if _went >= (LOOK.keep_build if _kept >= 0 else LOOK.keep_peel):
			_end()
	else:
		_age += delta * pace
		if _age >= LOOK.keep_dealt:
			_tell_dealt()
	_show()


func _show() -> void:
	for i in _stickers.size():
		_place(i)
	queue_redraw()


func _tell_dealt() -> void:
	if not _told:
		_told = true
		dealt.emit()


func _leave(more: bool) -> void:
	if pointed >= 0:
		pointed = -1
		pointed_at.emit(-1)
	_more = more
	_age = maxf(_age, LOOK.keep_dealt)
	_went = 0.0
	_pencil()
	if Settings.reduce_motion:
		_end()


func _end() -> void:
	_went = INF
	if _more and _kept >= 0:
		gone[_kept] = true
	else:
		for i in plays.size():
			gone[i] = true
	over.emit()
	_show()


## Yellow pencil round every place the play that is pointed at would take.
func _pencil() -> void:
	_wax.begin()
	if pointed >= 0:
		var q: Dictionary = plays[pointed]
		for i in (q["all"] as Array).size():
			var id := int(q["all"][i][0])
			var on: Vector2 = _where.call(q["kind"], id)
			var r := LOOK.keep_px * WIDE * RING_GROWS if on.distance_to(seat(pointed)) < LOOK.keep_px else LOOK.keep_ring
			_wax.circle("keep_%d_%d" % [pointed, id], on, Vector2(r, r * 0.92), GreasePencilMark.Ink.PLAN, id + 1)
	_wax.end()


func _draw() -> void:
	if _went == INF and not gone.size() == plays.size():
		_word(self, HEAD, HEAD_AT + Vector2(0, Palette.display().get_ascent(LOOK.keep_head_px)), LOOK.keep_head_px, Palette.TEXT_HI)
	if _went == INF and _age >= LOOK.keep_dealt:  # one that had to make way says where it belongs
		for i in plays.size():
			var on := seat(i)
			if not gone.has(i) and on.distance_to(_seats_of[i]) > LOOK.keep_px and not _seats.any(func(o: Vector2) -> bool: return _box(o).grow(STEM * 4.0).has_point(_seats_of[i])):
				draw_line(_seats_of[i], on, Palette.VINYL_EXTRUDE, STEM * 2.0, true)
				draw_line(_seats_of[i], on, _look.border, STEM, true)
	if _went != INF and _kept >= 0:
		var t := clampf(_went / LOOK.keep_build, 0.0, 1.0)
		for w: Array in plays[_kept]["all"]:
			_dust(_where.call(plays[_kept]["kind"], int(w[0])), t, int(w[0]))


## Sticker `i` as it lies there now: it lands as the piece that did it, turns over, and shows its work.
func _place(i: int) -> void:
	var c := _stickers[i]
	var since := _age - i * LOOK.keep_deal * (0.0 if _quick else 1.0)
	c.visible = not gone.has(i) and since >= 0.0
	if not c.visible:
		return
	var land := clampf(since / LOOK.keep_slap, 0.0, 1.0)
	var turned := 1.0
	if String(plays[i].get("piece", "")) != "":
		turned = clampf((_age - (0.0 if _quick else maxf(LOOK.keep_turn, i * LOOK.keep_deal + LOOK.keep_slap))) / LOOK.keep_flip, 0.0, 1.0)
	var on := seat(i)
	var grow := lerpf(LAND_FROM, 1.0, land * land) * (POINTED if pointed == i else 1.0)
	var high := 1.0 + 0.25 * sin(turned * PI)
	var tilt := 0.0
	var fade := land * (LOOK.keep_rest if pointed >= 0 and pointed != i else 1.0)
	if _went != INF and i == _kept:
		var press := clampf(_went / LOOK.keep_press, 0.0, 1.0)
		high *= 1.0 - 0.7 * press
		grow *= 1.0 + 0.35 * press
		fade = 1.0 - press * press
	elif _went != INF and not _more:
		var off := clampf(_went / LOOK.keep_peel, 0.0, 1.0)
		on += Vector2(10.0 * off, 46.0 * off * off)
		tilt = 0.8 * off * (1.0 if i % 2 == 0 else -1.0)
		fade = 1.0 - off * off
	c.position = on
	c.rotation = tilt
	c.scale = Vector2(maxf(0.04, absf(cos(turned * PI))), high) * grow  # its breadth as it turns
	c.modulate.a = fade
	if bool(c.get_meta(&"front", true)) != (turned < 0.5):
		c.set_meta(&"front", turned < 0.5)
		c.queue_redraw()


## What is on sticker `i`: the piece that did it (a trap's own sticker, or the barrier), or the work on its back.
func _draw_face(c: Control, i: int) -> void:
	var piece: String = plays[i].get("piece", "")
	var r := LOOK.keep_px
	if piece == "" or not bool(c.get_meta(&"front", true)):
		RaidBoardGlyphs.work(c, plays[i]["kind"], Vector2.ZERO, r, _look.border)
		_draw_held(c, plays[i]["kind"])
		_draw_words(c, i)
	elif piece in BARRIERS:
		RaidBoardGlyphs.barrier(c, Vector2.ZERO, Vector2.DOWN, r * WIDE, _look.border)
	else:
		RaidBoardGlyphs.trap_sticker(c, piece, Vector2.ZERO, r, _look.piece_color(piece))


## What it does to them: one of theirs, and under it a bead for every step it stands there longer.
func _draw_held(c: Control, kind: String) -> void:
	var steps := _steps(kind)
	if steps == 0:
		return
	var r := LOOK.keep_px
	var at := HELD_AT * r
	RaidBoardGlyphs.unit(c, "TROOPER", at, r * HELD_R, _look.enemy)
	var low := at + Vector2(0, r * (HELD_R + BEAD_R * 2.2))
	var end := Vector2((steps - 1) * BEAD_R * 1.3 * r, 0)
	c.draw_line(low - end, low + end, Palette.VINYL_INK, BEAD_R * 3.4 * r)
	for side: float in [-1.0, 1.0]:
		c.draw_circle(low + end * side, BEAD_R * 1.7 * r, Palette.VINYL_INK, true, -1.0, true)
	for i in steps:
		c.draw_circle(low - end + Vector2(i * BEAD_R * 2.6 * r, 0), BEAD_R * r, Palette.NOTE_YELLOW, true, -1.0, true)


## Under it: what it is, and what it does.
func _draw_words(c: Control, i: int) -> void:
	var kind: String = plays[i]["kind"]
	var y := LOOK.keep_px + LOOK.keep_word_air + LOOK.keep_word_px
	_word(c, String(names.get(kind, "")), Vector2(0, y), LOOK.keep_word_px, _look.border, true)
	if pointed >= 0 and pointed != i:
		return
	y += LOOK.keep_line_px * 0.15
	for line in does(kind):
		y += LOOK.keep_line_px * 1.15
		_word(c, line, Vector2(0, y), LOOK.keep_line_px, Palette.TEXT_HI, true, Palette.body_medium())


## What a work of `kind` does to them, line by line.
static func does(kind: String) -> PackedStringArray:
	var says: String = DOES.get(kind, "")
	return (says % _steps(kind) if says.contains("%d") else says).split("\n", false)


## So many steps a work of `kind` holds whoever comes through (0: none).
static func _steps(kind: String) -> int:
	return {"RUBBLE": RULES.rubble, "GRID": RULES.gridlock}.get(kind, 0)


## `text` with its dark edge on `c`; `mid`: `at` is the middle of its foot.
static func _word(c: CanvasItem, text: String, at: Vector2, px: int, ink: Color, mid: bool = false, font: Font = Palette.display()) -> void:
	if mid:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Palette.VINYL_EXTRUDE)
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## A ring of dust that runs outward from `on`, `t` (0 to 1) of its way: flat lumps with an ink line, as all dust of the raid.
func _dust(on: Vector2, t: float, seed: int) -> void:
	var far := LOOK.keep_ring * (0.6 + 1.5 * sqrt(t))
	for i in DUST_LUMPS:
		var wild := RaidBoardEffects.luck(seed * 7 + i)
		var c := on + Vector2.RIGHT.rotated(TAU * (i + wild * 0.6) / DUST_LUMPS) * far * Vector2(1.0, 0.7) * (0.8 + 0.35 * wild)
		var r := LOOK.keep_ring * (0.24 + 0.3 * wild) * (1.0 - t * t)
		if r < 0.6:
			continue
		var lump := PackedVector2Array()
		for k in 6:
			lump.append(c + Vector2.RIGHT.rotated(TAU * k / 6.0 + wild * 5.0) * r * (0.8 + 0.35 * RaidBoardEffects.luck(seed + i * 6 + k)))
		RaidBoardGlyphs.outline(self, lump, Palette.VINYL_EXTRUDE, 2.0)
		draw_colored_polygon(lump, _look.stone if i % 3 != 0 else _look.stone.lightened(0.25))
