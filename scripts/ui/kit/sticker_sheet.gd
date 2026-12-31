class_name StickerSheet
extends Control
## PTH1 CB7 / CB8 / RW3 (ruling 4A): a notebook page of stickers, the one page behind the "Deleted #" and "Slap Stack" dog-ears
## on the fight page and the reward page. Each entry is one sticker (duplicates are one sticker with "x2" written beside it)
## with its full rules text written next to it: this page is where a sticker's text is read (no tooltips). More than a page
## of stickers: a page arrow in the foot corner and a page-flip motion; every page has a "Back" dog-ear in its top-left
## corner (`back_pressed`). Look: NotebookLook (Dog-ear tab group, ruling), DefaceLook (the stickers). View only.

signal back_pressed
## The page turned (`page` is the new one).
signal page_turned(page: int)

const COLS := 2
const ROWS := 3
const PER_PAGE := COLS * ROWS
## PHB3: a spread's page holds one column of five (the pages are narrower than the single sheet).
const FLAT_COLS := 1
const FLAT_ROWS := 5
## The page's inner margin (px): left of the first column, right of the last, below the title, above the foot.
const MARGIN_X := 28.0
const HEAD_H := 56.0
const FOOT_H := 36.0
const TEXT_GAP := 10.0
const ARROW_SIZE := Vector2(44, 26)

var look: NotebookLook = NotebookLook.shared()
## The page's title (written at its top centre).
var title: String = ""
## The stickers: [{"k": content key, "up": upgrade, "d": BCardData or FwCardData, "count": copies}] in the order shown.
var entries: Array[Dictionary] = []
var page: int = 0
## PHB3: one page of an open spread (the book's own paper under it): no paper, shadow or rules of its own, one column, five rows; the
## spread's pages are told apart by `page` (0, 1 = the first spread, ...); the back dog-ear only on the left page, the page arrow only
## on the right; the arrow asks for the next SPREAD (`page_turned` with the spread's index, the screen rebuilds).
var flat: bool = false
var cols: int = COLS
var rows: int = ROWS
var show_back: bool = true
var show_next: bool = true
var spreads: int = 1
var _body: Control = null
var _back: DogEarTab = null
var _next: Control = null
var _count_label: Label = null


func _init() -> void:
	name = "StickerSheet"
	mouse_filter = Control.MOUSE_FILTER_STOP  # the page covers what it rises over: nothing under it takes a press


## Sets the title and the stickers (a deck's contents grouped: one entry per card key and upgrade) and shows page `p_page`.
func setup(p_title: String, p_entries: Array[Dictionary], p_page: int = 0) -> StickerSheet:
	title = p_title
	entries = p_entries
	page = clampi(p_page, 0, page_count() - 1)
	_build()
	return self


## PHB3: sets this sheet up as one page of an open spread: `p_page` is the page's index in the whole run (left pages are even).
func setup_flat(p_title: String, p_entries: Array[Dictionary], p_page: int, p_left: bool) -> StickerSheet:
	flat = true
	cols = FLAT_COLS
	rows = FLAT_ROWS
	show_back = p_left
	show_next = not p_left
	title = p_title if p_left else ""
	entries = p_entries
	spreads = maxi(1, ceili(float(page_count()) / 2.0))
	page = p_page
	_build()
	return self


## How many pages the entries need (at least one: an empty sheet is one blank page).
func page_count() -> int:
	return maxi(1, ceili(float(entries.size()) / float(per_page())))


## The stickers one page holds.
func per_page() -> int:
	return cols * rows


## The entries on page `p`.
func page_entries(p: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(p * per_page(), mini(entries.size(), (p + 1) * per_page())):
		out.append(entries[i])
	return out


## Turns to page `p` (clamped). The page flip plays over it when motion is live and the sheet is on screen; the new page
## shows at once otherwise.
func set_page(p: int) -> void:
	p = clampi(p, 0, page_count() - 1)
	if p == page:
		return
	var still: Image = _still()
	page = p
	_build()
	if still != null:
		var f := PageFlip.new()
		if not f.start(self, Rect2(Vector2.ZERO, size), still):
			f.free()
	page_turned.emit(page)


## The next page (wraps to the first: the arrow reads "more" on every page).
func next_page() -> void:
	set_page((page + 1) % page_count())


## The page's pixels before it turns (null when the flip cannot play: headless, reduced motion, off screen).
func _still() -> Image:
	if not is_inside_tree() or not Motion.live(PageFlip.ID) or size.y < 2.0:
		return null
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var k: Vector2 = Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	var xf: Transform2D = get_global_transform_with_canvas()
	var a: Vector2 = (xf * Vector2.ZERO) * k
	var b: Vector2 = (xf * size) * k
	var region: Rect2i = Rect2i(Vector2i(a), Vector2i(b - a)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if region.size.x < 2 or region.size.y < 2:
		return null
	var still: Image = img.get_region(region)
	still.convert(Image.FORMAT_RGB8)
	return still


func _build() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	var cell: Vector2 = cell_size()
	var i: int = 0
	for e in page_entries(page):
		var at: Vector2 = cell_origin(i)
		var st := BRewardSticker.new().setup(String(e["k"]), int(e["up"]), e["d"] as BCardData, look.sheet_sticker_box)
		st.name = "Sticker_%s" % String(e["k"])
		st.mouse_filter = Control.MOUSE_FILTER_PASS  # STFX4: a sheet sticker peels under the pointer
		st.position = at
		_body.add_child(st)
		var tx: float = look.sheet_sticker_box.x + TEXT_GAP
		var rules := Label.new()
		rules.name = "Rules_%s" % String(e["k"])
		rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rules.text = card_text(e["d"], int(e["up"]))
		rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rules.position = at + Vector2(tx, 0.0)
		rules.size = Vector2(maxf(0.0, cell.x - tx), look.sheet_sticker_box.y)
		rules.add_theme_font_override("font", Palette.hand())
		rules.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		rules.add_theme_color_override("font_color", look.pen)
		_body.add_child(rules)
		if int(e["count"]) > 1:
			var x := Label.new()
			x.name = "Count_%s" % String(e["k"])
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE
			x.text = tr("x%d") % int(e["count"])
			x.position = at + Vector2(look.sheet_sticker_box.x - 26.0, look.sheet_sticker_box.y - 22.0)
			x.add_theme_font_override("font", Palette.hand())
			x.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.TITLE))
			x.add_theme_color_override("font_color", look.pen)
			_body.add_child(x)
		i += 1
	if show_back:
		_back = DogEarTab.new(tr("Back"), false)
		_back.name = "Back"
		_back.position = Vector2.ZERO
		_back.pressed.connect(func() -> void: back_pressed.emit())
		add_child(_back)
	if show_next and (spreads > 1 if flat else page_count() > 1):
		_next = Control.new()
		_next.name = "NextPage"
		_next.size = ARROW_SIZE
		_next.position = size - ARROW_SIZE - Vector2(MARGIN_X * 0.5, FOOT_H * 0.3)
		_next.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_next.draw.connect(_draw_arrow)
		_next.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if flat:
					page_turned.emit((page / 2 + 1) % spreads)
				else:
					next_page())
		_next.mouse_entered.connect(_next.queue_redraw)
		_next.mouse_exited.connect(_next.queue_redraw)
		add_child(_next)
		_count_label = Label.new()
		_count_label.name = "PageCount"
		_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_label.text = tr("%d / %d") % [(page / 2 if flat else page) + 1, spreads if flat else page_count()]
		_count_label.position = _next.position + Vector2(-64.0, 0.0)
		_count_label.add_theme_font_override("font", Palette.hand())
		_count_label.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
		_count_label.add_theme_color_override("font_color", look.pen)
		add_child(_count_label)
	queue_redraw()


## The room of one sticker cell (px).
func cell_size() -> Vector2:
	return Vector2((size.x - MARGIN_X * 2.0) / float(cols), (size.y - HEAD_H - FOOT_H) / float(rows))


## Cell `i`'s top-left corner (px).
func cell_origin(i: int) -> Vector2:
	var c: Vector2 = cell_size()
	return Vector2(MARGIN_X + float(i % cols) * c.x, HEAD_H + float(i / cols) * c.y)


## The entries of `op`'s deck, the one the fights are played with.
static func of_deck(gs: BCampaignSession, op: BOperativeState) -> Array[Dictionary]:
	var fw := FwContent.shared().cards if gs.c.fw_goods else {}
	return group(FwStreetAdapter.shown_deck(gs.c, op), func(k: String) -> Resource: return fw[k] if gs.c.fw_goods else gs.K.card(k))


## Groups `cards` ([{"k", "up"}], one per copy) into sheet entries: one per (key, upgrade) with its copy count, ordered by key
## then upgrade (deterministic). `lookup` maps a key to its BCardData or FwCardData; a key it cannot find is left out.
static func group(cards: Array, lookup: Callable) -> Array[Dictionary]:
	var counts: Dictionary = {}
	for c in cards:
		var id: String = "%s|%d" % [String(c["k"]), int(c["up"])]
		counts[id] = int(counts.get(id, 0)) + 1
	var ids: Array = counts.keys()
	IdSort.sort_ids(ids)
	var out: Array[Dictionary] = []
	for id in ids:
		var parts: PackedStringArray = String(id).split("|")
		var d: Resource = lookup.call(parts[0])
		if d != null:
			out.append({"k": parts[0], "up": int(parts[1]), "d": d, "count": int(counts[id])})
	return out


## A sticker's full rules text at upgrade `up` (the words the page is for).
static func card_text(d: Resource, up: int) -> String:
	if d is FwCardData:
		return FwCardWords.of(d as FwCardData)
	return BCardText.plain(TextDb.t(d, ["text_base", "text_up1", "text_up2"][clampi(up, 0, 2)]), BCardText.glossary())


func _draw_arrow() -> void:
	var hot: bool = _next.get_global_rect().has_point(get_global_mouse_position())
	var w: float = ARROW_SIZE.x * (1.0 if hot else 0.85)
	var y: float = ARROW_SIZE.y * 0.5
	var ink: Color = look.pen
	_next.draw_line(Vector2(0, y), Vector2(w, y), ink, 2.2, true)
	_next.draw_polyline(PackedVector2Array([Vector2(w - 10.0, y - 8.0), Vector2(w, y), Vector2(w - 10.0, y + 8.0)]), ink, 2.2, true)


func _draw() -> void:
	if flat:
		_draw_title_only()
		return
	var r := Rect2(Vector2.ZERO, size)
	for i in 3:  # the page's soft shadow on what it rises over
		draw_rect(r.grow(float(i + 1) * 4.0), Color(look.hand_shadow, look.hand_shadow.a * 0.3), true)
	draw_rect(r, look.paper)
	var y: float = HEAD_H
	while y < size.y - 4.0:
		draw_line(Vector2(0, y), Vector2(size.x, y), look.rule_color, 1.0)
		y += look.rule_pitch
	var font: Font = Palette.hand()
	var px: int = UiTheme.font_px(UiTheme.TITLE)
	var w: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(size.x * 0.5 - w * 0.5, HEAD_H * 0.62)
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, look.pen)
	NotebookInk.underline(self, at.x, at.x + w, at.y + 6.0, look.pen, 1.6, title.hash(), look)
	if entries.is_empty():
		var none: String = tr("Nothing here.")
		draw_string(font, Vector2(size.x * 0.5 - font.get_string_size(none, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, size.y * 0.5),
			none, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(look.pen, 0.6))


## PHB3: the left page of a spread writes its title over the book's own paper (the rules and paper are the book's).
func _draw_title_only() -> void:
	if title == "":
		return
	var font: Font = Palette.hand()
	var px: int = UiTheme.font_px(UiTheme.TITLE)
	var w: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(size.x * 0.5 - w * 0.5, HEAD_H * 0.62)
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, look.pen)
	NotebookInk.underline(self, at.x, at.x + w, at.y + 6.0, look.pen, 1.6, title.hash(), look)
