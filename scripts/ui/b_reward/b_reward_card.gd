class_name BRewardCard
extends Button
## SC3: one netrun deck card on a reward page (B-107 reward plates' vinyl card): the RAM disc, the name, the kind-colored
## art field with the kind's die-cut program sticker carrying the card's pictogram (CardIcons), the type band (the
## card's archetype; POWER cards gold with a gold keyline),
## the effect text from content, the rarity pips. Hover and selected lift it with the lime keyline. A press only selects
## (the page's CONTINUE / TAKE IT sends the move). `mini` draws the small tile (the TERMINAL upgrade rows, the UNIQUE pick).
## View only: everything drawn is read from content (BCardData through TextDb).

## The card's content key, its upgrade level and its data (read only).
var k: String = ""
var up: int = 0
var d: BCardData = null
## Selected on the page (lime keyline, lifted).
var selected: bool = false
## A corner sticker word ("UNIQUE"; "" = none).
var tag: String = ""
var mini: bool = false
var _hot: bool = false
var _frac: float = -1.0
var _px: int = 0
var _face: String = ""
var _holder: Control = null

## The program sticker in the art field: its width share of the field's height (the hand's stickers are wider than
## tall), its height share, and its resting tilt (deg).
const STICKER_W := 1.25
const STICKER_H := 0.78
const STICKER_TILT := -4.0
## The art field under the sticker: the kind color darkened this much, its top half washed at this alpha.
const FIELD_DARK := 0.6
const FIELD_TOP_ALPHA := 0.3
## The art field's height share of the card (most), the least it shrinks to for long rules text, the line slack added
## to the measured rules height (px), and the smallest rules font (px) a long text steps down to.
const ART_FRAC := 0.30
const ART_FRAC_MIN := 0.12
const RULES_SLACK := 6.0
const RULES_MIN_PX := 10
## Cards narrower than this (the shop's 150 px) drop the Partners sentence from the face.
const SMALL_W := 180.0
## The rules lines' spacing (px; the Label default is 3): tight lines let a long rules text fit a shop card.
const RULES_LINE_SPACING := 1
## The least art share on a small card (a thin colored strip above the type band).
const ART_FRAC_MIN_SMALL := 0.05
## The smallest rules font on a small card.
const RULES_MIN_PX_SMALL := 9


## Builds the tile for card `key` at upgrade `p_up` of size `p_size` (content `data`).
func setup(key: String, p_up: int, data: BCardData, p_size: Vector2, p_mini: bool = false) -> BRewardCard:
	k = key
	up = p_up
	d = data
	mini = p_mini
	custom_minimum_size = p_size
	size = p_size
	flat = true
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiTip.note(self, _effect())
	mouse_entered.connect(func() -> void: _set_hot(true))
	mouse_exited.connect(func() -> void: _set_hot(false))
	_build()
	return self


func _set_hot(on: bool) -> void:
	_hot = on
	_lay()


func _lifted() -> bool:
	return (_hot or selected) and not disabled


func _effect() -> String:
	if d == null:
		return k
	return BCardText.plain(TextDb.t(d, ["text_base", "text_up1", "text_up2"][clampi(up, 0, 2)]), BCardText.glossary())


## The rules text drawn on the face: the full text, but on a small (shop) card without its "Partners: ..." sentence (SC4f;
## the tooltip keeps it), so the rules fit before the font hits its floor.
func _face_text() -> String:
	var full: String = _effect()
	if size.x >= SMALL_W or mini:
		return full
	var re := RegEx.new()
	re.compile("\\s*Partners:[^.]*\\.")
	return re.sub(full, "").strip_edges()


func _name() -> String:
	return (TextDb.t(d, "display_name") if d != null else k) + "+".repeat(up)


func _band() -> String:
	if d == null:
		return ""
	if d.kind == "POWER":
		return tr("POWER")
	return (d.archetype_name if d.archetype_name != "" else d.kind).to_upper()


func _cost() -> String:
	if d == null:
		return "?"
	if (d.cost_x and up == 0) or (d.cost_x_up1 and up >= 1):
		return "X"
	return str(d.cost_up1 if up >= 1 and d.cost_up1 > 0 else d.cost)


func _build() -> void:
	_holder = Control.new()
	_holder.name = "Face"
	_holder.size = size
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	var face := Control.new()
	face.name = "Paint"
	face.size = size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CardIcons.MIP_FILTER
	face.draw.connect(_paint.bind(face))
	_holder.add_child(face)
	var pad: float = BRewardLook.EDGE_PX + (UiTheme.SP_S if not mini else UiTheme.SP_XS)
	var name_px: int = UiTheme.font_px(UiTheme.LABEL if not mini else UiTheme.CAPTION)
	var disc: float = _disc_r() * 2.0 + UiTheme.SP_XS
	# critic reward r1 (reward_16): a long name shrinks to its title row (CardIconLook.name_min_px at the least)
	var room: float = size.x - pad * 2.0 - disc
	var name_w: float = Palette.display().get_string_size(_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x
	if name_w > room:
		name_px = maxi(CardIconLook.shared().name_min_px, floori(name_px * room / name_w))
	var nm := BRewardLook.text(_name(), Palette.display(), name_px, Palette.TEXT_HI)
	nm.name = "Name"
	nm.position = Vector2(pad + disc, pad)
	nm.size = Vector2(room, name_px + 6.0)
	nm.clip_text = true
	_holder.add_child(nm)
	if mini:
		return
	var px: int = _rules_px()
	var txt := BRewardLook.text(_face, Palette.body(), px, Palette.TEXT_HI, true)
	txt.name = "Effect"
	txt.add_theme_constant_override("line_spacing", RULES_LINE_SPACING)
	var top: float = _band_rect().end.y + UiTheme.SP_XS
	txt.position = Vector2(pad, top)
	txt.size = Vector2(size.x - pad * 2.0, size.y - top - pad - UiTheme.SP_M)
	txt.clip_text = true
	txt.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_holder.add_child(txt)


func _disc_r() -> float:
	return (UiTheme.font_px(UiTheme.LABEL) if not mini else UiTheme.font_px(UiTheme.CAPTION)) * 0.75


func _art_rect() -> Rect2:
	var pad: float = BRewardLook.EDGE_PX + (UiTheme.SP_S if not mini else UiTheme.SP_XS)
	var top: float = pad + _disc_r() * 2.0 + UiTheme.SP_XS
	var h: float = size.y * (_art_frac() if not mini else 0.42)
	return Rect2(pad, top, size.x - pad * 2.0, h)


## The art field's height share: ART_FRAC, less when the rules text needs the room (never an ellipsis in card rules, SC4e),
## never under ART_FRAC_MIN; the rules font steps down (never under RULES_MIN_PX) when even that is not enough.
func _art_frac() -> float:
	if _frac < 0.0:
		_fit()
	return _frac


## The rules text's font size at which the whole text fits the card (see `_art_frac`).
func _rules_px() -> int:
	if _frac < 0.0:
		_fit()
	return _px


func _fit() -> void:
	var pad: float = BRewardLook.EDGE_PX + UiTheme.SP_S
	var top: float = pad + _disc_r() * 2.0 + UiTheme.SP_XS
	var band: float = UiTheme.font_px(UiTheme.BODY) + 6.0
	var width: float = size.x - pad * 2.0
	var avail: float = size.y - top - band - UiTheme.SP_XS - pad - UiTheme.SP_M
	var small: bool = size.x < SMALL_W and not mini
	var least: float = ART_FRAC_MIN_SMALL if small else ART_FRAC_MIN
	var floor_px: int = RULES_MIN_PX_SMALL if small else RULES_MIN_PX
	var parts: PackedStringArray = _sentences(_face_text())
	while true:
		_face = " ".join(parts)
		if _fit_px(_face, width, avail, least, floor_px) or not small:
			break
		var drop: int = _droppable(parts)
		if drop >= 0:
			parts.remove_at(drop)
			continue
		# last resort: the parenthetical asides (example lists) go; the tooltip keeps them
		var bare: String = _bare(_face)
		_face = bare
		_fit_px(bare, width, avail, least, floor_px)
		break


## Steps the font from CAPTION down to `floor_px` until `text` (wrapped to `width`) leaves `least` of the card for the art
## above `avail`; sets `_px` / `_frac`. True when it fits.
func _fit_px(text: String, width: float, avail: float, least: float, floor_px: int) -> bool:
	var font: Font = Palette.body()
	_px = UiTheme.font_px(UiTheme.CAPTION)
	while true:
		var para := TextParagraph.new()
		para.width = width
		para.add_string(text, font, _px)
		var need: float = para.get_line_count() * (font.get_height(_px) + RULES_LINE_SPACING) + RULES_SLACK
		_frac = clampf((avail - need) / size.y, least, ART_FRAC)
		if (avail - need) / size.y >= least:
			return true
		if _px <= floor_px:
			return false
		_px -= 1
	return false


## `text` without its parenthetical asides.
func _bare(text: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\([^)]*\\)")
	return re.sub(text, "", true)


## The sentences of `text` (split after ". "), kept whole.
func _sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var rest: String = text
	while true:
		var i: int = rest.find(". ")
		if i < 0:
			out.append(rest)
			break
		out.append(rest.substr(0, i + 1))
		rest = rest.substr(i + 2)
	return out


## The last sentence a small card may drop from its face (never the first, never one that states a COST), -1 when none.
func _droppable(parts: PackedStringArray) -> int:
	for i in range(parts.size() - 1, 0, -1):
		if not parts[i].contains("COST") and not parts[i].contains("Costs"):
			return i
	return -1


func _band_rect() -> Rect2:
	var a: Rect2 = _art_rect()
	var h: float = UiTheme.font_px(UiTheme.BODY if not mini else UiTheme.CAPTION) + 6.0
	return Rect2(a.position.x, a.end.y, a.size.x, h)


func _lay() -> void:
	if _holder == null:
		return
	_holder.position.y = -BRewardLook.LIFT_PX if _lifted() and not mini else 0.0
	for ch in _holder.get_children():
		if ch is Control and ch.name == "Paint":
			(ch as Control).queue_redraw()


## Re-reads `selected` (the page set it) and redraws.
func set_selected(on: bool) -> void:
	selected = on
	_lay()


func _paint(ci: Control) -> void:
	var r := Rect2(Vector2.ZERO, size)
	var kc: Color = BRewardLook.kind_color(d.kind if d != null else "")
	var power: bool = d != null and d.kind == "POWER"
	if _lifted():
		BRewardLook.draw_glow(ci, r)
	else:
		ci.draw_rect(Rect2(r.position + BRewardLook.SHADOW_OFFSET, r.size), BRewardLook.SHADOW)
	var edge: Color = BRewardLook.LIME if _lifted() else BRewardLook.DIE_CUT
	ci.draw_style_box(BRewardLook.box(BRewardLook.BODY, edge, BRewardLook.EDGE_PX + (1.0 if _lifted() else 0.0)), r)
	if power:
		ci.draw_rect(r.grow(-BRewardLook.EDGE_PX - 2.0), BRewardLook.POWER_GOLD, false, 2.0)
	var a: Rect2 = _art_rect()
	ci.draw_rect(a, kc.darkened(FIELD_DARK))
	ci.draw_rect(Rect2(a.position, Vector2(a.size.x, a.size.y * 0.5)), Color(kc, FIELD_TOP_ALPHA))
	# SC3b (A-155): the fight hand's program sticker (its kind's die-cut vinyl silhouette, DefaceDraw.die_cut), not a
	# flat white blob; the card's own pictogram (CardIconLook) on it, tilted with it (the sticker alone when it has none)
	var dl: DefaceLook = DefaceLook.shared()
	var body := Vector2(a.size.y * STICKER_W, a.size.y) * STICKER_H
	var glyph: PackedVector2Array = DefaceDraw.silhouette(dl.kind_shape(d.kind if d != null else ""), body)
	if glyph.size() >= 3:
		ci.draw_set_transform(a.get_center(), deg_to_rad(STICKER_TILT), Vector2.ONE)
		DefaceDraw.die_cut(ci, glyph, kc, dl, dl.die_cut_for(a.size.y * STICKER_H * 0.25))
		var icons: CardIconLook = CardIconLook.shared()
		CardIcons.draw(ci, icons, k, Vector2.ZERO, icons.face_box(body))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var b: Rect2 = _band_rect()
	ci.draw_rect(b, BRewardLook.POWER_GOLD if power else kc)
	var font: Font = Palette.display()
	var bpx: int = UiTheme.font_px(UiTheme.BODY if not mini else UiTheme.CAPTION)
	var word: String = _band()
	var bw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, bpx).x
	ci.draw_string(font, Vector2(b.get_center().x - bw * 0.5, b.position.y + bpx * 0.95), word, HORIZONTAL_ALIGNMENT_LEFT, -1,
		bpx, Palette.INK)
	var pad: float = BRewardLook.EDGE_PX + (UiTheme.SP_S if not mini else UiTheme.SP_XS)
	var dr: float = _disc_r()
	var dc := Vector2(pad + dr, pad + dr)
	ci.draw_circle(dc, dr + 2.0, Palette.INK)
	ci.draw_circle(dc, dr, Palette.NOTE_YELLOW)
	var cost: String = _cost()
	var cpx: int = UiTheme.font_px(UiTheme.BODY if not mini else UiTheme.CAPTION)
	var cw: float = font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, cpx).x
	ci.draw_string(font, dc + Vector2(-cw * 0.5, cpx * 0.36), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, cpx, Palette.INK)
	if not mini and d != null:
		var pips: int = int(BRewardLook.RARITY_PIPS.get(d.rarity, 1))
		var pc: Color = BRewardLook.rarity_color(d.rarity)
		for i in pips:
			ci.draw_circle(Vector2(size.x - pad - 6.0 - i * 13.0, size.y - pad - 6.0), 5.0, pc)
	if tag != "":
		var tpx: int = UiTheme.font_px(UiTheme.CAPTION)
		var tw: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tpx).x + 10.0
		var tr_ := Rect2(Vector2(size.x - tw - 2.0, -tpx * 0.6), Vector2(tw, tpx + 6.0))
		ci.draw_rect(tr_, BRewardLook.POWER_GOLD)
		ci.draw_string(font, tr_.position + Vector2(5, tpx + 1.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tpx, Palette.INK)
	if disabled:
		ci.draw_rect(r, Color(Palette.SHADOW, 0.5))
