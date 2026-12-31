class_name TalentPencil
extends Control
## What a person's talent wheel still waits for, faint in pencil in its empty places: the talents their next level really offers (looking is
## free and always the same, BLevels.offer), each once and with its own stencil. The middle takes the class's signatures; after that the talents
## are spread over the free large places, for the player says where each one goes. A large place whose turn comes later says which level it takes.
## With a level to give, the choice mark stands at the next place. A view over a TalentWheelView; it changes nothing.

const LARGE := 3

var wheel: TalentWheelView
var look := NotebookLook.shared()
## Slot id ("core", "r0_0" ..) -> the talents pencilled there / the level written there.
var talents: Dictionary = {}
var levels: Dictionary = {}
## The place with the choice mark, "" for none.
var marked := ""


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
		marked = middle if waits else ""
		next += 1
	elif not free.is_empty():
		for i in ids.size():
			(talents.get_or_add(free[i % free.size()], []) as Array).append(ids[i])
		marked = free[0] if waits else ""
	for slot in free:
		if not talents.has(slot) and next <= top:
			levels[slot] = next
			next += 1


func _draw() -> void:
	for slot: String in talents:
		var ids: Array = talents[slot]
		var at := wheel.middle_of(slot)
		var middle := slot == "core"
		var room := wheel.game_px() * (look.pencil_middle if middle else look.pencil_large)
		var one := room if ids.size() == 1 else room * (look.pencil_share_middle if middle else look.pencil_share_large)
		for i in ids.size():
			var off := Vector2.ZERO
			if ids.size() > 1:  # in the middle about its centre, in a large place side by side along the arc
				off = Vector2.UP.rotated(TAU * i / ids.size()) * (room - one) * 0.5 if middle else _out(slot).orthogonal() * (i - (ids.size() - 1) * 0.5) * one * 1.1
			_stencil(String(ids[i]), at + off, one)
	var f := Palette.hand()
	for slot: String in levels:
		var words := "LEVEL %d" % levels[slot]
		var wide := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.pencil_px)
		draw_string(f, wheel.middle_of(slot) + Vector2(-wide.x * 0.5, wide.y * 0.3), words, HORIZONTAL_ALIGNMENT_LEFT, -1, look.pencil_px, Color(look.pen, look.pencil_word))
	if marked != "":
		ChoiceMark.draw(self, wheel.middle_of(marked) + _out(marked) * look.pencil_mark_out * wheel.game_px())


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
	draw_texture_rect(tex, Rect2(at - box * 0.5, box), false, Color(Palette.PAPER, look.pencil))
