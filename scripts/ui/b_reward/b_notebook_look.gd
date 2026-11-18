class_name BNotebookLook
extends RefCounted
## SC5b (designer pick 2026-11-17, reward look A "One page at a time"; frames `reward_n/alt_A2*.png`): the look tokens and
## painters of the netrun reward notebook, in one place art can replace (page material, peel, stamps and marks are art's;
## these are plain shapes and theme styles). Sizes at text 1.0 in the 1280 x 720 frame (the frames at 1920 x 1080 scaled
## by 2/3). View only.

## The open notebook, full bleed under the HUD: the spread, the gutter, the content columns of the two pages.
const BOOK := Rect2(0, 67, 1040, 653)
const GUTTER := Rect2(420, 67, 14, 653)
const BINDING_H := 10.0
## The page contents sit this far up (px): the host's top bar takes the top of the view, the frames' HUD does not.
const SHIFT := -27.0
const LEFT_X := 46.0
const LEFT_W := 340.0
const RIGHT_X := 486.0
const RIGHT_W := 510.0
## The ruled lines (step px), the margin lines' x on each page.
const RULE_STEP := 24.0
const RULE_ALPHA := 0.16
const MARGIN_X_LEFT := 380.0
const MARGIN_X_RIGHT := 476.0
const MARGIN_ALPHA := 0.5
## The page heads: the title's top, the controls rule's y and the controls' top.
const HEAD_Y := 108.0
const CONTROLS_RULE_Y := 601.0
const CONTROLS_Y := 608.0
## The rating colors on paper (the pool colors darkened this much).
const RARITY_DARKEN := 0.35
## The marker highlight behind a number in rules text.
const HILITE := Palette.NOTE_YELLOW
## The fore-edge tab (a pale blue sticky at the right page's edge).
const TAB := Rect2(1000, 190, 252, 372)
const TAB_FILL_MIX := 0.78
## Faces (paths so art can swap one): marker for glanceable words, body for rules, the print hand for small labels.
const MARKER_PATH := Palette.FONT_HAND
const BODY_PATH := Palette.FONT_BODY
const BODY_MEDIUM_PATH := Palette.FONT_BODY_MEDIUM
## The small labels use Permanent Marker too (RC Wax is reserved for grease pencil, coordinator 2026-11-17); one field swaps it.
const PRINT_HAND_PATH := Palette.FONT_HAND


static func marker() -> Font:
	return Palette.font(MARKER_PATH)


static func body() -> Font:
	return Palette.font(BODY_PATH)


static func body_medium() -> Font:
	return Palette.font(BODY_MEDIUM_PATH)


## The small-label face.
static func print_hand() -> Font:
	return Palette.font(PRINT_HAND_PATH)


static func ink() -> Color:
	return Palette.INK


## A rarity word's color on paper.
static func rarity_ink(rarity: String) -> Color:
	return BRewardLook.rarity_color(rarity).darkened(RARITY_DARKEN)


## A label in `font` / `px` / `color` (never mouse-handling).
static func label(t: String, font: Font, px: int, color: Color, wrap: bool = false) -> Label:
	var l: Label = BRewardLook.text(t, font, px, color, wrap)
	if not wrap:
		# measured from the face: a marker label's own minimum size lags at large sizes, and the layout needs it at once
		l.custom_minimum_size = Vector2(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, font.get_height(px))
	return l


## A marker-hand word.
static func word(t: String, px: int, color: Color = Palette.INK) -> Label:
	return label(t, marker(), px, color)


## A print-hand small label.
static func small(t: String, px: int = UiTheme.CAPTION, color: Color = Palette.PAPER_INK_SOFT) -> Label:
	# art r4 (readability): never under the look's floor, the soft grey ink darker, and a touch of marker weight in its
	# own ink (coloured labels, e.g. rarity inks, keep their ink)
	var nb: NotebookLook = NotebookLook.shared()
	var ink: Color = nb.label_ink if color == Palette.PAPER_INK_SOFT else color
	var l: Label = label(t, print_hand(), maxi(px, nb.label_min_px), ink)
	if nb.label_weight_px > 0:
		l.add_theme_constant_override(&"outline_size", nb.label_weight_px)
		l.add_theme_color_override(&"font_outline_color", ink)
	return l


## `t` as BBCode with each number (and its sign / percent) on a marker highlight in the Medium weight.
static func hilite_bbcode(t: String) -> String:
	var esc: String = t.replace("[", "[lb]")
	var re := RegEx.new()
	re.compile("\\+?\\d+%?")
	var out: String = ""
	var at: int = 0
	for m in re.search_all(esc):
		out += esc.substr(at, m.get_start() - at)
		out += "[bgcolor=#%s][color=#%s]%s[/color][/bgcolor]" % [HILITE.to_html(false), Palette.INK.to_html(false), m.get_string()]
		at = m.get_end()
	return out + esc.substr(at)


## The rules text: body sans, ink, numbers highlighted; wraps to `w`, no scrolling.
static func rules(t: String, w: float, px: int = UiTheme.BODY) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", body())
	r.add_theme_font_override("bold_font", body_medium())
	r.add_theme_font_size_override("normal_font_size", px)
	r.add_theme_font_size_override("bold_font_size", px)
	r.add_theme_color_override("default_color", Palette.INK)
	r.add_theme_constant_override("line_separation", 2)
	r.size = Vector2(w, 0)
	r.text = hilite_bbcode(t)
	return r


## A ruled-paper line control: a flat button with a marker word on an ink border (SKIP, REROLL, FLIP); `fill` behind it.
static func plain_button(word_text: String, px: int, fill: Color, on: bool = false) -> Button:
	var b := Button.new()
	b.text = word_text
	b.add_theme_font_override("font", marker())
	b.add_theme_font_size_override("font_size", px)
	var ink_c: Color = Palette.INK
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, ink_c)
	b.add_theme_color_override("font_disabled_color", Color(ink_c, 0.4))
	var f: Color = HILITE if on else fill
	b.add_theme_stylebox_override("normal", BRewardLook.box(f, ink_c, 2.0, 2))
	b.add_theme_stylebox_override("hover", BRewardLook.box(f.lightened(0.25), ink_c, 3.0, 2))
	b.add_theme_stylebox_override("pressed", BRewardLook.box(f.darkened(0.1), ink_c, 3.0, 2))
	b.add_theme_stylebox_override("disabled", BRewardLook.box(Color(f, 0.35), Color(ink_c, 0.4), 2.0, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.size = b.get_combined_minimum_size() + Vector2(UiTheme.SP_S, UiTheme.SP_XS)
	return b


## An oval ink stamp (ELITE DOWN, SITE CLAIMED, NO FIGHT): the word in the marker hand inside a double-ruled oval, tilted.
static func stamp_oval(word_text: String, ink_c: Color, px: int, tilt_deg: float) -> Control:
	var font: Font = marker()
	var ts: Vector2 = font.get_string_size(word_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := Control.new()
	p.name = "StampOval"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(ts.x + UiTheme.SP_L * 1.5, ts.y + UiTheme.SP_S * 1.5)
	p.pivot_offset = p.size * 0.5
	p.rotation = deg_to_rad(tilt_deg)
	p.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, p.size)
		var rad: int = int(p.size.y * 0.5)
		p.draw_style_box(BRewardLook.box(Color(ink_c, 0.0), Color(ink_c, 0.9), 2.0, rad), r)
		p.draw_style_box(BRewardLook.box(Color(ink_c, 0.0), Color(ink_c, 0.6), 1.0, rad), r.grow(-4.0))
		p.draw_string(font, Vector2((p.size.x - ts.x) * 0.5, (p.size.y + font.get_ascent(px) - font.get_descent(px)) * 0.5), word_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink_c, 0.95)))
	return p


## The page head: the marker title with its print-hand sub-line and an underline (a container named `Head`; the boxes lay
## the pieces out, so no width is measured by hand).
static func head(title: String, sub: String, at: Vector2) -> Control:
	var h := VBoxContainer.new()
	h.name = "Head"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.position = at
	h.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	h.add_child(row)
	row.add_child(word(title, UiTheme.font_px(UiTheme.HEADING)))
	var s: Label = small(sub, UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	s.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(s)
	var rule := ColorRect.new()
	rule.color = Palette.INK
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0, 2.0)
	h.add_child(rule)
	return h


## A section title on the left page ("THIS PAGE") with its underline.
static func section(title: String, at: Vector2) -> Control:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.position = at
	var t: Label = word(title, UiTheme.font_px(UiTheme.LABEL))
	h.add_child(t)
	var rule := ColorRect.new()
	rule.color = Palette.INK
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(0, t.get_minimum_size().y)
	rule.size = Vector2(t.get_minimum_size().x, 2.0)
	h.add_child(rule)
	return h


## A checklist row: a box (ticked = a check mark), the print-hand `text`, and a smaller print-hand `suffix`.
static func check_row(text: String, suffix: String, ticked: bool, at: Vector2) -> Control:
	var row := Control.new()
	row.name = "CheckRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = at
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = Vector2(18, 18)
	box.draw.connect(func() -> void:
		box.draw_rect(Rect2(Vector2.ZERO, box.size), Color(Palette.INK, 0.7), false, 1.5)
		if ticked:
			box.draw_polyline(PackedVector2Array([Vector2(3, 9), Vector2(8, 15), Vector2(20, -2)]), Palette.GAIN_INK, 2.5, true))
	row.add_child(box)
	var t: Label = small(text, UiTheme.font_px(UiTheme.BODY), Palette.INK if not ticked else Palette.PAPER_INK_SOFT)
	t.position = Vector2(UiTheme.SP_L + 4.0, -3.0)
	row.add_child(t)
	if suffix != "":
		var s: Label = small(suffix, UiTheme.font_px(UiTheme.CAPTION))
		s.position = Vector2(t.position.x + t.get_minimum_size().x + UiTheme.SP_S, 0.0)
		row.add_child(s)
	return row


## The book: binding strip, two ruled pages, the margin lines, the gutter. One Control named `Book`.
static func book() -> Control:
	var c := Control.new()
	c.name = "Book"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = BOOK.position + Vector2(0, SHIFT)
	c.size = BOOK.size
	c.draw.connect(func() -> void:
		var s: Vector2 = c.size
		c.draw_rect(Rect2(Vector2.ZERO, s), Palette.PAPER)
		c.draw_rect(Rect2(0, 0, GUTTER.position.x, s.y), Palette.PAPER_ALT.lerp(Palette.PAPER, 0.5))
		var rule_c := Color(Palette.END_BALLPOINT, RULE_ALPHA)
		var y: float = BINDING_H + RULE_STEP
		while y < s.y:
			c.draw_line(Vector2(0, y), Vector2(GUTTER.position.x, y), rule_c, 1.0)
			c.draw_line(Vector2(GUTTER.end.x, y), Vector2(s.x, y), rule_c, 1.0)
			y += RULE_STEP
		var m := Color(Palette.END_STAMP_RED, MARGIN_ALPHA)
		c.draw_line(Vector2(MARGIN_X_LEFT, 0), Vector2(MARGIN_X_LEFT, s.y), m, 1.0)
		c.draw_line(Vector2(MARGIN_X_RIGHT, 0), Vector2(MARGIN_X_RIGHT, s.y), m, 1.0)
		c.draw_rect(Rect2(GUTTER.position.x, 0, GUTTER.size.x, s.y), Palette.INK)
		c.draw_rect(Rect2(0, 0, s.x, BINDING_H), Palette.DESK_METAL))
	return c


## The pale-blue fore-edge tab's style.
static func tab_style() -> StyleBoxFlat:
	var f: Color = BHqLook.cyan().lerp(Palette.PAPER, TAB_FILL_MIX)
	return BRewardLook.box(f, Color(Palette.INK, 0.0), 0.0, 2)
