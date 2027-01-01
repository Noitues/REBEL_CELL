class_name RoomWords
extends Control
## What a room is, in a word at its window (FIGHT, SHOP, EVENT): kit stickers beside its frame, never over what stands in it, for every room that can be chosen and for the one
## pointed at. The window under a word is what is pressed: its corner peels when the room is hovered, it slams when the room is taken.

const WORDS := {"rack": "TARGET", "event": "EVENT", "fight": "FIGHT", "elite": "ELITE", "shop": "SHOP"}
const RACK := "RACK"
## What a room says once it is chosen: the next press goes in.
const GO := "GO IN"
const FILLS := {"fight": VinylSticker.Fill.PINK, "elite": VinylSticker.Fill.RED, "rack": VinylSticker.Fill.RED, "shop": VinylSticker.Fill.YELLOW}
## Lettering at 1280x720 (px), its lean, and the air to the window, sign or number beside it in letters.
const LETTERS := 28
const LEAN := -3.0
## A word's height with its paper, in letters; where rooms stand closer than that (the whole street) all words are smaller, not under `LEAST`.
const TALL := 1.5
const LEAST := 0.5
## And none is larger than this while the whole run is seen.
const AFAR := 0.62
const AIR := 0.22
## The name of who waits, small under the word: its letters at 1280x720 (px), and how far it lies on the word's paper, in its own heights.
const NAME_LETTERS := 15
const NAME_OVER := 0.28
## Past the pencil's ring round the last room, in widths of its window.
const AIR_TARGET := (StreetRouteOverlay.LOOP_AIR - 1.0) * 0.5
const PAGE_H := 720.0
## A line by hand under a word: its lettering in letters of the word, and its air to it.
const NOTE := 0.62
const NOTE_AIR := 0.25
const RIM := 7

## Rooms that say something of their own: id -> word.
var own: Dictionary[String, String] = {}
## Kinds of rooms that are new to the player: kind -> a line under their word.
var notes: Dictionary[String, String] = {}
## Who waits in a room: id -> name (`WorldRouteView.name_enemies`).
var names: Dictionary[String, String] = {}
var _overlay: StreetRouteOverlay = null
var _words: Dictionary = {}
var _names: Dictionary = {}
var _hot := ""
## Which side of its window each word is on: 1 right, -1 left.
var _sides: Dictionary[String, float] = {}


func _init(overlay: StreetRouteOverlay) -> void:
	name = "RoomWords"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay = overlay


## The word for a room of `kind` (the overlay's kinds).
static func word_of(kind: String) -> String:
	return String(WORDS.get(kind, kind.replace("_", " ").to_upper()))


## What room `id` says. Only the last rack of a run is its target.
func says(id: String) -> String:
	if id != "" and id == _overlay.selected and (_overlay.state["options"] as Array).has(id):
		return GO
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
	if _names.has(id):
		(_names[id] as VinylSticker).slam()


func _process(_delta: float) -> void:
	if _overlay == null or _overlay.data == null or not is_instance_valid(_overlay.rig) or _overlay.intro or not is_visible_in_tree():
		visible = _overlay != null and not _overlay.intro
		return
	var now := on_show()
	_overlay.target_said = now.any(func(id: String) -> bool: return _overlay.kind_name(id) == "rack")
	for id: String in _words.keys():
		(_words[id] as Control).visible = id in now
	for id: String in _names.keys():
		(_names[id] as Control).visible = id in now
	var k := _room_for(now)
	scale = Vector2.ONE * k
	var seen: Array[String] = []
	for id in now:
		var s := _word(id)
		s.visible = _overlay.sticker_pos(id).is_finite()
		if s.visible:
			seen.append(id)
	var fits := _choose_sides(seen, k)
	var said: Array[Rect2] = []
	for id in seen:
		var s: VinylSticker = _words[id]
		var box := _clear(_box(id, float(_sides[id]), k))
		s.place_center((Vector2(box.get_center().x, box.position.y + s.body_rect.size.y * k * 0.5) / k).round())
		s.modulate.a = 1.0 if _overlay.lit_all or id == _overlay.focus or id in fits else 1.0 - _overlay.spread  # over the whole run a word without room is not said
		var who := _name(id)
		if who != null:
			who.visible = s.visible
			who.modulate.a = minf(s.modulate.a, 1.0 - _overlay.spread)  # from afar it could not be read
			who.place_center(Vector2(box.get_center().x, box.end.y - who.body_rect.size.y * k * 0.5) / k)
		if s.modulate.a > 0.5:
			for r: Rect2 in [_written(id), _note_of(id)]:
				if r.has_area():
					said.append(Rect2(r.position * k, r.size * k))
	_overlay.keep_clear_of(said)
	if _hot != _overlay.focus:
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.REST)
		_hot = _overlay.focus
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.HOVER)
	queue_redraw()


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
	var box := _written(id)
	var at := Vector2(box.position.x, box.end.y + px * NOTE_AIR)
	var wide := (_overlay.size.x if float(_sides.get(id, 1.0)) > 0.0 else _overlay.sign_box(id).position.x) / scale.x - at.x
	return Rect2(at, Vector2(wide, Palette.hand().get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y))


## The word of room `id` with the name under it, in this node's own px.
func _written(id: String) -> Rect2:
	var s: VinylSticker = _words[id]
	var out := s.get_transform() * s.body_rect
	var who := _name(id)
	return out.merge(who.get_transform() * who.body_rect) if who != null and who.visible and _overlay.spread < 0.5 else out


## `box` of a word, moved down until PAUSE, HQ and CREW are free.
func _clear(box: Rect2) -> Rect2:
	var tabs := WorldPanels.layer().tabs
	if not tabs.is_visible_in_tree():
		return box
	var there := get_global_transform().affine_inverse() * tabs.get_global_rect()
	there = Rect2(there.position * scale, there.size * scale)
	return Rect2(Vector2(box.position.x, there.end.y), box.size) if box.intersects(there) else box


## Where the word of room `id` lies on `side` of its window, words `k` large (px).
func _box(id: String, side: float, k: float) -> Rect2:
	var window := _overlay.rig.room_box_px(id)
	var word := (_words[id] as VinylSticker).body_rect.size * k
	var who := _name(id)
	if who != null and _overlay.spread < 0.5:
		word = Vector2(maxf(word.x, who.body_rect.size.x * k), word.y + who.body_rect.size.y * k * (1.0 - NAME_OVER))
	var air := LETTERS * _overlay.size.y / PAGE_H * AIR
	if _overlay.kind_name(id) == "rack":
		air += window.size.x * AIR_TARGET
	var edge := window.end.x + air if side > 0.0 else _overlay.sign_box(id).position.x - air - word.x
	return Rect2(Vector2(edge, window.get_center().y - word.y * 0.5), word)


## Puts the words of `ids` on that side of their windows where more of them lie on no other window, sign or board, right before left; one that has no room
## there goes to the other. The rooms whose word has room. While the camera moves they stay where they are.
func _choose_sides(ids: Array[String], k: float) -> Array[String]:
	var taken: Array[Rect2] = []
	for id: String in _overlay.data.rooms():
		var window := _overlay.rig.room_box_px(id)
		if window.has_area() and window.position.is_finite():
			taken.append(window)
			taken.append(_overlay.sign_box(id))
	if _overlay.covers.is_valid() and _overlay.spread < 0.5:  # from afar a word may lie on a board
		for board: PackedVector2Array in _overlay.covers.call():
			taken.append(StreetRouteOverlay._box_of(board))
	var free := {}
	var count := {1.0: 0, -1.0: 0}
	var page := Rect2(Vector2.ZERO, _overlay.size)
	for id in ids:
		for side: float in [1.0, -1.0]:
			var box := _box(id, side, k)
			free[[id, side]] = page.encloses(box) and not taken.any(func(r: Rect2) -> bool: return r.intersects(box))
			count[side] += int(free[[id, side]])
	var best := 1.0 if count[1.0] >= count[-1.0] else -1.0
	var out: Array[String] = []
	for id in ids:
		if not (_overlay.rig.moving() and _sides.has(id)):
			_sides[id] = -best if free[[id, -best]] and not free[[id, best]] else best
		if free[[id, _sides[id]]]:
			out.append(id)
	return out


## How large the words of the rooms `ids` can be so that no two of one house touch.
func _room_for(ids: Array[String]) -> float:
	var tall := LETTERS * _overlay.size.y / PAGE_H * TALL
	var beside := _overlay.sticker_radius() * 3.0
	var out := lerpf(1.0, AFAR, _overlay.spread)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var by := _overlay.sticker_pos(ids[i]) - _overlay.sticker_pos(ids[j])
			if by.is_finite() and absf(by.x) < beside:
				out = minf(out, absf(by.y) / tall)
	return maxf(out, LEAST)


func _word(id: String) -> VinylSticker:
	var word := says(id)
	if not _words.has(id):
		var made := VinylSticker.new()
		made.name = "Word"
		made.fill = FILLS.get(_overlay.kind_name(id), VinylSticker.Fill.WHITE)
		made.tilt_deg = LEAN
		made.font_step = maxi(1, roundi(LETTERS * _overlay.size.y / PAGE_H))
		made.text = word
		add_child(made)
		_words[id] = made
	var out: VinylSticker = _words[id]
	if out.text != word:
		out.text = word
	return out


## The name of who waits in room `id`; null: nobody is named there.
func _name(id: String) -> VinylSticker:
	if not names.has(id) or own.has(id):
		return null
	if not _names.has(id):
		var made := VinylSticker.new()
		made.name = "Enemy"
		made.fill = VinylSticker.Fill.WHITE
		made.tilt_deg = LEAN
		made.font_step = maxi(1, roundi(NAME_LETTERS * _overlay.size.y / PAGE_H))
		made.text = names[id]
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(made)
		_names[id] = made
	return _names[id]
