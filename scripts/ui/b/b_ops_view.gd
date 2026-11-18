extends BView
## Class pick of a new campaign (S8a; OP1 = art's A4): one rolled operative per class; pick two, then START. Each die-cut
## card shows the portrait, the callsign on its name plate, the class chip and the perk chips, the starter weapon's
## display name and the four signature payloads (the shared core is said once in the tray). Intents: `op:CLASS`
## (toggle), `start`. Hover is view state only.

const PORTRAIT_FEED_LABEL_PX := 11
const PLATE_PX := 26
const CLASS_PX := 18
const PERK_PX := 14
const WEAPON_PX := 15
const SECTION_PX := 12
const STICKER_LABEL_PX := 12
const FOOTER_H := 48.0
const MARGIN_X := 40
const TRAY_MIN_H := 64.0
const SLOT_GAP := 8
## The PICKED mark sits on the name plate's right edge (OP2), level with it, clear of the face.
const PICKED_MARK_GAP := 4.0
const PLATE_PAD_X := 18.0
const PLATE_PAD_Y := 5.0
const PICKED_MARK_H := 28.0
const PICKED_MARK_PX := 17
const CELL_LABEL_H := 28.0
const PAYLOAD_RULE_W := 2.0
const HEX_SIDES := 6
const STICKER_DARKEN := 0.35
const HEX_BORDER := 3.0

var look: BOpsLook = BOpsLook.shared()


func _rebuild() -> void:
	clear(self)
	var c: BCampaignState = gs.c
	if look.backdrop_texture != null:
		var bg := TextureRect.new()  # OP2: the blurred, vignetted safehouse plate (art's A4), not flat navy
		bg.name = "Backdrop"
		bg.texture = look.backdrop_texture
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = look.backdrop_dim
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = MARGIN_X
	v.offset_right = -MARGIN_X
	v.offset_top = 10
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(BHqLook.text(tr("PICK TWO OPERATIVES"), Palette.display(), UiTheme.font_px(UiTheme.TITLE) + 8, Palette.TEXT_HI))
	head.add_child(BHqLook.text("%d / %d" % [c.pick.size(), BCampaignSession.PICK_N], Palette.display(), UiTheme.font_px(UiTheme.TITLE) + 8, Palette.TEXT_HI))
	v.add_child(head)
	var row := HBoxContainer.new()
	row.name = "Cards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", look.card_gap)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	for o in c.cand:
		row.add_child(_card(o, c.pick.find(o.cls)))
	v.add_child(_tray(c))


## One operative card; `slot` is the index in the pick (-1 = not picked).
func _card(o: BOperativeState, slot: int) -> Control:
	var on: bool = slot >= 0
	var col: Color = BHqLook.class_color(o.cls)
	var card := Control.new()
	card.name = "Op_" + o.cls
	card.custom_minimum_size = look.card_size
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.pivot_offset = look.card_size * 0.5
	if on:
		card.scale = Vector2.ONE * look.picked_scale
		card.rotation = deg_to_rad(look.picked_tilt_deg)
		card.z_index = 1
	var w: float = look.card_size.x
	var sb := GlassPanel.new(look.body.lerp(col, look.body_tint), look.picked_edge if on else look.edge, on, false)  # CO1: the one glass, bevelled when picked
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(panel)
	# the portrait, its class band, the name plate and (picked) the PICKED mark on the plate's edge
	var inset: float = look.edge_px + 5.0
	var face := BHqLook.bust(o.cls, o.cs, Vector2(w - inset * 2.0, look.bust_height))
	face.position = Vector2(inset, inset)
	card.add_child(face)
	var feed := BHqLook.text("%s // %s" % [_class_word(o.cls).to_upper(), o.cs.to_upper()], Palette.mono(), PORTRAIT_FEED_LABEL_PX, Palette.TEXT_HI)
	feed.position = Vector2(w - inset - 150.0, inset + 4.0)
	feed.size = Vector2(146, 16)
	feed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card.add_child(feed)
	var band := ColorRect.new()
	band.color = col
	band.position = Vector2(inset, inset + look.bust_height)
	band.size = Vector2(w - inset * 2.0, 3)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(band)
	var plate := PanelContainer.new()
	plate.name = "NamePlate"
	plate.add_theme_stylebox_override("panel", BRecruitScreen._tag_box())
	plate.position = Vector2(inset, inset + look.bust_height - 36.0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(BHqLook.text(o.cs.to_upper(), Palette.display(), PLATE_PX, Palette.INK))
	card.add_child(plate)
	if on:
		var mark := PanelContainer.new()
		mark.name = "PickedMark"
		var msb: StyleBoxFlat = BHqLook.box(look.picked_edge, look.picked_edge, 0.0, look.chip_corner)
		msb.content_margin_left = 8.0
		msb.content_margin_right = 8.0
		mark.add_theme_stylebox_override("panel", msb)
		var pf: Font = Palette.display()
		var plate_w: float = pf.get_string_size(o.cs.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, PLATE_PX).x + PLATE_PAD_X
		var plate_h: float = pf.get_height(PLATE_PX) + PLATE_PAD_Y
		mark.position = Vector2(plate.position.x + plate_w + PICKED_MARK_GAP, plate.position.y + (plate_h - PICKED_MARK_H) * 0.5)
		mark.custom_minimum_size.y = PICKED_MARK_H
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_child(BHqLook.text(tr("PICKED"), Palette.display(), PICKED_MARK_PX, look.chip_ink))
		card.add_child(mark)
	# class chip (filled in the class color) and perk chips (outlined)
	var chips := HBoxContainer.new()
	chips.name = "ClassLine"
	chips.position = Vector2(inset + 4.0, inset + look.bust_height + 12.0)
	chips.size = Vector2(w - inset * 2.0 - 8.0, 26)
	chips.add_theme_constant_override("separation", 5)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_child(_chip(_class_word(o.cls).to_upper(), col, Color(col, 0.0), look.chip_ink, CLASS_PX, true))
	for k in o.traits:
		chips.add_child(_chip(_trait_word(String(k)).to_upper(), Palette.CLEAR, look.edge, Palette.TEXT_HI, PERK_PX, false))
	card.add_child(chips)
	# the starter weapon, by display name
	var wy: float = inset + look.bust_height + 46.0
	var wx: float = inset + 4.0
	for wk in o.starters:
		var wp := _weapon_plate(String(wk))
		wp.position = Vector2(wx, wy)
		card.add_child(wp)
		wy += 30.0
	# payloads: the signature stickers, a count from the data
	var sig: PackedStringArray = (gs.K.classes[o.cls] as BClassData).class_starter_deck
	var py: float = inset + look.bust_height + 46.0 + 30.0 * maxi(1, o.starters.size()) + 8.0
	var sec := BHqLook.text("%s · %d" % [tr("PAYLOADS"), gs.starter_cards(o.cls).size()], Palette.display(), SECTION_PX + 4, Palette.TEXT_HI)
	sec.name = "PayloadsLabel"
	sec.position = Vector2(inset + 4.0, py)
	card.add_child(sec)
	var rule := ColorRect.new()
	rule.color = Color(col, 0.6)
	rule.position = Vector2(inset + 4.0 + sec.get_combined_minimum_size().x + 8.0, py + (sec.get_combined_minimum_size().y - PAYLOAD_RULE_W) * 0.5)
	rule.size = Vector2(maxf(0.0, w - inset - 4.0 - rule.position.x), PAYLOAD_RULE_W)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rule)
	var cell: float = (w - inset * 2.0 - 8.0) / maxf(1.0, float(sig.size()))
	for i in sig.size():
		var key: String = String(sig[i])
		var st := _sticker(key, look.sticker_px, _kind_col(key))
		st.position = Vector2(inset + 4.0 + cell * i + (cell - look.sticker_px) * 0.5, py + 26.0)
		card.add_child(st)
		var nl := BHqLook.text(card_name(key).to_upper(), Palette.display(), STICKER_LABEL_PX, Palette.TEXT_HI)  # fixed-width cell, wraps at spaces
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD
		nl.position = Vector2(inset + 4.0 + cell * i + 1.0, py + 26.0 + look.sticker_px + 3.0)
		nl.size = Vector2(cell - 2.0, CELL_LABEL_H)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(nl)
	# the footer strip with PICK / DROP
	var foot := Panel.new()
	foot.name = "Footer"
	foot.add_theme_stylebox_override("panel", BHqLook.box(look.footer, Color(look.picked_edge if on else look.drop_edge, 0.6), 1.0, look.card_radius - 6))
	foot.position = Vector2(inset, look.card_size.y - inset - FOOTER_H)
	foot.size = Vector2(w - inset * 2.0, FOOTER_H)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(foot)
	var b := _pick_button(tr("DROP") if on else tr("PICK"), "op:" + o.cls, on)
	b.position = Vector2((w - look.button_size.x) * 0.5, look.card_size.y - inset - FOOTER_H + (FOOTER_H - look.button_size.y) * 0.5)
	card.add_child(b)
	# the class badge, and the CREW n tab on the picked card
	var badge: Control = _hex_badge(o.cls, look.badge_px)
	badge.name = "Badge_" + o.cls
	badge.position = Vector2(-12, -16)
	card.add_child(badge)
	if on:
		card.add_child(_crew_tab(slot + 1, w))
	return card


func _chip(t: String, fill: Color, edge: Color, ink: Color, px: int, filled: bool) -> Control:
	var p := PanelContainer.new()
	var sb := GlassPanel.new(fill, edge if not filled else fill, false, false)
	sb.set_content_margin(SIDE_LEFT, 7.0)
	sb.set_content_margin(SIDE_RIGHT, 7.0)
	sb.set_content_margin(SIDE_TOP, 1.0)
	sb.set_content_margin(SIDE_BOTTOM, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(BHqLook.text(t, Palette.display(), px, ink))
	return p


## The starter weapon's plate: its pictogram and its display name (never the id).
func _weapon_plate(k: String) -> Control:
	var p := PanelContainer.new()
	p.name = "Weapon_" + k
	var sb: StyleBoxFlat = BHqLook.box(look.weapon_fill, look.weapon_fill, 0.0, look.chip_corner)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(BHqLook.icon(gs.RK, k, false, Vector2(20, 20), look.weapon_ink))
	h.add_child(BHqLook.text(_weapon_word(k).to_upper(), Palette.display(), WEAPON_PX, look.weapon_ink))
	p.add_child(h)
	return p


## A round payload sticker: the class-dark disc, a paper ring, the card's pictogram.
func _sticker(card_key: String, px: float, col: Color) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(px, px)
	s.size = Vector2(px, px)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.tooltip_text = card_name(card_key)
	var icons: CardIconLook = CardIconLook.shared()
	var ring: float = look.sticker_ring_px
	s.draw.connect(func() -> void:
		var c: Vector2 = Vector2(px, px) * 0.5
		s.draw_circle(c, px * 0.5, look.edge)
		s.draw_circle(c, px * 0.5 - ring, col.darkened(STICKER_DARKEN))
		CardIcons.draw(s, icons, card_key, c, px * look.sticker_icon_share))
	return s


## PICK or DROP: a glass chip (the secondary button; PICK in the lime of a go, DROP in the grey outline of a take-back); a move
## button as `make_move_button` builds it.
func _pick_button(text: String, move: String, drop: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.custom_minimum_size = look.button_size
	b.size = look.button_size
	if drop:
		GlassPanel.style_chip(b, look.drop_edge, Palette.TEXT_HI)
	else:
		# idle: a dim yellow fill with dark ink (reads enabled); hovered: the bright lime
		var states: Dictionary = {"normal": [look.pick_idle_fill, look.pick_idle_edge], "hover": [look.pick_hot_fill, look.edge],
			"pressed": [look.pick_hot_fill.darkened(GlassPanel.HOT_LIFT), look.edge], "disabled": [look.pick_idle_fill, look.pick_idle_edge],
			"focus": [Color(look.pick_idle_fill, 0.0), Palette.FOCUS]}
		for st: String in states.keys():
			var g := GlassPanel.new(states[st][0], states[st][1], st == "pressed", st == "hover")
			g.set_content_margin(SIDE_LEFT, UiTheme.SP_M)
			g.set_content_margin(SIDE_RIGHT, UiTheme.SP_M)
			b.add_theme_stylebox_override(st, g)
		b.add_theme_color_override("font_color", look.pick_idle_ink)
		b.add_theme_color_override("font_hover_color", look.pick_hot_ink)
		b.add_theme_color_override("font_pressed_color", look.pick_hot_ink)
		b.add_theme_color_override("font_focus_color", look.pick_idle_ink)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.TITLE))
	b.pressed.connect(func() -> void: intent.emit(move))
	return b


## The cut-corner orange CREW n tab on the picked card's top edge.
func _crew_tab(n: int, card_w: float) -> Control:
	var t := Control.new()
	t.name = "CrewTab"
	t.size = look.tab_size
	t.position = Vector2(card_w - look.tab_size.x - 14.0, -look.tab_size.y + 6.0)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz: Vector2 = look.tab_size
	var cut: float = look.tab_cut
	var word: String = tr("CREW %d") % n
	t.draw.connect(func() -> void:
		t.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x - cut, 0), Vector2(sz.x, cut), Vector2(sz.x, sz.y), Vector2(0, sz.y)]), look.picked_edge)
		var f: Font = Palette.display()
		var px: int = UiTheme.font_px(UiTheme.LABEL)
		var ws: Vector2 = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		t.draw_string(f, Vector2((sz.x - ws.x) * 0.5, sz.y * 0.5 + ws.y * 0.3), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, look.chip_ink))
	return t


## The tray: what every operative brings (once), the two pick slots and START.
func _tray(c: BCampaignState) -> Control:
	var p := PanelContainer.new()
	p.name = "Tray"
	var sb := GlassPanel.new(look.tray_fill, look.tray_edge, false, false)
	sb.set_content_margin(SIDE_LEFT, 18.0)
	sb.set_content_margin(SIDE_RIGHT, 14.0)
	sb.set_content_margin(SIDE_TOP, 8.0)
	sb.set_content_margin(SIDE_BOTTOM, 8.0)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = TRAY_MIN_H
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(BHqLook.text(tr("EVERY OPERATIVE BRINGS"), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_MID))
	for e in _core_counts(c):
		var key: String = String(e[0])
		var s := _sticker(key, look.tray_sticker_px, _kind_col(key))
		h.add_child(s)
		var n: int = int(e[1])
		h.add_child(BHqLook.text(card_name(key).to_upper() + ((" x%d" % n) if n > 1 else ""), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(fill)
	for i in BCampaignSession.PICK_N:
		h.add_child(_slot(c, i))
	var start: Button = _start_button(c.pick.size() == BCampaignSession.PICK_N)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sv.add_child(start)
	if c.pick.size() < BCampaignSession.PICK_N:
		# the state prompt sits directly under START, body size, bright type; gone once two are picked
		var left: int = BCampaignSession.PICK_N - c.pick.size()
		var prompt: String = tr("Pick two operatives.") if c.pick.is_empty() else (tr("Pick %d more operative.") % left)
		var pl := BHqLook.text(prompt, Palette.body_medium(), UiTheme.font_px(UiTheme.BASE_SIZE), look.prompt_ink)
		pl.name = "Prompt"
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(pl)
	h.add_child(sv)
	return p


## The shared core's [card key, count] in the deck's own order (a key first seen first).
func _core_counts(c: BCampaignState) -> Array:
	var out: Array = []
	var idx: Dictionary = {}
	var any: BOperativeState = c.cand[0] if not c.cand.is_empty() else null
	if any == null:
		return out
	var sig_n: int = (gs.K.classes[any.cls] as BClassData).class_starter_deck.size()
	var core: Array = Array(gs.cr.starter_core).slice(0, maxi(0, gs.K.lv("starterSize") - sig_n))
	for k in core:
		var key: String = String(k)
		if not idx.has(key):
			idx[key] = out.size()
			out.append([key, 0])
		out[int(idx[key])][1] = int(out[int(idx[key])][1]) + 1
	return out


## A pick slot: the picked operative's class badge in an orange frame, or a dashed empty "+".
func _slot(c: BCampaignState, i: int) -> Control:
	var s := Control.new()
	s.name = "Slot%d" % (i + 1)
	s.custom_minimum_size = Vector2(look.slot_px, look.slot_px)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var px: float = look.slot_px
	if i < c.pick.size():
		var fr := Panel.new()
		fr.add_theme_stylebox_override("panel", BHqLook.box(look.tray_fill, look.picked_edge, look.edge_px, look.chip_corner))
		fr.set_anchors_preset(Control.PRESET_FULL_RECT)
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(fr)
		var bd: Control = BHqLook.class_badge(String(c.pick[i]), px - 12.0)
		bd.position = Vector2(6, 6)
		s.add_child(bd)
	else:
		s.draw.connect(func() -> void:
			var corners := [Vector2.ZERO, Vector2(px, 0), Vector2(px, px), Vector2(0, px), Vector2.ZERO]
			for k in 4:
				s.draw_dashed_line(corners[k], corners[k + 1], look.drop_edge, look.chip_outline_px, SLOT_GAP)
			var f: Font = Palette.display()
			var fs: int = UiTheme.font_px(UiTheme.TITLE)
			s.draw_string(f, Vector2(px * 0.5 - f.get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, px * 0.5 + fs * 0.35), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, look.drop_edge))
	return s



## START: the primary verb, a die-cut vinyl sticker (disabled, greyed, until two are picked).
func _start_button(armed: bool) -> Button:
	var b: VinylButton = VinylButton.new(tr("START"), VinylSticker.Fill.YELLOW, UiTheme.TITLE)
	b.name = "Move_start"
	b.set_meta("move", "start")
	b.disabled = not armed
	b.pressed.connect(func() -> void: intent.emit("start"))
	return b


## The payload card's kind color (the fight's program sticker colors, DefaceLook), so each payload reads as its own.
func _kind_col(card_key: String) -> Color:
	var d: BCardData = gs.K.card(card_key)
	return DefaceLook.shared().kind_color(d.kind if d != null else "")


## OP2: the class badge as a large hexagon in the class color with a paper border and the class glyph.
func _hex_badge(cls: String, px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = BHqLook.class_color(cls)
	var rl: RaidLook = RaidLook.shared()
	var gid: String = String(rl.class_glyphs.get(cls.to_upper(), ""))
	c.draw.connect(func() -> void:
		var ctr: Vector2 = Vector2(px, px) * 0.5
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for k in HEX_SIDES:
			var a: float = TAU * float(k) / float(HEX_SIDES) + TAU / float(HEX_SIDES * 2)
			outer.append(ctr + Vector2(cos(a), sin(a)) * px * 0.5)
			inner.append(ctr + Vector2(cos(a), sin(a)) * (px * 0.5 - HEX_BORDER))
		c.draw_colored_polygon(outer, look.edge)
		c.draw_colored_polygon(inner, col)
		RaidGlyphs.draw(c, rl, gid, ctr, px * 0.5, Palette.PAPER))
	return c


func _class_word(k: String) -> String:
	var d: Resource = gs.K.classes.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func _weapon_word(k: String) -> String:
	var d: Resource = gs.RK.weapons.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func _trait_word(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return TextDb.t(d, "display_name") if d != null else k
