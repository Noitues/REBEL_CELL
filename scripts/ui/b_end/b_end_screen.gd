class_name BEndScreen
extends Control
## Campaign B end screen, look B7 "Threat Assessment" (SC8b; designer pick 2026-11-17; spec `end2/PORT_NOTE.md`). The screen is
## the corporation's document about the Cell, on its desk. LOSE: the pristine assessment (verdict THREAT NEUTRALIZED, CASE
## CLOSED, the stamp INCURSION REPELLED per end kind). WIN: the same document with the same fields, defaced by the Cell
## (the `Deface` container: strike, marks, stickers; art supplies the look, the seam here is placeholders from Palette tokens).
## One `_build_*` per field of the form; each registers the anchors the deface reads. Every figure is read from the session.
## Board: 1920 x 1080 (the frame's px), scaled to fit the screen below the HUD bar; the HUD bar (kit HudBar) is the screen's.
## Read only: it emits `new_campaign(seed)`, `closed()` or `menu_requested()`.

## Start a new campaign from this seed (the next seed after the run's).
signal new_campaign(seed: int)
## Back to the main menu.
signal closed()
## The HUD bar's MENU was pressed (the shell opens its pause menu).
signal menu_requested()
## Unused here (the end screen has no campaign move); kept so every B screen has the same signal contract.
@warning_ignore("unused_signal")
signal intent(move: String)

const BOARD := Vector2(1920, 1080)
const SHEET := Rect2(20, 104, 1170, 940)
const SHEET_TILT := 0.3
const ATT := Rect2(1130, 146, 500, 860)
const ATT_TILT := -1.2
## The two carbon copies under the sheet: [rect, tilt]; copy 3 (blue-grey) lowest, copy 2 (yellow).
const CARBON_3 := Rect2(36, 126, 1170, 940)
const CARBON_3_TILT := -1.3
const CARBON_2 := Rect2(28, 114, 1170, 940)
const CARBON_2_TILT := -0.6
const CARBON_LIGHT := 0.55
const COPY_OF := 3
const FORM_SERIES := 3
const FORM_BASE := 113
const COLUMN_X := 1650.0
const STICKY := Rect2(1648, 108, 252, 338)
const PHOTO := Rect2(1640, 470, 272, 318)
const NEW_BTN := Rect2(1655, 812, 250, 74)
const MENU_BTN := Rect2(1675, 945, 210, 56)
const NEW_STEP := 34
const MENU_STEP := 26
const CLIP_AT := Vector2(1170, 520)
const CLIP_SIZE := Vector2(60, 70)
## Field boxes, sheet-local.
const F_STRIP_Y := 88.0
const F_STRIP_H := 61.0
const F_STRIP: Array[Vector2] = [Vector2(32, 336), Vector2(376, 212), Vector2(596, 132), Vector2(736, 418)]
const F_TERR := Rect2(32, 456, 568, 225)
const F_HEAT := Rect2(612, 456, 546, 220)
const F_HACKS := Rect2(36, 691, 359, 185)
const F_RAIDS := Rect2(407, 691, 751, 177)
const VERDICT_POS := Vector2(32, 168)
const VERDICT_W := 730.0
const VERDICT_MAX := 84
const CAUSE_Y := 262.0
const SUB_Y := 312.0
const MARKER_RECT := Rect2(32, 340, 760, 100)
const EXHIBIT_SLOT := Rect2(790, 164, 334, 236)
const FILED_AT := Vector2(610, 396)
const FOOTER_Y := 881.0
const STAMP_AT := Vector2(1006, 898)
const STAMP_PX := 28
const RULER_PX := 14
## The papers' drop: eased out on a cubic (durations and offsets are BEndLook's).
const DROP_EASE := Tween.EASE_OUT
const DROP_TRANS := Tween.TRANS_CUBIC
const NOT_AT := Vector2(760, 975)
const SIGN_RECT := Rect2(430, 905, 220, 40)
const MUG_CELL := Vector2(200, 360)
const MUG_PHOTO := Vector2(156, 214)
const MUG_X: Array[float] = [100.0, 304.0]
const MUG_Y := 122.0
const MUG_FOOT := 26.0
const ATT_FOOT_ROOM := 700.0
const MAX_RAID_ROWS := 5
const RAID_STEP_MAX := 22.0
const RAID_STEP_MIN := 18.0
const RAID_FOOT_H := 16.0
const RAID_AVAIL := 94.0
const SEG := 20
const NO_HQ := "-"
const PURGE_PREFIX := "PURGE: "
const CREW_MARK := Rect2(1300, 1000, 286, 70)
const CLEAR_COLUMN := 40.0
const HAND_RING_W := 4.0
## CO2 batch 2 (art, build-ceded look call): dense table rows (the TERRITORY cells, the HACKS list) are marked with one
## short pencil underline or tick in the dossier pen (GreasePencilMark.Ink.PEN, dark), never a closed loop and never
## white: a loop round a word 26 px from the next row stacked into blobs. The underline runs this far past the word
## (px, per side) and this far under its baseline (px); the table pencil is this share of the kit's wax width.
const UNDERLINE_PAD := 3.0
const UNDERLINE_GAP := 2.0
const TABLE_PEN_SHARE := 0.5
## A got hack's tick (row-local px, in writing order).
const HACK_TICK: Array[Vector2] = [Vector2(4, 13), Vector2(9, 18), Vector2(18, 5)]

## The fate words of the personnel attachment.
const FATE_FREE := "AT LARGE"
const FATE_CAPTURED := "CAPTURED"
const FATE_DECEASED := "DECEASED"

var gs: BCampaignSession = null
var look: BEndLook = BEndLook.shared()
## The footer line of NEW CAMPAIGN: "next seed N".
var seed_text: Label = null
var buttons: Dictionary = {}
var hud: HudBar = null
var crumb: Label = null
## The pieces (tests and captures read them).
var papers: Control = null
var board: Control = null
var sheet: PaperSheet = null
var attachment: PaperSheet = null
var carbons: Array[PaperSheet] = []
var column: Control = null
var deface: Control = null
var grime: Control = null
var stamp: RubberStamp = null
var filed_stamp: RubberStamp = null
var photo: BEndSurvey = null
var dial: BEndDial = null
var sticky: Control = null
var hq_bar: Control = null
var sign_label: Label = null
var verdict_label: Label = null
var cause_label: Label = null
var subline_label: Label = null
var marker_label: Label = null
var copy_label_form: Label = null
var copy_label_sticky: Label = null
var territory_head: Label = null
var territory_legend: Label = null
var hacks_head: Label = null
var hacks_unlock: Label = null
var hq_figure: Label = null
var crew_alive_label: Label = null
## Field boxes by number (1..8) and the anchors the deface reads: name -> Control.
var fields: Dictionary = {}
var anchors: Dictionary = {}
## Territory cell labels by site id; the fate label (and detail) by callsign; the raid resolution labels in row order.
var cells: Dictionary = {}
var fate_labels: Dictionary = {}
var fate_details: Dictionary = {}
var raid_labels: Array[Label] = []
var raid_notes: Array[Label] = []
## The verbs take presses (false while the paper is still arriving).
var armed: bool = true
var _drop_tw: Tween = null
var _beats_tw: Tween = null
var _fade_tw: Tween = null
var _stamps_pending: bool = false


## Call Down: the finished campaign (screen "end").
func setup(session: BCampaignSession) -> void:
	gs = session
	refresh()


func _ready() -> void:
	theme = UiTheme.build(1.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit_board)
	MotionSkip.register_passive(self)
	if gs != null:
		refresh()


# ------------------------------------------------------------------ the words and numbers (read from the session)

## True when the campaign was won.
func is_won() -> bool:
	return gs.c.result == "won"


## The verdict word: the corporation's own (LOSE), which the Cell strikes (WIN).
func verdict_word() -> String:
	return tr("THREAT: LOW / CONTAINED") if is_won() else tr("THREAT NEUTRALIZED")


## The cause line: won, or lost and how (end_kind: boss = the HQ assault failed, cell = no runner left, hq = HQ fell).
func headline() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("THE CORP HQ FELL TO THE CELL")
	match c.end_kind:
		"boss":
			return tr("THE ASSAULT ON THE CORP HQ FAILED")
		"cell":
			return tr("EVERY OPERATIVE OF THE CELL IS GONE")
		"hq":
			return tr("THE CELL'S HQ WAS OVERRUN")
	return tr("THE CAMPAIGN IS NOT OVER")


## The corp-voice line under the cause.
func subline() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("%d of %d hacks extracted. The corp HQ street was breached at Heat %d.") % [c.hacks.size(), gs.cr.hacks.size(), c.heat]
	match c.end_kind:
		"hq":
			if c.raids.is_empty():
				return tr("The cell HQ was overrun. No appeal is offered.")
			var purge: bool = not c.raids.is_empty() and int(c.raids[c.raids.size() - 1].get("heat", 0)) >= gs.K.lv("heatMax")
			if purge:
				return tr("Raid %d, the PURGE, reached the cell HQ. No appeal is offered.") % c.raids.size()
			return tr("Raid %d reached the cell HQ. No appeal is offered.") % c.raids.size()
		"boss":
			return tr("The assault on the corp HQ street failed at Heat %d. No appeal is offered.") % c.heat
		"cell":
			return tr("No operative of the cell is left. No appeal is offered.")
	return ""


## The stamp's words: won, or lost and how (the INCURSION REPELLED family).
func stamp_word() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("UNDER CONTROL")
	match c.end_kind:
		"boss":
			return tr("ASSAULT REPELLED")
		"cell":
			return tr("CELL TERMINATED")
	return tr("INCURSION REPELLED")


## The HQ integrity the screen shows: after the last raid, so 0 when the campaign was lost at our HQ.
func hq_integrity() -> int:
	var c: BCampaignState = gs.c
	if c.result == "lost" and c.end_kind == "hq":
		return 0
	return c.hq_hp


## The form number ("03-117"): a fixed series and the seed.
func form_no() -> String:
	return "%02d-%03d" % [FORM_SERIES, FORM_BASE + gs.c.seed]


## "copy 1 of 3": the form's copy number (the carbons are copies 2 and 3).
func copy_text() -> String:
	return tr("copy %d of %d") % [1, COPY_OF]


## The operatives of the attachment, crew first then the lost (a callsign in both lists is one operative):
## [{cs, cls, lv, alive}].
func personnel() -> Array:
	var c: BCampaignState = gs.c
	var out: Array = []
	var listed: Dictionary = {}
	for o in c.crew:
		listed[o.cs] = true
		out.append({"cs": o.cs, "cls": o.cls, "lv": o.lv, "alive": true, "id": o.id})
	for cs in c.lost_ops:
		if listed.has(cs):
			continue
		listed[cs] = true
		out.append({"cs": cs, "cls": "", "lv": 0, "alive": false, "id": -1})
	return out


## The fate of one operative: {word, detail}. Won: AT LARGE. Lost and alive in the crew: CAPTURED when stationed at our HQ
## (it fell with them), else AT LARGE "last seen <site>". Gone from the crew: DECEASED.
func fate_of(p: Dictionary) -> Dictionary:
	var c: BCampaignState = gs.c
	if not bool(p["alive"]):
		return {"word": tr(FATE_DECEASED), "detail": ""}
	if c.result == "won":
		return {"word": tr(FATE_FREE), "detail": ""}
	var at: String = c.station_of(int(p["id"]))
	if at == BCampaignState.HQ:
		return {"word": tr(FATE_CAPTURED), "detail": ""}
	return {"word": tr(FATE_FREE), "detail": tr("last seen %s") % at}


## The raid resolution word of one raid record, given the HQ integrity after it.
func raid_word(r: Dictionary, hq_after: int) -> String:
	var w: String
	match String(r["grade"]):
		BCampaignRaid.GRADE_HELD:
			w = tr("HELD")
		BCampaignRaid.GRADE_REACHED:
			w = tr("HQ BREACHED, HELD")
		_:
			w = tr("OVERRUN, HQ LOST") if hq_after <= 0 else tr("OVERRUN, CELL SURVIVED")
	if int(r.get("heat", 0)) >= gs.K.lv("heatMax"):
		w = tr(PURGE_PREFIX) + w
	return w


## The raid table: [{n, heat, word, dmg, hq_after, survived}] in order, the HQ after each raid from the record's `hqAfter`
## (or, for a record without it, the HQ maximum less the damage so far).
func raid_rows() -> Array:
	var c: BCampaignState = gs.c
	var out: Array = []
	var run: int = c.hq_max
	var i: int = 0
	for r in c.raids:
		i += 1
		var dmg: int = int(r.get("hqDmg", 0))
		run = maxi(0, run - dmg)
		var after: int = int(r["hqAfter"]) if r.has("hqAfter") else run
		# a held raid is followed by a repair, so hqAfter can sit above the HQ less the damage
		var repaired: int = maxi(0, after - (int(r["hq0"]) - dmg)) if r.has("hq0") and r.has("hqAfter") else 0
		run = after
		if c.result == "lost" and c.end_kind == "hq" and i == c.raids.size():
			after = 0
		var word: String = raid_word(r, after)
		out.append({"n": i, "heat": int(r.get("heat", 0)), "word": word, "dmg": dmg, "hq_after": after, "repaired": repaired,
			"survived": String(r["grade"]) == BCampaignRaid.GRADE_OVERRUN and after > 0})
	return out


## Territory: the (chain, tier) cell word of every non-HQ site by id: CELL (claimed), RETAKEN (taken back), "-" (else).
func territory() -> Dictionary:
	var out: Dictionary = {}
	for s in gs.c.sites:
		if String(s["id"]) == BCampaignState.HQ:
			continue
		var st: String = String(s["state"])
		out[String(s["id"])] = tr("CELL") if st == "claimed" else (tr("RETAKEN") if st == "taken" else NO_HQ)
	return out


## The crew alive (the HUD counts the captured too: they are alive) and the places.
func crew_alive() -> int:
	return gs.c.crew.size()


# ------------------------------------------------------------------ build

## Rebuilds the screen from the session.
func refresh() -> void:
	BView.clear(self)
	buttons.clear()
	fields.clear()
	anchors.clear()
	cells.clear()
	fate_labels.clear()
	fate_details.clear()
	raid_labels.clear()
	raid_notes.clear()
	carbons.clear()
	photo = null
	stamp = null
	filed_stamp = null
	grime = null
	if gs == null:
		return
	var won: bool = is_won()
	var bg := ColorRect.new()
	bg.color = look.desk
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_desk(look)
	board = Control.new()
	board.name = "Board"
	board.size = BOARD
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	papers = Control.new()
	papers.name = "Papers"
	papers.size = BOARD
	papers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(papers)
	_build_carbons()
	_build_attachment()
	_build_sheet(won)
	_build_clip()
	column = Control.new()
	column.name = "Column"
	column.size = BOARD
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(column)
	_build_column(won)
	deface = Control.new()
	deface.name = "Deface"
	deface.size = BOARD
	deface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(deface)
	_build_deface(won)
	_build_hud()
	_fit_board()
	_arrive(won)


func _place(parent: Control, n: Control, r: Rect2, tilt: float) -> void:
	n.position = r.position
	n.size = r.size
	n.pivot_offset = r.size * 0.5
	n.rotation_degrees = tilt
	parent.add_child(n)


func _paper(stock: Color, r: Rect2, tilt: float, nm: String) -> PaperSheet:
	var p := PaperSheet.new(stock, tilt, 0)
	p.name = nm
	p.clip = false
	p.speckle = look.memo_speckle
	var content := Control.new()
	content.name = "Content"
	content.custom_minimum_size = r.size
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	_place(papers, p, r, tilt)
	return p


func _content(p: PaperSheet) -> Control:
	return p.get_node("Content") as Control


func _lbl(parent: Control, text: String, pos: Vector2, px: int, font: Font, color: Color, w: float = 0.0,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = align
	l.position = pos
	if w > 0.0:
		l.size = Vector2(w, px * 1.4)
	parent.add_child(l)
	return l


func _fill(parent: Control, r: Rect2, color: Color, nm: String = "") -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nm != "":
		c.name = nm
	parent.add_child(c)
	return c


func _frame(parent: Control, r: Rect2, line: Color, fill: Color, width: int = 2, nm: String = "") -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = line
	sb.set_border_width_all(width)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nm != "":
		p.name = nm
	parent.add_child(p)
	return p


## The largest size of `font` (up to `max_px`) at which `text` fits `w`.
func _fit_px(font: Font, text: String, w: float, max_px: int) -> int:
	var px: int = max_px
	while px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 2
	return px


func _build_carbons() -> void:
	var c3 := _paper(Palette.END_NOTE_BLUE.lerp(Palette.END_REPORT, CARBON_LIGHT), CARBON_3, CARBON_3_TILT, "Carbon3")
	var c2 := _paper(Palette.END_NOTE_YELLOW.lerp(Palette.END_REPORT, CARBON_LIGHT), CARBON_2, CARBON_2_TILT, "Carbon2")
	carbons.append(c3)
	carbons.append(c2)


## The field box: a soft-grey frame, its number tab and caption, and an optional right-hand total; returns the box.
func _field(n: int, r: Rect2, caption: String) -> Control:
	var box := _frame(_content(sheet), r, Palette.END_TYPE_SOFT, Color(Palette.END_TYPE_SOFT, 0.06), 2, "Field%d" % n)
	var tab := _fill(box, Rect2(0, 0, 28, 28), Palette.END_TYPE_SOFT)
	_lbl(tab, str(n), Vector2(8, 3), 16, Palette.mono(), Palette.END_REPORT)
	_lbl(box, caption, Vector2(40, 3), 18, Palette.body(), Palette.END_TYPE_INK)
	fields[n] = box
	return box


func _build_sheet(won: bool) -> void:
	sheet = _paper(Palette.END_REPORT, SHEET, SHEET_TILT, "Sheet")
	_build_banner()
	_build_fields_head(won)
	_build_headline(won)
	_build_territory()
	_build_heat()
	_build_hacks()
	_build_raids_hq(won)
	_build_footer(won)
	if not won:
		_build_exhibit_note()
		_build_case_closed()
		grime = Control.new()
		grime.name = "Grime"
		grime.size = SHEET.size
		grime.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content(sheet).add_child(grime)


func _build_banner() -> void:
	var c := _content(sheet)
	var band := _fill(c, Rect2(0, 0, SHEET.size.x, 76), Palette.END_STAMP_SOLACE, "Banner")
	var seal := Control.new()
	seal.name = "Seal"
	seal.position = Vector2(30, 14)
	seal.size = Vector2(48, 48)
	seal.draw.connect(func() -> void:
		seal.draw_arc(seal.size * 0.5, 22.0, 0.0, TAU, 32, Palette.END_REPORT, 3.0)
		seal.draw_arc(seal.size * 0.5, 13.0, 0.0, TAU, 24, Palette.END_REPORT, 2.0))
	band.add_child(seal)
	var house := CorpHouseStyle.of(StringName(gs.c.corp.to_lower()))
	_lbl(band, house.name_shown(gs.c.corp).to_upper(), Vector2(94, 14), 38, Palette.body_medium(), Palette.END_REPORT)
	_lbl(band, tr("SECURITY OPERATIONS"), Vector2(368, 30), 19, Palette.body(), Palette.END_REPORT)
	_lbl(band, tr("THREAT ASSESSMENT"), Vector2(SHEET.size.x - 730, 8), 28, Palette.body_medium(), Palette.END_REPORT, 700, HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl(band, tr("form TA-3"), Vector2(SHEET.size.x - 450, 50), 16, Palette.mono(), Palette.END_REPORT)
	_lbl(band, tr("No. %s") % form_no(), Vector2(SHEET.size.x - 330, 50), 16, Palette.mono(), Palette.END_REPORT)
	copy_label_form = _lbl(band, copy_text(), Vector2(SHEET.size.x - 190, 50), 16, Palette.mono(), Palette.END_REPORT)
	copy_label_form.name = "CopyForm"


func _build_fields_head(won: bool) -> void:
	var rows: Array = [[tr("SUBJECT"), "REBEL_CELL"], [tr("CITY GRID"), gs.c.corp.to_upper()], [tr("SEED"), str(gs.c.seed)],
		[tr("ATTACHMENTS"), tr("A personnel     B photo") if won else tr("A personnel   B note   C photo")]]
	for i in 4:
		var r := Rect2(F_STRIP[i].x, F_STRIP_Y, F_STRIP[i].y, F_STRIP_H)
		var box := _frame(_content(sheet), r, Palette.END_TYPE_SOFT, Color(Palette.END_TYPE_SOFT, 0.06), 2, "Strip%d" % (i + 1))
		var tab := _fill(box, Rect2(0, 0, 26, 26), Palette.END_TYPE_SOFT)
		_lbl(tab, str(i + 1), Vector2(7, 3), 16, Palette.mono(), Palette.END_REPORT)
		_lbl(box, String(rows[i][0]), Vector2(38, 3), 18, Palette.body(), Palette.END_TYPE_INK)
		_lbl(box, String(rows[i][1]), Vector2(12, 30), 20, Palette.paper_bold(), Palette.END_TYPE_INK)
		fields[i + 1] = box


func _build_headline(won: bool) -> void:
	var c := _content(sheet)
	var f := Palette.body_medium()
	var px: int = _fit_px(f, verdict_word(), VERDICT_W, VERDICT_MAX)
	verdict_label = _lbl(c, verdict_word(), VERDICT_POS, px, f, Palette.END_STAMP_SOLACE)
	verdict_label.name = "Verdict"
	anchors["verdict"] = verdict_label
	_lbl(c, tr("CAUSE"), Vector2(38, CAUSE_Y + 14), 18, Palette.body(), Palette.END_TYPE_SOFT)
	cause_label = _lbl(c, headline(), Vector2(105, CAUSE_Y), 36, Palette.body_medium(), Palette.END_TYPE_INK)
	cause_label.name = "Cause"
	subline_label = _lbl(c, subline(), Vector2(105, SUB_Y), 19, Palette.body(), Palette.END_TYPE_SOFT)
	subline_label.name = "Subline"
	var mk := Control.new()
	mk.name = "MarkerLine"
	mk.position = MARKER_RECT.position
	mk.size = MARKER_RECT.size
	mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(mk)
	anchors["marker_line"] = mk
	var ex := Control.new()
	ex.name = "ExhibitSlot"
	ex.position = EXHIBIT_SLOT.position
	ex.size = EXHIBIT_SLOT.size
	ex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ex)
	anchors["exhibit_slot"] = ex


## LOSE: the crew's last note, clipped to the exhibit slot.
func _build_exhibit_note() -> void:
	var ex: Control = anchors["exhibit_slot"]
	_lbl(ex, tr("EXHIBIT B"), Vector2(14, 0), 20, Palette.body_medium(), Palette.END_TYPE_INK)
	_lbl(ex, tr("the crew's last note"), Vector2(150, 4), 16, Palette.body(), Palette.END_TYPE_SOFT)
	var note := _frame(ex, Rect2(6, 36, 322, 150), Palette.END_TYPE_SOFT, Palette.END_ANNEX, 1, "ExhibitNote")
	var words := _lbl(note, tr("hold the door if they get through"), Vector2(14, 20), 30, Palette.hand(), Palette.END_TYPE_INK, 296)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	words.custom_minimum_size.x = 296.0
	words.size = Vector2(296, 110)
	_lbl(ex, tr("recovered after raid %d") % gs.c.raids.size(), Vector2(10, 196), 15, Palette.body(), Palette.END_TYPE_SOFT)


## LOSE: the CASE CLOSED block (the game keeps no date: the last raid is the timestamp).
func _build_case_closed() -> void:
	var c := _content(sheet)
	var house := CorpHouseStyle.of(StringName(gs.c.corp.to_lower()))
	var blk := Control.new()
	blk.name = "CaseClosed"
	blk.position = Vector2(105, 352)
	blk.size = Vector2(430, 80)
	blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(blk)
	_lbl(blk, tr("CASE CLOSED"), Vector2(0, 0), 28, Palette.body_medium(), Palette.END_STAMP_SOLACE)
	_lbl(blk, tr("No. %s, closed after raid %d") % [form_no(), gs.c.raids.size()], Vector2(0, 34), 17, Palette.body(), Palette.END_TYPE_SOFT)
	_lbl(blk, tr("case officer: %s, security ops") % house.auditor, Vector2(0, 56), 17, Palette.body(), Palette.END_TYPE_SOFT)
	filed_stamp = RubberStamp.new(tr("FILED"), Palette.END_STAMP_SOLACE, 44, -4.0)
	filed_stamp.name = "FiledStamp"
	filed_stamp.position = FILED_AT - filed_stamp.size * 0.5
	c.add_child(filed_stamp)


func _build_territory() -> void:
	var c: BCampaignState = gs.c
	var box := _field(5, F_TERR, tr("TERRITORY"))
	var terr := territory()
	var held: int = 0
	var retaken: int = 0
	for k in terr:
		if terr[k] == tr("CELL"):
			held += 1
		elif terr[k] == tr("RETAKEN"):
			retaken += 1
	var total: int = terr.size()
	territory_head = _lbl(box, tr("%d of %d held") % [held, total], Vector2(F_TERR.size.x - 260, 0), 26, Palette.paper_bold(), Palette.END_TYPE_INK, 250, HORIZONTAL_ALIGNMENT_RIGHT)
	var chains: int = 0
	for s in c.sites:
		if String(s["id"]) != BCampaignState.HQ:
			chains = maxi(chains, int(s["chain"]) + 1)
	var col_x: Array[float] = [12.0, 118.0, 266.0, 414.0]
	for t in BCampaignSession.TIERS:
		_lbl(box, tr("TIER %d") % (t + 1), Vector2(col_x[t + 1] + 36, 34), 18, Palette.body(), Palette.END_TYPE_SOFT)
	var row_h: float = 26.0
	for r in chains:
		var y: float = 56.0 + r * row_h
		var letter: String = gs.cr.city_chains[r] if r < gs.cr.city_chains.length() else str(r + 1)
		_lbl(box, tr("CHAIN %s") % letter, Vector2(col_x[0], y), 20, Palette.body(), Palette.END_TYPE_INK)
		for s in c.sites:
			if String(s["id"]) == BCampaignState.HQ or int(s["chain"]) != r:
				continue
			var x: float = col_x[int(s["tier"])]
			var word: String = String(terr[String(s["id"])])
			# CO2-b1 (A-214): a held or retaken cell is a kit grease-pencil loop round its word, not a flat rect
			var cell := Control.new()
			cell.name = "cell_" + String(s["id"])
			cell.position = Vector2(x, y - 2)
			cell.size = Vector2(140, 23)
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(cell)
			if word == tr("RETAKEN") or word == tr("CELL"):
				var cps := PencilSet.under(cell)
				cps.begin()
				# CO2 batch 2: one short pen underline under the word (rows are one line apart: no loop)
				var ww: float = Palette.paper_bold().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
				var uy: float = -5.0 + Palette.paper_bold().get_ascent(20) + UNDERLINE_GAP
				var sd: int = absi(String(s["id"]).hash()) % 97 + 1
				var line: Array[PackedVector2Array] = [PencilShapes.hand_line(Vector2((cell.size.x - ww) * 0.5 - UNDERLINE_PAD, uy),
					Vector2((cell.size.x + ww) * 0.5 + UNDERLINE_PAD, uy), sd, GreasePencilMark.stroke_width() * TABLE_PEN_SHARE)]
				cps.stroke("underline", line, GreasePencilMark.Ink.PEN, PencilSet.AUTO, 0.0, false, sd, false, TABLE_PEN_SHARE)
				cps.end()
			var l := _lbl(cell, word, Vector2(0, -5), 20, Palette.paper_bold(), Palette.END_STAMP_SOLACE if word == tr("RETAKEN") else Palette.END_TYPE_INK, 140, HORIZONTAL_ALIGNMENT_CENTER)
			cells[String(s["id"])] = l
			anchors["cell_" + String(s["id"])] = cell
	territory_legend = _lbl(box, tr("CELL %d    RETAKEN %d    - %d    (%d sites)") % [held, retaken, total - held - retaken, total],
		Vector2(12, F_TERR.size.y - 34), 20, Palette.body(), Palette.END_TYPE_SOFT)


func _build_heat() -> void:
	var box := _field(6, F_HEAT, tr("HEAT AT CLOSURE"))
	dial = BEndDial.new()
	dial.name = "Dial"
	dial.heat = gs.c.heat
	dial.heat_max = maxi(1, gs.K.lv("heatMax"))
	for k in ["heatRaid1", "heatRaid2", "heatRaid3"]:
		dial.marks.append(gs.K.lv(k))
	dial.marks.append(dial.heat_max)
	dial.band_names = PackedStringArray([tr("COOL"), tr("NOTICED"), tr("FLAGGED"), tr("HUNTED")])
	dial.position = Vector2((F_HEAT.size.x - 420.0) * 0.5, 30)
	dial.size = Vector2(420, F_HEAT.size.y - 36)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(dial)


func _build_hacks() -> void:
	var c: BCampaignState = gs.c
	var box := _field(7, F_HACKS, tr("HACKS EXTRACTED"))
	var list: Array = gs.cr.hacks
	for i in list.size():
		var id: String = String((list[i] as Dictionary)["id"])
		var got: bool = c.hacks.has(id)
		var row := Control.new()
		row.name = "hack_%d" % i
		row.position = Vector2(14, 40 + i * 28)
		row.size = Vector2(240, 26)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(row)
		# CO2 batch 2: a got hack is one pen tick (no loop, no white: rows are one line apart); a missing one is its soft text
		var hps := PencilSet.under(row)
		hps.begin()
		if got:
			var tick: Array[PackedVector2Array] = [PackedVector2Array(HACK_TICK)]
			hps.stroke("tick", tick, GreasePencilMark.Ink.PEN, PencilSet.AUTO, 0.0, false, i + 1, false, TABLE_PEN_SHARE)
		hps.end()
		_lbl(row, String((list[i] as Dictionary)["name"]).to_upper(), Vector2(28, 0), 20, Palette.paper_bold() if got else Palette.paper(), Palette.END_TYPE_INK if got else Palette.END_TYPE_SOFT)
		anchors["hack_%d" % i] = row
	hacks_head = _lbl(box, "%d/%d" % [c.hacks.size(), list.size()], Vector2(F_HACKS.size.x - 140, 52), 48, Palette.paper_bold(), Palette.END_TYPE_INK, 130, HORIZONTAL_ALIGNMENT_RIGHT)
	hacks_unlock = _lbl(box, tr("the corp HQ unlocks at %d hacks") % gs.K.lv("hacksNeeded"), Vector2(F_HACKS.size.x - 160, 112), 15, Palette.body(), Palette.END_TYPE_SOFT, 150, HORIZONTAL_ALIGNMENT_RIGHT)
	hacks_unlock.autowrap_mode = TextServer.AUTOWRAP_WORD
	hacks_unlock.custom_minimum_size.x = 150.0
	hacks_unlock.size = Vector2(150, 50)


func _build_raids_hq(won: bool) -> void:
	var c: BCampaignState = gs.c
	var box := _field(8, F_RAIDS, tr("RAIDS  /  CELL HQ"))
	var xs: Array[float] = [14.0, 70.0, 150.0, 410.0]
	for i in 4:
		_lbl(box, [tr("#"), tr("HEAT"), tr("RESOLUTION"), tr("HQ")][i], Vector2(xs[i], 34), 16, Palette.body(), Palette.END_TYPE_SOFT, 80.0 if i == 3 else 0.0,
			HORIZONTAL_ALIGNMENT_RIGHT if i == 3 else HORIZONTAL_ALIGNMENT_LEFT)
	var all: Array = raid_rows()
	var rows: Array = all.slice(maxi(0, all.size() - MAX_RAID_ROWS))
	var notes: int = 0
	if won:
		for r in rows:
			if bool(r["survived"]) and int(r["dmg"]) > 0:
				notes += 1
	var step: float = clampf((RAID_AVAIL - notes * RAID_FOOT_H) / maxf(1.0, float(rows.size())), RAID_STEP_MIN, RAID_STEP_MAX)
	var y: float = 52.0
	var hq_sum: int = 0
	var counts: Dictionary = {}
	for a in c.raids:
		counts[String(a["grade"])] = int(counts.get(String(a["grade"]), 0)) + 1
		hq_sum += int(a.get("hqDmg", 0))
	for r in rows:
		var word: String = String(r["word"])
		var green: bool = bool(r["survived"]) or word.contains("HQ LOST")
		_lbl(box, str(r["n"]), Vector2(xs[0], y), 20, Palette.paper(), Palette.END_TYPE_INK)
		_lbl(box, str(r["heat"]), Vector2(xs[1], y), 20, Palette.paper(), Palette.END_TYPE_INK)
		var wl := _lbl(box, word, Vector2(xs[2], y), 20, Palette.paper_bold() if green else Palette.paper(), Palette.END_STAMP_SOLACE if green else Palette.END_TYPE_INK)
		raid_labels.append(wl)
		_lbl(box, ("-%d" % int(r["dmg"])) if int(r["dmg"]) > 0 else "0", Vector2(xs[3], y), 20, Palette.paper(), Palette.END_TYPE_INK, 80.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y += step
		if won and bool(r["survived"]) and int(r["dmg"]) > 0 and notes > 0:
			notes -= 1
			raid_notes.append(_lbl(box, (tr("HQ took %d damage, repaired to %d/%d, the cell held on") % [int(r["dmg"]), int(r["hq_after"]), c.hq_max]) if int(r["repaired"]) > 0 else (tr("HQ took %d damage, the cell held on") % int(r["dmg"])), Vector2(xs[2], y - 3), 15, Palette.body(), Palette.END_TYPE_SOFT))
			y += RAID_FOOT_H
	_lbl(box, tr("held %d") % int(counts.get(BCampaignRaid.GRADE_HELD, 0)), Vector2(xs[0], F_RAIDS.size.y - 28), 20, Palette.paper_bold(), Palette.END_TYPE_INK)
	_lbl(box, tr("breached %d") % int(counts.get(BCampaignRaid.GRADE_REACHED, 0)), Vector2(xs[2] - 20, F_RAIDS.size.y - 28), 20, Palette.paper_bold(), Palette.END_TYPE_INK)
	_lbl(box, tr("overrun %d") % int(counts.get(BCampaignRaid.GRADE_OVERRUN, 0)), Vector2(xs[2] + 170, F_RAIDS.size.y - 28), 20, Palette.paper_bold(), Palette.END_TYPE_INK)
	_lbl(box, "-%d" % hq_sum if hq_sum > 0 else "0", Vector2(xs[3], F_RAIDS.size.y - 28), 20, Palette.paper_bold(), Palette.END_TYPE_INK, 80.0, HORIZONTAL_ALIGNMENT_RIGHT)
	# the HQ block (right of the table)
	var hx: float = 520.0
	_lbl(box, tr("CELL HQ INTEGRITY"), Vector2(hx, 34), 17, Palette.body(), Palette.END_TYPE_SOFT)
	hq_figure = _lbl(box, "%d/%d" % [hq_integrity(), c.hq_max], Vector2(hx, 54), 52, Palette.paper_bold(), Palette.END_TYPE_INK)
	hq_bar = Control.new()
	hq_bar.name = "HqBar"
	hq_bar.position = Vector2(hx, 124)
	hq_bar.size = Vector2(F_RAIDS.size.x - hx - 14.0, 36)
	hq_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var filled: int = ceili(float(hq_integrity()) * SEG / float(maxi(1, c.hq_max)))
	hq_bar.draw.connect(func() -> void:
		var w: float = hq_bar.size.x / SEG
		for i in SEG:
			var r := Rect2(i * w + 1.0, 0.0, w - 2.0, hq_bar.size.y)
			if i < filled:
				hq_bar.draw_rect(r, Palette.END_TYPE_INK)
			else:
				hq_bar.draw_rect(r, Palette.END_TYPE_SOFT, false, 1.0))
	box.add_child(hq_bar)
	anchors["hq_bar"] = hq_bar


func _build_footer(won: bool) -> void:
	var c := _content(sheet)
	var house := CorpHouseStyle.of(StringName(gs.c.corp.to_lower()))
	var tab := _fill(c, Rect2(36, FOOTER_Y, 28, 28), Palette.END_TYPE_SOFT)
	_lbl(tab, "9", Vector2(8, 3), 16, Palette.mono(), Palette.END_REPORT)
	_lbl(c, tr("DISPOSITION"), Vector2(76, FOOTER_Y + 4), 18, Palette.body(), Palette.END_TYPE_INK)
	_lbl(c, tr("routed: %s, legal, archive") % tr(house.division).to_lower(), Vector2(200, FOOTER_Y + 4), 18, Palette.paper(), Palette.END_TYPE_SOFT)
	_lbl(c, tr("filed by: security ops"), Vector2(200, FOOTER_Y + 36), 18, Palette.paper(), Palette.END_TYPE_SOFT)
	sign_label = _lbl(c, house.auditor.capitalize(), SIGN_RECT.position, 32, Palette.hand(), Palette.END_BALLPOINT, SIGN_RECT.size.x)
	sign_label.name = "Signature"
	stamp = RubberStamp.new(stamp_word(), Palette.END_STAMP_SOLACE, STAMP_PX, -3.0)
	stamp.name = "Stamp"
	stamp.position = STAMP_AT - stamp.size * 0.5
	c.add_child(stamp)
	anchors["stamp"] = stamp


## Attachment A: the personnel (2 x n mugs: height chart, photo, placard, fate); a lost operative is redacted.
func _build_attachment() -> void:
	attachment = _paper(Palette.END_ANNEX, ATT, ATT_TILT, "AttachmentA")
	var c := _content(attachment)
	_lbl(c, tr("ATTACHMENT A"), Vector2(18, 38), 16, Palette.mono(), Palette.END_TYPE_SOFT)
	_lbl(c, tr("to TA-3 No. %s") % form_no(), Vector2(150, 44), 15, Palette.mono(), Palette.END_TYPE_SOFT)
	_lbl(c, tr("IDENTIFIED OPERATIVES"), Vector2(18, 60), 28, Palette.body_medium(), Palette.END_TYPE_INK)
	crew_alive_label = _lbl(c, tr("%d CREW ALIVE") % crew_alive(), Vector2(300, 100), 18, Palette.paper_bold(), Palette.END_STAMP_SOLACE, 180, HORIZONTAL_ALIGNMENT_RIGHT)
	var people: Array = personnel()
	var rows: int = ceili(people.size() / 2.0)
	var k: float = clampf(ATT_FOOT_ROOM / (maxf(1.0, rows) * MUG_CELL.y), 0.5, 1.0)
	var n: int = 0
	for p in people:
		var cs: String = String(p["cs"])
		var at := Vector2(MUG_X[n % 2], MUG_Y + 20.0 + (n / 2) * MUG_CELL.y * k)
		var mug := Control.new()
		mug.name = "mug_" + cs
		mug.position = at
		mug.size = MUG_CELL * k
		mug.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(mug)
		_build_mug(mug, p, n + 1, k)
		anchors["mug_" + cs] = mug
		n += 1
	_lbl(c, tr("page 2 of 2"), Vector2(18, 820), 15, Palette.mono(), Palette.END_TYPE_SOFT)


func _build_mug(mug: Control, p: Dictionary, idx: int, k: float) -> void:
	var cs: String = String(p["cs"])
	var ph := Vector2(MUG_PHOTO.x, MUG_PHOTO.y) * k
	var alive: bool = bool(p["alive"])
	var face: Control
	if alive:
		face = BHqLook.bust(String(p["cls"]), cs, ph)
		var m := ShaderMaterial.new()
		m.shader = CARD_GREY
		face.material = m
		for ch in face.get_children():
			if ch is TextureRect:
				(ch as TextureRect).material = m
	else:
		var stock := ColorRect.new()
		stock.color = Palette.END_TYPE_SOFT
		stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face = stock
	face.position = Vector2.ZERO
	face.size = ph
	mug.add_child(face)
	face.name = "Photo"
	var ruler := Control.new()
	ruler.name = "Ruler"
	ruler.position = Vector2(ph.x - 30.0, 0)
	ruler.size = Vector2(30, ph.y)
	ruler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler.draw.connect(func() -> void:
		for i in 4:
			var yy: float = 16.0 + i * (ruler.size.y - 40.0) / 3.0
			ruler.draw_line(Vector2(0, yy), Vector2(8, yy), Palette.END_REPORT, 1.0)
			ruler.draw_string(Palette.mono(), Vector2(10, yy + 5), str(200 - i * 10), HORIZONTAL_ALIGNMENT_LEFT, -1, RULER_PX, Palette.END_REPORT))
	mug.add_child(ruler)
	var plate := _fill(mug, Rect2(0, ph.y - 4.0 * k, ph.x, 64.0 * k), Palette.END_TYPE_INK, "Placard")
	_lbl(plate, cs, Vector2(8, 2), 24, Palette.paper_bold(), Palette.END_REPORT, ph.x - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	if alive:
		_lbl(plate, tr("%s    lv %d") % [String(p["cls"]).to_upper(), int(p["lv"])], Vector2(8, 34), 16, Palette.paper(), Palette.END_REPORT, ph.x - 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_lbl(plate, tr("#%s-%d closed") % [form_no(), idx], Vector2(4, 32), 16, Palette.paper(), Palette.END_REPORT, ph.x - 8.0, HORIZONTAL_ALIGNMENT_CENTER)
		var bar := _fill(mug, Rect2(-4, ph.y * 0.35, ph.x * 0.72, 26), Palette.END_TYPE_INK, "RedactedBar")
		_lbl(bar, tr("REDACTED"), Vector2(0, 2), 16, Palette.mono(), Palette.END_REPORT, bar.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		anchors["redacted_" + cs] = bar
	var fate: Dictionary = fate_of(p)
	var fy: float = ph.y + 70.0 * k
	var fl := _lbl(mug, String(fate["word"]), Vector2(0, fy), 22, Palette.paper_bold(), Palette.END_STAMP_SOLACE if not alive or String(fate["word"]) == tr(FATE_CAPTURED) else Palette.END_TYPE_INK, ph.x, HORIZONTAL_ALIGNMENT_CENTER)
	fl.name = "Fate"
	fate_labels[cs] = fl
	if String(fate["detail"]) != "":
		fate_details[cs] = _lbl(mug, String(fate["detail"]), Vector2(0, fy + 26), 18, Palette.paper(), Palette.END_TYPE_INK, ph.x, HORIZONTAL_ALIGNMENT_CENTER)


const CARD_GREY := preload("res://shaders/card_grey.gdshader")


func _build_clip() -> void:
	var clip := Control.new()
	clip.name = "BinderClip"
	clip.position = Vector2(SHEET.position.x, SHEET.position.y) + CLIP_AT
	clip.size = CLIP_SIZE
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.draw.connect(func() -> void:
		clip.draw_rect(Rect2(Vector2(0, 14), Vector2(CLIP_SIZE.x, CLIP_SIZE.y - 14.0)), Palette.END_TYPE_INK)
		clip.draw_rect(Rect2(Vector2(8, 0), Vector2(CLIP_SIZE.x - 16.0, 22)), Palette.END_TYPE_SOFT, false, 3.0))
	papers.add_child(clip)


func _build_column(won: bool) -> void:
	_build_sticky(won)
	_build_photo(won)
	_build_verbs()


func _build_sticky(won: bool) -> void:
	var house := CorpHouseStyle.of(StringName(gs.c.corp.to_lower()))
	var p := _frame(column, STICKY, Palette.END_NOTE_YELLOW.darkened(0.15), Palette.END_NOTE_YELLOW, 1, "RoutingSticky")
	p.rotation_degrees = 1.0
	p.pivot_offset = STICKY.size * 0.5
	sticky = p
	_lbl(p, tr("ROUTING  //"), Vector2(14, 20), 20, Palette.body_medium(), Palette.END_TYPE_INK)
	copy_label_sticky = _lbl(p, copy_text(), Vector2(130, 20), 19, Palette.hand(), Palette.END_TYPE_INK)
	copy_label_sticky.name = "CopySticky"
	_lbl(p, tr("TA-3  No. %s") % form_no(), Vector2(14, 52), 14, Palette.mono(), Palette.END_TYPE_SOFT)
	var depts: Array[String] = [tr(house.division).to_lower(), tr("security ops"), tr("legal"), tr("archive")]
	for i in 4:
		var y: float = 86.0 + i * 42.0
		_frame(p, Rect2(14, y + 4, 18, 18), Palette.END_TYPE_INK, Color(Palette.END_TYPE_INK, 0.0), 2)
		_lbl(p, "x", Vector2(18, y), 18, Palette.paper_bold(), Palette.END_TYPE_INK)
		_lbl(p, depts[i], Vector2(40, y + 1), 16, Palette.paper(), Palette.END_TYPE_INK)
		var ini: String = look.slip_initials[i] if i < look.slip_initials.size() else ""
		_lbl(p, ini, Vector2(STICKY.size.x - 46, y), 20, Palette.hand(), Palette.END_BALLPOINT, 50)
	_lbl(p, tr("action:"), Vector2(14, 268), 18, Palette.paper(), Palette.END_TYPE_INK)
	_lbl(p, tr("NOTE + PURSUE") if won else tr("NOTE + CLOSE"), Vector2(100, 268), 18, Palette.paper_bold(), Palette.END_TYPE_INK)
	var foot := Control.new()
	foot.name = "StickyFoot"
	foot.position = Vector2(14, 296)
	foot.size = Vector2(STICKY.size.x - 28.0, 34)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(foot)
	anchors["sticky_foot"] = foot


func _build_photo(won: bool) -> void:
	var pol := _frame(column, PHOTO, Palette.END_TYPE_SOFT, Palette.END_REPORT, 1, "PhotoCard")
	pol.rotation_degrees = -1.0
	pol.pivot_offset = PHOTO.size * 0.5
	photo = BEndSurvey.new(look.picture_of(gs.c.corp), true) if won else BEndCityPhoto.new(false)
	photo.name = "Survey"
	photo.position = Vector2(8, 8)
	photo.size = Vector2(PHOTO.size.x - 16.0, 236)
	var c: BCampaignState = gs.c
	var cols: int = 1
	photo.rows = maxi(1, c.n_ch)
	for s in c.sites:
		cols = maxi(cols, int(s["col"]))
		var hq: bool = String(s["id"]) == BCampaignState.HQ
		if won:
			continue
		photo.sites.append({"id": String(s["id"]), "col": int(s["col"]), "row": int(s["row"]),
			"claimed": not hq and String(s["state"]) == "claimed", "hq": hq})
	photo.cols = cols
	pol.add_child(photo)
	if photo is BEndCityPhoto:
		(photo as BEndCityPhoto).shoot(gs)
	anchors["photo_hq"] = photo
	_lbl(pol, tr("EXHIBIT B") if won else tr("EXHIBIT C"), Vector2(10, 254), 18, Palette.body_medium(), Palette.END_TYPE_INK)
	_lbl(pol, tr("corp HQ street, at closure") if won else tr("site survey, cell HQ, after raid %d") % c.raids.size(), Vector2(10, 278), 14, Palette.body(), Palette.END_TYPE_SOFT, PHOTO.size.x - 20.0)


func _build_verbs() -> void:
	var nb := VinylButton.new(TextDb.mark("NEW CAMPAIGN"), VinylSticker.Fill.PINK, NEW_STEP)
	nb.name = "NewCampaign"
	nb.lockless = true
	nb.position = NEW_BTN.position
	nb.custom_minimum_size = NEW_BTN.size
	nb.size = NEW_BTN.size
	nb.pressed.connect(func() -> void: new_campaign.emit(gs.c.seed + 1))
	buttons["new"] = nb
	column.add_child(nb)
	seed_text = _lbl(column, tr("next seed %d") % (gs.c.seed + 1), NEW_BTN.position + Vector2(40, NEW_BTN.size.y - 6), 18, Palette.mono(), Palette.TEXT_HI, 190, HORIZONTAL_ALIGNMENT_CENTER)
	seed_text.name = "NextSeed"
	var mb := VinylButton.new(TextDb.mark("MAIN MENU"), VinylSticker.Fill.WHITE, MENU_STEP)
	mb.name = "MainMenu"
	mb.lockless = true
	mb.position = MENU_BTN.position
	mb.custom_minimum_size = MENU_BTN.size
	mb.size = MENU_BTN.size
	mb.pressed.connect(func() -> void: closed.emit())
	buttons["close"] = mb
	column.add_child(mb)


# ------------------------------------------------------------------ deface (WIN)

## Board position of local point `p` of node `n` (the sheets are tilted; the deface lies in the board's frame).
func _at(n: Control, p: Vector2 = Vector2.ZERO) -> Vector2:
	return board.get_global_transform().affine_inverse() * (n.get_global_transform() * p)


func _tilt_of(n: Control) -> float:
	return rad_to_deg(n.get_global_transform().get_rotation() - board.get_global_transform().get_rotation())


func _mark(text: String, at: Vector2, px: int, color: Color, font: Font, tilt: float, nm: String) -> Label:
	var l := _lbl(deface, text, at, px, font, color)
	l.name = nm
	l.rotation_degrees = tilt
	return l


## The Cell's marks on the document (WIN only; the look is art's: these are placeholders from Palette tokens).
func _build_deface(won: bool) -> void:
	deface.visible = won
	if not won:
		return
	var pink := Palette.CELL_PINK
	var v: Label = verdict_label
	var vw: float = Palette.body_medium().get_string_size(v.text, HORIZONTAL_ALIGNMENT_LEFT, -1, v.get_theme_font_size("font_size")).x
	var strike := _fill(deface, Rect2(_at(v, Vector2(0, v.size.y * 0.55)), Vector2(vw, 8)), pink, "Strike")
	strike.rotation_degrees = -1.0
	_mark(tr("THE CITY IS OURS."), _at(anchors["marker_line"] as Control), 104, pink, Palette.hand(), -2.0, "CityIsOurs")
	_mark(tr("still standing"), _at(anchors["hq_bar"] as Control, Vector2(160, -66)), 24, pink, Palette.pencil(), _tilt_of(anchors["hq_bar"] as Control), "StillStanding")
	_mark(tr("NOT"), NOT_AT, 52, Palette.END_TYPE_INK, Palette.display(), -6.0, "NotSticker")
	for p in personnel():
		var mug: Control = anchors["mug_" + String(p["cs"])]
		if bool(p["alive"]):
			_mark(tr("FREE"), _at(mug, Vector2(6, 120)), 56, pink, Palette.hand(), _tilt_of(mug) - 4.0, "Free_" + String(p["cs"]))
		else:
			var bar: Control = anchors["redacted_" + String(p["cs"])]
			var heart := _fill(deface, Rect2(_at(mug, Vector2(MUG_PHOTO.x - 36.0, -22.0)), Vector2(44, 40)), Palette.STICKER_PINK, "Heart_" + String(p["cs"]))
			heart.rotation_degrees = _tilt_of(mug)
			_mark(tr("for %s") % String(p["cs"]), _at(bar, Vector2(0, 30)), 26, pink, Palette.hand(), _tilt_of(mug), "For_" + String(p["cs"]))
	_mark(tr("TOO LATE"), _at(anchors["sticky_foot"] as Control), 40, pink, Palette.pencil(), -2.0, "TooLate")
	var wgo := _fill(deface, CREW_MARK, Palette.CORP_SOLACE, "CrewMark")
	wgo.rotation_degrees = -3.0
	_lbl(wgo, tr("WE GOT OUT."), Vector2(10, 6), 48, Palette.display(), Palette.END_TYPE_INK, CREW_MARK.size.x - 20.0)
	var ph: Control = anchors["photo_hq"]
	var rg := _frame(deface, Rect2(_at(ph, Vector2(60, 50)), Vector2(120, 110)), pink, Color(pink, 0.0), int(HAND_RING_W), "PhotoRing")
	rg.rotation_degrees = _tilt_of(ph)
	_mark(tr("OURS"), _at(ph, Vector2(10, 10)), 48, pink, Palette.hand(), -4.0, "Ours")


# ------------------------------------------------------------------ HUD, desk, fit, motion

## The kit HUD bar (the same fill as the host's, BGame.fill_hud): the Heat gauge, HQ, credits and the crew (n of the crew places); only MENU works.
func _build_hud() -> void:
	var c: BCampaignState = gs.c
	hud = HudBar.new()
	hud.name = "HudBar"
	hud.set_screen("", tr("CAMPAIGN OVER"))
	BGame.fill_hud(hud, gs, false)  # the campaign is over: no run block
	hud.loadout_button.visible = false
	hud.daemon_button.visible = false
	hud.menu_pressed.connect(func() -> void: menu_requested.emit())
	add_child(hud)
	crumb = Label.new()
	crumb.name = "Crumb"
	crumb.text = tr("%s CITY GRID   //   SEED %d   //   CAMPAIGN OVER") % [c.corp.to_upper(), c.seed]
	crumb.add_theme_font_override("font", Palette.mono())
	crumb.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	crumb.add_theme_color_override("font_color", Palette.TEXT_MID)
	crumb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	crumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crumb)


## The HUD bar's rect on the screen (the screen's px).
func hud_rect() -> Rect2:
	return Rect2(Vector2(UiTheme.SP_M, UiTheme.SP_S), Vector2(size.x * 0.6, HudBar.BAND_HEIGHT))


## The sheet's rect on the screen (global px of the untilted box, for the overlap tests).
func sheet_rect() -> Rect2:
	return Rect2(board.position + SHEET.position * board.scale.x, SHEET.size * board.scale.x)


func _desk(L: BEndLook) -> void:
	var g := Gradient.new()
	g.set_color(0, Palette.NO_TINT)
	g.set_color(1, L.desk_vignette)
	g.set_offset(0, L.desk_vignette_clear)
	var vt := GradientTexture2D.new()
	vt.gradient = g
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.0, 1.0)
	var grain := FastNoiseLite.new()
	grain.seed = L.desk_grain_seed
	grain.frequency = L.desk_grain_freq
	var nt := NoiseTexture2D.new()
	nt.noise = grain
	nt.seamless = true
	for t: Texture2D in [nt, vt]:
		var r := TextureRect.new()
		r.texture = t
		r.name = "DeskGrain" if t == nt else "DeskVignette"
		r.stretch_mode = TextureRect.STRETCH_TILE if t == nt else TextureRect.STRETCH_SCALE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if t == nt:
			r.modulate = Color(Palette.NO_TINT, L.desk_grain)
		add_child(r)


## The board (BOARD px) scaled to fit the screen and centred; the HUD bar and the crumb keep the screen's px.
func _fit_board() -> void:
	if board == null:
		return
	var k: float = minf(size.x / BOARD.x, size.y / BOARD.y) if size.x > 0.0 and size.y > 0.0 else 1.0
	board.scale = Vector2.ONE * k
	board.position = (size - BOARD * k) * 0.5
	if hud != null:
		var r := hud_rect()
		hud.position = r.position
		hud.size = r.size
	if crumb != null:
		crumb.position = Vector2(size.x * 0.6 + UiTheme.SP_L, UiTheme.SP_M)
		crumb.size = Vector2(size.x * 0.4 - UiTheme.SP_L * 2.0, UiTheme.SP_L)


## The papers drop from above (ease-out cubic), the stamps land, the deface pops (WIN), then the verbs arm. Reduced effects:
## a cross-fade. Headless / tests: the finished screen at once.
func _arrive(won: bool) -> void:
	var L := look
	armed = true
	if Motion.animating():
		var drop: float = L.drop_s_won if won else L.drop_s_lost
		var at_stamp: float = L.stamp_s_won if won else L.stamp_s_lost
		var at_arm: float = L.arm_s_won if won else L.arm_s_lost
		papers.position = Vector2(0.0, -L.drop_px)
		stamp.hold_back()
		if filed_stamp != null:
			filed_stamp.hold_back()
		if won:
			deface.modulate.a = 0.0
		_set_armed(false)
		_stamps_pending = true
		_drop_tw = papers.create_tween().set_ease(DROP_EASE).set_trans(DROP_TRANS)
		_drop_tw.tween_property(papers, ^"position", Vector2.ZERO, drop)
		_beats_tw = papers.create_tween()
		_beats_tw.tween_interval(at_stamp)
		_beats_tw.tween_callback(_land_stamps)
		_beats_tw.tween_interval(maxf(0.0, at_arm - at_stamp))
		_beats_tw.tween_callback(_set_armed.bind(true))
	elif Motion.force_live or DisplayServer.get_name() != "headless":
		papers.modulate.a = 0.0
		_fade_tw = papers.create_tween()
		_fade_tw.tween_property(papers, ^"modulate:a", 1.0, L.fade_s)


## MotionSkip: true while the papers are still arriving.
func motion_running() -> bool:
	for tw: Tween in [_drop_tw, _beats_tw, _fade_tw]:
		if tw != null and tw.is_valid() and tw.is_running():
			return true
	return false


## MotionSkip: everything lands at once: settled, stamps down, deface shown, verbs armed.
func complete_motion() -> void:
	for tw: Tween in [_drop_tw, _beats_tw, _fade_tw]:
		if tw != null and tw.is_valid():
			tw.kill()
	_drop_tw = null
	_beats_tw = null
	_fade_tw = null
	if papers == null:
		return
	papers.position = Vector2.ZERO
	papers.modulate.a = 1.0
	if deface != null:
		deface.modulate.a = 1.0
	if _stamps_pending:
		_land_stamps()
	if not armed:
		_set_armed(true)


func _land_stamps() -> void:
	_stamps_pending = false
	stamp.slam(&"result_stamp")
	if filed_stamp != null:
		filed_stamp.slam(&"result_stamp")
	if is_won() and deface != null:
		_fade_tw = deface.create_tween()
		_fade_tw.tween_property(deface, ^"modulate:a", 1.0, look.fade_s)


func _set_armed(on: bool) -> void:
	armed = on
	for b in buttons.values():
		(b as Button).disabled = not on
