class_name BRewardLook
extends RefCounted
## SC3 (B-107 plates `netrun_reward_a` .. `_d_final`, `loss_printout`, NOTES "Plates added 2026-11-17"): the look tokens and
## painters of the netrun room reward pages and the loss printout, in one place art can replace. Colors come from Palette
## (chrome through PaletteSkins / BHqLook); sizes at text 1.0 in the 1280 x 720 frame (the plates at 1920 x 1080 scaled by
## 2/3). View only.

## The street behind the page: dimmed (the plates: about 44 % of the street shows).
const BACKDROP_DIM := 0.34
## Behind a won fight's book stands the open store, lit: this little darker, this little out of focus (px).
const STORE_DIM := 0.6
const STORE_BLUR := 1.5
## Over the street behind an event's page: hardly any, the event's lit window is the picture.
const EVENT_DIM := 0.12
const EVENT_BLUR := 0.0
## Lime terminal glass (T4 W5): the pick panels.
const GLASS := Color(Palette.NET_BG_INNER, 0.9)
const LIME := Palette.CELL_ACID
const AMBER := Palette.CRT_AMBER
const PINK := Palette.CELL_PINK
const POWER_GOLD := Palette.RESIST_GOLD
## Card tile: the die-cut white edge, the vinyl body, the corner.
const DIE_CUT := Palette.STICKER_DIE_CUT
const BODY := Palette.DESK_DARK
const EDGE_PX := 4.0
const CORNER_PX := 10
const SHADOW := Color(Palette.SHADOW, 0.55)
const SHADOW_OFFSET := Vector2(4, 6)
## Hover / selected: the card lifts and gets the lime keyline (plates: about 22 px at 1080p).
const LIFT_PX := 14.0
const RING_PX := 4.0
## The loss printout's paper and inks.
const PAPER := Palette.PAPER
const TYPE_INK := Palette.PAPER_TYPE_INK
const STAMP_GREEN := Palette.GAIN_INK
## Tractor-feed holes of the printout (radius, spacing, inset; px).
const HOLE_R := 5.0
const HOLE_STEP := 26.0
const HOLE_INSET := 13.0
## The rarity pips of a card / the chip word of an implant.
const RARITY_PIPS: Dictionary = {"common": 1, "uncommon": 2, "rare": 3}
## The implant chip's pins (count per side, length; px).
const CHIP_PINS := 7
const CHIP_PIN_PX := 6.0


## A flat box style (panels, plates, tiles).
static func box(fill: Color, edge: Color, border: float, corner: int = CORNER_PX) -> StyleBoxFlat:
	return BHqLook.box(fill, edge, border, corner)


## A label in the given face, size and color.
static func text(t: String, font: Font, px: int, color: Color, wrap: bool = false) -> Label:
	return BHqLook.text(t, font, px, color, wrap)


## The vinyl color of a card of kind `kind` (the fight's own program colors, DefaceLook).
static func kind_color(kind: String) -> Color:
	return DefaceLook.shared().kind_color(kind)


## The rarity's color (common / uncommon / rare; Palette.RARITY_COLORS).
static func rarity_color(rarity: String) -> Color:
	var i: int = clampi(int(RARITY_PIPS.get(rarity, 1)) - 1, 0, Palette.RARITY_COLORS.size() - 1)
	return Palette.RARITY_COLORS[i]


## The lime glow round a hovered / selected tile `r` (two soft rounded rings).
static func draw_glow(ci: CanvasItem, r: Rect2) -> void:
	for i in 2:
		var g: float = RING_PX + 4.0 * (2 - i)
		ci.draw_style_box(box(Color(LIME, 0.0), Color(LIME, 0.18 + 0.14 * i), g, CORNER_PX + int(g)), r.grow(g))


## A one-line boxed tag (the crumb, the DISPATCH line, the "unbanked" tag) sized to its text.
static func tag_box(t: String, font: Font, px: int, ink: Color, fill: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := box(fill, ink, 2.0, 4)
	sb.content_margin_left = UiTheme.SP_M
	sb.content_margin_right = UiTheme.SP_M
	sb.content_margin_top = UiTheme.SP_XS + 2
	sb.content_margin_bottom = UiTheme.SP_XS + 2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(text(t, font, px, ink))
	return p


## A big result sticker (ROUTER CLEARED, RACK TAKEN, TERMINAL): the die-cut white edge round a dark vinyl plate with the
## word in the display face, tilted. Returns the sticker (its size set).
static func result_sticker(word: String, ink: Color, px: int, tilt_deg: float) -> Control:
	var font: Font = Palette.display()
	var ts: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var pad := Vector2(UiTheme.SP_L, UiTheme.SP_S)
	var p := Panel.new()
	p.name = "ResultSticker"
	p.size = ts + pad * 2.0
	p.add_theme_stylebox_override("panel", box(BODY, DIE_CUT, EDGE_PX + 1.0, CORNER_PX))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(tilt_deg)
	var l := text(word, font, px, ink)
	l.add_theme_color_override("font_outline_color", Palette.INK)
	l.add_theme_constant_override("outline_size", 4)
	l.position = pad - Vector2(0, px * 0.08)
	p.add_child(l)
	return p


## A small paper sticker (HEAT +1) with a caption under it.
static func paper_sticker(word: String, paper: Color, ink: Color, caption: String, tilt_deg: float) -> Control:
	var holder := Control.new()
	holder.name = "PaperSticker"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = Palette.display()
	var px: int = UiTheme.font_px(UiTheme.HEADING)
	var ts: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := Panel.new()
	p.size = ts + Vector2(UiTheme.SP_M * 2.0, UiTheme.SP_XS * 2.0)
	p.add_theme_stylebox_override("panel", box(paper, DIE_CUT, EDGE_PX, CORNER_PX))
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(tilt_deg)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text(word, font, px, ink)
	l.position = Vector2(UiTheme.SP_M, UiTheme.SP_XS - px * 0.06)
	p.add_child(l)
	holder.add_child(p)
	holder.size = p.size
	if caption != "":
		var c := text(caption, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		c.position = Vector2(UiTheme.SP_S, p.size.y + 2.0)
		holder.add_child(c)
		holder.size.y += UiTheme.font_px(UiTheme.CAPTION) + 4.0
	return holder


## A lime glass panel with its mono header (left) and an optional note (right). Returns the panel.
static func glass_panel(r: Rect2, head: String, note: String = "", edge: Color = LIME) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(GLASS, edge, 2.0, 2))
	var h := text(head, Palette.mono(), UiTheme.font_px(UiTheme.BODY), edge)
	h.name = "Head"
	h.position = Vector2(UiTheme.SP_M, UiTheme.SP_S)
	p.add_child(h)
	var rule := ColorRect.new()
	rule.color = Color(edge, 0.6)
	rule.position = Vector2(UiTheme.SP_S, UiTheme.SP_S + UiTheme.font_px(UiTheme.BODY) + 8.0)
	rule.size = Vector2(r.size.x - UiTheme.SP_M, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rule)
	if note != "":
		var n := text(note, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		n.name = "Note"
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.position = Vector2(r.size.x * 0.4, UiTheme.SP_S + 4.0)
		n.size = Vector2(r.size.x * 0.6 - UiTheme.SP_M, UiTheme.font_px(UiTheme.CAPTION) + 4.0)
		p.add_child(n)
	return p


## Draws an implant chip (the die-cut chip tile's square with its pins and the build's letter) in `r` on `ci`.
static func draw_chip(ci: CanvasItem, r: Rect2, fill: Color, letter: String) -> void:
	var inner: Rect2 = r.grow(-CHIP_PIN_PX)
	var step: float = inner.size.x / float(CHIP_PINS + 1)
	for i in CHIP_PINS:
		var x: float = inner.position.x + step * (i + 1)
		ci.draw_line(Vector2(x, r.position.y), Vector2(x, inner.position.y), DIE_CUT, 2.0)
		ci.draw_line(Vector2(x, inner.end.y), Vector2(x, r.end.y), DIE_CUT, 2.0)
		var y: float = inner.position.y + step * (i + 1)
		ci.draw_line(Vector2(r.position.x, y), Vector2(inner.position.x, y), DIE_CUT, 2.0)
		ci.draw_line(Vector2(inner.end.x, y), Vector2(r.end.x, y), DIE_CUT, 2.0)
	ci.draw_rect(inner, BODY)
	ci.draw_rect(inner, DIE_CUT, false, 2.0)
	var core: Rect2 = inner.grow(-inner.size.x * 0.18)
	ci.draw_rect(core, fill)
	var font: Font = Palette.display()
	var px: int = UiTheme.font_px(UiTheme.TITLE)
	var w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(font, core.get_center() + Vector2(-w * 0.5, px * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK)


## A run health bar of `n` blocks: `hp` of `max_hp` lit, `gain` more blocks lit pale (a heal's preview).
static func draw_health(ci: CanvasItem, r: Rect2, hp: int, gain: int, max_hp: int, blocks: int) -> void:
	var n: int = maxi(1, blocks)
	var gap := 3.0
	var w: float = (r.size.x - gap * (n - 1)) / n
	var mx: float = float(maxi(1, max_hp))
	for i in n:
		var at: float = float(i + 1) * mx / n
		var col: Color = Palette.DESK_METAL
		if at <= hp + 0.001:
			col = PINK
		elif at <= hp + gain + 0.001:
			col = PINK.lightened(0.45)
		ci.draw_rect(Rect2(r.position.x + i * (w + gap), r.position.y, w, r.size.y), col)


## Draws the tractor-feed holes down both edges of a printout of `size` on `ci`.
static func draw_feed_holes(ci: CanvasItem, size: Vector2, hole: Color) -> void:
	var y: float = HOLE_STEP * 0.5
	while y < size.y:
		ci.draw_circle(Vector2(HOLE_INSET, y), HOLE_R, hole)
		ci.draw_circle(Vector2(size.x - HOLE_INSET, y), HOLE_R, hole)
		y += HOLE_STEP


## An ink stamp (TRACE BURNED, SAFETY NET USED, BANKED): a double-ruled box with the word, tilted.
static func stamp(word: String, ink: Color, px: int, tilt_deg: float) -> Control:
	var font: Font = Palette.display()
	var ts := Vector2(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, font.get_ascent(px))
	var p := Control.new()
	p.name = "Stamp"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = ts + Vector2(UiTheme.SP_M * 2.0, UiTheme.SP_S * 2.0)
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(tilt_deg)
	p.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, p.size)
		p.draw_rect(r, Color(ink, 0.9), false, 3.0)
		p.draw_rect(r.grow(-5.0), Color(ink, 0.7), false, 1.5)
		p.draw_string(font, Vector2(UiTheme.SP_M, UiTheme.SP_S + ts.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink, 0.92)))
	return p
