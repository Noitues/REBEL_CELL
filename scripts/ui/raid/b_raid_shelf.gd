class_name BRaidShelf
extends PanelContainer
## SC5c: the raid's one bottom shelf (designer B5 hybrid, bottom left): a sticker sheet with a dark header strip (NOT PLACED +
## ITEMS n; FIELD SUPPLY / RESUPPLY with its note and the OFFERS / UPGRADES tabs; REROLL n cr; RAID BUDGET n) over two sections: the NOT PLACED tray (the pieces
## off the map, the held one as the IN HAND cut-out with its glyph dimmed) and the round's offers as pictogram tiles (short name, "N cr").
## An offer bought this round stays as a dashed BOUGHT cut-out; an offer the player cannot buy is dimmed with its cost
## marked and the rules' reason on hover, never hidden. Screen-anchored HUD: the tiles carry the rules' moves (meta "move")
## and the view registers them in `buttons`; a press is `intent` / `hold` upward (Signal Up). The INVENTORY chip, UNDO and
## SEND IT sit in their own column, outside the shelf (BRaidView).

const NODE_NAME := "Shelf"
## RH2: the supply section's tabs (the round's weapon and device offers, the round's upgrades), kept on the view.
const TAB_OFFERS := "offers"
const TAB_UPGRADES := "upgrades"
## The RAID BUDGET glyph (the raid's own purse, brought from the campaign credits; never "cr") and its size at the 1920 reference.
const BUDGET_ICON := StatIcon.RAIDS
const BUDGET_ICON_PX := 30.0
## The shelf at the 1920 reference (px): height, header strip, margin to the screen, the NOT PLACED section, a tile and its pitch.
const HEIGHT := 190.0
const HEADER_H := 44.0
const MARGIN := 14.0
const NOT_PLACED_W := 430.0
const TILE := Vector2(104, 60)
## RAIDUX1: the mark on an undocked weapon's tile: its words (a TextDb key, one short line so the weapon's icon stays
## visible), the full sentence on the tile's tip, lettering px at the 1920 reference.
const UNDOCKED_WORDS := "NOT DOCKED"  # TR
const UNDOCKED_TIP := "NOT DOCKED: WILL NOT FIRE"  # TR
const UNDOCKED_PX := 11.0
## The sticker's height over the tile's foot (px at the 1920 reference): one line of the lettering.
const UNDOCKED_H := 18.0
const PITCH := 138.0
const SIDE_PAD := 40.0
const MIN_RESUPPLY_W := 860.0
const MAX_W := 1578.0
const DIE_EDGE := 8.0
const ICON_PX := 40.0
const NAME_PX := 20
const COST_PX := 22
const CREDITS_PX := 26
const HEADER_PX := 26
## SC5h: the header notes (ITEMS n, before round 1) and the line under a tray tile (WEAPON . OWNER), readable at 1080p.
const CAPTION_PX := 20
const UNDER_PX := 21
## RS1b pass 10: the held piece's glyph in its IN HAND cut-out (alpha; the piece is on the cursor).
const HELD_GLYPH_ALPHA := 0.4
## The IN HAND cut-out's word (px at the 1920 reference), larger than the tile captions so it reads at 1080p (SC5f).
const IN_HAND_PX := 22
const DIVIDER_W := 3.0
## Judge raid_ig10 item 6: the gap between the header strip and a tile's top (px at the 1920 reference), and a column's
## width for its caption lines (the tile's pitch less a hair, so a name may run wider than its tile but never into the next).
const TILE_TOP := 12.0
const CAPTION_W := PITCH - 6.0
## A caption that is too wide steps its size down 1 px at a time to this share of its base size (never an ellipsis).
const FIT_MIN_SHARE := 0.8
## Judge raid_ig11 item 7: the NOT PLACED tray shows every piece its ITEMS count names. Its pad before the first tile, and
## the narrowest pitch it closes up to (the tile plus a hair) before it widens past NOT_PLACED_W.
const TRAY_PAD := 8.0
const TRAY_MIN_PITCH := 112.0
const SHORT_MAX := 9
const GENERIC_LAST: Array[String] = ["RIG", "RIFLE", "GUN", "CANNON"]
## RS1b pass 9 (judge raid_ig12: "the flat cream bar looks like a separate app; reskin it in the dark HUD glass,
## matching CO1"): the shelf is the HUD's glass with its cyan keyline; its captions are light ink on it.
const BACKING := BRewardLook.GLASS
const CAPTION_INK := Palette.TEXT_HI
const HEADER_BG := Palette.DESK_DARK
const FILL_VALUE := 0.62
const DIM_SAT := 0.35
const DIM_VAL := 0.6
const BOUGHT_ROT_DEG := -8.0
const DASH := 12.0

var view: BRaidView = null
var u: float = 1.0
## The offers bought this round, kept for the dashed cut-outs: "<kind>:<slot>" -> the offer's key (BRaidView keeps the memo).
var bought: Dictionary = {}
## RH2: the UPGRADES tab's content (BRaidView builds it; null = nothing to buy, no tab).
var upgrades: Control = null
var _offers_tab: Control = null
var _tab_buttons: Dictionary = {}


func _px(base: float) -> int:
	return maxi(9, roundi(base * u))


## The short name of an offer, upper case (the names pass; the full display name is on the tooltip): a long one keeps its
## last word (its first when the last is generic: RIG, RIFLE).
static func short_name(full: String) -> String:
	var n: String = full.to_upper()
	if n.length() <= SHORT_MAX:
		return n
	var words: PackedStringArray = n.split(" ", false)
	if words.size() < 2:
		return n
	return words[0] if GENERIC_LAST.has(words[words.size() - 1]) else words[words.size() - 1]


## The shelf's width at scale `p_u` for `tiles` offer tiles and the shop kind (a RESUPPLY keeps to its fewer tiles).
static func width_for(tiles: int, resupply: bool, p_u: float, pieces: int = 0) -> float:
	var w: float = tray_width(pieces) + DIVIDER_W + tiles * PITCH + SIDE_PAD
	return clampf(maxf(w, MIN_RESUPPLY_W if resupply else 0.0), 0.0, MAX_W) * p_u


## The NOT PLACED tray's tile pitch for `pieces` tiles (1920 reference px): PITCH while they fit NOT_PLACED_W, closed up
## to TRAY_MIN_PITCH before the tray widens. Pure.
static func tray_pitch(pieces: int) -> float:
	if pieces <= 0:
		return PITCH
	return clampf((NOT_PLACED_W - TRAY_PAD) / float(pieces), TRAY_MIN_PITCH, PITCH)


## The NOT PLACED tray's width for `pieces` tiles (1920 reference px): wide enough to show every one. Pure.
static func tray_width(pieces: int) -> float:
	return maxf(NOT_PLACED_W, TRAY_PAD + pieces * tray_pitch(pieces))


## Lays the shelf for raid state `s` (the round's offers), the view `v`'s pieces and held piece; returns its size.
func build(v: BRaidView, s: BRaidState, p_u: float, offers: int, resup: bool) -> Vector2:
	view = v
	u = p_u
	name = NODE_NAME
	_tab_buttons.clear()
	for ch in get_children():
		ch.queue_free()
	var edge: Color = BRewardLook.AMBER if resup else BRewardLook.LIME
	var sb := GlassPanel.new(BACKING, BHqLook.cyan(), false, false)
	sb.set_content_margin_all(0.0)
	add_theme_stylebox_override("panel", sb)
	var pcs: Array[Dictionary] = v.model.pieces()
	var unplaced: Array[Dictionary] = []
	for pc in pcs:
		if int(pc["at"]) < 0 or String(pc["id"]) == v.held:
			unplaced.append(pc)
	var shelf_w: float = width_for(offers, resup, u, unplaced.size())
	custom_minimum_size = Vector2(shelf_w, HEIGHT * u)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(_header(s, unplaced.size(), edge, resup))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	body.add_child(_not_placed(unplaced))
	var div := ColorRect.new()
	div.color = Color(BHqLook.cyan(), 0.45)
	div.custom_minimum_size = Vector2(DIVIDER_W * u, 0)
	body.add_child(div)
	_offers_tab = _supply(s)
	body.add_child(_offers_tab)
	if upgrades != null:
		body.add_child(upgrades)
	_show_tab(view.supply_tab if upgrades != null else TAB_OFFERS)
	_seam(pcs)
	return size


func _header(s: BRaidState, items: int, edge: Color, resup: bool) -> Control:
	var hd := PanelContainer.new()
	hd.name = "ShelfHeader"
	hd.custom_minimum_size = Vector2(0, HEADER_H * u)
	var hb: StyleBoxFlat = BRewardLook.box(HEADER_BG, HEADER_BG, 0.0, 3)
	hb.content_margin_left = 12.0 * u
	hb.content_margin_right = 14.0 * u
	hb.content_margin_top = 0.0
	hb.content_margin_bottom = 0.0
	hd.add_theme_stylebox_override("panel", hb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(10.0 * u))
	hd.add_child(row)
	var left := HBoxContainer.new()
	left.custom_minimum_size = Vector2((tray_width(items) + DIVIDER_W) * u - 12.0 * u, 0)
	left.add_theme_constant_override("separation", roundi(14.0 * u))
	row.add_child(left)
	var np := _lbl(tr("NOT PLACED"), Palette.display(), HEADER_PX, Palette.PAPER)
	np.name = "NotPlacedWord"
	left.add_child(np)
	left.add_child(_lbl(tr("ITEMS %d") % items, Palette.mono(), CAPTION_PX, Palette.TEXT_MID))
	var rule: int = s.lv.armory_rule
	var word: String = tr("SHOP") if rule == 0 else (tr("RESUPPLY") if resup else tr("FIELD SUPPLY"))
	var sw := _lbl(word, Palette.display(), HEADER_PX, edge)
	sw.name = "SupplyWord"
	row.add_child(sw)
	if rule != 0:
		var note: String = tr("round %d . no reroll") % int(s.d["round"]) if resup else tr("before round 1")
		row.add_child(_lbl(note, Palette.pencil(), CAPTION_PX, Palette.PAPER))
	if upgrades != null:
		row.add_child(_tabs())
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	if not resup:
		row.add_child(_reroll(s))
	row.add_child(_budget(int(s.d.get("credits", 0))))
	return hd


## RH2: the raid's own purse (the credits brought into the raid; the HUD's CREDITS is the campaign's bank): the budget glyph and
## "RAID BUDGET n" in one box, so the two numbers never read as one.
func _budget(n: int) -> Control:
	var box := HBoxContainer.new()
	box.name = "RaidBudget"
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	UiTip.note(box, tr("The raid budget: the credits you brought into this raid. Every purchase here comes out of it; what is left comes home. The CREDITS in the top bar is the campaign bank."))
	box.add_theme_constant_override("separation", roundi(8.0 * u))
	var gl := Control.new()
	gl.name = "BudgetGlyph"
	gl.custom_minimum_size = Vector2(BUDGET_ICON_PX, BUDGET_ICON_PX) * u
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gl.draw.connect(func() -> void: StatIcon.draw(gl, gl.size * 0.5, gl.size.x * 0.5, BUDGET_ICON, BRewardLook.LIME))
	box.add_child(gl)
	var word: Label = _lbl(tr("RAID BUDGET %d") % n, Palette.display(), CREDITS_PX, BRewardLook.LIME)
	word.name = "CreditsLeft"
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(word)
	return box


## RH2: the OFFERS / UPGRADES tabs of the supply section (glass chips; the open one lit).
func _tabs() -> Control:
	var tabs := HBoxContainer.new()
	tabs.name = "SupplyTabs"
	tabs.add_theme_constant_override("separation", roundi(8.0 * u))
	var upg_n: int = _chip_count()
	for pair in [[TAB_OFFERS, tr("OFFERS")], [TAB_UPGRADES, tr("UPGRADES %d") % upg_n]]:
		var b := Button.new()
		b.name = "Tab_" + String(pair[0])
		b.text = String(pair[1])
		b.toggle_mode = false
		b.add_theme_font_size_override("font_size", _px(CAPTION_PX))
		UiTip.note(b, tr("Upgrades for this stop: mods for your weapons, a RARE offer, FORTIFY a claimed site, TRAIN an operative.") if pair[0] == TAB_UPGRADES 			else tr("The round's weapon and device offers."))
		var which: String = String(pair[0])
		b.pressed.connect(func() -> void: _pick_tab(which))
		_tab_buttons[which] = b
		tabs.add_child(b)
	return tabs


func _chip_count() -> int:
	var grid: Node = upgrades.find_child("ShopCards", true, false) if upgrades != null else null
	return grid.get_child_count() if grid != null else 0


func _pick_tab(which: String) -> void:
	view.supply_tab = which
	_show_tab(which)


## Shows the open tab's content and lights its chip (the hidden tab's buttons stay registered in the view).
func _show_tab(which: String) -> void:
	if _offers_tab != null:
		_offers_tab.visible = which != TAB_UPGRADES
	if upgrades != null:
		upgrades.visible = which == TAB_UPGRADES
	for t in _tab_buttons.keys():
		GlassPanel.style_chip(_tab_buttons[t] as Button, BHqLook.cyan(), Palette.TEXT_HI, String(t) == which)


func _lbl(t: String, f: Font, base_px: float, col: Color) -> Label:
	var l: Label = BRewardLook.text(t, f, _px(base_px), col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _reroll(s: BRaidState) -> Button:
	var why: Dictionary = RaidPlan.why_reroll(s)
	var b := Button.new()
	b.name = "Move_reroll"
	b.text = tr("REROLL $%d") % RaidPlan.reroll_cost(s)
	b.flat = true
	b.set_meta("move", "reroll")
	b.disabled = not why.is_empty()
	UiTip.note(b, BWords.why(why) if not why.is_empty() else "")
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", _px(HEADER_PX))
	b.add_theme_color_override("font_color", BHqLook.cyan())
	b.add_theme_color_override("font_hover_color", BRewardLook.LIME)
	b.add_theme_color_override("font_disabled_color", Color(BHqLook.cyan(), 0.4))
	b.pressed.connect(func() -> void: view.intent.emit("reroll"))
	view.buttons["reroll"] = b
	return b


# ---------------------------------------------------------------- NOT PLACED

func _not_placed(pieces: Array[Dictionary]) -> Control:
	var sc := ScrollContainer.new()
	sc.name = "ItemTray"
	sc.custom_minimum_size = Vector2(tray_width(pieces.size()) * u, 0)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi((PITCH - CAPTION_W) * u))
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	sc.add_child(row)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(TRAY_PAD * u, 0)
	row.add_child(pad)
	if pieces.is_empty():
		var stub: Label = _lbl(tr("all placed"), Palette.pencil(), 19, Palette.TEXT_LO)
		stub.name = "AllPlaced"
		row.add_child(stub)
		return sc
	var cs_of: Dictionary = {}
	for po in view.model.posts():
		cs_of[int(po["oid"])] = String(po["cs"])
	for pc in pieces:
		row.add_child(_piece_col(pc, cs_of, tray_pitch(pieces.size()) - (PITCH - CAPTION_W)))
	return sc


## A piece of the tray: its tile (the hold button, `Hold_<id>`) and "WEAPON . OWNER" under it; the held one is the empty
## IN HAND cut-out with a yellow outline, the piece's glyph dimmed in it, and the owner's name.
func _piece_col(pc: Dictionary, cs_of: Dictionary, col_w: float) -> Control:
	var pid: String = String(pc["id"])
	var key: String = String(pc["key"])
	var is_dev: bool = String(pc["kind"]) == BRaidPlaceModel.DEVICE
	var held: bool = pid == view.held
	var col: Color = Palette.CRT_AMBER if is_dev else BRaidLook.weapon_color(view.gs.RK, key)
	var owner_cs: String = String(cs_of.get(int(pc["owner"]), ""))
	var full: String = _full_name(key, is_dev)
	var b := Button.new()
	b.name = "Hold_" + pid.replace(":", "_")
	b.toggle_mode = true
	b.button_pressed = held
	b.disabled = not view.model.planning()
	b.custom_minimum_size = TILE * u
	UiTip.note(b, "%s%s" % [full, "  .  " + owner_cs if owner_cs != "" else ""])
	if held:
		var cut: StyleBoxFlat = BRewardLook.box(Color(Palette.NOTE_YELLOW, 0.18), Palette.NOTE_YELLOW, 3.0 * u, 5)
		for sn in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(sn, cut)
		# RS1b pass 10 (judge raid_ig13 read the cut-out as an empty placeholder; coordinator ruling): the held piece's
		# glyph sits dimmed in its box (the piece itself rides the cursor), the IN HAND word along the box's foot
		var gsz := Vector2(ICON_PX, ICON_PX) * u
		var gl: Control = BHqLook.icon(view.gs.RK, key, is_dev, gsz, Color(Palette.PAPER, HELD_GLYPH_ALPHA))
		gl.name = "HeldGlyph"
		gl.position = Vector2((TILE.x * u - gsz.x) * 0.5, 4.0 * u)
		b.add_child(gl)
		var word: Label = _lbl(tr("IN HAND"), Palette.display(), IN_HAND_PX, Palette.NOTE_YELLOW)
		word.set_anchors_preset(Control.PRESET_FULL_RECT)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		b.add_child(word)
	else:
		_style_tile(b, col, false)
		_add_icon(b, key, is_dev, col, false)
		var stars: int = maxi(0, int(pc["st"]) - 1)
		if stars > 0:
			var sl: Label = BRewardLook.text(BHqLook.stars(int(pc["st"])), Palette.mono(), _px(14), BRewardLook.POWER_GOLD)
			sl.position = Vector2(4.0 * u, 0)
			b.add_child(sl)
	# RAIDUX1: a weapon off its slot does not fire: the sticker says so on its tile
	if not held and view.model.undocked().has(pid):
		var mark: PanelContainer = _undocked_mark()
		b.add_child(mark)
		mark.size = Vector2(TILE.x, UNDOCKED_H) * u
		mark.position = Vector2(0.0, (TILE.y - UNDOCKED_H) * u)
		UiTip.note(b, "%s\n%s" % [full, tr(UNDOCKED_TIP)])
	b.pressed.connect(func() -> void: view.hold("" if view.held == pid else pid))
	view.buttons["hold:" + pid] = b
	# Item 6: the weapon on the name line and its owner on the line under it, never "WEAPON . OWN..." on one line.
	if held:
		return _col(b, owner_cs, Palette.pencil(), UNDER_PX, CAPTION_INK, "", CAPTION_INK, col_w)
	return _col(b, short_name(full), Palette.pencil(), UNDER_PX, CAPTION_INK, owner_cs, Palette.TEXT_MID, col_w)


## RAIDUX1: the pink sticker over an undocked weapon's tile (the raid kit's pink fill and paper lettering, no new art).
func _undocked_mark() -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = "NotDocked"
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", BRewardLook.box(Palette.STICKER_PINK, Palette.PAPER, 2.0 * u, 3))
	var l: Label = BRewardLook.text(tr(UNDOCKED_WORDS), Palette.display(), _px(UNDOCKED_PX), Palette.NIGHT_SKY, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", 0)
	pc.clip_contents = true
	pc.add_child(l)
	return pc


## One column: the tile over a name line and an optional cost / sub line. The column is CAPTION_W wide with the tile
## centred; each caption is sized to fit that width (`fit_px`), never trimmed with an ellipsis.
func _col(tile: Control, name_text: String, name_font: Font, name_px: float, name_col: Color, sub: String, sub_col: Color,
		col_w: float = CAPTION_W) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size = Vector2(col_w * u, 0)
	var top := Control.new()
	top.name = "TileTop"
	top.custom_minimum_size = Vector2(0, TILE_TOP * u)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tile)
	v.add_child(_caption(name_text, name_font, name_px, name_col, col_w))
	if sub != "":
		v.add_child(_caption(sub, Palette.pencil(), COST_PX, sub_col, col_w))
	return v


func _caption(t: String, f: Font, base_px: float, col: Color, col_w: float) -> Label:
	var l: Label = BRewardLook.text(t, f, fit_px(t, f, _px(base_px), col_w * u), col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.custom_minimum_size = Vector2(col_w * u, 0)
	return l


## The largest size from `px` down to FIT_MIN_SHARE of it at which `t` in font `f` fits `width`; the floor if none does.
static func fit_px(t: String, f: Font, px: int, width: float) -> int:
	var floor_px: int = maxi(1, ceili(px * FIT_MIN_SHARE))
	var p: int = px
	while p > floor_px and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, p).x > width:
		p -= 1
	return p


func _full_name(key: String, is_dev: bool) -> String:
	var res: Resource = view.gs.RK.devices.get(key) if is_dev else view.gs.RK.weapons.get(key)
	return TextDb.t(res, "display_name") if res != null else key


# ---------------------------------------------------------------- the offers

func _supply(s: BRaidState) -> Control:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var row := HBoxContainer.new()
	row.name = "SupplyTiles"
	row.add_theme_constant_override("separation", roundi((PITCH - CAPTION_W) * u))
	sc.add_child(row)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(12.0 * u, 0)
	row.add_child(pad)
	var k: RaidContent = view.gs.RK
	var shop: Array = s.d.get("shop", [])
	for i in shop.size():
		if shop[i] != null:
			var key: String = String(shop[i])
			_offer(row, key, false, RaidRolls.weapon_cost(s, k, key), "buy:%d" % i, RaidPlan.why_buy(s, k, i))
		elif bought.has("w:%d" % i):
			row.add_child(_bought(String(bought["w:%d" % i]), false))
	var ds: Array = s.d.get("dshop", [])
	for i in ds.size():
		if ds[i] != null:
			var dk: String = String(ds[i])
			_offer(row, dk, true, RaidRolls.device_cost(s, k, dk), "dbuy:%d" % i, RaidPlan.why_dbuy(s, k, i))
		elif bought.has("d:%d" % i):
			row.add_child(_bought(String(bought["d:%d" % i]), true))
	return sc


func _offer(row: Control, key: String, is_dev: bool, cost: int, move: String, why: Dictionary) -> void:
	var col: Color = Palette.CRT_AMBER if is_dev else BRaidLook.weapon_color(view.gs.RK, key)
	var refused: bool = not why.is_empty()
	var b := Button.new()
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.disabled = refused
	b.custom_minimum_size = TILE * u
	var full: String = _full_name(key, is_dev)
	UiTip.note(b, BWords.why(why) if refused else "%s  %s" % [full, tr("$%d") % cost])
	_style_tile(b, col, refused)
	_add_icon(b, key, is_dev, col, refused)
	b.pressed.connect(func() -> void: view.intent.emit(move))
	view.buttons[move] = b
	var cost_col: Color = view.PENCIL_RED if refused else BHqLook.cyan()
	row.add_child(_col(b, short_name(full), Palette.display(), NAME_PX, CAPTION_INK, tr("$%d") % cost, cost_col))


## A bought offer: a dashed empty cut-out with a ghost pictogram, the BOUGHT stamp over it, the name grey and where the item went.
func _bought(key: String, is_dev: bool) -> Control:
	var tile := Control.new()
	tile.name = "Bought"
	tile.custom_minimum_size = TILE * u
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, tile.size).grow(-1.0)
		var d: float = DASH * u
		for x in range(0, int(r.size.x / d), 2):
			var x0: float = r.position.x + x * d
			var x1: float = minf(x0 + d, r.end.x)
			tile.draw_line(Vector2(x0, r.position.y), Vector2(x1, r.position.y), Palette.TEXT_LO, 2.0)
			tile.draw_line(Vector2(x0, r.end.y), Vector2(x1, r.end.y), Palette.TEXT_LO, 2.0)
		for y in range(0, int(r.size.y / d), 2):
			var y0: float = r.position.y + y * d
			var y1: float = minf(y0 + d, r.end.y)
			tile.draw_line(Vector2(r.position.x, y0), Vector2(r.position.x, y1), Palette.TEXT_LO, 2.0)
			tile.draw_line(Vector2(r.end.x, y0), Vector2(r.end.x, y1), Palette.TEXT_LO, 2.0))
	var ic: Control = BHqLook.icon(view.gs.RK, key, is_dev, Vector2(ICON_PX, ICON_PX) * u, Color(Palette.TEXT_LO, 0.6))
	ic.position = (TILE * u - ic.size) * 0.5
	tile.add_child(ic)
	var stamp: Label = BRewardLook.text(tr("BOUGHT"), Palette.display(), _px(17), BRewardLook.AMBER)
	stamp.add_theme_color_override("font_outline_color", Color(BACKING, 0.9))
	stamp.add_theme_constant_override("outline_size", 3)
	stamp.size = stamp.get_minimum_size()
	stamp.pivot_offset = stamp.size * 0.5
	stamp.rotation = deg_to_rad(BOUGHT_ROT_DEG)
	stamp.position = (TILE * u - stamp.size) * 0.5
	tile.add_child(stamp)
	var where: String = tr("to NOT PLACED") if is_dev else tr("to inventory")
	return _col(tile, short_name(_full_name(key, is_dev)), Palette.display(), NAME_PX, Palette.TEXT_LO, where, Palette.TEXT_LO)


func _style_tile(b: Button, col: Color, refused: bool) -> void:
	var fill: Color = Color.from_hsv(col.h, col.s, col.v * FILL_VALUE)
	if refused:
		fill = Color.from_hsv(col.h, col.s * DIM_SAT, col.v * DIM_VAL * FILL_VALUE)
	var edge: float = 5.0 * u
	b.add_theme_stylebox_override("normal", _tile_box(fill, BRewardLook.DIE_CUT, edge))
	b.add_theme_stylebox_override("hover", _tile_box(fill.lightened(0.12), BRewardLook.LIME, edge))
	b.add_theme_stylebox_override("pressed", _tile_box(fill, BRewardLook.LIME, edge))
	b.add_theme_stylebox_override("disabled", _tile_box(fill, Color(BRewardLook.DIE_CUT, 0.7 if refused else 1.0), edge))


func _tile_box(fill: Color, edge: Color, border: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = BRewardLook.box(fill, edge, border, 6)
	sb.shadow_color = Color(Palette.INK, 0.45)
	sb.shadow_size = maxi(1, roundi(2.0 * u))
	return sb


func _add_icon(b: Button, key: String, is_dev: bool, _col: Color, refused: bool) -> void:
	var sz := Vector2(ICON_PX, ICON_PX) * u
	var ic: Control = BHqLook.icon(view.gs.RK, key, is_dev, sz, Color(Palette.PAPER, 0.6 if refused else 1.0))
	ic.position = (TILE * u - sz) * 0.5
	b.add_child(ic)


## The seam for the pieces already on the map: their hold buttons (`hold:<id>`) and LIFT moves stay in `buttons` for the
## flow tests and bots (a player picks a placed piece up from the map, BRaidView.click_cell); never drawn.
func _seam(pieces: Array[Dictionary]) -> void:
	var seam := VBoxContainer.new()
	seam.name = "PlacedSeam"
	seam.visible = false
	add_child(seam)
	for pc in pieces:
		var pid: String = String(pc["id"])
		if int(pc["at"]) < 0 or view.buttons.has("hold:" + pid):
			continue
		var b := Button.new()
		b.name = "Hold_" + pid.replace(":", "_")
		b.toggle_mode = true
		b.disabled = not view.model.planning()
		b.pressed.connect(func() -> void: view.hold("" if view.held == pid else pid))
		view.buttons["hold:" + pid] = b
		seam.add_child(b)
		if view.model.planning():
			view.lift_button(seam, pid)
