class_name BDossierScreen
extends BWorkshopScreen
## PTH1 HQ8 / PNA1 NB2-NB4: the ARCHIVE (once the DOSSIER), the HQ's reference book (the old TALENTS door), an open notebook
## (NotebookPieces.book: two lined white pages) with one tab per kind of thing the cell meets, built from the content data alone
## (nothing is state): OPERATIVES (the classes as taped photos with graffiti names, the traits as post-its), TALENTS and WEAPONS
## (post-its with a pen note), STICKERS (die-cut stickers in a grid with a pen note each), IMPLANTS (chips taped to the page,
## a post-it with the name). The mouse on an entry, or a click, lays its rule text on a post-it. The view keeps two selections:
## the tab and the page of the spread. A crew member's own talents are on the ROSTER and the CREW file.

const KIND_OPERATIVES := "operatives"
const KIND_TALENTS := "talents"
const KIND_TRAITS := "traits"
const KIND_WEAPONS := "weapons"
const KIND_STICKERS := "stickers"
const KIND_IMPLANTS := "implants"
## PHB1: the enemy wedges (the corp's protocols) and the raid units, so a right-click on either has a page.
const KIND_ENEMIES := "enemies"
const KIND_UNITS := "units"
const KINDS: Array[String] = [KIND_OPERATIVES, KIND_TRAITS, KIND_TALENTS, KIND_WEAPONS, KIND_STICKERS, KIND_IMPLANTS, KIND_ENEMIES,
	KIND_UNITS]
## PHB1: the three sections (colored tabs along the book's foot): OUR CELL (read-only status), FILES (the kinds above), INCIDENT REPORTS.
const SEC_CELL := "cell"
const SEC_FILES := "files"
const SEC_REPORTS := "reports"
const SECTIONS: Array[String] = [SEC_CELL, SEC_FILES, SEC_REPORTS]
const SEC_FILLS := {SEC_CELL: VerbSticker.Fill.BLUE, SEC_FILES: VerbSticker.Fill.YELLOW, SEC_REPORTS: VerbSticker.Fill.PINK}
const SEC_SLOT := Vector2(160.0, 42.0)
const SEC_PX := 19.0
const SEC_TOP := 150.0
const SEC_LEFT_GAP := 2.0
const SEC_GAP := 8.0
const SEC_RAISE := 8.0
## The silhouette of a not-yet-met entry: its ink (the page's pen, dim), the word on it, and the tint of a SEEN-only entry.
const UNKNOWN_WORD := "???"
## The empty frame of an entry not met: its rim, how much darker its pane, the pencil's lines and how far apart, its shadow.
const UNKNOWN_RIM := 7.0
const UNKNOWN_DARK := 0.12
const UNKNOWN_LINES := 0.45
const UNKNOWN_STEP := 9.0
const UNKNOWN_SHADOW := 0.35
const SEEN_DARKEN := 0.2
## The OUR CELL / INCIDENT REPORTS lines (px).
const LINE_PX := 20
## PCW1: the OUR CELL doctrine wheel's side (px, at most).
const CELL_WHEEL_PX := 250.0
const LINE_GAP := 8.0
## The page in the 1280 x 720 frame: the kind tabs' row, the book's corner and height (its width is the look's 1080).
const TABS_AT := Vector2(160.0, 80.0)
const TAB_PX := 15.0
const TAB_SLOT := Vector2(112.0, 30.0)
const TAB_GAP := 6.0
const BOOK_AT := Vector2(170.0, 118.0)
const BOOK_H := 576.0
const BOOK_W := 1080.0
## The room inside a page (px from its edges) and the header's height under which the grid starts.
const PAGE_PAD := Vector2(22.0, 14.0)
const HEAD_H := 44.0
const FOOT_H := 40.0
## One entry's cell by kind (px): a photo / sticker needs height for its name, a post-it and a chip are low.
## A class: across the page, two on each. With the old raid out its jobs stand beside the photo: a print for each trap it brings, then one for each family of
## cards it may fight with; their places from the cell's corner.
const CELL_PHOTO := Vector2(388.0, 218.0)
const CLASS_PHOTO := 146.0
const CLASS_TILT := 2.6
const CLASS_JOBS_X := 166.0
const CLASS_RAID := Vector2(104.0, 70.0)
const CLASS_FIGHT := Vector2(68.0, 56.0)
const CLASS_SIGN_PX := 19
const CLASS_ROW := 102.0
const CLASS_GAP := 8.0
const CLASS_WORD_PX := 15
## The crew in OUR CELL: a photo's width, and from one to the next.
const MATE_W := 108.0
const MATE_STEP := Vector2(134.0, 196.0)
const MATE_GAP := 12.0
## The foot of the right page: how much of our city we hold, and the tickets of what we took last.
const CELL_LAND := 150.0
const CELL_STICKER := Vector2(150.0, 140.0)
const CELL_POST := Vector2(150.0, 104.0)
## KVG6: a weapon's cell: the NF34-38 sticker scaled down and taped on the page, the post-it kept for the handwritten note.
const CELL_CHIP := Vector2(196.0, 212.0)
## The photo's width, the sticker's box, the post-it's size inside its cell, the chip's die (px), the rule post-it's width.
const PHOTO_W := 122.0
const STICKER_BOX := Vector2(132.0, 96.0)  # PNC1 (2.5): the fight hand's sticker box (BFightView.CARD) at 1.12, so the die-cut is not stretched
const POST_SIZE := Vector2(142.0, 94.0)
## A weapon or a machine: its name and its numbers, readable without the pointer.
const CELL_WIDE := Vector2(218.0, 104.0)
const POST_WIDE := Vector2(206.0, 90.0)
## M11HQ (HQ8): a talent's cell (the wheel kit's look: family spray, stencil picto, name in pen), its spray / picto box, the pen sizes.
const CELL_TALENT := Vector2(150.0, 154.0)
const TALENT_ART := 100.0
const TALENT_NAME_PX := 15
const TALENT_FAMILY_PX := 12
## The talent families in page order (the kit's four; OTHER holds a talent with no tag), and the family of a wheel tag.
const FAMILY_OTHER := "OTHER"
const FAMILY_ORDER: Array[String] = ["ATTACK", "DEFEND", "HEAL", "STATUS", FAMILY_OTHER]
## The family of a wheel tag for a talent the kit does not draw (data: the kit folder's tag_family.json).
const TAG_FAMILY_JSON := "res://assets/fw/kit/talent_wheel/tag_family.json"
## The strings.csv key of the page's title (a label key, not a content id).
const TITLE_KEY := "ARCHIVE"
const CHIP_DIE := 92.0
const RULE_W := 210.0
const RULE_PAD := 12.0
const RULE_TILT := -2.0
## A rule's words are cut at this many characters on a post-it (the whole text is the entry's data).
const POST_CHARS := 70
## The pen note under an operative's photo: its rule cut to this many characters.
const NOTE_CHARS := 34
const DIVIDER_A := 0.55
## PNC1 (2.5): the gap (px) a cell keeps from the pink margin line.
const MARGIN_CLEAR := 10.0

## The kind shown, the spread's page, the entry whose rule shows (-1 = none).
var kind: String = KIND_OPERATIVES
## PHB1: the section shown, and (REPORTS) the report whose document lies on the right page (-1 = the latest).
var section: String = SEC_FILES
var report_picked: int = -1
## `report_picked` for the boss's paper.
const BOSS_PAPER := -2
## PHB1: built into a notebook stage (the HUD dock) instead of the HQ workshop frame: no scrim, head or doors; the dock owns ESC.
var embedded: bool = false
## PHB1: the crew list of OUR CELL asked for the ROSTER spread (the dock opens it).
signal roster_requested
var spread: int = 0
var picked: int = -1
var _book: NotebookBook = null
var _rule: Control = null


func tab() -> String:
	return TAB_DOSSIER


func _title() -> String:
	return tr(TITLE_KEY)


func _subtitle() -> String:
	return ""


## PHB1: the embedded book builds only its page (the dock gives it the frame's room); the HQ workshop frame is skipped.
func refresh() -> void:
	if not embedded:
		super.refresh()
		return
	BView.clear(self)
	buttons.clear()
	if gs == null:
		return
	_frame = Control.new()
	_frame.name = "Frame"
	_frame.size = REF
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_fit_frame()
	page = Control.new()
	page.name = "Page"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(page)
	_build_page(page)


func _unhandled_key_input(e: InputEvent) -> void:
	if embedded:
		return  # the dock owns ESC / Tab
	super._unhandled_key_input(e)


## PHB1: shows section `sec` (SECTIONS); false when it is not one.
func show_section(sec: String) -> bool:
	if not SECTIONS.has(sec):
		return false
	section = sec
	picked = -1
	spread = 0
	refresh()
	return true


## PHB1 right-click look-up: opens the FILES page of entry `id` of kind `k` with its rule laid on a post-it. False when it has none.
func open_entry(k: String, id: String) -> bool:
	if not kinds().has(k):
		return false
	var rs: Array = rows(k)
	for i in rs.size():
		if String(rs[i]["id"]) == id:
			section = SEC_FILES
			kind = k
			var pgs: Array = pages(k)
			var pi: int = 0
			for n in pgs.size():
				if i >= int(pgs[n]["from"]) and i < int(pgs[n]["from"]) + int(pgs[n]["count"]):
					pi = n
			spread = pi / 2
			picked = i
			refresh()
			_show_rule()
			return true
	return false


## PHB1: UNKNOWN / SEEN / OWNED of an entry (BArchiveLog); every entry is owned when the session has no log.
func status_of(k: String, id: String) -> int:
	if gs == null or gs.archive == null:
		return BArchiveLog.OWNED
	return gs.archive.status(k, id)


## The kinds that have a page: without the old raid's two once it is out.
func kinds() -> Array[String]:
	if gs == null or not gs.old_raid_out:
		return KINDS
	return KINDS.filter(func(k: String) -> bool: return k != KIND_TRAITS and k != KIND_WEAPONS)


## Shows kind `k` (tests and the tabs); false when it is not one of KINDS.
func show_kind(k: String) -> bool:
	if not kinds().has(k):
		return false
	var dir: int = -1 if KINDS.find(k) > KINDS.find(kind) else 1
	var same: bool = k == kind
	var go: Callable = func() -> void:
		kind = k
		spread = 0
		picked = -1
		refresh()
	if same:
		go.call()
	else:
		_turned(&"archive_tab", dir, go)
	return true


## The entries of kind `k`: [name, kind line, rule text] rows sorted by content id.
func entries(k: String) -> Array:
	var out: Array = []
	for r in rows(k):
		out.append([r["name"], r["kind"], r["text"]])
	return out


## The entries of kind `k` as rows {id, name, kind, text} (+ {cls} for a class, {rarity}) sorted by content id.
func rows(k: String) -> Array:
	var out: Array = []
	match k:
		KIND_OPERATIVES:
			for id in _sorted(gs.K.classes):
				var d: BClassData = gs.K.classes[id]
				out.append({"id": id, "name": TextDb.t(d, "display_name"), "kind": "",
					"text": TextDb.t(d, "raid_role_text"), "cls": true})
		KIND_TRAITS:
			for id in _sorted(gs.RK.traits):
				var t: Resource = gs.RK.traits[id]
				out.append({"id": id, "name": TextDb.t(t, "display_name"), "kind": tr("TRAIT"), "text": TextDb.t(t, "text")})
		KIND_TALENTS:
			for id in _sorted(gs.RK.talents):
				var t: BTalentData = gs.RK.talents[id]
				var tag: String = TalentWheel.tag_of(String(id), gs.RK)
				var fam: String = talent_family(String(id), tag)
				out.append({"id": id, "name": TextDb.t(t, "display_name"), "family": fam, "tag": tag,
					"kind": class_word(t.class_id).to_upper() if t.class_id != "" else tr("ANY CLASS"), "text": TalentW2Text.words(String(id), t)})
			# the wheel kit's own talents (AFTERSHOCK, BAD WIRING ...) that no raid talent file carries: name, family and rule from the kit
			var have: Dictionary = {}
			for r0 in out:
				have[PerkArt.key_of(String(r0["id"]))] = true
			for key in TalentWheelLook.talents():
				if have.has(key):
					continue
				var kt: Dictionary = (TalentWheelLook.data()["talents"] as Dictionary)[key]
				out.append({"id": "b_talent_" + key.to_lower(), "name": String(kt.get("name", key)), "family": TalentWheelLook.family_of(key),
					"kind": tr("ANY CLASS"), "text": _kit_rule(key, kt)})
			if gs.old_raid_out:
				var silent := (load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData).talents_out
				out = out.filter(func(r: Dictionary) -> bool: return not silent.has(String(r["id"]).trim_prefix("b_talent_").to_upper()))
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var fa: int = FAMILY_ORDER.find(String(a["family"]))
				var fb: int = FAMILY_ORDER.find(String(b["family"]))
				return fa < fb if fa != fb else IdSort.less(String(a["id"]), String(b["id"])))
		KIND_WEAPONS:
			for id in _sorted(gs.RK.weapons):
				var w: BWeaponData = gs.RK.weapons[id]
				out.append({"id": id, "name": TextDb.t(w, "display_name"),
					"kind": tr("DMG %d . SHOTS %d . REACH %d") % [w.damage, w.shots, w.reach],
					"text": TextDb.t(w, "text"), "rarity": w.rarity})
		KIND_STICKERS when gs.c.fw_goods:
			var fw := FwContent.shared().cards
			for id in _sorted(fw):
				var f: FwCardData = fw[id]
				if f.rarity != "J":
					out.append({"id": id, "name": f.display_name, "kind": f.kind.trim_prefix("KIND_"), "text": FwCardWords.of(f), "rarity": f.rarity})
		KIND_STICKERS:
			for id in _sorted(gs.K.cards):
				var c: BCardData = gs.K.cards[id]
				if c.junk:
					continue
				out.append({"id": id, "name": TextDb.t(c, "display_name"), "kind": c.kind.to_upper(),
					"text": BCardText.of(c), "rarity": c.rarity})
		KIND_IMPLANTS:
			for id in _sorted(gs.K.implants):
				var m: BImplantData = gs.K.implants[id]
				out.append({"id": id, "name": TextDb.t(m, "display_name"), "kind": tr("IMPLANT"), "text": ImplantChipDress.description(m),
					"rarity": m.rarity})
		KIND_ENEMIES when gs.fw_perks():  # the netrun's fights are four-wedge: the page fills with the machines met there
			var foes: Dictionary = FwContent.shared().enemies
			for id in _sorted(foes):
				var fe: FwEnemyData = foes[id]
				var does: String = "%s: %s." % [fe.power, fe.power_text] if fe.power != "" else ""
				out.append({"id": id, "name": TextDb.t(fe, "display_name"), "kind": "%s . %d HP A WEDGE" % [fe.tier, fe.wedge_hp],
					"text": ("%s Leaves %s." % [does, fe.signature_status]).strip_edges()})
		KIND_ENEMIES:
			var protos: Dictionary = {}
			for rid in gs.K.protocols:
				var pd: BProtocolData = gs.K.protocols[rid]
				protos[pd.proto_id] = pd
			for id in _sorted(protos):
				var pd2: BProtocolData = protos[id]
				out.append({"id": id, "name": pd2.protocol_name if pd2.protocol_name != "" else String(id), "kind": tr("ENEMY WEDGE . %d HP") % pd2.hp,
					"text": "%s %s" % [pd2.fire_text, pd2.protocol_text]})
		KIND_UNITS:
			for id in _sorted(gs.RK.units):
				var u: BUnitData = gs.RK.units[id]
				out.append({"id": id, "name": TextDb.t(u, "display_name"), "kind": tr("RAID UNIT . SPD %d") % u.spd, "text": TextDb.t(u, "text")})
	return out


## M11HQ: the family of talent `id` (the kit's, else its wheel tag's, else OTHER); `tag` is its content tag.
static func talent_family(id: String, tag: String = "") -> String:
	var kit: String = TalentWheelLook.family_of(id)
	if kit != "":
		return kit
	var t: String = tag if tag != "" else String(TalentWheel2.row(PerkArt.key_of(id)).get("tag", ""))
	return String(_tag_family().get(t, FAMILY_OTHER))


static var _tag_family_cache: Dictionary = {}


static func _tag_family() -> Dictionary:
	if _tag_family_cache.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(TAG_FAMILY_JSON))
		if j is Dictionary:
			_tag_family_cache = (j as Dictionary).get("tags", {})
	return _tag_family_cache


## M11HQ: the family's word on the page.
static func family_word(fam: String) -> String:
	match fam:
		"ATTACK": return TranslationServer.translate("ATTACK")
		"DEFEND": return TranslationServer.translate("DEFEND")
		"HEAL": return TranslationServer.translate("HEAL")
		"STATUS": return TranslationServer.translate("STATUS")
	return TranslationServer.translate("OTHER")


## M11HQ: the spray colour of a family: the kit's paint palette, its middle tone (a neutral grey for OTHER).
static func family_color(fam: String) -> Color:
	var pal: Array = ((TalentWheelLook.data().get("families", {}) as Dictionary).get(fam, {}) as Dictionary).get("paint_pal", []) as Array
	return Color(String(pal[1])) if pal.size() > 1 else Palette.TEXT_LO


static func _sorted(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	IdSort.sort_ids(keys)
	return keys


## The cell of one entry of kind `k` (px).
static func cell_of(k: String, r: Dictionary = {}) -> Vector2:
	match k:
		KIND_STICKERS:
			return CELL_STICKER
		KIND_IMPLANTS:
			return CELL_CHIP
		KIND_OPERATIVES:
			return CELL_PHOTO
		KIND_TALENTS:
			return CELL_TALENT
		KIND_WEAPONS, KIND_ENEMIES:
			return CELL_WIDE
	return CELL_POST


## PNC1 (2.5): the x span [from, to] (px in the page) a page's cells may use: inside the page's padding and clear of the pink
## vertical margin lines (the left page's runs near its right edge, the right page's near its left edge).
static func x_span(page_size: Vector2, left: bool) -> Vector2:
	var nb := NotebookLook.shared()
	var line: float = nb.margin_x + nb.margin_gap + MARGIN_CLEAR
	if left:
		return Vector2(PAGE_PAD.x, page_size.x - line)
	return Vector2(line, page_size.x - PAGE_PAD.x)


## How many cells of `cell` px a page of `page_size` px holds: [columns, rows].
static func grid_of(page_size: Vector2, cell: Vector2, left: bool = true) -> Vector2i:
	var span: Vector2 = x_span(page_size, left)
	var room := Vector2(span.y - span.x, page_size.y - PAGE_PAD.y * 2.0 - HEAD_H - FOOT_H)
	return Vector2i(maxi(1, floori(room.x / cell.x)), maxi(1, floori(room.y / cell.y)))


## The pages kind `k` is laid on, in order (left, right, left ...): [{from, count, cell}]. A page holds one kind of cell (a photo
## page, a post-it page) in the grid its size allows; the entries flow on in id order. Pure of the view (tests read it).
func pages(k: String) -> Array:
	var out: Array = []
	var rs: Array = rows(k)
	var nb := NotebookLook.shared()
	# PNC1 (2.5): the spine is in the middle, both splayed pages the same size
	var half: float = nb.book_rect.size.x * 0.5
	var lp := Vector2(half - nb.gutter_gap - nb.page_inset.x, BOOK_H - nb.page_inset.y * 2.0)
	var rp := lp
	var i: int = 0
	while i < rs.size():
		var cell: Vector2 = cell_of(k, rs[i])
		var g: Vector2i = grid_of(lp if out.size() % 2 == 0 else rp, cell, out.size() % 2 == 0)
		var cap: int = g.x * g.y
		var c: int = 0
		while i + c < rs.size() and c < cap and cell_of(k, rs[i + c]) == cell:
			c += 1
		out.append({"from": i, "count": c, "cell": cell})
		i += c
	return out


## How many spreads kind `k` takes (at least one).
func spreads(k: String) -> int:
	return maxi(1, ceili(float(pages(k).size()) / 2.0))


## Turns the book to spread `n` (clamped).
func turn_to(n: int) -> void:
	var to: int = clampi(n, 0, spreads(kind) - 1)
	var go: Callable = func() -> void:
		spread = to
		picked = -1
		refresh()
	if to == spread:
		go.call()
	else:
		_turned(&"page_turn", -1 if to > spread else 1, go)


## FX5-3 seam (notes #126-#128): runs `change` (it rebuilds the book) under page turn `ev`, LEFT (`dir` -1: on) or RIGHT
## (+1: back): the still of the spread as it was, then the turn over the rebuilt one. Motion off: just the rebuild.
func _turned(ev: StringName, dir: int, change: Callable) -> void:
	var old: Texture2D = FxESeams.still(self)
	change.call()
	if old == null or _book == null:
		return
	var rs: Array[Rect2] = FxESeams.page_rects(self, _book)
	FxESeams.turn(self, ev, dir, old, rs[0], rs[1])


## Lays entry `i` (of the whole kind) as the one whose rule shows.
func pick(i: int) -> void:
	picked = i
	_lift_sticker()
	_show_rule()


## KVG6: the picked weapon's sticker is drawn lifted (hover / select = lift + shadow), the others laid flat.
func _lift_sticker() -> void:
	if _book == null or kind != KIND_WEAPONS:
		return
	for st: Node in _book.find_children("Sticker", "FwWeaponCard", true, false):
		var cell: Node = st.get_parent().get_parent()
		(st as FwWeaponCard).selected = cell != null and cell.name == "Entry_%d" % picked
		(st as FwWeaponCard).queue_redraw()


func _build_page(p: Control) -> void:
	var x: float = TABS_AT.x
	for k in kinds():
		if section != SEC_FILES:
			break
		var on: bool = k == kind
		var b: VerbSticker = BVerb.sticker(_kind_word(k), VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.WHITE, TAB_PX, 0.0)
		b.name = "Kind_" + k.to_upper()
		BVerb.seat(b, Vector2(x, TABS_AT.y), TAB_SLOT)
		var kk: String = k
		b.pressed.connect(func() -> void: show_kind(kk))
		p.add_child(b)
		x += TAB_SLOT.x + TAB_GAP
	_book = NotebookPieces.book(BOOK_AT, BOOK_H, true)
	p.add_child(_book)
	_sections_row(p)
	if section == SEC_CELL:
		_cell_pages()
		_rule = null
		return
	if section == SEC_REPORTS:
		_report_pages()
		_rule = null
		return
	var rs: Array = rows(kind)
	var pgs: Array = pages(kind)
	spread = clampi(spread, 0, spreads(kind) - 1)
	var sides: Array[Control] = [_book.left_page, _book.right_page]
	for side in 2:
		var page: Control = sides[side]
		_head(page)
		var pi: int = spread * 2 + side
		if pi >= pgs.size():
			continue
		var pg: Dictionary = pgs[pi]
		var c: Vector2 = pg["cell"]
		var g: Vector2i = grid_of(page.size, c, side == 0)
		var span: Vector2 = x_span(page.size, side == 0)
		var x0: float = span.x + (span.y - span.x - g.x * c.x) * 0.5  # the grid centred between the margin lines
		for n in int(pg["count"]):
			var at: int = int(pg["from"]) + n
			var origin := Vector2(x0 + (n % g.x) * c.x, PAGE_PAD.y + HEAD_H + (n / g.x) * c.y)
			page.add_child(_entry(rs[at], at, origin, c))
		if kind == KIND_IMPLANTS or kind == KIND_OPERATIVES:
			page.add_child(_dividers(g, c, x0))
			page.move_child(page.get_child(page.get_child_count() - 1), 0)
	_foot(p)
	_rule = null


## The page's header: the kind in pen on a highlighter swipe (the left page only), a line on the right.
func _head(page: Control) -> void:
	if page != _book.left_page:
		return
	var word: String = _kind_word(kind)
	var l: Label = NotebookPieces.pen(word, 26)
	l.name = "Header"
	l.position = Vector2(PAGE_PAD.x, PAGE_PAD.y)
	var sw: ColorRect = NotebookPieces.highlight(Vector2(l.size.x + 24.0, l.size.y * 0.8), 0, -1.2)
	sw.position = l.position + Vector2(-8.0, l.size.y * 0.15)
	page.add_child(sw)
	page.add_child(l)


## PREV and NEXT stickers and the pen page count under the book's pages.
func _foot(p: Control) -> void:
	var n: int = spreads(kind)
	if n <= 1:
		return
	var y: float = BOOK_AT.y + BOOK_H - 70.0
	if spread > 0:
		var pv: VerbSticker = BVerb.sticker(tr("PREV"), VerbSticker.Fill.WHITE, TAB_PX, 0.0)
		pv.name = "Prev"
		BVerb.seat(pv, Vector2(BOOK_AT.x + 40.0, y), TAB_SLOT)
		pv.pressed.connect(func() -> void: turn_to(spread - 1))
		p.add_child(pv)
	if spread < n - 1:
		var nx: VerbSticker = BVerb.sticker(tr("NEXT"), VerbSticker.Fill.YELLOW, TAB_PX, 0.0)
		nx.name = "Next"
		BVerb.seat(nx, Vector2(BOOK_AT.x + 1080.0 - 40.0 - TAB_SLOT.x, y), TAB_SLOT)
		nx.pressed.connect(func() -> void: turn_to(spread + 1))
		p.add_child(nx)
	var c: Label = NotebookPieces.pen("%d / %d" % [spread + 1, n], 16)
	c.name = "PageCount"
	c.position = Vector2(BOOK_AT.x + BOOK_W * 0.75 - c.size.x * 0.5, y + 6.0)  # on the right page, out of the spine
	p.add_child(c)


static func _kind_word(k: String) -> String:
	match k:
		KIND_OPERATIVES: return TranslationServer.translate("OPERATIVES")
		KIND_TALENTS: return TranslationServer.translate("TALENTS")
		KIND_TRAITS: return TranslationServer.translate("TRAITS")
		KIND_WEAPONS: return TranslationServer.translate("WEAPONS")
		KIND_STICKERS: return TranslationServer.translate("STICKERS")
		KIND_ENEMIES: return TranslationServer.translate("ENEMIES")
		KIND_UNITS: return TranslationServer.translate("UNITS")
	return TranslationServer.translate("IMPLANTS")


## One entry in its cell on the page: the thing itself (a taped photo, a post-it, a die-cut sticker, a taped chip) and a hit area
## that lays the rule on a post-it when the mouse is on it or it is clicked.
func _entry(r: Dictionary, idx: int, origin: Vector2, c: Vector2) -> Control:
	var cell := Control.new()
	cell.name = "Entry_%d" % idx
	ArchiveLookup.tag(cell, kind, String(r["id"]))
	cell.position = origin
	cell.size = c
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var i: int = idx
	var tilt: float = _tilt(String(r["id"]))
	match kind:
		KIND_OPERATIVES:
			var ph: Control = NotebookPieces.photo(String(r["id"]).to_upper(), String(r["name"]), String(r["name"]).to_upper(), CLASS_PHOTO, idx, tilt * CLASS_TILT)
			ph.position = Vector2(2.0, 8.0)
			cell.add_child(ph)
			if gs.old_raid_out and gs.fw_perks():
				_class_jobs(cell, String(r["id"]))
			else:
				var note: Label = NotebookPieces.pen(brief_to(String(r["text"]), NOTE_CHARS), CLASS_WORD_PX, c.x - CLASS_JOBS_X)
				note.position = Vector2(CLASS_JOBS_X, 24.0)
				cell.add_child(note)
		KIND_STICKERS:
			var d: BCardData = null if gs.c.fw_goods else gs.K.cards.get(String(r["id"])) as BCardData
			if idx % 4 == 1:
				var sw: ColorRect = NotebookPieces.highlight(Vector2(c.x - 14.0, 14.0), idx, -1.5)
				sw.position = Vector2(7.0, STICKER_BOX.y - 4.0)
				cell.add_child(sw)
			var st: BRewardSticker = BRewardSticker.new().setup(String(r["id"]), 0, d, STICKER_BOX)
			st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			st.position = Vector2((c.x - STICKER_BOX.x) * 0.5, 0.0)
			cell.add_child(st)
			var nt: Label = NotebookPieces.pen(String(r["kind"]), 11, 0.0)
			nt.position = Vector2(3.0, STICKER_BOX.y + 2.0)
			cell.add_child(nt)
			if idx % 3 == 0:  # a pen note between the stickers, as the reference's margins carry
				var words: Array[String] = [tr("KEEP"), tr("TRY THIS"), tr("COMBO"), tr("CHEAP")]
				var pn: Label = NotebookPieces.pen(words[(idx / 3) % words.size()], 12, 0.0)
				pn.rotation_degrees = -8.0
				pn.position = Vector2(c.x - pn.size.x - 4.0, 2.0)
				cell.add_child(pn)
		KIND_IMPLANTS:
			var m: BImplantData = gs.K.implants.get(String(r["id"])) as BImplantData
			var chip: Control = NotebookPieces.implant_big(m, CHIP_DIE, idx)
			chip.position = Vector2(2.0, 2.0)
			cell.add_child(chip)
		KIND_TALENTS:
			cell.add_child(_talent_cell(r, c))
		_:
			cell.add_child(_post(r, c, idx, tilt))
	var st: int = status_of(kind, String(r["id"]))
	if st == BArchiveLog.UNKNOWN:  # PHB1: not met yet: a "???" silhouette of the cell's size, nothing of the entry
		for ch in cell.get_children():
			cell.remove_child(ch)
			ch.free()
		cell.add_child(_silhouette(c))
	elif st == BArchiveLog.SEEN:
		cell.modulate = Palette.NO_TINT.darkened(SEEN_DARKEN)
	var hit := Control.new()
	hit.name = "Hit"
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_entered.connect(func() -> void: pick(i))
	hit.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pick(i))
	cell.add_child(hit)
	if kind == KIND_IMPLANTS:
		cell.move_child(hit, 0)  # PNC1 (2.6): behind the post-its, so a "1/2" flip arrow takes its own press
	return cell


## What class `cls` does in a raid, and under it what it may do in a fight. One sign a row: the row is the job.
func _class_jobs(cell: Control, cls: String) -> void:
	var traps := (load(RaidBData.CONFIG_PATH) as RaidBData).class_of(cls).brings
	var raids := PackedStringArray()
	for k in traps:
		if not raids.has(k):
			raids.append(k)
	if raids.is_empty():
		raids.append(JobPrint.AGAIN)
	var y := 8.0
	for row: Array in [[JobPrint.RAID, raids, CLASS_RAID], [JobPrint.FIGHT, JobPrint.fights_of(cls), CLASS_FIGHT]]:
		var x := CLASS_JOBS_X
		var one: Vector2 = row[2]
		for i in (row[1] as PackedStringArray).size():
			var job := JobPrint.new(row[0], row[1][i], one, [-2.4, 1.8, -1.2][i % 3])
			job.sign_px = CLASS_SIGN_PX
			job.position = Vector2(x, y)
			job.get_node("Sign").visible = i == 0
			cell.add_child(job)
			var n := traps.count(row[1][i]) if row[0] == JobPrint.RAID else 1
			var word := NotebookPieces.pen(job.word() + (" x%d" % n if n > 1 else ""), CLASS_WORD_PX)
			word.position = Vector2(x + (one.x - word.size.x) * 0.5, y + one.y + 1.0)
			cell.add_child(word)
			x += one.x + CLASS_GAP
		y += CLASS_ROW


## M11HQ (HQ8): a talent in the wheel kit's look: the family's spray with its drip, the stencil picto (a talent with no kit art keeps its perk
## sticker), the name in pen and the family under it. The rule is the hover post-it (`_show_rule`), never printed here.
func _talent_cell(r: Dictionary, c: Vector2) -> Control:
	var id: String = String(r["id"])
	var fam: String = String(r["family"])
	var holder := Control.new()
	holder.name = "Talent_" + id
	holder.set_meta("family", fam)
	holder.size = c
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := Control.new()
	art.name = "Art"
	art.size = Vector2(TALENT_ART, TALENT_ART)
	art.position = Vector2((c.x - TALENT_ART) * 0.5, 2.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = family_color(fam)
	var paint: Texture2D = TalentWheelLook.core_paint_texture(fam)
	var pic: Dictionary = TalentWheelLook.core_picto(id) if TalentWheelLook.has(id) else {}
	var motif: String = TalentPictograms.key_of(String(r.get("tag", "")))
	art.draw.connect(func() -> void:
		# KVG6: the kit's own family fill with its drips (the wheel's core paint), then the kit picto in the wheel's place
		var k: float = art.size.x / (TalentWheelLook.CORE_CROP * 2.0)
		if paint != null:
			art.draw_texture_rect(paint, Rect2(Vector2.ZERO, art.size), false)
		if not pic.is_empty():
			var rc: Rect2 = pic["rect"]
			art.draw_texture_rect(pic["tex"], Rect2((rc.position + Vector2.ONE * TalentWheelLook.CORE_CROP) * k, rc.size * k), false)
		else:
			var box := Rect2(art.size * 0.2, art.size * 0.6)
			if not PerkArt.draw(art, id, box):
				TalentStickerKit.icon(art, motif, box, col, 1.0))
	holder.add_child(art)
	# one line: the name shrinks (never below the family word's size) until it fits the cell's width
	var npx: int = TALENT_NAME_PX
	var nword: String = String(r["name"]).to_upper()
	while npx > TALENT_FAMILY_PX and Palette.hand().get_string_size(nword, HORIZONTAL_ALIGNMENT_LEFT, -1, npx).x > c.x - 8.0:
		npx -= 1
	var nm: Label = NotebookPieces.pen(nword, npx)
	nm.position = Vector2(c.x * 0.5 - nm.size.x * 0.5, TALENT_ART + 6.0)
	holder.add_child(nm)
	var fw: Label = NotebookPieces.pen(family_word(fam), TALENT_FAMILY_PX, c.x - 8.0, col.darkened(0.25))
	fw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fw.position = Vector2(4.0, nm.position.y + nm.size.y + 1.0)
	holder.add_child(fw)
	return holder


## A post-it for a talent, weapon or trait: the name, then its kind line in pen; the pastel follows the class or rarity.
func _post(r: Dictionary, c: Vector2, idx: int, tilt: float) -> Control:
	var tint: int = idx
	if r.has("rarity"):
		tint = ["common", "uncommon", "rare"].find(String(r["rarity"]))
	var line: String = ("\n" + String(r["kind"])) if kind == KIND_WEAPONS or kind == KIND_ENEMIES or kind == KIND_UNITS else ""
	var p: Control = NotebookPieces.post_it(String(r["name"]).to_upper() + line, POST_WIDE if cell_of(kind) == CELL_WIDE else POST_SIZE, tint, tilt)
	p.position = Vector2(6.0, 4.0)
	var dd: Control = NotebookPieces.doodle(idx, Vector2(26.0, 16.0), idx + 1)
	dd.position = Vector2(c.x - 30.0, c.y - 22.0)
	var holder := Control.new()
	holder.size = c
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(p)
	holder.add_child(dd)
	return holder


## Pen divider lines between the cells of a `g` grid of `c` px cells (cells drawn over them).
func _dividers(g: Vector2i, c: Vector2, x0: float = PAGE_PAD.x) -> Control:
	var d := Control.new()
	d.name = "Dividers"
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.size = Vector2(x0 + PAGE_PAD.x + g.x * c.x, PAGE_PAD.y + HEAD_H + g.y * c.y + 8.0)
	d.draw.connect(func() -> void:
		var ink := Color(NotebookPieces.PEN, DIVIDER_A)
		for x in range(1, g.x):
			d.draw_line(Vector2(x0 + x * c.x - 4.0, PAGE_PAD.y + HEAD_H), Vector2(x0 + x * c.x - 4.0, PAGE_PAD.y + HEAD_H + g.y * c.y), ink, 1.4, true)
		for y in range(1, g.y):
			d.draw_line(Vector2(x0, PAGE_PAD.y + HEAD_H + y * c.y - 4.0), Vector2(x0 + g.x * c.x, PAGE_PAD.y + HEAD_H + y * c.y - 4.0), ink, 1.4, true))
	return d


## `t` cut to `n` characters at a word's end (an ellipsis when cut).
static func brief_to(t: String, n: int) -> String:
	if t.length() <= n:
		return t
	var cut: String = t.substr(0, n)
	var sp: int = cut.rfind(" ")
	return (cut.substr(0, sp) if sp > 0 else cut) + "..."


## A rule cut to its first words for a post-it (at most POST_CHARS characters, at a word's end, an ellipsis when cut).
static func brief(t: String) -> String:
	if t.length() <= POST_CHARS:
		return t
	var cut: String = t.substr(0, POST_CHARS)
	var sp: int = cut.rfind(" ")
	return (cut.substr(0, sp) if sp > 0 else cut) + "..."


static func _tilt(id: String) -> float:
	return float(absi(id.hash()) % 2001) / 1000.0 - 1.0


## Lays the picked entry's rule on a post-it over the book (a click or the mouse on it); none when nothing is picked.
func _show_rule() -> void:
	if _rule != null:
		_rule.queue_free()
		_rule = null
	var rs: Array = rows(kind)
	if picked < 0 or picked >= rs.size() or _book == null:
		return
	var r: Dictionary = rs[picked]
	var cell: Control = _book.find_child("Entry_%d" % picked, true, false)
	var text: String = "%s\n%s" % [String(r["name"]).to_upper(), String(r["text"])]
	if status_of(kind, String(r["id"])) == BArchiveLog.UNKNOWN:
		text = UNKNOWN_WORD  # PHB1: nothing of an entry the cell has not met
	var px: int = NotebookLook.shared().note_px
	var th: float = Palette.hand().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, RULE_W - RULE_PAD * 2.0, px).y
	var sz := Vector2(RULE_W, th + RULE_PAD * 2.0)
	_rule = NotebookPieces.post_it(text, sz, 0, RULE_TILT, px)
	_rule.name = "RulePostIt"
	var at: Vector2 = BOOK_AT + Vector2(1080.0 * 0.5 - sz.x * 0.5, BOOK_H - sz.y - 14.0)
	if cell != null:
		var g: Vector2 = cell.global_position - page.global_position
		at = g + Vector2(cell.size.x * 0.55, cell.size.y * 0.6)
		at.x = clampf(at.x, BOOK_AT.x + 20.0, BOOK_AT.x + 1080.0 - sz.x - 20.0)
		at.y = clampf(at.y, BOOK_AT.y + 20.0, BOOK_AT.y + BOOK_H - sz.y - 20.0)
	_rule.position = at
	_rule.z_index = 5
	page.add_child(_rule)


## PHB1: the place of an entry the cell has not met, in a cell of `c` px: a frame taped to the page with nothing in it yet.
func _silhouette(c: Vector2) -> Control:
	var person := kind == KIND_OPERATIVES
	var box := Vector2(CLASS_PHOTO, CLASS_PHOTO * 1.12) if person else Vector2(minf(c.x - 24.0, 120.0), minf(c.y - 24.0, 84.0))
	var s := Control.new()
	s.name = "Unknown"
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = c
	var at := Vector2(2.0 if person else (c.x - box.x) * 0.5, 10.0)
	s.draw.connect(func() -> void:
		var r := Rect2(at, box)
		s.draw_rect(Rect2(at + Vector2(1, 3), box), Color(Palette.SHADOW, UNKNOWN_SHADOW))
		s.draw_rect(r, NotebookLook.shared().photo_frame)
		var pane := r.grow(-UNKNOWN_RIM)
		s.draw_rect(pane, NotebookLook.shared().photo_frame.darkened(UNKNOWN_DARK))
		var ink := Color(NotebookLook.shared().grey_pen, UNKNOWN_LINES)
		var x := pane.position.x - pane.size.y
		while x < pane.end.x:  # hatched in pencil
			var from := maxf(x, pane.position.x)
			var to := minf(x + pane.size.y, pane.end.x)
			if to > from:
				s.draw_line(Vector2(from, pane.end.y - (from - x)), Vector2(to, pane.end.y - (to - x)), ink, 1.0, true)
			x += UNKNOWN_STEP)
	var tape := NotebookPieces.tape(box.x * 0.34, 4.0)
	tape.position = at + Vector2((box.x - tape.size.x) * 0.5, -tape.size.y * 0.55)
	s.add_child(tape)
	var l: Label = NotebookPieces.pen(UNKNOWN_WORD, 22)
	l.name = "UnknownWord"
	l.position = at + (box - l.size) * 0.5
	s.add_child(l)
	return s


## PHB1: the section tabs along the book's foot, each its own color; the shown one stands up.
func _sections_row(p: Control) -> void:
	var x: float = BOOK_AT.x - SEC_SLOT.x - SEC_LEFT_GAP
	var y: float = SEC_TOP
	for sec in SECTIONS:
		var on: bool = sec == section
		var b: VerbSticker = BVerb.sticker(_section_word(sec), int(SEC_FILLS[sec]), SEC_PX, 0.0)
		b.name = "Section_" + String(sec).to_upper()
		BVerb.seat(b, Vector2(x + (SEC_RAISE if on else 0.0), y), SEC_SLOT)
		var ss: String = sec
		b.pressed.connect(func() -> void: show_section(ss))
		p.add_child(b)
		y += SEC_SLOT.y + SEC_GAP


static func _section_word(sec: String) -> String:
	match sec:
		SEC_CELL: return TranslationServer.translate("OUR CELL")
		SEC_REPORTS: return TranslationServer.translate("INCIDENT REPORTS")
	return TranslationServer.translate("FILES")


## One pen line on `pg` at `y`; returns the y under it.
func _line(pg: Control, text: String, y: float, px: int = LINE_PX) -> float:
	var l: Label = NotebookPieces.pen(text, px, pg.size.x - PAGE_PAD.x * 2.0)
	l.position = Vector2(PAGE_PAD.x + 8.0, y)
	pg.add_child(l)
	return y + l.size.y + LINE_GAP


## PHB1 OUR CELL (read only): the left page the crew (active, bench; a press opens the ROSTER spread), the right page the cell's
## numbers. A slot for the cell-wide layers (PCW1) stays on the right page.
func _cell_pages() -> void:
	var c: BCampaignState = gs.c
	var lp: Control = _book.left_page
	var rp: Control = _book.right_page
	_head_on(lp, tr("OUR CELL"))
	var seats := gs.active_max()
	var benched: Array[BOperativeState] = []
	for o in c.crew:
		if gs.is_benched(o.id):
			benched.append(o)
	var top := PAGE_PAD.y + HEAD_H + 6.0
	_mates(lp, gs.active_crew(), mini(seats, gs.roster_cap()), top)
	if gs.roster_cap() > seats or not benched.is_empty():
		top += MATE_STEP.y
		var word := NotebookPieces.pen("BENCH", LINE_PX)
		word.name = "Bench"
		word.position = Vector2(PAGE_PAD.x, top - 8.0)
		lp.add_child(word)
		_mates(lp, benched, gs.roster_cap() - seats, top + word.size.y)
	var open: VerbSticker = BVerb.sticker(tr("OPEN ROSTER"), VerbSticker.Fill.WHITE, TAB_PX, 0.0)
	open.name = "OpenRoster"
	BVerb.seat(open, Vector2(PAGE_PAD.x + 8.0, lp.size.y - 70.0), TAB_SLOT + Vector2(40.0, 0.0))
	open.pressed.connect(func() -> void: roster_requested.emit())
	lp.add_child(open)
	var stack: int = 0
	for o in c.crew:
		stack += FwStreetAdapter.shown_deck(c, o).size()
	var weapons: int = c.carry.size()
	for o in c.crew:
		weapons += o.keep.size() + o.starters.size()
	var claimed: int = 0
	for s in c.sites:
		if String(s.get("state", "")) == "claimed":
			claimed += 1
	var ry: float = PAGE_PAD.y + HEAD_H
	ry = _line(rp, tr("SLAP STACK: %d stickers") % stack, ry)
	if not gs.old_raid_out:
		ry = _line(rp, tr("ARMORY: %d weapons") % weapons, ry)
	_cell_wide(rp, ry + 10.0)
	var held := NotebookPieces.pen("TERRITORY: %d / %d sites" % [claimed, c.sites.size()], LINE_PX)
	held.position = Vector2(PAGE_PAD.x + 8.0, rp.size.y - CELL_LAND)
	rp.add_child(held)
	TakenTicket.lay(rp, TakenTicket.taken(gs).slice(0, 4), Rect2(PAGE_PAD.x + 8.0, held.position.y + held.size.y + 6.0, rp.size.x - PAGE_PAD.x * 2.0, CELL_LAND - held.size.y - 20.0))


## A row of photos with class and level under each, and an empty frame for each of the `seats` nobody has.
func _mates(page: Control, crew: Array[BOperativeState], seats: int, y: float) -> void:
	var n := maxi(crew.size(), seats)
	var step := minf(MATE_STEP.x, (page.size.x - PAGE_PAD.x * 2.0) / maxi(1, n))
	var wide := minf(MATE_W, step - MATE_GAP)
	for i in n:
		var at := Vector2(PAGE_PAD.x + i * step, y)
		if i >= crew.size():
			var free := DashedFrame.new(Vector2(wide, wide * 1.12))
			free.name = "Free"
			free.position = at
			page.add_child(free)
			continue
		var o := crew[i]
		var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), wide, o.id, _tilt(o.cs) * CLASS_TILT)
		ph.name = "Mate_%d" % o.id
		ph.position = at
		page.add_child(ph)
		var under := NotebookPieces.pen("%s  LV%d" % [o.cls, o.lv], CLASS_WORD_PX)
		under.position = at + Vector2((wide - under.size.x) * 0.5, ph.size.y + 2.0)
		page.add_child(under)


## PCW1 OUR CELL cell-wide: the wheel of /root as on its cover (HqWheel; read only), the doctrine
## lines and the crew's BENCH talents (lit while the operative sits on the bench).
func _cell_wide(rp: Control, y0: float) -> void:
	var c: BCampaignState = gs.c
	var w: float = rp.size.x - PAGE_PAD.x * 2.0
	var on: bool = gs.cell != null and gs.cell.on()
	var head: String = tr("CELL-WIDE: nothing yet") if not on else \
		"%s %d / %d" % [tr("CELL-WIDE:"), c.doc.size(), gs.cell.slots()]
	var slot: Label = NotebookPieces.pen(head, LINE_PX - 4, w)
	slot.name = "CellWideSlot"
	slot.position = Vector2(PAGE_PAD.x + 8.0, y0)
	rp.add_child(slot)
	if not on:
		return
	var side: float = minf(CELL_WHEEL_PX, rp.size.y - y0 - LINE_PX * 3.0 - CELL_LAND)
	var wheel := HqWheel.new()  # as painted on the cover of /root
	wheel.name = "CellWheel"
	wheel.on_paper = true
	wheel.position = Vector2(PAGE_PAD.x + 8.0, y0 + LINE_PX + 22.0)
	wheel.size = Vector2(side, side)
	rp.add_child(wheel)
	wheel.show_state(c.doc, c.root_dmg, c.doc_combos, c.hq_max)
	var x: float = PAGE_PAD.x + 16.0 + side
	var lw: float = rp.size.x - x - PAGE_PAD.x
	var y: float = y0 + LINE_PX + 4.0
	var ws: Array = c.doc.keys()
	IdSort.sort_ids(ws)
	for k in ws:
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(c.doc[k]))
		if d != null:
			y = _line_at(rp, "%s%s" % [TextDb.t(d, "display_name"), (" (" + tr("OFF") + ")") if c.root_dmg.has(int(k)) else ""], x, y, lw)
	for cb in c.doc_combos:
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(cb["id"]))
		if d != null:
			y = _line_at(rp, "%s: %s" % [tr("COMBO"), TextDb.t(d, "display_name")], x, y, lw)
	for o in c.crew:
		for t in o.tal:
			var bt: String = BHqLook.bench_text(gs.cell.bench_of(t))
			if bt != "":
				var tal: BTalentData = gs.RK.talents.get(t, null)
				var nm: String = TextDb.t(tal, "display_name").to_upper() if tal != null else t
				y = _line_at(rp, "%s . %s%s" % [o.cs.to_upper(), nm, "" if gs.is_benched(o.id) else " (" + tr("ACTIVE") + ")"], x, y, lw)


## The rule of a talent only the wheel's kit knows, with what it does in a raid.
func _kit_rule(key: String, kit: Dictionary) -> String:
	var words: String = TalentW2Text.text(key)
	return words if words != "" else String(kit.get("rule", ""))


## A pen line at (x, y) `w` wide; returns the y under it.
func _line_at(page: Control, words: String, x: float, y: float, w: float) -> float:
	var l: Label = NotebookPieces.pen(words, LINE_PX - 6, w)
	l.position = Vector2(x, y)
	page.add_child(l)
	return y + LINE_PX - 2.0


## PHB1 INCIDENT REPORTS: the left page lists the stolen documents in the order they were taken (a press lays one on the right page).
func _report_pages() -> void:
	var lp: Control = _book.left_page
	var rp: Control = _book.right_page
	_head_on(lp, tr("INCIDENT REPORTS"))
	var rs: Array[Dictionary] = gs.archive.reports if gs.archive != null else ([] as Array[Dictionary])
	var y: float = PAGE_PAD.y + HEAD_H
	if rs.is_empty():
		var none: Label = NotebookPieces.pen(tr("No documents taken yet."), LINE_PX, lp.size.x - PAGE_PAD.x * 2.0)
		none.name = "NoReports"
		none.position = Vector2(PAGE_PAD.x + 8.0, y)
		lp.add_child(none)
		y += LINE_PX + 24.0
	var boss: FwState = gs.boss_state()
	if boss != null:
		_boss_paper(lp, rp, boss, y + rs.size() * 40.0 + 10.0, rs.is_empty())
	var pick: int = BOSS_PAPER if report_picked == BOSS_PAPER and boss != null else report_picked if report_picked >= 0 and report_picked < rs.size() else rs.size() - 1
	for i in rs.size():
		var r: Dictionary = rs[i]
		var b: VerbSticker = BVerb.sticker("%02d  %s" % [int(r["n"]), String(r["name"]).to_upper()], VerbSticker.Fill.YELLOW if i == pick else VerbSticker.Fill.WHITE, TAB_PX, 0.0)
		b.name = "Report_%d" % i
		BVerb.seat(b, Vector2(PAGE_PAD.x, y), Vector2(lp.size.x - PAGE_PAD.x * 2.0 - 40.0, 34.0))
		var ii: int = i
		b.pressed.connect(func() -> void:
			report_picked = ii
			refresh())
		lp.add_child(b)
		y += 40.0
	if pick < 0:
		return
	var rr: Dictionary = rs[pick]
	var py: float = PAGE_PAD.y + 8.0
	for ln in [tr("CORPORATE SECURITY DIVISION"), tr("INCIDENT REPORT // CONFIDENTIAL"), tr("SUBJECT: unauthorized incursion, %s.") % String(rr["name"]).to_upper(),
			tr("The intruders crossed the perimeter and took the building apart room by room. Our ICE did not hold."),
			tr("Everything of value in the building has been taken. The inventory is attached.")]:
		py = _line(rp, String(ln), py, LINE_PX - 4)


## The paper stolen from the boss (FwBossDoc), the last thing in the list: on page `rp` when it was asked for or nothing else is there.
func _boss_paper(lp: Control, rp: Control, boss: FwState, y: float, alone: bool) -> void:
	var words: String = TextDb.t(FwContent.shared().enemies[boss.enemy_id], "display_name")
	var on: bool = alone or report_picked == BOSS_PAPER
	var b: VerbSticker = BVerb.sticker(words, VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.PINK, TAB_PX, 0.0)
	b.name = "BossPaper"
	BVerb.seat(b, Vector2(PAGE_PAD.x, y), Vector2(lp.size.x - PAGE_PAD.x * 2.0 - 40.0, 34.0))
	b.pressed.connect(func() -> void:
		report_picked = BOSS_PAPER
		refresh())
	lp.add_child(b)
	if not on:
		return
	var sheet: Rect2 = FwBossDoc.panel_rect()
	var k: float = minf((rp.size.x - PAGE_PAD.x * 2.0) / sheet.size.x, (rp.size.y - PAGE_PAD.y * 2.0) / sheet.size.y)
	var doc := FwBossDoc.new()
	doc.name = "BossDoc"
	doc.setup(FwBossDoc.params()["canvas"][0] * k)
	doc.position = (rp.size - sheet.size * k) * 0.5 - sheet.position * k
	rp.add_child(doc)
	doc.show_panel(FwBossModel.boss_panel(boss, FwContent.shared()), words)


## The left page's header (the kind in pen on a highlighter swipe), as `_head` draws it.
func _head_on(pg: Control, word: String) -> void:
	var l: Label = NotebookPieces.pen(word, 26)
	l.name = "Header"
	l.position = Vector2(PAGE_PAD.x, PAGE_PAD.y)
	var sw: ColorRect = NotebookPieces.highlight(Vector2(l.size.x + 24.0, l.size.y * 0.8), 0, -1.2)
	sw.position = l.position + Vector2(-8.0, l.size.y * 0.15)
	pg.add_child(sw)
	pg.add_child(l)
