class_name BIconRow
extends HBoxContainer
## VP1 (designer 3A, no walls of text): one row of a text-heavy panel as a pictogram and ONE short line, the full words on hover.
## The pictogram is the kit's (TalentPictograms, by tag) on a round tag-coloured sticker; changing numbers (uses left, a life, a count)
## read as pips after the line. A view: it draws what it is given and changes nothing.

const ICON_PX := 20.0
const PIP_PX := 7.0
const PIP_GAP := 3.0
const SEP := 6

var _icon: Control = null
var _line: Label = null
var _pips: Control = null


## Call Down: the row for pictogram `key` on a `field` sticker, `line` (short), `tip` (the full text on hover), `pips` = [filled, total]
## ([] for none), text in `ink` at `px`.
func setup(key: String, field: Color, line: String, tip: String, ink: Color, px: int, pips: Array = []) -> BIconRow:
	add_theme_constant_override("separation", SEP)
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = tip
	_icon = _IconDraw.new()
	_icon.set("key", key)
	_icon.set("field", field)
	_icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	(_icon as _IconDraw).wear(self)  # STFX4: the round tag sticker peels when the row is hovered
	_line = Label.new()
	_line.text = line
	_line.add_theme_font_override("font", Palette.mono())
	_line.add_theme_font_size_override("font_size", px)
	_line.add_theme_color_override("font_color", ink)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_line)
	if pips.size() == 2 and int(pips[1]) > 0:
		_pips = _PipDraw.new()
		_pips.set("filled", int(pips[0]))
		_pips.set("total", int(pips[1]))
		_pips.set("ink", ink)
		_pips.custom_minimum_size = Vector2(float(int(pips[1])) * (PIP_PX + PIP_GAP), ICON_PX)
		_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pips)
	return self


## The row of wheel2 sticker `id`: its tag's pictogram and colour, its NAME as the one line, its full words (`raid` picks the raid line, else
## the netrun line) on hover. `k` = the raid content that knows the talent's tag (null: the neutral pictogram).
static func of_talent(id: String, k: RaidContent, raid: bool, ink: Color, px: int) -> BIconRow:
	var tag: String = TalentWheel.tag_of(id, k) if k != null else ""
	var full: String = TalentW2Text.old_raid(id) if raid else TalentW2Text.netrun(id)
	var nm: String = TalentW2Text.name_of(id)
	return BIconRow.new().setup(TalentPictograms.key_of(tag), TalentStickerKit.tag_fill(tag), nm, nm + "\n" + full, ink, px)


## The short line shown.
func line_text() -> String:
	return _line.text if _line != null else ""


class _IconDraw extends Control:
	var key: String = TalentPictograms.NEUTRAL
	var field: Color = Palette.INK

	var fx: StickerFx = null

	## STFX4: the row takes the mouse (the icon ignores it); hovering the row peels the sticker.
	func wear(row: Control) -> void:
		fx = StickerFx.wear(self, _paint, row)

	func _draw() -> void:
		_paint(self, Vector2.ZERO)

	## The round die-cut tag sticker (a paper rim, no ink outline) at rest onto `ci`, this control's (0, 0) at `origin`.
	func _paint(ci: CanvasItem, origin: Vector2) -> void:
		var r := Rect2(origin, size)
		ci.draw_circle(r.get_center() + Vector2(1.0, 1.5), size.x * 0.5, Palette.SHADOW)
		ci.draw_circle(r.get_center(), size.x * 0.5, Palette.PAPER)
		ci.draw_circle(r.get_center(), size.x * 0.5 - 1.5, field)
		TalentStickerKit.icon(ci, key, r.grow(-size.x * 0.2), field)


class _PipDraw extends Control:
	var filled: int = 0
	var total: int = 0
	var ink: Color = Palette.TEXT_HI

	func _draw() -> void:
		var y: float = size.y * 0.5
		for i in total:
			var c := Vector2(BIconRow.PIP_PX * 0.5 + float(i) * (BIconRow.PIP_PX + BIconRow.PIP_GAP), y)
			if i < filled:
				draw_circle(c, BIconRow.PIP_PX * 0.5, ink)
			else:
				draw_arc(c, BIconRow.PIP_PX * 0.5 - 0.5, 0.0, TAU, 12, ink, 1.0, true)
