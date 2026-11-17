class_name BTalentsScreen
extends BWorkshopScreen
## SC1 Talents + dossier (B-107 `hq_talents.png`; designer: "Talents do not need to be a tree, but can just be what the
## operative has. We can have a dossier that shows all the possible things each operative could have for player
## planning."): the operative's big card (bust, class, level, traits, talents, weapons; "n picks waiting"), HAS (its
## traits and talents, OWNED), LEVEL UP: PICK 1 (the first waiting offer, the picked one circled, TAKE <name>), and the
## DOSSIER (one tab per operative, planning only): the class's own talents and every any-class talent with its one-line
## effect, the owned ticked, today's offers circled. Move: `talent:OP@I`, taken at a raid's aftermath (elsewhere the
## sticker greys with the reason). States: no pick waiting (the LEVEL UP row hidden), a pick waiting.

const CARD := Rect2(160, 70, 226, 420)
const BUST_H := 200.0
const HEAD_Y := 86.0
const HAS_X := 404.0
const HAS_Y := 126.0
const HAS_W := 340.0
const PICK_X := 760.0
const PICK_W := 510.0
## A paper card at its widest (the plates' cards, about 1.6 x the first pass); narrower when a row holds more of them.
const SMALL := Vector2(166, 176)
const CARD_MIN_W := 104.0
const EFFECT_LINES := 3
const DOSSIER := Rect2(404, 368, 866, 322)
const TAB := Vector2(96, 26)
const COLS := 4
## A dossier entry's clip box height (name + one effect line, px).
const ENTRY_H := 43.0
## A dossier effect shows this many lines in the small text (A-152; critic UI r1: one line, so every row keeps a clear
## gap under it; the full effect is the entry's tooltip).
const ENTRY_LINES := 1
## The effect line's top in its entry (px under the name).
const ENTRY_EFFECT_Y := 18.0

## View selections: the operative shown, the picked offer (index in its first waiting offer) and the dossier's tab.
var shown: int = -1
var pick: int = 0
var dossier: int = -1


func tab() -> String:
	return TAB_TALENTS


func _title() -> String:
	return tr("TALENTS")


func _subtitle() -> String:
	var o: BOperativeState = shown_op()
	return tr("what %s has, and everything %s could get") % [o.cs.to_upper(), o.cs.to_upper()] if o != null else ""


func select_move(m: String) -> bool:
	if not m.begins_with("talent:"):
		return false
	var b: String = m.trim_prefix("talent:")
	shown = int(b.get_slice("@", 0))
	pick = int(b.get_slice("@", 1))
	dossier = shown
	refresh()
	return true


## The operative shown: the picked one, else the first with a pick waiting, else the first of the crew.
func shown_op() -> BOperativeState:
	var c: BCampaignState = gs.c
	if c.op(shown) != null:
		return c.op(shown)
	for o in c.crew:
		if not o.offers.is_empty():
			return o
	return c.crew[0] if not c.crew.is_empty() else null


## The TAKE move's refusal now ({} = legal): talent picks are an aftermath move.
func take_why(o: BOperativeState) -> Dictionary:
	if gs.c.screen != BCampaignState.SCREEN_AFTER:
		return {"ok": false, "why": BCampaignRaid.WHY_TALENT, "rule": "after_only"}
	if o.offers.is_empty():
		return {"ok": false, "why": BCampaignRaid.WHY_TALENT}
	return {}


func _build_page(p: Control) -> void:
	var o: BOperativeState = shown_op()
	if o == null:
		return
	shown = o.id
	_crew_tabs(p, o)
	_card(p, o)
	_has(p, o)
	_level_up(p, o)
	_dossier(p, gs.c.op(dossier) if gs.c.op(dossier) != null else o)


## The crew as small name chips over the big card (pick whose talents are shown).
func _crew_tabs(p: Control, o: BOperativeState) -> void:
	var h := HBoxContainer.new()
	h.position = Vector2(CARD.position.x, CARD.end.y + 8.0)
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)
	for q in gs.c.crew:
		var b := Button.new()
		b.name = "Op_%d" % q.id
		b.text = q.cs.to_upper() + ("  !" if not q.offers.is_empty() else "")
		b.add_theme_font_override("font", Palette.display())
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
		var on: bool = q.id == o.id
		b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.ACTIVE if on else BHqLook.GLASS, BHqLook.class_color(q.cls), 1.0, 3))
		b.add_theme_color_override("font_color", Palette.INK if on else Palette.TEXT_HI)
		var qid: int = q.id
		b.pressed.connect(func() -> void:
			shown = qid
			dossier = qid
			pick = 0
			refresh())
		h.add_child(b)


func _card(p: Control, o: BOperativeState) -> void:
	var col: Color = BHqLook.class_color(o.cls)
	var card := Panel.new()
	card.name = "OpCard"
	card.position = CARD.position
	card.size = CARD.size
	card.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.CARD, BHqLook.CARD_EDGE, BHqLook.EDGE_PX))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(card)
	var face := BHqLook.bust(o.cls, o.cs, Vector2(CARD.size.x - 16.0, BUST_H))
	face.position = Vector2(8, 8)
	card.add_child(face)
	var band := ColorRect.new()
	band.color = col
	band.position = Vector2(8, 8 + BUST_H)
	band.size = Vector2(CARD.size.x - 16.0, 3)
	card.add_child(band)
	var nm := BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)
	nm.position = Vector2(12, BUST_H + 12.0)
	card.add_child(nm)
	var lv := BHqLook.text(tr("LV %d") % o.lv, Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	lv.position = Vector2(CARD.size.x - 64.0, BUST_H + 16.0)
	card.add_child(lv)
	var cl := BHqLook.text(class_word(o.cls).to_upper(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), col)
	cl.position = Vector2(12, BUST_H + 48.0)
	card.add_child(cl)
	var v := VBoxContainer.new()
	v.position = Vector2(12, BUST_H + 68.0)
	v.size = Vector2(CARD.size.x - 24.0, 0)
	v.add_theme_constant_override("separation", 1)
	card.add_child(v)
	for k in o.traits:
		v.add_child(BHqLook.text("+ " + String(talent_words(k)[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI))
	for k in o.tal:
		v.add_child(BHqLook.text("* " + String(talent_words(k)[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.RESIST_GOLD))
	var ws: PackedStringArray = PackedStringArray()
	for k in o.starters:
		ws.append(weapon_name(k))
	v.add_child(BHqLook.text(", ".join(ws), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
	var waiting: int = o.offers.size()
	var lvl := BHqLook.text(tr("LEVEL %d . %d pick waiting") % [o.lv, waiting] if waiting > 0 else tr("LEVEL %d . no pick waiting") % o.lv,
		Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.PENCIL_PLAN if waiting > 0 else Palette.TEXT_MID)
	lvl.name = "PickState"
	lvl.position = Vector2(CARD.position.x, CARD.end.y + 40.0)
	p.add_child(lvl)
	var sub := BHqLook.text(tr("a pick at every level up; picks are drawn from the dossier"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION),
		Palette.TEXT_MID, true)
	sub.position = Vector2(CARD.position.x, CARD.end.y + 68.0)
	sub.size = Vector2(CARD.size.x + 10.0, 0)
	p.add_child(sub)


func _has(p: Control, o: BOperativeState) -> void:
	var cap := BHqLook.text(tr("%s HAS") % o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)
	cap.position = Vector2(HAS_X, HEAD_Y)
	p.add_child(cap)
	var owned: Array = []
	for k in o.traits:
		owned.append([k, tr("TRAIT")])
	for k in o.tal:
		owned.append([k, tr("TALENT")])
	if owned.is_empty():
		var none := BHqLook.text(tr("nothing yet"), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
		none.position = Vector2(HAS_X, HAS_Y + 10.0)
		p.add_child(none)
		return
	var w: float = clampf((HAS_W - (owned.size() - 1) * 8.0) / owned.size(), CARD_MIN_W, SMALL.x)
	var x: float = HAS_X
	for it in owned:
		var c := _paper(p, String(it[0]), String(it[1]), Vector2(x, HAS_Y), Vector2(w, SMALL.y), false)
		var stamp := BHqLook.text(tr("OWNED"), Palette.display(), UiTheme.font_px(UiTheme.BODY), BHqLook.ACTIVE)
		var sb := PanelContainer.new()
		sb.add_theme_stylebox_override("panel", BHqLook.box(Palette.INK, Palette.PAPER, 2.0, 6))
		sb.add_child(stamp)
		sb.position = Vector2(w - 70.0, SMALL.y - 30.0)
		sb.rotation = -0.05
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(sb)
		x += w + 8.0


## A paper talent card (kind line, name, effect), a button when `pickable`.
func _paper(p: Control, k: String, kind_word: String, at: Vector2, sz: Vector2, pickable: bool, on: bool = false) -> Control:
	var tw: Array = talent_words(k)
	var c: Control = Button.new() if pickable else Panel.new()
	c.name = ("Pick_" if pickable else "Has_") + k
	c.position = at
	c.size = sz
	var edge: Color = Palette.PENCIL_PLAN if on else Palette.PAPER_ALT
	var sb: StyleBoxFlat = BHqLook.box(Palette.PAPER, edge, BHqLook.RING_PX if on else 1.0, 2)
	if pickable:
		c.add_theme_stylebox_override("normal", sb)
		c.add_theme_stylebox_override("hover", BHqLook.box(Palette.PAPER, Palette.PENCIL_PLAN, 2.0, 2))
		c.add_theme_stylebox_override("pressed", sb)
	else:
		c.add_theme_stylebox_override("panel", sb)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	var td: BTalentData = gs.RK.talents.get(k)
	var who: String = td.class_id.to_upper() if td != null and td.class_id != "" else tr("any class")
	var corner := ColorRect.new()
	corner.color = BHqLook.class_color(td.class_id) if td != null and td.class_id != "" else BHqLook.cyan()
	corner.position = Vector2(sz.x - 30.0, 0)
	corner.size = Vector2(30, 12)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(corner)
	var kl := BHqLook.text(("%s . %s" % [kind_word, who]) if sz.x >= 150.0 else kind_word, Palette.paper(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	kl.position = Vector2(8, 8)
	kl.size = Vector2(sz.x - 42.0, 0)
	kl.clip_text = true
	kl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.add_child(kl)
	var nm := BHqLook.text(String(tw[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	nm.position = Vector2(8, 28)
	nm.size = Vector2(sz.x - 16.0, 0)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.size = Vector2(sz.x - 16.0, 0)
	c.add_child(nm)
	var ef := BHqLook.text(String(tw[1]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK, true)
	ef.position = Vector2(8, 58)
	ef.size = Vector2(sz.x - 16.0, sz.y - 100.0)
	ef.clip_text = true
	ef.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ef.max_lines_visible = EFFECT_LINES
	ef.size = Vector2(sz.x - 16.0, sz.y - 100.0)
	c.add_child(ef)
	return c


func _level_up(p: Control, o: BOperativeState) -> void:
	if o.offers.is_empty():
		return
	var first: Array = o.offers[0]
	pick = clampi(pick, 0, maxi(0, first.size() - 1))
	var cap := BHqLook.text(tr("LEVEL UP: PICK 1"), Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.PENCIL_PLAN)
	cap.name = "LevelUp"
	cap.position = Vector2(PICK_X, HEAD_Y)
	p.add_child(cap)
	var w: float = clampf((PICK_W - (first.size() - 1) * 8.0) / maxf(1.0, first.size()), CARD_MIN_W, SMALL.x)
	var x: float = PICK_X
	for i in first.size():
		var k: String = String((first[i] as Dictionary)["k"])
		var c: Control = _paper(p, k, tr("TALENT"), Vector2(x, HAS_Y), Vector2(w, SMALL.y), true, i == pick)
		var ii: int = i
		(c as Button).pressed.connect(func() -> void:
			pick = ii
			refresh())
		x += w + 8.0
	var kp: String = String((first[pick] as Dictionary)["k"])
	move_sticker(p, tr("TAKE %s") % String(talent_words(kp)[0]).to_upper(), "talent:%d@%d" % [o.id, pick], take_why(o),
		Vector2(PICK_X + 110.0, HAS_Y + SMALL.y + 8.0))


func _dossier(p: Control, o: BOperativeState) -> void:
	var x: float = DOSSIER.position.x + 16.0
	for q in gs.c.crew:
		var t := Button.new()
		t.name = "Dossier_%d" % q.id
		t.text = q.cs.to_upper()
		t.position = Vector2(x, DOSSIER.position.y - TAB.y + 2.0)
		t.size = TAB
		var on: bool = q.id == o.id
		t.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.MANILA if on else BHqLook.MANILA.darkened(0.25), BHqLook.MANILA.darkened(0.3), 1.0, 4))
		t.add_theme_color_override("font_color", Palette.INK)
		t.add_theme_font_override("font", Palette.display())
		var qid: int = q.id
		t.pressed.connect(func() -> void:
			dossier = qid
			refresh())
		p.add_child(t)
		x += TAB.x + 6.0
	var f := Panel.new()
	f.name = "Dossier"
	f.position = DOSSIER.position
	f.size = DOSSIER.size
	f.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.MANILA, BHqLook.MANILA.darkened(0.2), 1.0, 2))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	var ink: Color = BHqLook.MANILA_INK
	var head := BHqLook.text(tr("DOSSIER . %s . %s") % [o.cs.to_upper(), class_word(o.cls).to_upper()], Palette.display(), UiTheme.font_px(UiTheme.TITLE), ink)
	head.position = Vector2(14, 8)
	f.add_child(head)
	var own: Array = []
	var anyk: Array = []
	var keys: Array = gs.RK.talents.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		var td: BTalentData = gs.RK.talents[k]
		if td.class_id == "":
			anyk.append(String(k))
		elif td.class_id.to_upper() == o.cls.to_upper():
			own.append(String(k))
	var sub := BHqLook.text(tr("every talent %s could get: %d %s + %d any class . planning only") % [o.cs.to_upper(), own.size(),
		class_word(o.cls), anyk.size()], Palette.paper(), UiTheme.font_px(UiTheme.CAPTION), ink)
	sub.position = Vector2(DOSSIER.size.x - sub.get_minimum_size().x - 14.0, 14)
	f.add_child(sub)
	var offered: Array = []
	for off in o.offers:
		for x2 in off:
			offered.append(String((x2 as Dictionary)["k"]))
	var left := BHqLook.text(tr("%s ONLY") % class_word(o.cls).to_upper(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.class_color(o.cls).darkened(0.3))
	left.position = Vector2(14, 40)
	f.add_child(left)
	var y: float = 54.0
	for k in own:
		_entry(f, k, Vector2(14, y), 200.0, o, offered)
		y += ENTRY_H
	var right := BHqLook.text(tr("ANY CLASS"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.THREAT_ROUTE)
	right.position = Vector2(234, 40)
	f.add_child(right)
	var col_w: float = (DOSSIER.size.x - 248.0) / COLS
	var rows: int = ceili(anyk.size() / float(COLS))
	var row_h: float = minf(ENTRY_H, (DOSSIER.size.y - 62.0) / maxf(1.0, rows))
	for n in anyk.size():
		var at := Vector2(234 + (n % COLS) * col_w, 54.0 + floori(n / float(COLS)) * row_h)
		_entry(f, String(anyk[n]), at, col_w - 8.0, o, offered)


func _entry(f: Control, k: String, at: Vector2, w: float, o: BOperativeState, offered: Array) -> void:
	var tw: Array = talent_words(k)
	var has: bool = o.tal.has(k)
	var nm := BHqLook.text(String(tw[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.BODY),
		Palette.GAIN_INK if has else BHqLook.MANILA_INK)
	nm.name = "Name"
	# each entry is clipped to its column (a long effect line never runs into the next column)
	var cell := Control.new()
	cell.name = "Entry_" + k
	cell.position = at
	cell.size = Vector2(w, ENTRY_H)
	cell.clip_contents = true
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(cell)
	cell.add_child(nm)
	var ef := BHqLook.text(String(tw[1]), Palette.body(), maxi(9, int(UiTheme.font_px(UiTheme.CAPTION) * 0.85)), BHqLook.MANILA_INK, true)
	ef.name = "Effect"
	ef.position = Vector2(0, ENTRY_EFFECT_Y)
	ef.size = Vector2(w, 0)
	ef.max_lines_visible = ENTRY_LINES
	ef.autowrap_mode = TextServer.AUTOWRAP_OFF
	ef.clip_text = true
	ef.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ef.size = Vector2(w, 0)
	cell.add_child(ef)
	cell.tooltip_text = String(tw[1])
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	if has:
		var tick := Control.new()
		tick.name = "Tick"
		tick.size = Vector2(14, 12)
		tick.position = Vector2(nm.get_minimum_size().x + 6.0, 3)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.draw.connect(func() -> void:
			tick.draw_polyline(PackedVector2Array([Vector2(1, 6), Vector2(5, 10), Vector2(13, 1)]), Palette.GAIN_INK, 2.5))
		cell.add_child(tick)
	if offered.has(k):
		var ring := Panel.new()
		ring.name = "Offered_" + k
		ring.add_theme_stylebox_override("panel", BHqLook.box(Palette.CLEAR, Palette.VERDICT_INK_ORANGE, 2.0, 14))
		ring.position = at - Vector2(5, 3)
		ring.size = Vector2(minf(w, nm.get_minimum_size().x + 12.0), 24)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(ring)
