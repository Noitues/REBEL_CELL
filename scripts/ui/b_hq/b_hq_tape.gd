class_name BHqTape
extends RefCounted
## The run HUD tape of the HQ screens (HQ integrity, credits, Heat): one standard readout, the same on every HQ screen
## (designer 2026-11-17: the HUD always shows the same things; the Disk Map keeps it although the platter shows integrity).

## The tape's rect in the 1280 x 720 frame.
const TAPE := Rect2(12, 10, 390, 48)
## The integrity bar's cells at most, and its size.
const BAR_CELLS := 20
const BAR_SIZE := Vector2(120, 34)
const BAR_CELL_GAP := 2.0
const BAR_CELL_Y := 9.0
const BAR_CELL_H := 16.0
const PAD := Vector2(10, 6)
const GAP := 10


## The tape panel for campaign state `c` (named "HudTape"; the caller sets its position).
static func make(c: BCampaignState) -> Panel:
	var tape := Panel.new()
	tape.name = "HudTape"
	tape.custom_minimum_size = TAPE.size
	tape.size = TAPE.size
	tape.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.position = PAD
	h.size = TAPE.size - PAD * 2.0
	h.add_theme_constant_override("separation", GAP)
	tape.add_child(h)
	h.add_child(BHqLook.text(TranslationServer.translate("HQ"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	var bar := Control.new()
	bar.custom_minimum_size = BAR_SIZE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp: int = c.hq_hp
	var hmax: int = maxi(1, c.hq_max)
	bar.draw.connect(func() -> void:
		var n: int = mini(hmax, BAR_CELLS)
		var w: float = (bar.size.x - (n - 1) * BAR_CELL_GAP) / n
		for i in n:
			var lit: bool = float(i + 1) <= float(hp) * n / hmax + 0.001
			bar.draw_rect(Rect2(i * (w + BAR_CELL_GAP), BAR_CELL_Y, w, BAR_CELL_H), Palette.GAIN if lit else Palette.DESK_METAL))
	h.add_child(bar)
	h.add_child(BHqLook.text("%d/%d" % [c.hq_hp, c.hq_max], Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI))
	h.add_child(BHqLook.text(TranslationServer.translate("CR"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	var cr := BHqLook.text(str(c.credits), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.CELL_ACID)
	cr.name = "Credits"
	h.add_child(cr)
	h.add_child(BHqLook.text(TranslationServer.translate("HEAT"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	h.add_child(BHqLook.text(str(c.heat), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.HEAT_FLAGGED))
	return tape
