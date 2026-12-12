class_name TalentOfferTile
extends Control
## KVG5: one offer entry of the level-up talent pick as the kit's NF32 tray stickers (TalentWheelUiItem), flowing in rows. No outline or
## rim (designer 2026-12-11): hover / chosen = the stickers lift and the drop shadow grows. A talent the kit does not draw falls back to
## its name as pen text. View side only: the panel owns the choice.
signal chosen

const PAD := 8.0
const GAP := 4.0
const K := 0.36  ## local px per kit png px (2x game px at 0.5; smaller so a whole offer sits in the list)
const LIFT_CHOSEN := 5.0
const LIFT_HOVER := 2.0
const IDLE_SHADOW_SCALE := 0.45  ## idle shadow = the kit's drag shadow at this share of its offset and blur
const FALLBACK_PX := 15

var ids: PackedStringArray = PackedStringArray()
var names: PackedStringArray = PackedStringArray()
var on: bool = false:
	set(v):
		on = v
		queue_redraw()
var _hover: bool = false
var _pos: Array[Rect2] = []  ## per sticker: its box in local px


## Call Down: the talent ids of the entry and their content names; sizes the tile to `width`. The stickers flow left to right and wrap.
func setup(p_ids: PackedStringArray, p_names: PackedStringArray, width: float) -> TalentOfferTile:
	ids = p_ids
	names = p_names
	_pos.clear()
	var x: float = PAD
	var y: float = PAD
	var row_h: float = 0.0
	for i in ids.size():
		var sz: Vector2 = TalentWheelUiItem.item_size(ids[i]) * K
		if sz == Vector2.ZERO:
			sz = Vector2(width * 0.4, float(FALLBACK_PX) * 1.6)
		if x > PAD and x + sz.x > width - PAD:
			x = PAD
			y += row_h + GAP
			row_h = 0.0
		_pos.append(Rect2(Vector2(x, y), sz))
		x += sz.x + GAP
		row_h = maxf(row_h, sz.y)
	custom_minimum_size = Vector2(width, y + row_h + PAD)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	return self


func _gui_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit()


func _shadow_spec(lifted: bool) -> Dictionary:
	var sp: Dictionary = (((TalentWheelUi.data().get("drag", {}) as Dictionary).get("minor", {}) as Dictionary).get("drop_shadow", {}) as Dictionary).duplicate(true)
	if sp.is_empty() or lifted:
		return sp
	var off: Array = sp["offset"]
	sp["offset"] = [float(off[0]) * IDLE_SHADOW_SCALE, float(off[1]) * IDLE_SHADOW_SCALE]
	sp["blur_sigma"] = float(sp["blur_sigma"]) * IDLE_SHADOW_SCALE
	return sp


func _draw() -> void:
	var lifted: bool = on or _hover
	var lift: float = LIFT_CHOSEN if on else (LIFT_HOVER if _hover else 0.0)
	var spec: Dictionary = _shadow_spec(lifted)
	for i in ids.size():
		var rc: Rect2 = _pos[i]
		var at: Vector2 = rc.get_center() - Vector2(0.0, lift)
		if not (TalentWheelUi.has(ids[i]) and TalentWheelUiItem.draw(self, ids[i], at, K, 0.0, spec)):
			draw_string(Palette.hand(), Vector2(rc.position.x, rc.end.y - lift), names[i].to_upper() if i < names.size() else ids[i],
				HORIZONTAL_ALIGNMENT_LEFT, rc.size.x, FALLBACK_PX, Palette.INK)
