class_name BNetrunRewardView
extends BView
## PRS1 (HQ9, designer 2026-11-24) / PNC1 (2.8, designer 2026-11-28): the netrun-complete reward page. It is no composition notebook: it is
## the corporation's stolen documents laid on the desk. LEFT sheet: the corporation's incident report on the incursion it just suffered
## (letterhead, redaction bars, the site, what was taken, in the corporation's voice, short), with the cell's intercepted ledger and SKIP.
## RIGHT sheet: the stolen goods list (the weapons and upgrades the cell can take, each with its price and TAKE) and the suspected
## conspirators (the operatives on offer, with their photos). Moves as before (BCampaignSession.roll_netrun_reward: always an operative;
## a full roster asks to sell one; skip): intents `nr:take:N`, `nr:skip`, `sell:ID`. View only.

const BOOK_W := 1080.0
const BOOK_H := 560.0
const SHEET_W := 520.0
const SHEET_GAP := 40.0
const SHEET_TOP := 8.0
const SHEET_TILT := 0.8
const PAD := Vector2(26.0, 20.0)
const ROW_H := 108.0
const OP_ROW_H := 150.0
const PHOTO_W := 96.0
const CHIP_DIE := 58.0
## Free paper under an implant's note.
const NOTE_FREE := 14.0
const NOTE_SIZE := Vector2(190.0, 84.0)
const TEXT_X := 226.0
const PEN_PX := 16
## How much of our HQ a repair gives back, large on its note.
const MUCH_PX := 34
## Somebody new: the prints of their two jobs under their class, the gap between, and where the note about what we lack stands.
const JOB_SIZE := Vector2(106.0, 76.0)
const JOB_TOP := 44.0
const JOB_GAP := 14.0
const LACK_X := 86.0
const LACK_BOW := 0.25
const HEAD_PX := 26
const TAKE_PX := 28.0
const SKIP_PX := 26.0
## Where TAKE stands in a row (its slot), and what the words leave free for it.
const TAKE_SLOT := Vector2(124.0, 56.0)
const TAKE_ROOM := 104.0
## A price, in the red pencil: its size.
const PRICE_PX := 26
## The site's photo on the report: its size at most (it keeps its shape where the words leave less), its tilt, the free paper over it.
const SITE_SIZE := Vector2(330.0, 208.0)
const SITE_TILT := 2.2
const SITE_FREE := 14.0
const SKIP_SLOT := Vector2(110.0, 56.0)
const SELL_PX := 14.0
const MONO_PX := 14
## The letterhead band's height, the redaction bar's height, the report's paper and the corporation's ink.
const BAND_H := 52.0
const BAR_H := 13.0
const REPORT_PAPER := Palette.PAPER
const CORP_INK := Palette.HQ_SLATE
const REDACT := Palette.INK
## The seal's radius and the rule under the letterhead; the letters and the dark rim of what we have.
const SEAL_R := 22.0
const RULE_PX := 2.0
const PURSE_PX := 24
const PURSE_RIM := 7
## PTT2: the MENDER pick panel's inset and lift (px).
const MENDER_INSET := 16.0
const MENDER_LIFT := 24.0

var look: BOpsLook = BOpsLook.shared()
## The street the run was won in is behind it (`BLootOver`): no picture and no dim of its own.
var over_street := false
## The house just taken as the street showed it, cut out round our mark (`BRunEnd`); null: a photo from elsewhere in the city.
var site_picture: Texture2D = null
var _stage: Control = null
## How far the papers have come (`slide`).
var _slid := 1.0
## The second paper starts so much later, as a share of the way.
const LATE := 0.25


func _ready() -> void:
	resized.connect(_place)


func _place() -> void:
	if _stage != null:
		_stage.position = ((size - Vector2(BOOK_W, BOOK_H)) * 0.5).round()


func _rebuild() -> void:
	clear(self)
	_stage = null
	if gs == null:
		return
	if look.backdrop_texture != null and not over_street:
		var bg := TextureRect.new()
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
	dim.visible = not over_street
	add_child(dim)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = Vector2(BOOK_W, BOOK_H)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var left: Control = _sheet("ReportSheet", Vector2(0.0, SHEET_TOP), REPORT_PAPER, -SHEET_TILT)
	var right: Control = _sheet("GoodsSheet", Vector2(SHEET_W + SHEET_GAP, SHEET_TOP), Palette.NOTE_PAPER, SHEET_TILT)
	_report(left)
	_goods(right)
	_place()
	if BWheel2Pickers.needed(gs, false, true):  # PTT2: a waiting MENDER repair is spent here (the netrun-complete page: the doctrine milestone's page)
		var mp := BWheel2Pickers.new().setup(gs, false, true)
		mp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		mp.grow_vertical = Control.GROW_DIRECTION_BEGIN
		mp.offset_left = MENDER_INSET
		mp.offset_bottom = -MENDER_LIFT
		mp.intent.connect(func(m: String) -> void: intent.emit(m))
		add_child(mp)
	slide(_slid)


## The report shows `picture` of the site from now on (null: as it does).
func show_site(picture: Texture2D) -> void:
	if picture == null:
		return
	site_picture = picture
	_rebuild()
	slide(_slid)


## The two papers on their way from below the picture (0) to their place (1), one after the other.
func slide(k: float) -> void:
	_slid = k
	if _stage == null:
		return
	var n := 0
	for paper: Control in _stage.get_children():
		var left := 1.0 - clampf(k * (1.0 + LATE) - LATE * n, 0.0, 1.0)
		paper.position.y = SHEET_TOP + get_viewport_rect().size.y * left * left * left
		n += 1
	for c in get_children():
		if c != _stage and c is Control:
			(c as Control).modulate.a = k


## One sheet of paper on the desk: a plain control (so its tilt holds) with a soft shadow and the paper under its content.
func _sheet(nm: String, at: Vector2, paper: Color, tilt_deg: float) -> Control:
	var s := Control.new()
	s.name = nm
	s.position = at
	s.size = Vector2(SHEET_W, BOOK_H - SHEET_TOP * 2.0)
	s.pivot_offset = s.size * 0.5
	s.rotation_degrees = tilt_deg
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		s.draw_rect(Rect2(Vector2(6.0, 9.0), s.size), Color(Palette.SHADOW, 0.55))
		s.draw_rect(Rect2(Vector2.ZERO, s.size), paper)
		s.draw_rect(Rect2(Vector2.ZERO, s.size), Color(Palette.INK, 0.25), false, 1.0))
	_stage.add_child(s)
	return s


## A typed line in the corporation's mono face.
func _typed(t: String, px: int, w: float, ink: Color = CORP_INK) -> Label:
	var l: Label = BRewardLook.text(t, Palette.mono(), px, ink, true)
	l.custom_minimum_size.x = w
	l.size.x = w
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A black redaction bar `w` px wide.
func _bar(w: float) -> ColorRect:
	var b := ColorRect.new()
	b.name = "Redaction"
	b.color = REDACT
	b.size = Vector2(w, BAR_H)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## The name of the site just taken, or a plain word. The street itself is gone from the campaign by now.
func _site_name() -> String:
	var called := TakenTicket.called(gs, gs.crew_book.last_site())
	return called.to_upper() if called != "" else "THE SITE"


## LEFT: the corporation's incident report, then the cell's intercepted ledger (credits, crew) and the way out (SKIP; the sells of a
## full roster).
func _report(pg: Control) -> void:
	var c: BCampaignState = gs.c
	var w: float = pg.size.x - PAD.x * 2.0
	# the letterhead of the one enemy: seal, name and division in its own green, as on the raid's order and in the file at the end
	var corp := load("res://content/corporations/%s.tres" % c.corp.to_lower()) as CorporationData
	var style := CorpHouseStyle.of(corp.id)
	var green := style.color().darkened(AuditDossier.LETTERHEAD_DARKEN)
	var band := Control.new()
	band.name = "Letterhead"
	band.size = Vector2(pg.size.x, BAND_H)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func() -> void:
		CorpSeal.draw_seal(band, Vector2(PAD.x + SEAL_R, BAND_H * 0.5 + 4.0), SEAL_R, corp.id, green, style.name_shown(corp.display_name))
		band.draw_rect(Rect2(PAD.x, BAND_H + 4.0, w, RULE_PX), green))
	pg.add_child(band)
	var from: Label = BRewardLook.text(corp.letterhead_name, Palette.body_medium(), UiTheme.font_px(UiTheme.TITLE), green)
	from.name = "CorpName"
	from.position = Vector2(PAD.x + SEAL_R * 2.0 + 14.0, 6.0)
	band.add_child(from)
	var office: Label = BRewardLook.text(style.division, Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.END_TYPE_SOFT)
	office.name = "Division"
	office.position = Vector2(from.position.x, from.position.y + from.get_combined_minimum_size().y - 4.0)
	band.add_child(office)
	var y: float = BAND_H + 16.0
	var head: Label = _typed("INCIDENT REPORT // CONFIDENTIAL", MONO_PX + 2, w)
	head.name = "ReportHeader"
	head.position = Vector2(PAD.x, y)
	pg.add_child(head)
	y += head.size.y + 10.0
	var lines: Array[String] = [
		"SUBJECT: unauthorized incursion, %s." % _site_name(),
		"The intruders crossed the perimeter and took the building apart room by room. Our ICE did not hold.",
		"Everything of value in the building has been taken. The inventory is attached.",
		"The persons named in the attached list are suspected conspirators. Treat them as hostile.",
	]
	for n in lines.size():
		var l: Label = _typed(lines[n], MONO_PX, w)
		l.name = "ReportLine_%d" % n
		l.position = Vector2(PAD.x, y)
		pg.add_child(l)
		y += l.size.y + 6.0
		if n == 1 or n == 2:
			var bar: ColorRect = _bar(w * (0.55 if n == 1 else 0.8))  # the corporation blacks out what it will not admit
			bar.position = Vector2(PAD.x, y)
			pg.add_child(bar)
			y += BAR_H + 8.0
	# the cell's intercepted ledger, in the same typed hand
	y += 10.0
	var ledger: Label = _typed("INTERCEPTED LEDGER: CREW %d / %d" % [c.crew.size(), gs.roster_cap()], MONO_PX, w, CORP_INK.lightened(0.2))
	ledger.name = "Ledger"
	ledger.position = Vector2(PAD.x, y)
	pg.add_child(ledger)
	# what the cell has: the same lime on the same dark body as on the city
	var purse: Label = BRewardLook.text(BCostPen.credit_text(c.credits), Palette.display(), PURSE_PX, Palette.CELL_ACID)
	purse.add_theme_color_override(&"font_outline_color", Palette.VINYL_EXTRUDE)
	purse.add_theme_constant_override(&"outline_size", PURSE_RIM)
	purse.name = "Purse"
	purse.position = Vector2(pg.size.x - PAD.x - purse.get_combined_minimum_size().x, y + (ledger.size.y - purse.get_combined_minimum_size().y) * 0.5)
	pg.add_child(purse)
	y += ledger.size.y + 8.0
	if c.crew.size() >= gs.roster_cap():
		# PRS2: the roster is full: a new operative needs a place, so the page offers to sell one (the offer itself stays)
		var full: Label = _typed("ROSTER FULL. Sell an operative to make room, or skip.", MONO_PX, w, CORP_INK)
		full.name = "RosterFull"
		full.position = Vector2(PAD.x, y)
		pg.add_child(full)
		y += full.size.y + 8.0
		var col_w: float = w * 0.5
		for n in c.crew.size():
			var o: BOperativeState = c.crew[n]
			var sell: VerbSticker = BVerb.sticker("%s +$%d" % ["SELL %s" % o.cs.to_upper(), gs.sell_price(o)], VerbSticker.Fill.WHITE, SELL_PX)
			sell.name = "Move_sell_%d" % o.id
			sell.set_meta("move", "sell:%d" % o.id)
			var sm: String = "sell:%d" % o.id
			var who: String = o.cs.to_upper()
			var price: int = gs.sell_price(o)
			sell.pressed.connect(func() -> void: _ask_sell(who, price, sm))
			BVerb.seat(sell, Vector2(PAD.x + col_w * (n % 2) + 4.0, y + 44.0 * (n / 2)), Vector2(col_w - 12.0, 40.0))
			pg.add_child(sell)
	else:
		var shown := SITE_SIZE * minf(1.0, (pg.size.y - PAD.y - y - SITE_FREE) / SITE_SIZE.y)
		var photo := SitePhoto.new(site_picture, look.backdrop_texture, shown)
		photo.position = pg.size - PAD - shown
		photo.rotation_degrees = SITE_TILT
		pg.add_child(photo)
	var skip: VerbSticker = BVerb.sticker("SKIP", VerbSticker.Fill.WHITE, SKIP_PX)
	skip.name = "Move_nr_skip"
	skip.set_meta("move", "nr:skip")
	skip.pressed.connect(func() -> void: intent.emit("nr:skip"))
	BVerb.seat(skip, Vector2(PAD.x, pg.size.y - 80.0), SKIP_SLOT)
	pg.add_child(skip)


## RIGHT: the stolen goods list (every offer that is not an operative), then the suspected conspirators (the operatives).
func _goods(pg: Control) -> void:
	var offers: Array = gs.c.nr
	var y: float = PAD.y
	var head: Label = BRewardLook.text("STOLEN GOODS", Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	head.name = "GoodsHeader"
	head.position = Vector2(PAD.x, y)
	pg.add_child(head)
	var one: Label = NotebookPieces.pen("TAKE ONE", PEN_PX + 2)
	one.name = "TakeOne"
	one.position = Vector2(pg.size.x - PAD.x - one.size.x, y + (head.size.y - one.size.y) * 0.5)
	pg.add_child(one)
	y += head.size.y + 10.0
	for i in offers.size():
		if String((offers[i] as Dictionary)["kind"]) != "op":
			y += _row(pg, i, offers[i], y, ROW_H)
	y += 6.0
	var ch: Label = BRewardLook.text("SUSPECTED CONSPIRATORS", Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	ch.name = "ConspiratorsHeader"
	ch.position = Vector2(PAD.x, y)
	pg.add_child(ch)
	y += ch.size.y + 8.0
	for i in offers.size():
		if String((offers[i] as Dictionary)["kind"]) == "op":
			y += _row(pg, i, offers[i], y, OP_ROW_H)
	# PCW1 LEAK (doctrine combo): where the next raid comes from
	var lk: Dictionary = gs.cell.leak_route() if gs.cell != null else {}
	if not lk.is_empty():
		var rt: Dictionary = lk.get("route", {})
		var src: String = String(rt.get("sourceId", rt.get("target", "?")))
		var words: String = "LEAK: the next raid comes from %s" % src
		if bool(lk.get("early", false)):  # SV1 (SY29): the raid at the next Heat mark, read before it is queued
			words = "LEAK: the raid at Heat %d comes from %s" % [int(lk.get("mark", 0)), src]
		elif not bool(lk["queued"]):
			words = "LEAK: no raid queued yet"
		var ll: Label = BRewardLook.text(words, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.NET_CYAN.darkened(0.45))
		ll.name = "LeakLine"
		ll.position = Vector2(PAD.x, y + 6.0)
		pg.add_child(ll)


## PRS3: a SELL press asks first; only SELL on the post-it sends the move.
func _ask_sell(who: String, price: int, move: String) -> void:
	if has_node("SellConfirm"):
		return
	BSellConfirm.open(self, who, price).accepted.connect(func() -> void: intent.emit(move))


## One offer (number `i` of the offer list) on the right sheet at `y`: its taped piece, its words, its price and TAKE. Returns
## how high it is: `h`, or more where an implant's note needs it.
func _row(pg: Control, i: int, e: Dictionary, y: float, h: float) -> float:
	var row := Control.new()
	row.name = "Offer_%d" % i
	row.position = Vector2(PAD.x, y)
	row.size = Vector2(pg.size.x - PAD.x * 2.0, h - 8.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(row)
	var kind: String = String(e["kind"])
	var id: String = String(e["id"])
	var title: String = ""
	var sub: String = ""
	match kind:
		"op":
			var o: BOperativeState = e["roll"]
			var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), PHOTO_W, i, -2.0 + i * 2.0)
			ph.position = Vector2(8.0, 0.0)
			row.add_child(ph)
			title = "NEW OPERATIVE"
			sub = ContentText.t(gs.K.classes[o.cls], "display_name").to_upper()
		"imp", "impup":
			var d: BImplantData = gs.K.implants[id]
			var chip: Control = NotebookPieces.implant(d, CHIP_DIE, i)
			chip.position = Vector2(8.0, 12.0)
			row.add_child(chip)
			var says := chip.find_child(ImplantChipDress.POST_NAME, true, false) as Control
			if says != null:
				h = maxf(h, chip.position.y + says.position.y + says.size.y + NOTE_FREE)
			title = "NEW IMPLANT" if kind == "imp" else "IMPLANT UPGRADE"  # its note already names it
		"wpn":
			var w: BWeaponData = gs.RK.weapons[id]
			var note: Control = NotebookPieces.post_it(ContentText.t(w, "display_name").to_upper(), NOTE_SIZE, i + 1, -2.0 + i, PEN_PX)
			note.position = Vector2(8.0, 10.0)
			row.add_child(note)
			title = "RAID WEAPON"  # the post-it already names it
		_:
			var note2: Control = NotebookPieces.post_it(_upgrade_word(id), NOTE_SIZE, i + 1, 1.5 - i, PEN_PX)
			note2.position = Vector2(8.0, 10.0)
			if id == "repair":
				var much := NotebookPieces.pen("+%d" % mini(gs.K.lv("repairAmt"), gs.c.hq_max - gs.c.hq_hp), MUCH_PX)
				much.name = "Much"
				much.position = Vector2((NOTE_SIZE.x - much.get_minimum_size().x) * 0.5, NOTE_SIZE.y - much.get_minimum_size().y)
				note2.add_child(much)
			row.add_child(note2)
			title = "FOR OUR HQ" if id == "repair" else "UPGRADE"  # the post-it already says which
	var tx: float = TEXT_X if kind != "imp" and kind != "impup" else TEXT_X + 6.0
	if kind == "op":
		tx = PHOTO_W + 28.0
	elif kind != "imp" and kind != "impup":
		tx = NOTE_SIZE.x + 24.0
	var jobs := kind == "op" and gs.old_raid_out and gs.fw_perks()
	if jobs:  # their class and what they do say more than "new"
		title = sub
		sub = ""
		_jobs_of(row, e["roll"], tx)
	var t1: Label = NotebookPieces.pen(title, PEN_PX + 2, row.size.x - tx - TAKE_ROOM)
	t1.position = Vector2(tx, 10.0)
	row.add_child(t1)
	var sub_h: float = 0.0
	if sub != "":
		var t2: Label = NotebookPieces.pen(sub, PEN_PX, row.size.x - tx - TAKE_ROOM)
		t2.position = Vector2(tx, 10.0 + t1.size.y + 2.0)
		row.add_child(t2)
		sub_h = t2.size.y
	var price: int = int(e["price"])
	var pr: Label = BRewardLook.text(BCostPen.credit_text(price), Palette.pencil(), PRICE_PX, Palette.PENCIL_THREAT)
	pr.name = "Price"
	pr.position = Vector2(tx, 10.0 + t1.size.y + sub_h + 2.0)
	row.add_child(pr)
	if jobs:  # beside TAKE: the prints have the place under the words
		pr.position = Vector2(row.size.x - TAKE_SLOT.x + PAD.x * 0.5 + (TAKE_SLOT.x - pr.get_minimum_size().x) * 0.5, (row.size.y + TAKE_SLOT.y) * 0.5)
	var take: VerbSticker = BVerb.sticker("TAKE", VerbSticker.Fill.YELLOW, TAKE_PX)
	take.name = "Move_nr_take_%d" % i
	take.set_meta("move", "nr:take:%d" % i)
	take.disabled = gs.c.credits < price or (kind == "op" and gs.c.crew.size() >= gs.roster_cap())
	if take.disabled:
		UiTip.note(take, "Roster full: sell an operative." if kind == "op" and gs.c.crew.size() >= gs.roster_cap() else "Not enough credits.")
	var mv: String = "nr:take:%d" % i
	take.pressed.connect(func() -> void: intent.emit(mv))
	BVerb.seat(take, Vector2(row.size.x - TAKE_SLOT.x + PAD.x * 0.5, (row.size.y - TAKE_SLOT.y) * 0.5), TAKE_SLOT)
	row.add_child(take)
	return h


## The two jobs of `o` on the paper of their offer, and, where nobody of ours does one of them, that in pen with an arrow to it.
func _jobs_of(row: Control, o: BOperativeState, x: float) -> void:
	var lack := ""
	for job in [JobPrint.new(JobPrint.FIGHT, JobPrint.fight_of(gs, o), JOB_SIZE, -1.2), JobPrint.new(JobPrint.RAID, JobPrint.raid_of(o.cls), JOB_SIZE, 1.4)] as Array[JobPrint]:
		job.position = Vector2(x, JOB_TOP)
		row.add_child(job)
		var word := NotebookPieces.pen(job.word(), PEN_PX)
		word.position = Vector2(x + (JOB_SIZE.x - word.size.x) * 0.5, JOB_TOP + JOB_SIZE.y + 2.0)
		row.add_child(word)
		if job.nobody_of(gs):
			lack = String(job.name)  # the raid's comes last: it is what a cell lacks most
		x += JOB_SIZE.x + JOB_GAP
	if lack == "":
		return
	var to := row.get_node(lack) as Control
	var note := NotebookPieces.pen("NOBODY OF US DOES THIS", PEN_PX)
	note.name = "Lack"
	note.position = Vector2(PHOTO_W + 28.0 + LACK_X, 8.0)
	row.add_child(note)
	var from := Vector2(note.position.x + note.size.x * 0.5, note.position.y + note.size.y)
	var tip := Vector2(to.position.x + to.size.x * 0.6, to.position.y + 4.0)
	var arrow := Control.new()
	arrow.name = "LackArrow"
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void: NotebookInk.arrow(arrow, from, tip, LACK_BOW, NotebookPieces.PEN, NotebookLook.shared().mark_px, 7.0))
	row.add_child(arrow)


## The taped piece of offer `i` on the sheet; null: it is not there.
func piece_of(i: int) -> Control:
	var row := find_child("Offer_%d" % i, true, false)
	return row.get_child(0) as Control if row != null else null


## The words of a workshop upgrade id (`slot:OPID`, inv, depot, vault, repair).
func _upgrade_word(id: String) -> String:
	if id.begins_with("slot:"):
		var o: BOperativeState = gs.c.op(int(id.substr(5)))
		return "%s: %s" % ["EXTRA WEAPON SLOT", o.cs.to_upper() if o != null else "?"]
	match id:
		"inv":
			return "MORE WEAPON STORAGE"
		"depot":
			return "RAID SHOP DEPOT SLOT"
		"vault":
			return "VAULT"
		"repair":
			return "REPAIR THE HQ"
	return id.to_upper()
