class_name BShopLook
extends RefCounted
## SC4b (plate `round33_shop/shop_v3_layout`): the look tokens and plain-shape painters of the MAINFRAME street shop in one
## place art can replace (materials, textures and the vinyl / glass finish are art's next pass). Colors come from Palette
## (chrome through BHqLook / BRewardLook); sizes at text 1.0 in the 1280 x 720 frame (the plate at 1920 x 1080 scaled 2/3).
## View only.

## The scrim over the street behind the shop (alpha of the outer net color).
const SCRIM_ALPHA := 0.82
## The pegboard: its tint over the dark board, the hole dots (radius, spacing).
const PEG_TINT := Color(Palette.CELL_PINK, 0.2)
const PEG_DOT := Color(Palette.INK, 0.7)
const PEG_DOT_R := 2.5
const PEG_STEP := 20.0
## A dashed bay (IMPLANTS): the dash and gap length.
const DASH := 10.0
const DASH_GAP := 7.0
## The kraft price tag: fill, edge, ink, the string hole.
const TAG_FILL := Palette.KRAFT
const TAG_EDGE := Palette.KRAFT_FIBRE
const TAG_INK := Palette.KRAFT_INK
const TAG_HOLE_R := 3.0
const TAG_TILT := -3.0
## The neon sign: the halo alpha behind the letters (the tube ink is the chrome cyan, BHqLook.cyan()).
const SIGN_HALO_ALPHA := 0.18
## A refused move's tile is dimmed to this alpha (the reason is its hover text).
const DISABLED_ALPHA := 0.5
## The clerk's pixel smiley: cell size and the cells of the two eyes and the mouth (grid columns, rows).
const SMILE_CELL := 10.0
const SMILE_EYES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1),
	Vector2i(5, 0), Vector2i(6, 0), Vector2i(5, 1), Vector2i(6, 1)]
const SMILE_MOUTH: Array[Vector2i] = [Vector2i(-1, 3), Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
	Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 4), Vector2i(7, 3)]


## A kraft price tag with `word` (a price, "FREE") in the mono face, tilted a little. Returns the tag (its size set).
static func kraft_tag(word: String) -> Control:
	var px: int = UiTheme.font_px(UiTheme.LABEL)
	var font: Font = Palette.mono()
	var ts: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := Panel.new()
	p.name = "PriceTag"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(ts.x + UiTheme.SP_L + UiTheme.SP_S, ts.y + UiTheme.SP_XS * 2.0)
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(TAG_TILT)
	p.add_theme_stylebox_override("panel", BRewardLook.box(TAG_FILL, TAG_EDGE, 2.0, 3))
	var l := BRewardLook.text(word, font, px, TAG_INK)
	l.position = Vector2(UiTheme.SP_L, UiTheme.SP_XS)
	p.add_child(l)
	var hole := Control.new()
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.size = p.size
	hole.draw.connect(func() -> void: hole.draw_circle(Vector2(UiTheme.SP_S + 2.0, p.size.y * 0.5), TAG_HOLE_R, Palette.INK))
	p.add_child(hole)
	return p


## The pegboard panel `r`: a dark board with the pink tint and the grid of hole dots, the mono header tag top-left.
static func pegboard(r: Rect2, head: String) -> Control:
	var p := Control.new()
	p.name = "Pegboard"
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func() -> void:
		p.draw_rect(Rect2(Vector2.ZERO, r.size), BRewardLook.GLASS)
		p.draw_rect(Rect2(Vector2.ZERO, r.size), PEG_TINT)
		var y: float = PEG_STEP * 0.5
		while y < r.size.y:
			var x: float = PEG_STEP * 0.5
			while x < r.size.x:
				p.draw_circle(Vector2(x, y), PEG_DOT_R, PEG_DOT)
				x += PEG_STEP
			y += PEG_STEP
		p.draw_rect(Rect2(Vector2.ZERO, r.size), Palette.DESK_METAL, false, 3.0))
	p.add_child(header_tag(head, Vector2(UiTheme.SP_M, UiTheme.SP_S)))
	return p


## A dark vinyl header tag (CARDS, IMPLANTS, DECK) at `at`.
static func header_tag(word: String, at: Vector2) -> Control:
	var px: int = UiTheme.font_px(UiTheme.TITLE)
	var t := PanelContainer.new()
	t.name = "Head"
	t.position = at
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, 2.0, 3)
	sb.content_margin_left = UiTheme.SP_M
	sb.content_margin_right = UiTheme.SP_M
	sb.content_margin_top = UiTheme.SP_XS
	sb.content_margin_bottom = UiTheme.SP_XS
	t.add_theme_stylebox_override("panel", sb)
	t.add_child(BRewardLook.text(word, Palette.display(), px, Palette.TEXT_HI))
	return t


## A dashed bay outline `r` (relative to its parent) with a header tag.
static func bay(r: Rect2, head: String) -> Control:
	var p := Control.new()
	p.name = "Bay"
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func() -> void:
		var col := Color(Palette.TEXT_MID, 0.7)
		var w: float = r.size.x
		var h: float = r.size.y
		var x: float = 0.0
		while x < w:
			var e: float = minf(x + DASH, w)
			p.draw_line(Vector2(x, 0), Vector2(e, 0), col, 2.0)
			p.draw_line(Vector2(x, h), Vector2(e, h), col, 2.0)
			x += DASH + DASH_GAP
		var y: float = 0.0
		while y < h:
			var e2: float = minf(y + DASH, h)
			p.draw_line(Vector2(0, y), Vector2(0, e2), col, 2.0)
			p.draw_line(Vector2(w, y), Vector2(w, e2), col, 2.0)
			y += DASH + DASH_GAP)
	p.add_child(header_tag(head, Vector2(UiTheme.SP_S, -UiTheme.font_px(UiTheme.TITLE) * 0.8)))
	return p


## The vertical neon sign in `r`: the word's letters stacked in the display face with a dim halo.
static func neon_sign(word: String, r: Rect2) -> Control:
	var p := Control.new()
	p.name = "NeonSign"
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n: int = maxi(1, word.length())
	var px: int = clampi(int(r.size.y / float(n) * 0.9), UiTheme.font_px(UiTheme.BODY), UiTheme.font_px(UiTheme.DISPLAY))
	p.draw.connect(func() -> void:
		p.draw_rect(Rect2(Vector2.ZERO, r.size), Color(Palette.INK, 0.85))
		p.draw_rect(Rect2(Vector2.ZERO, r.size), Color(BHqLook.cyan(), SIGN_HALO_ALPHA), false, 6.0)
		p.draw_rect(Rect2(Vector2.ZERO, r.size), BHqLook.cyan(), false, 2.0)
		var font: Font = Palette.display()
		var step: float = r.size.y / float(n)
		for i in n:
			var ch: String = word.substr(i, 1)
			var w: float = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			p.draw_string(font, Vector2((r.size.x - w) * 0.5, step * i + (step + px * 0.7) * 0.5), ch,
				HORIZONTAL_ALIGNMENT_LEFT, -1, px, BHqLook.cyan()))
	return p


## The clerk's pixel smiley (a small Control of its own size).
static func smiley() -> Control:
	var p := Control.new()
	p.name = "ClerkFace"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(9, 6) * SMILE_CELL
	p.custom_minimum_size = p.size
	p.draw.connect(func() -> void:
		var col: Color = BHqLook.cyan()
		for c in SMILE_EYES:
			p.draw_rect(Rect2((Vector2(c) + Vector2(1, 0)) * SMILE_CELL, Vector2.ONE * SMILE_CELL), col)
		for c in SMILE_MOUTH:
			p.draw_rect(Rect2((Vector2(c) + Vector2(1, 0)) * SMILE_CELL, Vector2.ONE * SMILE_CELL), col))
	return p


## Applies the vinyl plate look to a button: dark body, die-cut edge, lime on hover; `ink` is the font color.
static func plate_button(b: Button, px: int, ink: Color, font: Font = null) -> void:
	b.add_theme_font_override("font", font if font != null else Palette.display())
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink.lightened(0.2))
	b.add_theme_color_override("font_disabled_color", Color(ink, DISABLED_ALPHA))
	b.add_theme_stylebox_override("normal", BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, 2.0, 6))
	b.add_theme_stylebox_override("hover", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, 3.0, 6))
	b.add_theme_stylebox_override("pressed", BRewardLook.box(BRewardLook.BODY, BRewardLook.LIME, 3.0, 6))
	b.add_theme_stylebox_override("disabled", BRewardLook.box(BRewardLook.BODY, Color(BRewardLook.DIE_CUT, 0.3), 2.0, 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
