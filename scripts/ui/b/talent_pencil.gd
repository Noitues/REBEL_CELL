class_name TalentPencil
extends Control
## What a person's talent wheel still waits for, faint in pencil in its empty places: the talents their next level really offers (looking is
## free and always the same, BLevels.offer), each once and with its own stencil. The middle takes the class's signatures; after that the talents
## are spread over the free large places, for the player says where each one goes. A large place whose turn comes later says which level it takes.
## With a level to give, the choice mark stands at the next place. A view over a TalentWheelView; it changes nothing.
## On a wheel in small (`small`) the free large places are tinted, the one the next level fills lies on the marker, the later ones say only their number.

## The sign at the next place was pressed.
signal level_asked

const LARGE := 3

var wheel: TalentWheelView
var look := NotebookLook.shared()
## Slot id ("core", "r0_0" ..) -> the talents pencilled there / the level written there.
var talents: Dictionary = {}
var levels: Dictionary = {}
## The place with the choice mark, "" for none.
var marked := ""
## The place the next level fills, "" for none.
var next_place := ""
var small := false:
	set(on):
		small = on
		wheel.press_pen(look.pencil_small_press if on else 1.0)
		_sign()
		queue_redraw()


## `offer`: the entries of the next level; `lv`: the person's level now, `top` the highest; `waits`: a level can be given now.
func _init(on: TalentWheelView, offer: Array, lv: int, top: int, waits: bool) -> void:
	name = "TalentPencil"
	wheel = on
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var w: Dictionary = on.rec.get("wheel", {})
	var free: Array[String] = []
	for c in LARGE:
		if TalentWheel.at(w, c) == "":
			free.append(TalentWheelLook.slot_of_cell(c))
	var ids := offer.map(func(e: Dictionary) -> String: return String(e["k"]))
	var middle := TalentWheelLook.slot_of_cell(TalentWheel.CORE)
	var next := lv + 1
	if TalentWheel.at(w, TalentWheel.CORE) == "":
		if not ids.is_empty():
			talents[middle] = ids
		next_place = middle
		next += 1
	elif not free.is_empty():
		for i in ids.size():
			(talents.get_or_add(free[i % free.size()], []) as Array).append(ids[i])
		next_place = free[0] if lv < top else ""
	marked = next_place if waits else ""
	resized.connect(_sign)
	for slot in free:
		if not talents.has(slot) and next <= top:
			levels[slot] = next
			next += 1


func _draw() -> void:
	if small:
		_tint()
	for slot: String in talents:
		var ids: Array = talents[slot]
		var at := wheel.middle_of(slot)
		var middle := slot == "core"
		var room := wheel.game_px() * (look.pencil_middle if middle else look.pencil_large) * (look.pencil_small_grow if small and not middle else 1.0)
		var one := room if ids.size() == 1 else room * (look.pencil_share_middle if middle else look.pencil_share_large)
		for i in ids.size():
			var off := Vector2.ZERO
			if ids.size() > 1:  # in the middle about its centre, in a large place side by side along the arc
				off = Vector2.UP.rotated(TAU * i / ids.size()) * (room - one) * 0.5 if middle else _out(slot).orthogonal() * (i - (ids.size() - 1) * 0.5) * one * 1.1
			_stencil(String(ids[i]), at + off, one)
	var f := Palette.hand()
	for slot: String in levels:
		var words := ("%d" if small else "LEVEL %d") % levels[slot]
		var wide := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.pencil_px)
		draw_string(f, wheel.middle_of(slot) + Vector2(-wide.x * 0.5, wide.y * 0.3), words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.pencil_px, Color(look.pen, look.pencil_word))


func _ready() -> void:
	_sign()


## Lays the sign for the choice at the next place, over the wheel's own places.
func _sign() -> void:
	var old := get_node_or_null("LevelSign")
	if old != null:
		old.free()
	if marked == "" or not is_inside_tree():
		return
	var s := LevelSign.new(wheel.middle_of(marked) + _out(marked) * look.pencil_mark_out * wheel.game_px(), look.pencil_small_mark if small else 1.0)
	s.pressed.connect(level_asked.emit)
	add_child(s)
	move_to_front.call_deferred()


## The free large places under the pencil.
func _tint() -> void:
	for c in LARGE:
		var slot := TalentWheelLook.slot_of_cell(c)
		if talents.has(slot) or levels.has(slot):
			draw_colored_polygon(wheel.place_shape(c), look.highlight_free if slot != next_place else look.highlight_next)


## The way from the wheel's middle out through a place; up for the middle itself.
func _out(slot: String) -> Vector2:
	var v := wheel.middle_of(slot) - wheel.middle_of("core")
	return Vector2.UP if v.is_zero_approx() else v.normalized()


## The kit's stencil of talent `id`, its longer side `side` px, about `at`.
func _stencil(id: String, at: Vector2, side: float) -> void:
	var tex := TalentWheelLook.stencil(id)
	if tex == null:
		return
	var box := tex.get_size() * side / maxf(tex.get_width(), tex.get_height())
	draw_texture_rect(tex, Rect2(at - box * 0.5, box), false, Color(Palette.PAPER, look.pencil_small if small else look.pencil))
