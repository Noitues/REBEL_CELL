class_name BEndScreen
extends Control
## Campaign B end screen (slice S8b; ART_CANDIDATES 3.8: D1, the corp file-folder memo, ART CALL 47; art-pass
## `docs/concepts/solace_endscreens/v2/` slot B). The corporation's case file on the Cell, open on the desk: the tab and
## hazard strip in the corp's hue (BEndFolder); the survey print with the Cell's network in red grease pencil, looped
## (won) or crossed out (lost) (BEndSurvey); the log of identified operatives, the lost struck through (BEndLog); the
## routing slip, ROUTED or FILED (BEndSlip); and the internal memorandum: TO / FROM / RE, the status (the headline:
## won, or lost and how) and every campaign fact (seed, moves, the session log in numbers, the sites claimed, HQ
## integrity, the raids by outcome, the operatives lost, the crew left), the corp's stamp and the auditor's post-it.
## Then a new campaign with a seed. The folder arrives as the transitions storyboard v4 T11 (lost) / T12 (won) say
## (BEndLook "Arrival"). Read only: it emits `new_campaign(seed)` or `closed()` (back to the menu).
## Contract: docs/handoff/STATE_screens_s8b.md.
## SC3b (T11, HQ integrity 0 = campaign lost; art-pass `screens_b107/loss_printout.png`, the folder): the same folder
## carries the campaign-loss dossier instead: the survey photo is a live capture of the raid city with the lost network
## struck (BEndCityPhoto), FILED on its corner; the sample log of identified operatives (ON SITE / DECEASED); the memo's
## CAMPAIGN SUMMARY from the run record (losses in red), the Heat line, the TARGET ACQUIRED stamp, "no appeal"; two
## post-its; the footer MAIN MENU / NEW CAMPAIGN. The arrival (T11 drop, stamps, arm) and MotionSkip are unchanged.

## Start a new campaign from this seed (the same seed = a seeded restart of the whole campaign).
signal new_campaign(seed: int)
## Back to the main menu.
signal closed()
## Unused here (the end screen has no campaign move); kept so every S8b screen has the same signal contract.
@warning_ignore("unused_signal")
signal intent(move: String)

const SEED_MAX := 999999999
## The leader dots after a memo caption (clipped to the caption's column).
const LEADERS := 60
## The folder's drop: eased out on a cubic (D1 arrival; durations and offsets are BEndLook's).
const DROP_EASE := Tween.EASE_OUT
const DROP_TRANS := Tween.TRANS_CUBIC

var gs: BCampaignSession = null
var look: BEndLook = BEndLook.shared()
var seed_box: SpinBox = null
var buttons: Dictionary = {}
## The facts the folder shows, as [caption, value] rows (the flow test reads them).
var facts: Array = []
## The memo's value label per fact caption, the memo's status line and the pieces (tests and captures read them).
var memo_values: Dictionary = {}
var status_label: Label = null
var folder: BEndFolder = null
var survey: BEndSurvey = null
var op_log: BEndLog = null
var slip: BEndSlip = null
var stamp: RubberStamp = null
var slip_stamp: RubberStamp = null
var note: PostIt = null
## SC3b: true when the folder is the T11 campaign-loss dossier (`is_dossier`); its survey photo, Heat line and log note.
var dossier: bool = false
var photo: BEndCityPhoto = null
var heat_trace: HeatTrace = null
var log_note: PostIt = null
## The verbs take presses (false while the folder is still arriving).
var armed: bool = true
var _board: Control = null
## The arrival's tweens (drop, stamp / arm beats, reduced fade) and whether the stamps still wait to land.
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
	MotionSkip.register_passive(self)  # ANIM-R6 D7: a press another helper takes completes the folder's arrival
	if gs != null:
		refresh()


## The headline: won, or lost and how (end_kind: boss = the HQ assault failed, cell = no runner left, hq = HQ fell).
func headline() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("CASE CLOSED: THE CORP HQ FELL TO THE CELL")
	match c.end_kind:
		"boss":
			return tr("CASE OPEN: THE ASSAULT ON THE CORP HQ FAILED")
		"cell":
			return tr("CASE CLOSED: EVERY RUNNER OF THE CELL IS GONE")
		"hq":
			return tr("CASE CLOSED: THE CELL'S HQ WAS OVERRUN")
	return tr("THE CAMPAIGN IS NOT OVER") if c.screen != BCampaignState.SCREEN_END else tr("CASE CLOSED")


## The corp's big stamp on the memo: won, or lost and how (short; the headline says it in full).
func stamp_word() -> String:
	var c: BCampaignState = gs.c
	if c.result == "won":
		return tr("AT LARGE")
	match c.end_kind:
		"boss":
			return tr("REPELLED")
		"cell":
			return tr("TERMINATED")
		"hq":
			return tr("OVERRUN")
	return tr("CASE CLOSED")


## SC3b: the T11 campaign-loss dossier shows when the campaign was lost at our HQ (HQ integrity 0).
static func is_dossier(c: BCampaignState) -> bool:
	return c.result == "lost" and c.end_kind == "hq"


## SC3b: the dossier's CAMPAIGN SUMMARY from the run record, as [caption, value, loss (red)] rows: the sites the cell
## claimed (held, or taken back) and the sites the corp took back, the runners lost, the raids held (held, or reached our HQ and
## held it) and lost (overrun), the final Heat and the HQ integrity.
func dossier_facts() -> Array:
	var c: BCampaignState = gs.c
	var claimed: int = 0
	var taken: int = 0
	for s in c.sites:
		if String(s["id"]) == BCampaignState.HQ:
			continue
		var st: String = String(s["state"])
		if st == "claimed" or st == "taken":
			claimed += 1
		if st == "taken":
			taken += 1
	var held: int = 0
	for a in c.raids:
		if String(a["grade"]) != BCampaignRaid.GRADE_OVERRUN:
			held += 1
	var lost_raids: int = c.raids.size() - held
	return [[tr("SITES CLAIMED"), str(claimed), false],
		[tr("SITES LOST"), tr("%d  (retaken)") % taken if taken > 0 else "0", taken > 0],
		[tr("RUNNERS LOST"), str(c.lost_ops.size()), not c.lost_ops.is_empty()],
		[tr("RAIDS HELD"), str(held), false],
		[tr("RAIDS LOST"), str(lost_raids), lost_raids > 0],
		[tr("FINAL HEAT"), str(c.heat), false],
		[tr("HQ INTEGRITY"), "%d / %d" % [c.hq_hp, c.hq_max], c.hq_hp < c.hq_max]]


## The campaign facts (session log summary, sites, HQ integrity, raids, operatives lost), read from the session.
func campaign_facts() -> Array:
	var c: BCampaignState = gs.c
	var claimed: PackedStringArray = PackedStringArray()
	var total: int = 0
	for s in c.sites:
		if String(s["id"]) == BCampaignState.HQ:
			continue
		total += 1
		if String(s["state"]) == "claimed":
			claimed.append(String(s["name"]))
	var grades: Dictionary = {}
	var hq_dmg: int = 0
	for a in c.raids:
		grades[String(a["grade"])] = int(grades.get(String(a["grade"]), 0)) + 1
		hq_dmg += int(a.get("hqDmg", 0))
	var gk: Array = grades.keys()
	IdSort.sort_ids(gk)
	var gl: PackedStringArray = PackedStringArray()
	for k in gk:
		gl.append("%s %d" % [k, int(grades[k])])
	var crew: PackedStringArray = PackedStringArray()
	for o in c.crew:
		crew.append(o.cs)
	var none: String = tr("none")
	# critic end r1: the memo shows the campaign, not the log (no seed / moves / refused / restarts: the seed is the
	# footer's), and the claimed sites as a count, not a wall of street names
	return [[tr("Corp"), c.corp], [tr("Fights"), str(c.fights.size())],
		[tr("Sites claimed"), "%d / %d" % [claimed.size(), total]],
		[tr("Hacks"), "%d" % c.hacks.size()], [tr("HQ integrity"), "%d / %d" % [c.hq_hp, c.hq_max]],
		[tr("Raids"), "%d  (%s)" % [c.raids.size(), ", ".join(gl) if not gl.is_empty() else none]], [tr("HQ damage from raids"), str(hq_dmg)],
		[tr("Heat at the end"), str(c.heat)], [tr("Operatives lost"), ", ".join(c.lost_ops) if not c.lost_ops.is_empty() else none],
		[tr("Crew at the end"), ", ".join(crew) if not crew.is_empty() else none]]


## Rebuilds the folder from the session.
func refresh() -> void:
	BView.clear(self)
	buttons.clear()
	memo_values.clear()
	if gs == null:
		return
	var L := look
	var c: BCampaignState = gs.c
	var won: bool = c.result == "won"
	dossier = is_dossier(c)
	facts = dossier_facts() if dossier else campaign_facts()
	photo = null
	heat_trace = null
	log_note = null
	slip = null
	var house := CorpHouseStyle.of(StringName(c.corp.to_lower()))
	var hue := L.hue_of(c.corp)
	var bg := ColorRect.new()
	bg.color = L.desk
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_desk(L)
	_board = Control.new()
	_board.name = "Board"
	_board.size = L.board
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	folder = BEndFolder.new(tr("%s  //  CASE FILE: REBEL_CELL") % c.corp.to_upper(), hue)
	folder.name = "Folder"
	folder.size = L.board
	folder.pivot_offset = L.board * 0.5
	folder.rotation_degrees = L.tilt_to
	_board.add_child(folder)
	if dossier:
		_build_photo()
		_build_log()
		_build_dossier_memo(house)
		_build_dossier_verbs()
	else:
		_build_survey(won)
		_build_log()
		_build_slip(won, tr(house.division))
		_build_memo(won, house)
		_build_verbs()
	_fit_board()
	_arrive(won)


func _place(n: Control, r: Rect2, tilt: float) -> void:
	n.position = r.position
	n.size = r.size
	n.pivot_offset = r.size * 0.5
	n.rotation_degrees = tilt
	folder.add_child(n)


func _build_survey(won: bool) -> void:
	var c: BCampaignState = gs.c
	survey = BEndSurvey.new(look.picture_of(c.corp), won)
	survey.name = "Survey"
	survey.rows = maxi(1, c.n_ch)
	var cols: int = 1
	for s in c.sites:
		cols = maxi(cols, int(s["col"]))
		var hq: bool = String(s["id"]) == BCampaignState.HQ
		survey.sites.append({"id": String(s["id"]), "col": int(s["col"]), "row": int(s["row"]),
			"claimed": not hq and String(s["state"]) == "claimed", "hq": hq})
	survey.cols = cols
	survey.caption = tr("SITE SURVEY  //  CELL NETWORK") if won else tr("SITE SURVEY  //  NETWORK LOST")
	survey.title = tr("%s SITE SURVEY") % c.corp.to_upper()
	_place(survey, look.survey_rect, look.survey_tilt)


func _build_log() -> void:
	var c: BCampaignState = gs.c
	op_log = BEndLog.new(tr("SAMPLE LOG  //  IDENTIFIED OPERATIVES") if dossier else tr("IDENTIFIED OPERATIVES"))
	op_log.name = "Log"
	for o in c.crew:
		var d: Resource = gs.K.classes.get(o.cls)
		var cls: String = TextDb.t(d, "display_name") if d != null else o.cls
		var status: String = tr("ACTIVE")
		if dossier:
			var at: String = c.station_of(o.id)
			status = tr("ON SITE (%s)") % (tr("HQ") if at == BCampaignState.HQ else at)
		op_log.rows.append({"name": o.cs, "sub": tr("%s  lv %d") % [cls, o.lv], "status": status, "lost": false})
	for cs in c.lost_ops:
		op_log.rows.append({"name": cs, "sub": "", "status": tr("DECEASED") if dossier else tr("LOST"), "lost": true})
	if dossier:
		_place(op_log, look.dossier_log_rect, look.dossier_log_tilt)
		log_note = PostIt.new(tr("they will be back. log the next cell."), Palette.END_NOTE_YELLOW, look.dossier_note_tilt)
		log_note.name = "LogNote"
		folder.add_child(log_note)
		log_note.position = look.dossier_note_at
	else:
		_place(op_log, look.log_rect, look.log_tilt)


## SC3b: the survey photo (a live capture of the raid city, the lost network struck) and its FILED stamp.
func _build_photo() -> void:
	var c: BCampaignState = gs.c
	photo = BEndCityPhoto.new(false)
	photo.name = "Survey"
	photo.caption = tr("SITE SURVEY  //  NETWORK LOST")
	photo.title = tr("%s SITE SURVEY") % c.corp.to_upper()
	survey = photo
	_place(photo, look.survey_rect, look.survey_tilt)
	photo.shoot(gs)
	slip_stamp = RubberStamp.new(tr("FILED"), look.filed, UiTheme.HEADING, look.dossier_filed_tilt)
	slip_stamp.name = "SlipStamp"
	folder.add_child(slip_stamp)
	slip_stamp.position = look.dossier_filed_at - slip_stamp.size * 0.5


## SC3b: the memo of the dossier: the corp's head, TO / FROM / RE, the headline, the CAMPAIGN SUMMARY (losses in red),
## the Heat line (the thresholds crossed, red dots the raids), "no appeal is offered", the filer; TARGET ACQUIRED.
func _build_dossier_memo(house: CorpHouseStyle) -> void:
	var L := look
	var c: BCampaignState = gs.c
	var memo := PaperSheet.new(Palette.END_REPORT, L.memo_tilt, UiTheme.SP_M)
	memo.name = "Memo"
	memo.clip = true
	memo.speckle = L.memo_speckle
	_place(memo, L.memo_rect, L.memo_tilt)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	memo.add_child(v)
	var head := _typed(v, c.corp.to_upper(), UiTheme.HEADING, L.letter_hue(c.corp), true)
	head.add_theme_font_override("font", Palette.display())
	_typed(v, tr("INTERNAL MEMORANDUM  //  NOT FOR DISTRIBUTION"), UiTheme.CAPTION, L.ink, false)
	_rule(v, L.letter_hue(c.corp), 3)
	var to := GridContainer.new()
	to.columns = 2
	to.add_theme_constant_override("h_separation", UiTheme.SP_M)
	to.add_theme_constant_override("v_separation", 0)
	v.add_child(to)
	for row in [[tr("TO:"), tr(house.division)], [tr("FROM:"), tr("SECURITY OPS (%s)") % house.auditor],
			[tr("RE:"), tr("DISPOSAL OF THE CELL (REBEL_CELL)")]]:
		_typed(to, String(row[0]), UiTheme.CAPTION, L.ink, true)
		_typed(to, String(row[1]), UiTheme.CAPTION, L.ink, false)
	_rule(v, L.ink, 1)
	status_label = _typed(v, headline(), UiTheme.CAPTION, L.red, true)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.custom_minimum_size.x = L.memo_caption_w + L.memo_value_w
	_typed(v, tr("CAMPAIGN SUMMARY"), UiTheme.CAPTION, L.ink, true)
	var grid := GridContainer.new()
	grid.name = "Summary"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	var i: int = 0
	for row in facts:
		var red: bool = bool(row[2])
		var cap := _typed(grid, "%s %s" % [String(row[0]), ".".repeat(LEADERS)], UiTheme.BODY, L.ink, false)
		cap.clip_text = true
		cap.custom_minimum_size.x = L.memo_caption_w
		var val := _typed(grid, String(row[1]), UiTheme.BODY, L.red if red else L.ink, true)
		val.custom_minimum_size.x = L.memo_value_w
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if i % 2 == 0:
			for l: Label in [cap, val]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = L.dossier_stripe
				l.add_theme_stylebox_override("normal", sb)
		memo_values[String(row[0])] = val
		i += 1
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	_heat(v)
	_typed(v, tr("no appeal is offered. your station is now a clean surface."), UiTheme.CAPTION, L.ink, false)
	_typed(v, tr("filed by: %s, %s") % [house.auditor, tr("SECURITY OPS")], UiTheme.CAPTION, L.ink_soft, false)
	stamp = RubberStamp.new(tr("TARGET ACQUIRED"), L.filed, UiTheme.DISPLAY, L.dossier_stamp_tilt)
	stamp.name = "Stamp"
	folder.add_child(stamp)
	stamp.position = L.dossier_stamp_at - stamp.size * 0.5
	note = PostIt.new(tr("HQ sealed. all strains accounted for."), Palette.END_NOTE_GREEN, L.note_tilt)
	note.name = "Note"
	folder.add_child(note)
	note.position = L.note_at


## SC3b: the dossier's footer, MAIN MENU and NEW CAMPAIGN (on the next seed).
func _build_dossier_verbs() -> void:
	var L := look
	var h := HBoxContainer.new()
	h.name = "Verbs"
	h.alignment = BoxContainer.ALIGNMENT_END
	h.position = L.verbs_rect.position
	h.size = L.verbs_rect.size
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	_board.add_child(h)
	seed_box = null
	_button(h, "close", TextDb.mark("MAIN MENU"), VinylSticker.Fill.WHITE, func() -> void: closed.emit())
	_button(h, "new", TextDb.mark("NEW CAMPAIGN"), VinylSticker.Fill.PINK, func() -> void: new_campaign.emit(gs.c.seed + 1))


func _build_slip(won: bool, division: String) -> void:
	var depts := PackedStringArray([division, tr("SECURITY OPS"), tr("LEGAL"), tr("ARCHIVE")])
	slip = BEndSlip.new(tr("ROUTING SLIP"), depts, 2 if won else depts.size(), tr("ACTION:"),
		tr("NOTE + PURSUE") if won else tr("NOTE + CLOSE"))
	slip.name = "Slip"
	_place(slip, look.slip_rect, look.slip_tilt)
	slip_stamp = RubberStamp.new(tr("ROUTED") if won else tr("FILED"), look.routed if won else look.filed, UiTheme.HEADING, look.slip_stamp_tilt)
	slip_stamp.name = "SlipStamp"
	folder.add_child(slip_stamp)
	slip_stamp.position = look.slip_stamp_at - slip_stamp.size * 0.5


func _build_memo(won: bool, house: CorpHouseStyle) -> void:
	var L := look
	var memo := PaperSheet.new(Palette.END_REPORT, L.memo_tilt, UiTheme.SP_M)
	memo.name = "Memo"
	memo.clip = true
	memo.speckle = L.memo_speckle
	_place(memo, L.memo_rect, L.memo_tilt)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	memo.add_child(v)
	var head := _typed(v, gs.c.corp.to_upper(), UiTheme.HEADING, L.letter_hue(gs.c.corp), true)
	head.add_theme_font_override("font", Palette.display())
	_typed(v, tr("INTERNAL MEMORANDUM  //  NOT FOR DISTRIBUTION"), UiTheme.CAPTION, L.ink, false)
	_rule(v, L.letter_hue(gs.c.corp), 3)
	var to := GridContainer.new()
	to.columns = 2
	to.add_theme_constant_override("h_separation", UiTheme.SP_M)
	to.add_theme_constant_override("v_separation", 0)
	v.add_child(to)
	for row in [[tr("TO:"), tr(house.division)], [tr("FROM:"), tr("SECURITY OPERATIONS")],
			[tr("RE:"), tr("ACTIVITY OF THE CELL (REBEL_CELL)") if won else tr("DISPOSAL OF THE CELL (REBEL_CELL)")]]:
		_typed(to, String(row[0]), UiTheme.CAPTION, L.ink, true)
		_typed(to, String(row[1]), UiTheme.CAPTION, L.ink, false)
	_rule(v, L.ink, 1)
	status_label = _typed(v, headline(), UiTheme.CAPTION, L.ink if won else L.red, true)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.custom_minimum_size.x = L.memo_caption_w + L.memo_value_w
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	# critic end r1: the plate's typewriter size, the values in a right-aligned column on their caption's line, every
	# other row banded (as the dossier's summary) so a value reads with its caption across the tilted page
	var i: int = 0
	for row in facts:
		var cap := _typed(grid, "%s %s" % [String(row[0]), ".".repeat(LEADERS)], UiTheme.BODY, L.ink, false)
		cap.clip_text = true
		cap.custom_minimum_size.x = L.memo_caption_w
		var val := _typed(grid, String(row[1]), UiTheme.BODY, L.ink, true)
		val.custom_minimum_size.x = L.memo_value_w
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if i % 2 == 0:
			for l: Label in [cap, val]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = L.dossier_stripe
				l.add_theme_stylebox_override("normal", sb)
		memo_values[String(row[0])] = val
		i += 1
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	# critic end r1: the won memo carries the Heat graph too (the plate's ACTIVITY page)
	_heat(v)
	_typed(v, tr("filed by: %s, %s") % [house.auditor, tr(house.division)], UiTheme.CAPTION, L.ink_soft, false)
	stamp = RubberStamp.new(stamp_word(), L.red, UiTheme.DISPLAY, L.stamp_tilt)
	stamp.name = "Stamp"
	folder.add_child(stamp)
	stamp.position = L.stamp_at - stamp.size * 0.5
	note = PostIt.new(tr("they got all the way in. who left the door open?") if won else tr("file closed. they will be back."),
		Palette.END_NOTE_BLUE if won else Palette.END_NOTE_YELLOW, L.note_tilt)
	note.name = "Note"
	folder.add_child(note)
	note.position = L.note_at


func _typed(parent: Control, text: String, step: int, color: Color, bold: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", EndFaces.typed_bold() if bold else EndFaces.typed())
	l.add_theme_font_size_override("font_size", UiTheme.font_px(step))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _rule(parent: Control, color: Color, px: int) -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", UiTheme.SP_XS)
	m.add_theme_constant_override("margin_bottom", UiTheme.SP_XS)
	parent.add_child(m)
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size.y = px
	m.add_child(r)


func _build_verbs() -> void:
	var L := look
	var h := HBoxContainer.new()
	h.name = "Verbs"
	h.alignment = BoxContainer.ALIGNMENT_END
	h.position = L.verbs_rect.position
	h.size = L.verbs_rect.size
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	_board.add_child(h)
	var sl := Label.new()
	sl.text = tr("SEED")
	sl.add_theme_font_override("font", EndFaces.typed_bold())
	sl.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	sl.add_theme_color_override("font_color", Palette.TEXT_HI)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sl)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = SEED_MAX
	seed_box.value = gs.c.seed + 1
	seed_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skin_seed(seed_box)
	h.add_child(seed_box)
	_button(h, "new", TextDb.mark("NEW CAMPAIGN"), VinylSticker.Fill.PINK, func() -> void: new_campaign.emit(int(seed_box.value)))
	_button(h, "replay", TextDb.mark("SAME SEED AGAIN"), VinylSticker.Fill.YELLOW, func() -> void: new_campaign.emit(gs.c.seed))
	_button(h, "close", TextDb.mark("MAIN MENU"), VinylSticker.Fill.WHITE, func() -> void: closed.emit())


func _button(parent: Control, id: String, text: String, fill: VinylSticker.Fill, f: Callable) -> void:
	var b := VinylButton.new(text, fill, look.verb_step)
	b.lockless = true
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(f)
	buttons[id] = b
	parent.add_child(b)


## Critic end r1: the desk under the folder: a corner vignette and a fine grain over the flat desk colour.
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


## Critic end r1: the seed field as a typed paper label (no stock navy box).
func _skin_seed(b: SpinBox) -> void:
	var le: LineEdit = b.get_line_edit()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.END_REPORT
	sb.border_color = look.ink
	sb.set_border_width_all(1)
	sb.set_content_margin_all(UiTheme.SP_XS)
	for st in ["normal", "focus", "read_only"]:
		le.add_theme_stylebox_override(st, sb)
	le.add_theme_font_override("font", EndFaces.typed_bold())
	le.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	le.add_theme_color_override("font_color", look.ink)
	le.add_theme_color_override("font_uneditable_color", look.ink_soft)
	le.add_theme_color_override("caret_color", look.ink)
	b.custom_minimum_size.x = look.seed_w
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER


## The memo's Heat line: the caption and the trace (the thresholds crossed, red dots the raids).
func _heat(v: Control) -> void:
	var c: BCampaignState = gs.c
	_typed(v, tr("HEAT (subject's exposure), final %d:") % c.heat, UiTheme.CAPTION, look.ink, false)
	heat_trace = HeatTrace.new()
	heat_trace.name = "HeatLine"
	heat_trace.heat = c.heat
	heat_trace.heat_max = maxi(1, gs.K.lv("heatMax"))
	for a in c.raids:
		heat_trace.marks.append(int(a.get("heat", 0)))
	for k in ["heatRaid1", "heatRaid2", "heatRaid3"]:
		heat_trace.levels.append(gs.K.lv(k))
	v.add_child(heat_trace)


## The board (look.board px) scaled to fit the screen and centred on it.
func _fit_board() -> void:
	if _board == null or look == null:
		return
	var k: float = minf(size.x / look.board.x, size.y / look.board.y) if size.x > 0.0 and size.y > 0.0 else 1.0
	_board.scale = Vector2.ONE * k
	_board.position = (size - look.board * k) * 0.5


## T11 / T12: the folder drops from above with its tilt easing to rest (ease-out cubic), the stamps land, then the
## verbs arm. Reduced effects: a cross-fade to the finished folder. Headless / tests: the finished folder at once.
func _arrive(won: bool) -> void:
	var L := look
	armed = true
	if Motion.animating():
		var drop: float = L.drop_s_won if won else L.drop_s_lost
		var at_stamp: float = L.stamp_s_won if won else L.stamp_s_lost
		var at_arm: float = L.arm_s_won if won else L.arm_s_lost
		folder.position = Vector2(0.0, -L.drop_px)
		folder.rotation_degrees = L.tilt_from
		stamp.hold_back()
		slip_stamp.hold_back()
		_set_armed(false)
		_stamps_pending = true
		_drop_tw = folder.create_tween().set_parallel().set_ease(DROP_EASE).set_trans(DROP_TRANS)
		_drop_tw.tween_property(folder, ^"position", Vector2.ZERO, drop)
		_drop_tw.tween_property(folder, ^"rotation_degrees", L.tilt_to, drop)
		_beats_tw = folder.create_tween()
		_beats_tw.tween_interval(at_stamp)
		_beats_tw.tween_callback(_land_stamps)
		_beats_tw.tween_interval(maxf(0.0, at_arm - at_stamp))
		_beats_tw.tween_callback(_set_armed.bind(true))
	elif Motion.force_live or DisplayServer.get_name() != "headless":
		folder.modulate.a = 0.0
		_fade_tw = folder.create_tween()
		_fade_tw.tween_property(folder, ^"modulate:a", 1.0, L.fade_s)


## MotionSkip: true while the folder is still arriving.
func motion_running() -> bool:
	for tw: Tween in [_drop_tw, _beats_tw, _fade_tw]:
		if tw != null and tw.is_valid() and tw.is_running():
			return true
	return false


## MotionSkip: the folder lands at once: settled, stamps down, verbs armed.
func complete_motion() -> void:
	for tw: Tween in [_drop_tw, _beats_tw, _fade_tw]:
		if tw != null and tw.is_valid():
			tw.kill()
	_drop_tw = null
	_beats_tw = null
	_fade_tw = null
	if folder == null:
		return
	folder.position = Vector2.ZERO
	folder.rotation_degrees = look.tilt_to
	folder.modulate.a = 1.0
	if _stamps_pending:
		_land_stamps()
	if not armed:
		_set_armed(true)


func _land_stamps() -> void:
	_stamps_pending = false
	slip_stamp.slam(&"result_stamp")
	stamp.slam(&"result_stamp")


func _set_armed(on: bool) -> void:
	armed = on
	for b in buttons.values():
		(b as Button).disabled = not on
	if seed_box != null:
		seed_box.editable = on
