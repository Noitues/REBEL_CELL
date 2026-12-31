class_name RoomWords
extends Control
## What a room is, in a word at its window (FIGHT, SHOP, EVENT): kit stickers beside the room's own sign, for every room that can be chosen and for the one
## pointed at. The window under a word is what is pressed: its corner peels when the room is hovered, it slams when the room is taken.

const WORDS := {"rack": "TARGET", "event": "EVENT", "fight": "FIGHT", "elite": "ELITE", "shop": "SHOP"}
const RACK := "RACK"
## What a room says once it is chosen: the next press goes in.
const GO := "GO IN"
const FILLS := {"fight": VinylSticker.Fill.PINK, "elite": VinylSticker.Fill.RED, "rack": VinylSticker.Fill.RED, "shop": VinylSticker.Fill.YELLOW}
## Lettering at 1280x720 (px), its lean, and the air to the sign beside it in radii of that sign.
const LETTERS := 28
const LEAN := -3.0
## A word's height with its paper, in letters; where rooms stand closer than that (the whole street) all words are smaller, not under `LEAST`.
const TALL := 1.5
const LEAST := 0.5
const AIR := 1.3
const AIR_TARGET := StreetRouteOverlay.TARGET_SHARE + 0.25  # past the pencil's ring
const PAGE_H := 720.0

## Rooms that say something of their own: id -> word.
var own: Dictionary[String, String] = {}
var _overlay: StreetRouteOverlay = null
var _words: Dictionary = {}
var _hot := ""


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


func _process(_delta: float) -> void:
	if _overlay == null or _overlay.data == null or not is_instance_valid(_overlay.rig) or _overlay.intro or not is_visible_in_tree():
		visible = _overlay != null and not _overlay.intro
		return
	var now := on_show()
	_overlay.target_said = now.any(func(id: String) -> bool: return _overlay.kind_name(id) == "rack")
	for id: String in _words.keys():
		(_words[id] as Control).visible = id in now
	var k := _room_for(now)
	scale = Vector2.ONE * k
	for id in now:
		var at := _overlay.sticker_pos(id) / k
		var s := _word(id)
		s.visible = at.is_finite()
		if s.visible:
			var r := _overlay.sticker_radius() / k
			var off := r * (AIR_TARGET if _overlay.kind_name(id) == "rack" else AIR) + s.body_rect.size.x * 0.5
			s.place_center((at + Vector2(off, 0.0)).round())
			s.modulate.a = 1.0 if _overlay.lit_all or id == _overlay.focus else 1.0 - _overlay.spread  # over the whole run the signs and numbers speak; what is pointed at says its word
	if _hot != _overlay.focus:
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.REST)
		_hot = _overlay.focus
		if _words.has(_hot):
			(_words[_hot] as VinylSticker).set_state(VinylSticker.State.HOVER)


## How large the words of the rooms `ids` can be so that no two of one house touch.
func _room_for(ids: Array[String]) -> float:
	var tall := LETTERS * _overlay.size.y / PAGE_H * TALL
	var beside := _overlay.sticker_radius() * 3.0
	var out := 1.0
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
