class_name RoomWords
extends Control
## What a room is, on one kit sticker that lies on the edge of its window (`RoomSign`): number, word, who waits, its kind; for every room that can be chosen and for the
## one pointed at. The window under it is what is pressed: its corner peels when the room is hovered, it slams when the room is taken.

const WORDS := {"rack": "TARGET", "event": "EVENT", "fight": "FIGHT", "elite": "ELITE", "shop": "SHOP"}
const RACK := "RACK"
const FILLS := {"fight": VinylSticker.Fill.PINK, "elite": VinylSticker.Fill.RED, "rack": VinylSticker.Fill.RED, "shop": VinylSticker.Fill.YELLOW}
const PLAIN := Palette.PAPER
## Lettering at 1280x720 (px), its lean, and how far a sticker lies on its window, in letters.
const LETTERS := 28
const LEAN := -3.0
const TOUCH := 0.42
## A sticker's height with its paper, in letters; where rooms stand closer than that (the whole street) all are smaller, not under `LEAST`.
const TALL := 2.5
const TALL_AFAR := 1.75
const LEAST := 0.5
## And none is larger than this while the whole run is seen.
const AFAR := 0.54
## Past the pencil's ring round the last room, in widths of its window.
const AIR_TARGET := (StreetRouteOverlay.LOOP_AIR - 1.0) * 0.5
const PAGE_H := 720.0
## A line by hand under a sticker: its lettering in letters of the word, and its air to it.
const NOTE := 0.62
const NOTE_AIR := 0.25
const RIM := 7
## The sign of a choice on a room that is chosen: its size, how much larger it beats, and a beat's seconds.
const ASK := 1.15
const ASK_BEAT := 0.22
const ASK_S := 0.9

## Rooms that say something of their own: id -> word.
var own: Dictionary[String, String] = {}
## Kinds of rooms that are new to the player: kind -> a line under their sticker.
var notes: Dictionary[String, String] = {}
## Who waits in a room: id -> name (`WorldRouteView.name_enemies`).
var names: Dictionary[String, String] = {}
## A chosen room asks for its second press.
var asks := false
var _ask: Control = null
var _ask_t := 0.0
var _overlay: StreetRouteOverlay = null
var _words: Dictionary = {}
var _signs: Dictionary[String, RoomSign] = {}
var _hot := ""
## Which side of its window each word is on: 1 right, -1 left.
var _sides: Dictionary[String, float] = {}


func _init(overlay: StreetRouteOverlay) -> void:
	name = "RoomWords"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay = overlay
	_ask = Control.new()
	_ask.name = "Ask"
	_ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ask.z_index = 1
	_ask.hide()
	_ask.draw.connect(func() -> void: ChoiceMark.draw(_ask, Vector2.ZERO, ASK * _overlay.size.y / PAGE_H))
	add_child(_ask)


## The word for a room of `kind` (the overlay's kinds).
static func word_of(kind: String) -> String:
	return String(WORDS.get(kind, kind.replace("_", " ").to_upper()))


## What room `id` says. Only the last rack of a run is its target.
func says(id: String) -> String:
	if own.has(id):
		return own[id]
	var kind := _overlay.kind_name(id)
	var graph := _overlay.data.run_graph
	return RACK if kind == "rack" and StreetRouteRules.layer_of(graph, id) < int(graph["layers"]) else word_of(kind)


## The rooms that have their word on show now.
func on_show() -> Array[String]:
	var out: Array[String] = []
	for id: String in _overlay.data.rooms():
		if (_overlay.state["options"] as Array).has(id) and _overlay.next_pop >= 1.0 or _overlay.lit_all or id == _overlay.focus:
			out.append(id)
	IdSort.sort_ids(out)
	return out


## The room's word was taken: it slams.
func take(id: String) -> void:
	if _words.has(id):
		(_words[id] as VinylSticker).slam()


func _process(delta: float) -> void:
	if _overlay == null or _overlay.data == null or not is_instance_valid(_overlay.rig) or _overlay.intro or not is_visible_in_tree():
		visible = _overlay != null and not _overlay.intro
		return
	var now := on_show()
	_overlay.target_said = now.any(func(id: String) -> bool: return _overlay.kind_name(id) == "rack")
	for id: String in _words.keys():
		(_words[id] as Control).visible = id in now
	var k := _room_for(now)
	scale = Vector2.ONE * k
	var seen: Array[String] = []
	for id in now:
		var s := _word(id)
		s.visible = _overlay.sticker_pos(id).is_finite()
		if s.visible:
			seen.append(id)
	var fits := _choose_sides(seen, k)
	var worn: Dictionary[String, Rect2] = {}
	var said: Array[Rect2] = []
	for id in seen:
		var s: VinylSticker = _words[id]
		var box := _clear(_box(id, float(_sides[id]), k))
		s.place_center(box.get_center() / k)
		s.modulate.a = 1.0 if _overlay.lit_all or id == _overlay.focus or id in fits else 1.0 - _overlay.spread  # over the whole run a word without room is not said
		if s.modulate.a > 0.5:
			worn[id] = box
			said.append(box)
			var line := _note_of(id)
			if line.has_area():
				said.append(Rect2(line.position * k, line.size * k))
	_overlay.wear(worn)
	_overlay.keep_clear_of(said)
	_ask_on(seen, delta)
	if _hot != _overlay.focus:
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.REST)
		_hot = _overlay.focus
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.HOVER)
	queue_redraw()


## The sign stands on that upper corner of the chosen room's sticker which is away from its window.
func _ask_on(seen: Array[String], delta: float) -> void:
	var id := _overlay.selected
	_ask.visible = asks and id in seen and _words[id].modulate.a > 0.5
	if not _ask.visible:
		_ask_t = 0.0
		return
	var box: Rect2 = (_words[id] as VinylSticker).get_transform() * (_words[id] as VinylSticker).body_rect
	_ask.position = Vector2(box.end.x if float(_sides.get(id, 1.0)) > 0.0 else box.position.x, box.position.y)
	_ask_t += delta
	_ask.scale = Vector2.ONE * (1.0 + (ASK_BEAT * maxf(0.0, sin(_ask_t / ASK_S * TAU)) if Motion.animating() else 0.0))


## The lines under the words of rooms new to the player; none over the whole run.
func _draw() -> void:
	for id: String in _words:
		var box := _note_of(id)
		if box.has_area():
			var px := _note_px()
			var at := box.position + Vector2(0, px)
			draw_multiline_string_outline(Palette.hand(), at, notes[_overlay.kind_name(id)], HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, -1, RIM, Palette.VINYL_EXTRUDE)
			draw_multiline_string(Palette.hand(), at, notes[_overlay.kind_name(id)], HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, -1, Palette.STICKER_SAFE)


func _note_px() -> int:
	return roundi(LETTERS * _overlay.size.y / PAGE_H * NOTE)


## Where the line under the word of room `id` is written, in this node's own px; without area where there is none. It never runs over the window.
func _note_of(id: String) -> Rect2:
	var s: VinylSticker = _words[id]
	var note := String(notes.get(_overlay.kind_name(id), ""))
	if note == "" or not s.visible or _overlay.spread > 0.5:
		return Rect2()
	var px := _note_px()
	var box := s.get_transform() * s.body_rect
	var at := Vector2(box.position.x, box.end.y + px * NOTE_AIR)
	var wide := (_overlay.size.x if float(_sides.get(id, 1.0)) > 0.0 else _overlay.rig.room_box_px(id).position.x) / scale.x - at.x
	return Rect2(at, Vector2(wide, Palette.hand().get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y))


## `box` of a word, moved down until PAUSE, HQ and CREW are free.
func _clear(box: Rect2) -> Rect2:
	var tabs := WorldPanels.layer().tabs
	if not tabs.is_visible_in_tree():
		return box
	var there := get_global_transform().affine_inverse() * tabs.get_global_rect()
	there = Rect2(there.position * scale, there.size * scale)
	return Rect2(Vector2(box.position.x, there.end.y), box.size) if box.intersects(there) else box


## Where the sticker of room `id` lies on `side` of its window, stickers `k` large (px).
func _box(id: String, side: float, k: float) -> Rect2:
	var window := _overlay.rig.room_box_px(id)
	var body := (_words[id] as VinylSticker).body_rect.size * k
	var on := LETTERS * _overlay.size.y / PAGE_H * TOUCH * k
	if _overlay.kind_name(id) == "rack":
		on = -window.size.x * AIR_TARGET
	var edge := window.end.x - on if side > 0.0 else window.position.x + on - body.x
	return Rect2(Vector2(edge, window.get_center().y - body.y * 0.5), body)


## Puts the words of `ids` on that side of their windows where more of them lie on no other window, sign or board, left before right; one that has no room
## there goes to the other, and where neither has any, to where it hides less. The rooms whose word has room. While the camera moves they stay where they are.
func _choose_sides(ids: Array[String], k: float) -> Array[String]:
	var taken: Array[Rect2] = []
	var owner_of: Array[String] = []
	for id: String in _overlay.data.rooms():
		var window := _overlay.rig.room_box_px(id)
		if window.has_area() and window.position.is_finite():
			taken.append(window)
			owner_of.append(id)
	if _overlay.covers.is_valid() and _overlay.spread < 0.5:  # from afar a word may lie on a board
		for board: PackedVector2Array in _overlay.covers.call():
			taken.append(StreetRouteOverlay._box_of(board))
	var free := {}
	var covered := {}  # px² of what each would hide
	var count := {1.0: 0, -1.0: 0}
	var page := Rect2(Vector2.ZERO, _overlay.size)
	for id in ids:
		for side: float in [1.0, -1.0]:
			var box := _box(id, side, k)
			var over := box.get_area() - page.intersection(box).get_area()
			for n in taken.size():
				if n >= owner_of.size() or owner_of[n] != id:
					over += taken[n].intersection(box).get_area()
			covered[[id, side]] = over
			free[[id, side]] = over < 1.0
			count[side] += int(free[[id, side]])
	var best := -1.0 if count[-1.0] >= count[1.0] else 1.0
	var out: Array[String] = []
	for id in ids:
		if not (_overlay.rig.moving() and _sides.has(id)):
			_sides[id] = -best if less(covered[[id, -best]], covered[[id, best]]) else best
		if free[[id, _sides[id]]]:
			out.append(id)
	return out


## Whether `a` px² are hidden instead of `b` by more than a hair.
static func less(a: float, b: float) -> bool:
	return a < b - 1.0


## How large the words of the rooms `ids` can be so that no two of one house touch.
func _room_for(ids: Array[String]) -> float:
	var tall := LETTERS * _overlay.size.y / PAGE_H * (TALL if _near() else TALL_AFAR)
	var beside := _overlay.sticker_radius() * 3.0
	var out := lerpf(1.0, AFAR, _overlay.spread)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var by := _overlay.sticker_pos(ids[i]) - _overlay.sticker_pos(ids[j])
			if by.is_finite() and absf(by.x) < beside:
				out = minf(out, absf(by.y) / tall)
	return maxf(out, LEAST)


## From the street a sticker says who waits; from afar nobody could read it.
func _near() -> bool:
	return _overlay.spread < 0.5


func _word(id: String) -> VinylSticker:
	var says_now := says(id)
	if not _words.has(id):
		var made := VinylSticker.new()
		made.name = "Word"
		made.shape = VinylSticker.Shape.RECT
		made.tilt_deg = LEAN
		var face := RoomSign.new()
		face.letters = LETTERS * _overlay.size.y / PAGE_H
		made.border_px = face.letters * RoomSign.EDGE
		made.corner_radius = face.letters * 0.3
		add_child(made)
		made.content_root.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_words[id] = made
		_signs[id] = face
	var out: VinylSticker = _words[id]
	var sign := _signs[id]
	var options: Array = _overlay.state["options"]
	var kind := _overlay.kind_name(id)
	if kind == "fight" and not own.has(id) and not _overlay.lit_all and id != _overlay.focus and id != _overlay.selected and (names.has(id) or not _near()):
		says_now = ""  # who waits there and the sword say it; the verb is for the one pointed at
	var told := [says_now, String(names.get(id, "")) if _near() and not own.has(id) else "", options.find(id) + 1, float(_sides.get(id, -1.0)) < 0.0]
	if told != [sign.word, sign.who, sign.number, sign.window_right] or sign.size == Vector2.ZERO:
		sign.word = told[0]
		sign.who = told[1]
		sign.number = told[2]
		sign.window_right = told[3]
		sign.icon = _overlay.art_of_room(id)
		sign.colour = _colour_of(kind)
		out.body_size = sign.body()
		sign.queue_redraw()
	return out


static func _colour_of(kind: String) -> Color:
	match FILLS.get(kind, VinylSticker.Fill.WHITE):
		VinylSticker.Fill.PINK: return Palette.STICKER_FILL_PINK[0]
		VinylSticker.Fill.RED: return Palette.STICKER_FILL_RED[0]
		VinylSticker.Fill.YELLOW: return Palette.STICKER_FILL_YELLOW[0]
	return PLAIN
