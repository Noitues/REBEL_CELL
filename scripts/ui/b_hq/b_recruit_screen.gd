class_name BRecruitScreen
extends BWorkshopScreen
## SC1 Recruit (B-107 `hq_recruit.png`; designer: "like guildrun with portrait, details, etc, and a cost"): the recruit
## offers as portrait cards (bust, class badge, LV, the rolled traits with their one-line effects, the starter weapon)
## with a paper price tag; the picked one's CELL FILE (traits, starter weapon stats, what the class can learn, the crew
## after the hire); HIRE n cr; the crew strip with a dashed slot for the new one. Move: `recruit:CLASS` (the rules'
## refusals in words: credits, crew full, not on the map). States: free while short of crew places, else the recruit
## cost; can't afford (the HIRE sticker greys, the tag struck in red pencil); no offer (the empty board).

const CARD_W := 222.0
const CARD_H := 424.0
const CARD_Y := 96.0
const CARD_X := 168.0
const CARD_GAP := 18.0
const FILE_RECT := Rect2(920, 74, 344, 600)
const STRIP_Y := 590.0
const BUST_H := 190.0
const STRIP_BUST := Vector2(62, 70)
## A trait's effect on a card is clamped to this many lines (A-152); the cell file holds the full text.
const TRAIT_LINES := 2
const SLOT_W := 64.0
const SLOT_H := 34.0
## The empty board's card: its fill alpha, dash length, inner pad (px) and stamp tilt (deg).
const EMPTY_FILL_ALPHA := 0.55
const EMPTY_DASH := 10.0
const EMPTY_PAD := 14.0
const EMPTY_STAMP_TILT := -8.0

## The picked offer's class ("" = the first offer).
var picked: String = ""


func tab() -> String:
	return TAB_RECRUIT


func _title() -> String:
	return tr("RECRUIT")


func _subtitle() -> String:
	if gs != null and offers().is_empty():
		return tr("no one on the block wants in right now")
	return tr("someone on the block saw you hold: hire them")


func select_move(m: String) -> bool:
	if not m.begins_with("recruit:"):
		return false
	picked = m.trim_prefix("recruit:")
	refresh()
	return true


## The offers on the board (the rules' recruit pool; empty when every class is in the cell).
func offers() -> Array[BOperativeState]:
	var c: BCampaignState = gs.c
	if not c.rcand_on:
		return [] as Array[BOperativeState]
	return c.rcand


## The offer the CELL FILE shows (null = no offer).
func picked_offer() -> BOperativeState:
	var os: Array[BOperativeState] = offers()
	for o in os:
		if o.cls == picked:
			return o
	return os[0] if not os.is_empty() else null


## The HIRE move's refusal now ({} = legal), as the rules word it (preview == result: the same checks `recruit:` makes).
func hire_why(o: BOperativeState) -> Dictionary:
	var c: BCampaignState = gs.c
	if c.screen != BCampaignState.SCREEN_MAP:
		return {"ok": false, "why": BCampaignSession.WHY_SCREEN, "screen": c.screen}
	if not c.adv.is_empty():
		return {"ok": false, "why": BCampaignSession.WHY_ADVANCE}
	if not c.rcand_on or c.crew.size() >= gs.cr.op_classes.size():
		return {"ok": false, "why": BCampaignSession.WHY_CREW_FULL}
	if c.credits < gs.recruit_cost():
		return {"ok": false, "why": BCampaignSession.WHY_CREDITS, "need": gs.recruit_cost(), "have": c.credits}
	return {}


func _build_page(p: Control) -> void:
	var os: Array[BOperativeState] = offers()
	var sel: BOperativeState = picked_offer()
	if os.is_empty():
		_empty_card(p)
	var x: float = CARD_X
	for o in os:
		_card(p, o, Vector2(x, CARD_Y), sel != null and o.cls == sel.cls)
		x += CARD_W + CARD_GAP
	if sel != null:
		_file(p, sel)
	_strip(p, sel)


## Critic UI r1 (HQ): no offer: an empty die-cut card in the first slot (dashed outline), the stamp and the reason in
## grease pencil, instead of a sentence floating on the backdrop.
func _empty_card(p: Control) -> void:
	var box := Control.new()
	box.name = "EmptyBoard"
	box.position = Vector2(CARD_X, CARD_Y)
	box.size = Vector2(CARD_W, CARD_H)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		box.draw_rect(Rect2(Vector2.ZERO, box.size), Color(BHqLook.CARD, EMPTY_FILL_ALPHA))
		var c := [Vector2.ZERO, Vector2(box.size.x, 0), box.size, Vector2(0, box.size.y), Vector2.ZERO]
		for i in 4:
			box.draw_dashed_line(c[i], c[i + 1], BHqLook.CARD_EDGE, BHqLook.EDGE_PX, EMPTY_DASH))
	p.add_child(box)
	var st := RubberStamp.new(tr("NO OFFER"), Palette.END_STAMP_RED, UiTheme.TITLE, EMPTY_STAMP_TILT)
	st.name = "EmptyStamp"
	st.position = Vector2(EMPTY_PAD, CARD_H * 0.36)
	box.add_child(st)
	var why := PencilNote.new(tr("every class is
in the cell"), Palette.PENCIL_PLAN, -0.04)
	why.name = "EmptyWhy"
	why.position = Vector2(EMPTY_PAD, CARD_H * 0.6)
	box.add_child(why)


func _card(p: Control, o: BOperativeState, at: Vector2, on: bool) -> void:
	var col: Color = BHqLook.class_color(o.cls)
	var b := Button.new()
	b.name = "Offer_" + o.cls
	b.position = at
	b.size = Vector2(CARD_W, CARD_H)
	b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE if on else BHqLook.CARD_EDGE, BHqLook.RING_PX if on else BHqLook.EDGE_PX))
	b.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE, BHqLook.RING_PX))
	b.add_theme_stylebox_override("pressed", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE, BHqLook.RING_PX))
	var cls: String = o.cls
	b.pressed.connect(func() -> void:
		picked = cls
		refresh())
	p.add_child(b)
	var face := BHqLook.bust(o.cls, o.cs, Vector2(CARD_W - 16.0, BUST_H))
	face.position = Vector2(8, 8)
	b.add_child(face)
	var band := ColorRect.new()
	band.color = col
	band.position = Vector2(8, 8 + BUST_H)
	band.size = Vector2(CARD_W - 16.0, 3)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var tag_nm := PanelContainer.new()
	tag_nm.name = "NameTag_" + o.cls
	tag_nm.add_theme_stylebox_override("panel", _tag_box())
	tag_nm.position = Vector2(8, 8 + BUST_H - 34.0)
	tag_nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_nm.add_child(BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.INK))
	b.add_child(tag_nm)
	var cl := BHqLook.text(class_word(o.cls).to_upper(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), col)
	cl.position = Vector2(14, BUST_H + 16.0)
	b.add_child(cl)
	var lv := BHqLook.text(tr("LV %d") % o.lv, Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	lv.position = Vector2(CARD_W - 60.0, BUST_H + 10.0)
	b.add_child(lv)
	var v := VBoxContainer.new()
	v.position = Vector2(14, BUST_H + 42.0)
	v.size = Vector2(CARD_W - 28.0, 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	for k in o.traits:
		var tw: Array = talent_words(k)
		v.add_child(BHqLook.text("+ " + String(tw[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI))
		var ef := BHqLook.text(String(tw[1]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		ef.custom_minimum_size.x = CARD_W - 28.0
		ef.max_lines_visible = TRAIT_LINES
		ef.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(ef)
	var wy: float = CARD_H - 48.0
	var wx: float = 12.0
	for wk in o.starters:
		b.add_child(_weapon_tile(String(wk), Vector2(wx, wy)))
		wx += SLOT_W + 6.0
	var empty := Panel.new()
	empty.name = "EmptySlot"
	empty.add_theme_stylebox_override("panel", BHqLook.box(Palette.CLEAR, Palette.TEXT_LO, 1.0, 3))
	empty.position = Vector2(wx, wy)
	empty.size = Vector2(CARD_W - 12.0 - wx, SLOT_H)
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var et := BHqLook.text(tr("EMPTY"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO)
	et.position = Vector2(8, 8)
	empty.add_child(et)
	b.add_child(empty)
	# the paper price tag, struck in red pencil when the credits do not cover it
	var cost: int = gs.recruit_cost()
	var tag := PanelContainer.new()
	tag.name = "Price_" + o.cls
	tag.add_theme_stylebox_override("panel", BHqLook.box(Palette.PAPER, Palette.INK, 1.0, 3))
	tag.position = at + Vector2(CARD_W - 86.0, -14.0)
	tag.rotation = -0.06
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.custom_minimum_size = TAG_MIN
	var pt := BHqLook.text(tr("FREE") if cost == 0 else tr("%d cr") % cost, Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.INK)
	tag.add_child(pt)
	p.add_child(tag)
	if gs.c.credits < cost:
		var strike := PencilNote.new("~~~~~", Palette.PENCIL_THREAT, -0.1)
		strike.position = tag.position + Vector2(2, 4)
		p.add_child(strike)
	var badge: Control = BHqLook.class_badge(o.cls, 36.0)
	badge.name = "Badge_" + o.cls
	badge.position = at + Vector2(-10, -14)
	p.add_child(badge)


## The name tag's paper, with room round the lettering.
static func _tag_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = BHqLook.box(Palette.PAPER, Palette.INK, 1.0, 2)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 2.0
	return sb


## A starter weapon's tile: its pictogram and its stars (the plates' weapon row).
func _weapon_tile(k: String, at: Vector2) -> Control:
	var t := Panel.new()
	t.name = "Weapon_" + k
	t.add_theme_stylebox_override("panel", BHqLook.box(Palette.PAPER, Palette.PAPER, 0.0, 3))
	t.position = at
	t.size = Vector2(SLOT_W, SLOT_H)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.tooltip_text = weapon_name(k)
	var ic: Control = BHqLook.icon(gs.RK, k, false, Vector2(24, 24), Palette.INK)
	ic.position = Vector2(4, 5)
	t.add_child(ic)
	var st := BHqLook.text(BHqLook.stars(1), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.RESIST_GOLD.darkened(0.2))
	st.position = Vector2(32, 6)
	t.add_child(st)
	return t


func _file(p: Control, o: BOperativeState) -> void:
	var f := Panel.new()
	f.name = "CellFile"
	f.position = FILE_RECT.position
	f.size = FILE_RECT.size
	f.rotation = 0.012
	f.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.MANILA, BHqLook.MANILA.darkened(0.2), 1.0, 2))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	var v := VBoxContainer.new()
	v.position = Vector2(20, 14)
	v.size = Vector2(FILE_RECT.size.x - 40.0, 0)
	v.add_theme_constant_override("separation", 3)
	f.add_child(v)
	var ink := BHqLook.MANILA_INK
	var small: int = UiTheme.font_px(UiTheme.CAPTION)
	v.add_child(BHqLook.text(tr("CELL FILE  .  RECRUIT"), Palette.paper(), small, ink))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), ink))
	head.add_child(BHqLook.text(tr("%s . LV%d") % [class_word(o.cls).to_upper(), o.lv], Palette.paper_bold(), UiTheme.font_px(UiTheme.BODY), ink))
	v.add_child(head)
	var cd: BClassData = gs.K.classes.get(o.cls)
	if cd != null:
		v.add_child(_wrapped(TextDb.t(cd, "raid_role_text"), Palette.paper(), small, ink))
	v.add_child(HSeparator.new())
	v.add_child(BHqLook.text(tr("TRAITS (rolled)"), Palette.paper(), small, ink))
	for k in o.traits:
		var tw: Array = talent_words(k)
		v.add_child(BHqLook.text(String(tw[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), ink))
		v.add_child(_wrapped(String(tw[1]), Palette.paper(), small, ink))
	v.add_child(HSeparator.new())
	v.add_child(BHqLook.text(tr("STARTER WEAPON"), Palette.paper(), small, ink))
	for k in o.starters:
		var w: BWeaponData = gs.RK.weapons.get(k)
		v.add_child(BHqLook.text(weapon_name(k).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), ink))
		if w != null:
			v.add_child(_wrapped(tr("DMG %s . %s shots . reach %s") % [_num(w.damage), _num(w.shots), _num(w.reach)], Palette.paper(), small, ink))
	v.add_child(HSeparator.new())
	v.add_child(BHqLook.text(tr("CAN LEARN (see TALENTS)"), Palette.paper(), small, ink))
	var own: PackedStringArray = PackedStringArray()
	var any_n: int = 0
	var keys: Array = gs.RK.talents.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		var td: BTalentData = gs.RK.talents[k]
		if td.class_id == "":
			any_n += 1
		elif td.class_id.to_upper() == o.cls.to_upper():
			own.append(TextDb.t(td, "display_name").to_upper())
	v.add_child(_wrapped(" . ".join(own) if not own.is_empty() else tr("no class talents"), Palette.display(), UiTheme.font_px(UiTheme.BODY),
		BHqLook.class_color(o.cls).darkened(0.35)))
	v.add_child(BHqLook.text(tr("+ %d talents any class can learn") % any_n, Palette.paper(), small, ink))
	v.add_child(HSeparator.new())
	var c: BCampaignState = gs.c
	var places: int = gs.K.lv("crewPlaces")
	var after := HBoxContainer.new()
	var al := BHqLook.text(tr("crew after hire"), Palette.paper(), UiTheme.font_px(UiTheme.BODY), ink)
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	after.add_child(al)
	after.add_child(BHqLook.text("%d / %d" % [c.crew.size() + 1, places], Palette.display(), UiTheme.font_px(UiTheme.HEADING), ink))
	v.add_child(after)
	v.add_child(_wrapped(tr("short of the crew places: the hire is free") if gs.recruit_cost() == 0
		else tr("at the crew places: the recruit cost applies"), Palette.paper(), small, ink))
	var cost: int = gs.recruit_cost()
	var label: String = tr("HIRE  FREE") if cost == 0 else tr("HIRE  %d cr") % cost
	move_sticker(p, label, "recruit:" + o.cls, hire_why(o), FILE_RECT.position + Vector2(70, FILE_RECT.size.y - 70.0))


func _strip(p: Control, sel: BOperativeState) -> void:
	var c: BCampaignState = gs.c
	var cap := BHqLook.text(tr("CREW  %d / %d places") % [c.crew.size(), gs.K.lv("crewPlaces")], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		PaletteSkins.chrome(Palette.NET_CYAN))
	cap.position = Vector2(CARD_X, STRIP_Y - 22.0)
	p.add_child(cap)
	var x: float = CARD_X
	for o in c.crew:
		var face := BHqLook.bust(o.cls, o.cs, STRIP_BUST)
		face.position = Vector2(x, STRIP_Y)
		p.add_child(face)
		var ring := Panel.new()
		ring.add_theme_stylebox_override("panel", _ring(BHqLook.class_color(o.cls)))
		ring.position = face.position
		ring.size = STRIP_BUST
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(ring)
		var nm := BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
		nm.position = Vector2(x + STRIP_BUST.x + 6.0, STRIP_Y + 14.0)
		p.add_child(nm)
		var sub := BHqLook.text(tr("%s LV%d") % [class_word(o.cls).to_upper(), o.lv], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
			BHqLook.class_color(o.cls))
		sub.position = Vector2(x + STRIP_BUST.x + 6.0, STRIP_Y + 40.0)
		p.add_child(sub)
		x += 150.0
	if sel != null:
		var slot := Panel.new()
		slot.name = "NewSlot"
		var sb := BHqLook.box(Palette.CLEAR, BHqLook.ACTIVE, 2.0, 0)
		slot.add_theme_stylebox_override("panel", sb)
		slot.position = Vector2(x, STRIP_Y)
		slot.size = STRIP_BUST
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(slot)
		var plus := BHqLook.text("+", Palette.display(), UiTheme.font_px(UiTheme.HEADING), BHqLook.ACTIVE)
		plus.position = Vector2(x + 24.0, STRIP_Y + 14.0)
		p.add_child(plus)
		var nn := BHqLook.text(sel.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), BHqLook.ACTIVE)
		nn.position = Vector2(x + STRIP_BUST.x + 6.0, STRIP_Y + 24.0)
		p.add_child(nn)


static func _ring(col: Color) -> StyleBoxFlat:
	return BHqLook.box(Palette.CLEAR, col, 2.0, 0)


static func _wrapped(t: String, font: Font, px: int, col: Color) -> Label:
	var l := BHqLook.text(t, font, px, col, true)
	l.custom_minimum_size.x = FILE_RECT.size.x - 40.0
	return l


static func _num(n: int) -> String:
	return "-" if n < 0 else str(n)
