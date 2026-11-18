class_name BShopLook
extends RefCounted
## SC4b (plate `round33_shop/shop_v3_layout`): the look of the MAINFRAME street shop in one place. Critic shop finish (art,
## 2026-11-17, `critic/final/mainframe_reuse.md`): SC4b's plain painted shapes are replaced by the approved Campaign A
## MAINFRAME kit (ART-9 4A, round 34 `shop_v5`, sign v4) on SC4b's layout: the F1b facade with the sign v4 and its light
## (MainframeFacade), the baked pegboard and label-maker tapes (ShopPegboard), the concept's kraft tags, plates, clerk
## face, recycle bin and LEAVE chevron (MainframeArt), the firmware die for implants, the holographic LEAVE sticker.
## Colors come from Palette; sizes at text 1.0 in the 1280 x 720 frame. View only.

## The facade behind the shop: moved left so the sign's plate stands in SC4b's sign column (the board starts right of it),
## and the sign's top kept this far under the run HUD tape.
const FACADE_SHIFT := Vector2(-50, 0)
const FACADE_SIGN_GAP := 6.0
## A refused move's tile is dimmed to this alpha (the reason is its hover text).
const DISABLED_ALPHA := 0.5
## The kraft price tag: its height, the lettering's pad after the text, its tilt (degrees), the string's ink alpha.
const TAG_H := BuyButton.BUY_HEIGHT
const TAG_PAD := 8.0
const TAG_TILT := -3.0
const TAG_STRING_ALPHA := 0.85
## The pegboard's shadow offset (px).
const BOARD_SHADOW := Vector2(6, 8)
## The plate button: the baked plate (490 x 138) is scaled to the button's height, then sliced: its yellow cap on the left
## (texture px before scaling) and its rounded right end keep their shape; the lettering starts past the cap.
const PLATE_SLICE_L := 84.0
const PLATE_SLICE_R := 26.0
const PLATE_TEXT_GAP := 6.0
const PLATE_TEXT_R := 8.0
## The implant die: the baked firmware die it is drawn from, the share of its face (centred) its own print covers, the
## body ink sampled from the die's face edge (texture px), and the lettering's share of the die.
const DIE_PART := "chip_power_cell"
const DIE_FACE_SHARE := Vector2(0.5, 0.44)
const DIE_FACE_AT := Vector2(0.5, 0.56)
const DIE_BODY_SAMPLE := Rect2(14, 64, 6, 6)
const DIE_LETTER_SHARE := 0.38
## The foam strip a die is pushed into (its share of the die's height, at the pins).
const FOAM_SHARE := 0.32
const FOAM_AT := 0.22
## The recycle bin icon on a REMOVE plate (px).
const BIN_PX := 22.0
## The clerk's face (px) and the pencil note's tilt.
const FACE_PX := 96.0
const NOTE_TILT := -0.06

static var _plates: Dictionary = {}


## The facade for a visit `key` (its state and takeover sequence by the key's hash), covering `frame` px.
static func facade(key: String, frame: Vector2, top: float) -> MainframeFacade:
	var f := MainframeFacade.new(MainframeFacade.state_for(key))
	f.name = "Facade"
	f.position = FACADE_SHIFT
	f.size = frame - FACADE_SHIFT
	f.top_clear = top + FACADE_SIGN_GAP
	f.sign.sequence_index = absi(key.hash()) % MainframeSign.SEQUENCE_ORDER.size()
	return f


## A kraft price tag with `word` (a price, "FREE") as the concept's tag (MainframeArt "tag", its middle stretched to the
## word; `off`: the red print "tag_short" for a price out of reach), tilted a little. Returns the tag (its size set).
static func kraft_tag(word: String, off: bool = false) -> Control:
	var px: int = UiTheme.font_px(UiTheme.LABEL)
	var font: Font = Palette.display()
	var left: float = TAG_H * BuyButton.TAG_LEFT_K
	var ts: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := Control.new()
	p.name = "PriceTag"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(left + ts.x + TAG_PAD, TAG_H)
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(TAG_TILT)
	p.draw.connect(func() -> void:
		var rr := Rect2(Vector2.ZERO, p.size)
		p.draw_line(Vector2(left * 0.25, rr.size.y * 0.5), Vector2(-left * 0.3, -rr.size.y * 0.6), Color(Palette.PAPER, TAG_STRING_ALPHA), 1.2, true)
		MainframeArt.draw_h3(p, "tag_short" if off else "tag", rr, BuyButton.TAG_LEFT_PX, BuyButton.TAG_RIGHT_PX)
		HighContrast.draw_text(p, font, Vector2(left, (rr.size.y + font.get_ascent(px) - font.get_descent(px)) * 0.5), word,
			HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - left, px, Palette.KRAFT_RED if off else Palette.KRAFT_INK))
	return p


## The pegboard panel `r`: the concept's baked board (its frame kept, its hole grid cut to the size) with a shadow, and
## its label-maker tape (`head`) top-left.
static func pegboard(r: Rect2, head: String) -> Control:
	var p := Control.new()
	p.name = "Pegboard"
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func() -> void:
		p.draw_rect(Rect2(BOARD_SHADOW, r.size), Palette.SHADOW)
		MainframeArt.draw_9(p, "pegboard", Rect2(Vector2.ZERO, r.size), ShopPegboard.ART_EDGE))
	p.add_child(header_tag(head, Vector2(UiTheme.SP_M, UiTheme.SP_S)))
	return p


## A label-maker tape (CARDS, IMPLANTS, DECK) at `at`: the concept's own tape in English, lettered live otherwise.
static func header_tag(word: String, at: Vector2) -> Control:
	var t: Control = ShopPegboard.tape(word)
	t.name = "Head"
	t.position = at
	t.size = t.get_combined_minimum_size()
	return t


## The IMPLANTS bay `r` (relative to its parent): its tape; the dies stand in their own strips of foam.
static func bay(r: Rect2, head: String) -> Control:
	var p := Control.new()
	p.name = "Bay"
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(header_tag(head, Vector2(UiTheme.SP_S, 0)))
	return p


## Draws an implant die in `r`: the concept's firmware die (pins, LED) with its own print covered by the die's body and
## the implant's `letter` lettered on it in lime, pushed into a strip of pink foam at its pins; `lit` lights the LED.
static func draw_die(ci: CanvasItem, r: Rect2, letter: String, lit: bool, shade: Color) -> void:
	var foam_h: float = r.size.y * FOAM_SHARE
	MainframeArt.draw_h3(ci, "foam", Rect2(Vector2(r.position.x - r.size.x * 0.15, r.position.y + r.size.y * FOAM_AT - foam_h * 0.5),
		Vector2(r.size.x * 1.3, foam_h)), 6.0, 6.0, shade)
	var t: Texture2D = MainframeArt.tex(DIE_PART + ("_lit" if lit else ""))
	if t == null:
		return
	ci.draw_texture_rect(t, r, false, shade)
	var face := Rect2(r.position + r.size * DIE_FACE_AT - r.size * DIE_FACE_SHARE * 0.5, r.size * DIE_FACE_SHARE)
	ci.draw_texture_rect_region(t, face, DIE_BODY_SAMPLE, shade)
	var font: Font = Palette.display()
	var px: int = maxi(UiTheme.font_px(UiTheme.CAPTION), roundi(r.size.y * DIE_LETTER_SHARE))
	var w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(font, face.get_center() + Vector2(-w * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5), letter,
		HORIZONTAL_ALIGNMENT_LEFT, -1, px, BRewardLook.LIME * shade)


## The clerk's face: the concept's pixel grin on its screen (MainframeArt "clerk_face").
static func smiley() -> Control:
	var p := Control.new()
	p.name = "ClerkFace"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2.ONE * FACE_PX
	p.custom_minimum_size = p.size
	p.draw.connect(func() -> void:
		var t: Texture2D = MainframeArt.tex("clerk_face")
		if t != null:
			var k: float = minf(p.size.x / t.get_size().x, p.size.y / t.get_size().y)
			p.draw_texture_rect(t, Rect2((p.size - t.get_size() * k) * 0.5, t.get_size() * k), false))
	return p


## The clerk's grease-pencil note (the concept's "ask about the back room").
static func clerk_note() -> PencilNote:
	var n := PencilNote.new(TranslationServer.translate("ask about the\nback room"), Palette.PENCIL_PLAN, NOTE_TILT)
	n.name = "ClerkNote"
	return n


## The plate look on a button `h` px tall (the concept's baked plate, its yellow cap left; the hover plate lit); `ink` the
## lettering.
static func plate_button(b: Button, px: int, ink: Color, font: Font = null, h: float = 34.0) -> void:
	b.add_theme_font_override("font", font if font != null else Palette.display())
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink.lightened(0.2))
	b.add_theme_color_override("font_pressed_color", ink.lightened(0.2))
	b.add_theme_color_override("font_disabled_color", Color(ink, DISABLED_ALPHA))
	var normal: StyleBoxTexture = _plate("plate", Palette.NO_TINT, h)
	var hover: StyleBoxTexture = _plate("plate_hover", Palette.NO_TINT, h)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	b.add_theme_stylebox_override("disabled", _plate("plate", Color(Palette.NO_TINT, DISABLED_ALPHA), h))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## A bare tile on the board (no plate: what it holds is the look), lit by nothing but its own art.
static func bare_button(b: Button, px: int, ink: Color, font: Font = null) -> void:
	plate_button(b, px, ink, font)
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(key, StyleBoxEmpty.new())


## Part `part` scaled to `h` px tall (cached), sliced as a plate.
static func _plate(part: String, tint: Color, h: float) -> StyleBoxTexture:
	var key: String = "%s@%d" % [part, roundi(h)]
	if not _plates.has(key):
		var src: Texture2D = MainframeArt.tex(part)
		var img: Image = src.get_image() if src != null else null
		if img != null:
			img.decompress()
			var k: float = h / float(img.get_height())
			img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(h)), Image.INTERPOLATE_LANCZOS)
			_plates[key] = [ImageTexture.create_from_image(img), k]
		else:
			_plates[key] = [null, 1.0]
	var t: Array = _plates[key]
	var kk: float = float(t[1])
	var sb := StyleBoxTexture.new()
	sb.texture = t[0]
	sb.texture_margin_left = PLATE_SLICE_L * kk
	sb.texture_margin_right = PLATE_SLICE_R * kk
	sb.content_margin_left = PLATE_SLICE_L * kk + PLATE_TEXT_GAP
	sb.content_margin_right = PLATE_TEXT_R
	sb.modulate_color = tint
	return sb


## REMOVE as the recycle bin: the plate shows the shut bin, its lid lifting (the open bin) while hovered.
static func bin_button(b: Button) -> void:
	b.icon = MainframeArt.tex("bin_shut")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", roundi(BIN_PX))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.icon = MainframeArt.tex("bin_open"))
	b.mouse_exited.connect(func() -> void: b.icon = MainframeArt.tex("bin_shut"))


## The holographic LEAVE / THE MAINFRAME sticker (the concept's LEAVE).
static func leave_sticker() -> HoloSticker:
	return HoloSticker.new(TranslationServer.translate("LEAVE"), TranslationServer.translate("THE MAINFRAME"), 1.0)


## LEAVE's pink chevron (the concept's leave_sticker arrow); pressed it leaves too. No focus of its own.
static func leave_arrow() -> Button:
	var b := Button.new()
	b.name = "LeaveIcon"
	b.flat = true
	b.icon = MainframeArt.tex("leave_arrow")
	b.expand_icon = true
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	b.custom_minimum_size = b.icon.get_size() * MainframeArt.SCALE if b.icon != null else Vector2.ONE * BIN_PX
	b.size = b.custom_minimum_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b
