class_name TalentOfferTile
extends Control
## KVG5: one offer entry of the level-up talent pick as the kit's NF32 tray stickers (TalentWheelUiItem), flowing in rows. No outline or
## rim (designer 2026-12-11): hover / chosen = the stickers lift and the drop shadow grows. A talent the kit does not draw falls back to
## its name as pen text. View side only: the panel owns the choice.
signal chosen
## The pointer is on the sticker of this talent; "": on none.
signal pointed(id: String)

const PAD := 8.0
const GAP := 4.0
const K := 0.36  ## local px per kit png px (2x game px at 0.5; smaller so a whole offer sits in the list)
const IDLE_SHADOW_SCALE := 0.45  ## idle shadow = the kit's drag shadow at this share of its offset and blur
const FALLBACK_PX := 15
const STICKER_MARGIN_PX := 12.0

var ids: PackedStringArray = PackedStringArray()
var k := K
var names: PackedStringArray = PackedStringArray()
var on: bool = false:
	set(v):
		on = v
		_fx_sync()
		queue_redraw()
var _hover: bool = false:
	set(v):
		_hover = v
		_fx_sync()
var _fx: Array[StickerFx] = []  ## STFX3: one overlay per sticker (hover peels it, the chosen entry lifts)
var _pos: Array[Rect2] = []  ## per sticker: its box in local px


## The size at which the stickers of `p_ids` stand in one row of `width`: at most `most`, at least K.
static func fitting(p_ids: PackedStringArray, width: float, most: float) -> float:
	var wide := 0.0
	for id in p_ids:
		wide += TalentWheelUiItem.item_size(id).x
	if wide <= 0.0:
		return most
	return clampf((width - 1.0 - PAD * 2.0 - GAP * (p_ids.size() - 1)) / wide, minf(K, most), most)


## Call Down: the talent ids of the entry and their content names; sizes the tile to `width`. The stickers flow left to right and wrap; with `most` over
## K they are as large as all of them still stand in one row.
func setup(p_ids: PackedStringArray, p_names: PackedStringArray, width: float, most := K) -> TalentOfferTile:
	ids = p_ids
	names = p_names
	k = fitting(ids, width, most)
	_pos.clear()
	var x: float = PAD
	var y: float = PAD
	var row_h: float = 0.0
	for i in ids.size():
		var sz: Vector2 = TalentWheelUiItem.item_size(ids[i]) * k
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
		_point("")
		queue_redraw())
	return self


## STFX3: the stickers wear the kit fx: made when the tile is first hovered or chosen.
func _fx_sync() -> void:
	if (_hover or on) and _fx.is_empty():
		for i in ids.size():
			if not TalentWheelUi.has(ids[i]):
				_fx.append(null)
				continue
			var fx: StickerFx = StickerFx.attach(self)
			fx.hides_host = false
			fx.visibility_changed.connect(queue_redraw)
			var id: String = ids[i]
			var at: Vector2 = _pos[i].get_center()
			var spec: Dictionary = _shadow_spec(false)
			fx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void: TalentWheelUiItem.draw(ci, id, origin + at, k, 0.0, spec), _pos[i], STICKER_MARGIN_PX)
			_fx.append(fx)
	for fx in _fx:
		if fx == null:
			continue
		fx.set_lifted(on)
		if _hover:
			fx.hover_enter(get_local_mouse_position())
		else:
			fx.hover_exit()


var _at := ""


func _point(id: String) -> void:
	if id != _at:
		_at = id
		pointed.emit(id)


## The room its stickers take, in its own px.
func laid() -> Rect2:
	var out := _pos[0]
	for r in _pos:
		out = out.merge(r)
	return out


func _gui_input(ev: InputEvent) -> void:
	var mm := ev as InputEventMouseMotion
	if mm != null:
		for i in _pos.size():
			if _pos[i].has_point(mm.position):
				_point(ids[i])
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
	var lift: float = 0.0   # STFX3: the lift is the kit's (StickerFx)
	var spec: Dictionary = _shadow_spec(false)
	for i in ids.size():
		if i < _fx.size() and _fx[i] != null and _fx[i].visible:
			continue
		var rc: Rect2 = _pos[i]
		var at: Vector2 = rc.get_center() - Vector2(0.0, lift)
		if not (TalentWheelUi.has(ids[i]) and TalentWheelUiItem.draw(self, ids[i], at, k, 0.0, spec)):
			draw_string(Palette.hand(), Vector2(rc.position.x, rc.end.y - lift), names[i].to_upper() if i < names.size() else ids[i],
				HORIZONTAL_ALIGNMENT_LEFT, rc.size.x, FALLBACK_PX, Palette.INK)
