class_name BDossierScreen
extends BWorkshopScreen
## PTH1 HQ8: the DOSSIER, the HQ's reference book (the old TALENTS door): one tab per kind of thing the cell meets, built
## from the content data alone (nothing is state): OPERATIVES (classes, traits), TALENTS, WEAPONS, STICKERS (the netrun
## cards), IMPLANTS. A scrolled grid of paper entries, each its name, its kind and its rule text. The view keeps one
## selection: the tab. A crew member's own talents are still on the CREW file in the HQ.

const KIND_OPERATIVES := "operatives"
const KIND_TALENTS := "talents"
const KIND_WEAPONS := "weapons"
const KIND_STICKERS := "stickers"
const KIND_IMPLANTS := "implants"
const KINDS: Array[String] = [KIND_OPERATIVES, KIND_TALENTS, KIND_WEAPONS, KIND_STICKERS, KIND_IMPLANTS]
## The page in the 1280 x 720 frame: the kind tabs' row, the scrolled list under it, the grid's columns and gaps (px).
const TABS_AT := Vector2(160.0, 92.0)
const TAB_PX := 15.0
const TAB_SLOT := Vector2(118.0, 30.0)
const TAB_GAP := 6.0
const LIST := Rect2(160.0, 132.0, 1100.0, 540.0)
const COLS := 3
const GAP := 8.0
const ENTRY_H := 96.0
const ENTRY_PAD := 8.0

## The kind shown.
var kind: String = KIND_OPERATIVES


func tab() -> String:
	return TAB_DOSSIER


func _title() -> String:
	return tr("DOSSIER")


func _subtitle() -> String:
	return ""


## Shows kind `k` (tests and the tabs); false when it is not one of KINDS.
func show_kind(k: String) -> bool:
	if not KINDS.has(k):
		return false
	kind = k
	refresh()
	return true


## The entries of kind `k`: [name, kind line, rule text] rows sorted by content id.
func entries(k: String) -> Array:
	var out: Array = []
	match k:
		KIND_OPERATIVES:
			for id in _sorted(gs.K.classes):
				var d: BClassData = gs.K.classes[id]
				out.append([TextDb.t(d, "display_name"), tr("CLASS . %d HP") % d.run_hp, TextDb.t(d, "raid_role_text")])
			for id in _sorted(gs.RK.traits):
				var t: Resource = gs.RK.traits[id]
				out.append([TextDb.t(t, "display_name"), tr("TRAIT"), TextDb.t(t, "text")])
		KIND_TALENTS:
			for id in _sorted(gs.RK.talents):
				var t: BTalentData = gs.RK.talents[id]
				out.append([TextDb.t(t, "display_name"), class_word(t.class_id).to_upper() if t.class_id != "" else tr("ANY CLASS"), TextDb.t(t, "text")])
		KIND_WEAPONS:
			for id in _sorted(gs.RK.weapons):
				var w: BWeaponData = gs.RK.weapons[id]
				out.append([TextDb.t(w, "display_name"), tr("%s . DMG %d . SHOTS %d . REACH %d") % [w.rarity.to_upper(), w.damage, w.shots, w.reach], TextDb.t(w, "text")])
		KIND_STICKERS:
			for id in _sorted(gs.K.cards):
				var c: BCardData = gs.K.cards[id]
				if c.junk:
					continue
				out.append([TextDb.t(c, "display_name"), "%s . %s" % [c.kind.to_upper(), c.rarity.to_upper()], TextDb.t(c, "text_base")])
		KIND_IMPLANTS:
			for id in _sorted(gs.K.implants):
				var m: BImplantData = gs.K.implants[id]
				out.append([TextDb.t(m, "display_name"), m.rarity.to_upper(), TextDb.t(m, "text")])
	return out


static func _sorted(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	IdSort.sort_ids(keys)
	return keys


func _build_page(p: Control) -> void:
	var x: float = TABS_AT.x
	for k in KINDS:
		var on: bool = k == kind
		var b: VerbSticker = BVerb.sticker(_kind_word(k), VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.WHITE, TAB_PX, 0.0)
		b.name = "Kind_" + k.to_upper()
		BVerb.seat(b, Vector2(x, TABS_AT.y), TAB_SLOT)
		var kk: String = k
		b.pressed.connect(func() -> void: show_kind(kk))
		p.add_child(b)
		x += TAB_SLOT.x + TAB_GAP
	var sc := ScrollContainer.new()
	sc.name = "List"
	sc.position = LIST.position
	sc.size = LIST.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "Entries"
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	sc.add_child(grid)
	var w: float = (LIST.size.x - GAP * (COLS - 1) - ENTRY_PAD * 2.0) / COLS
	for row in entries(kind):
		grid.add_child(_entry(row, w))


static func _kind_word(k: String) -> String:
	match k:
		KIND_OPERATIVES: return TranslationServer.translate("OPERATIVES")
		KIND_TALENTS: return TranslationServer.translate("TALENTS")
		KIND_WEAPONS: return TranslationServer.translate("WEAPONS")
		KIND_STICKERS: return TranslationServer.translate("STICKERS")
	return TranslationServer.translate("IMPLANTS")


## One paper entry: the name, its kind line, the whole rule text wrapped.
func _entry(row: Array, w: float) -> Control:
	var f := PanelContainer.new()
	f.name = "Entry"
	f.custom_minimum_size = Vector2(w, ENTRY_H)
	f.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.MANILA, BHqLook.MANILA.darkened(0.2), 1.0, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	f.add_child(v)
	var ink: Color = BHqLook.MANILA_INK
	v.add_child(BHqLook.text(String(row[0]).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.BODY), ink))
	v.add_child(BHqLook.text(String(row[1]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Color(ink, 0.7)))
	var t := BHqLook.text(String(row[2]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), ink, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(t)
	return f
