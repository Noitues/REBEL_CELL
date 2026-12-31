class_name PauseMenu
extends Control
## Pause menu (gap analysis 2.5; M14 parity PAUSE-01..03, designer 2026-10-05 and the layout
## of the same day). Scenes open it on Esc; it never changes game state itself beyond asking
## RunManager to save, abandon and switch scenes.
## - The page behind is blurred and darkened (GlassScrim, as every other modal); no PAUSED sticker.
## - Two columns of vinyl stickers (the kit's VinylSticker through HoloSticker, each always in its (B5, round 44: RESUME
##   yellow (the safe verb, the one sweep), ABANDON pink (destructive), the rest neutral white vinyl)
##   role's colour; the focused one lifts and runs the gloss sweep, no brackets). LEFT: RESUME
##   (pink, the one primary, its key hint beside it), OPTIONS (the SettingsPanel inline), CODEX.
##   RIGHT: ABANDON CAMPAIGN (at HQ; ABANDON RUN in a run: the same slot, ABANDON-QUIT, GDD 4.5,
##   harm red, asking with ExitDialogs, hold to confirm), QUIT TO MAIN MENU (saves, returns to the
##   title, whose Continue resumes it), QUIT TO DESKTOP (the quit confirm, not destructive).
## - Grease-pencil notes (the kit's PencilWords): "Down with the Oligarchy!" under Resume,
##   "No Going Back" (red) under the abandon sticker, "Come Back Soon" under Quit to desktop; they
##   drop out when big text leaves no room.
## - The campaign code sits in a CodeField with a copy button on the bottom row.
## ART-10 4C kept: the v2 terminal glass (`> PAUSED // WHERE`). Parity OPT-01 / CODEX-01: Options
## (round 31's `> PAUSED // OPTIONS` terminal) and the Codex (the title's book) open centred over
## the scrim in the menu's place.

signal resumed
signal quit_to_title

var settings_panel: SettingsPanel = null
## Parity CODEX-01: the Codex open from the menu (the title's book), or null.
var codex_note: CodexBook = null
var _menu: VBoxContainer
## The two columns of stickers (left: Resume, Options, Codex; right: abandon, quit to the main
## menu, quit to the desktop) and their box.
var _columns: HBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
## The key hint beside Resume (`[Esc]`, or the pad's button).
var resume_hint: Label = null
## Every sticker with its grease-pencil note (null when it has none), in focus order.
var _stickers: Array[HoloSticker] = []
var _notes: Array[PencilWords] = []
## Resume's note: beside the sticker, or (when the width is short) below its key hint; and where it stands now.
var _resume_beside: PencilWords = null
var _resume_below: PencilWords = null
enum NoteMode { BESIDE, BELOW, NONE }
var note_mode: NoteMode = NoteMode.BESIDE
## The abandon and quit notes (below their stickers) show.
var _other_notes: bool = true
## The campaign code field (null without a campaign).
var code_field: CodeField = null
var _host: VBoxContainer
var _room: MarginContainer
var resume_button: HoloSticker
## ABANDON-QUIT: the destructive rows (null when the menu has none) and the open exit dialog.
var abandon_run_button: Button = null
var abandon_campaign_button: Button = null
var exit_dialog: ConfirmDialog = null
## Who had focus before the menu opened (the combat hand); it gets it back on close.
var _return_focus: Control = null


## Menu size: wide enough for the Controls grid and Accessibility switches at text scale
## 1.6 (the content scrolls vertically inside it).
const MENU_SIZE := Vector2(760, 520)
## Sticker lettering (px at text scale 1.0): Resume, and every other row. Stickers follow the
## player's text size up to STICKER_SCALE_MAX (as VerbSticker.SCALE_MAX: the pair of columns must fit).
const RESUME_PX := 34
const ROW_PX := 22
const STICKER_SCALE_MAX := 1.5
## Room round the stickers inside the scroll (px).
const STICKER_ROOM := int(VinylSticker.FOCUS_HALO_PX + ConfirmDialog.FOCUS_ROOM * 0.5)
## The grease-pencil notes: type step and tilt (deg) under Resume, the abandon sticker and quit.
const NOTE_STEP := UiTheme.LABEL
const RESUME_NOTE_TILT := -2.0
const ABANDON_NOTE_TILT := 1.5
const QUIT_NOTE_TILT := -1.5


## Full-screen, click-eating backdrop behind the menu: no click reaches the game (H17).
var _backdrop: GlassScrim


func _init() -> void:
	custom_minimum_size = MENU_SIZE
	# ANIM-R3 A2: motion helpers leave presses to an open pause menu (MotionSkip.pause_open).
	add_to_group(MotionSkip.PAUSE_GROUP)
	_backdrop = GlassScrim.new()  # PAUSE-01: the page behind blurred and dimmed (SCRIM)
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.focus_mode = Control.FOCUS_NONE
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)
	item_rect_changed.connect(_cover_screen)  # the menu may be moved to the middle again: the backdrop stays over the page
	# H24 S4: the menu shows its words as given, translated where set.
	TextDb.shown_as_given(self)
	var panel := CrtWindow.new(header_text())
	panel.name = "PauseWindow"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	_panel = panel
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.body.add_child(scroll)
	_host = VBoxContainer.new()
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The scroll clips what it holds: room round it for a focused sticker's tilt, grow and lime halo (RESUME was cut off at the top).
	_room = MarginContainer.new()
	_room.name = "StickerRoom"
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_room.add_theme_constant_override(side, STICKER_ROOM)
	scroll.add_child(_room)
	_room.add_child(_host)
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_host.add_child(_menu)
	# PAUSE-02 (designer layout 2026-10-05): two columns of vinyl stickers, each always in its
	# role's colour. LEFT: Resume (the one pink verb), Options, Codex. RIGHT: Abandon campaign /
	# Abandon run (harm red; only with a campaign), Quit to Main Menu, Quit to desktop.
	_columns = HBoxContainer.new()
	_columns.name = "Columns"
	_columns.add_theme_constant_override(&"separation", UiTheme.SP_XL)
	_menu.add_child(_columns)
	_left = _column("Left")
	_right = _column("Right")
	var resume_cell := _cell(_left, "Resume", tr("Resume"), VinylSticker.Fill.YELLOW, RESUME_PX, resumed.emit,
		tr("Down with the Oligarchy!"), Palette.PENCIL_PLAN, RESUME_NOTE_TILT, true)
	resume_button = resume_cell
	# B5 (round 44 B_menus `pause.png`): RESUME is the yellow safe verb, the default focus and the page's one sweep
	# (named: the pink ABANDON would otherwise take it); ABANDON pink (destructive); the rest neutral white vinyl.
	resume_cell.sticker.sweep_primary = true
	var resume_chip := InputPrompt.make_chip(&"open_settings")  # W4-PROMPTS D-UX2: the one prompt look
	resume_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	resume_hint = InputPrompt.chip_label(resume_chip)
	var resume_box := resume_cell.get_parent().get_parent()  # the cell: [sticker + note beside], hint, note below
	resume_box.add_theme_constant_override(&"separation", int(VinylSticker.FOCUS_HALO_PX))  # the key hint clear of the halo
	resume_box.add_child(resume_chip)
	_resume_beside = _notes[0]
	_resume_below = PencilWords.new(_resume_beside.words, RESUME_NOTE_TILT)
	_resume_below.color = _resume_beside.color
	_resume_below.step = NOTE_STEP
	_resume_below.name = "ResumeNoteBelow"
	_resume_below.visible = false
	resume_box.add_child(_resume_below)
	_notes.append(_resume_below)
	_relabel()
	Settings.hints_changed.connect(_relabel)
	_cell(_left, "Options", tr("Options"), VinylSticker.Fill.WHITE, ROW_PX, show_options)
	_cell(_left, "Codex", tr("Codex"), VinylSticker.Fill.WHITE, ROW_PX, show_codex)
	# ABANDON-QUIT: in a run, abandon it; at HQ (a live campaign, no run), abandon the campaign.
	# Same slot (top right), same rules and dialogs (ExitDialogs, hold to confirm).
	if RunManager.has_active_run():
		abandon_run_button = _cell(_right, "AbandonRun", tr("Abandon run"), VinylSticker.Fill.PINK, ROW_PX, confirm_abandon_run,
			tr("No Going Back"), Palette.PENCIL_THREAT, ABANDON_NOTE_TILT)
	elif RunManager.has_campaign():
		abandon_campaign_button = _cell(_right, "AbandonCampaign", tr("Abandon campaign"), VinylSticker.Fill.PINK, ROW_PX, confirm_abandon_campaign,
			tr("No Going Back"), Palette.PENCIL_THREAT, ABANDON_NOTE_TILT)
	_gap_under_abandon()
	_cell(_right, "QuitMain", tr("Quit to Main Menu"), VinylSticker.Fill.WHITE, ROW_PX, func() -> void:
		if RunManager.campaign != null and RunManager.autosave() != OK:
			_open_exit(ExitDialogs.not_saved(), quit_to_title.emit)
			return
		quit_to_title.emit())
	_cell(_right, "Quit", tr("Quit to desktop"), VinylSticker.Fill.WHITE, ROW_PX, confirm_quit,
		tr("Come Back Soon"), Palette.PENCIL_PLAN, QUIT_NOTE_TILT)
	_link_columns()
	# H24 S11 / PAUSE-02: the campaign's share code in a mono field with a copy button (it
	# read like debug output on the HQ's Pirate Radio note, then as a plain line here).
	var code := share_code()
	if code != "":
		var row := VBoxContainer.new()
		row.name = "CodeRow"
		var head := Label.new()
		head.name = "CodeHeading"
		head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		head.text = code_heading()
		UiWrap.whole_words(head)  # ART-0 F (art pass W9F §4.3.3): whole words, never mid-word
		head.add_theme_color_override("font_color", Palette.TEXT_MID)
		head.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		row.add_child(head)
		code_field = CodeField.new(code, true, tr("Copy the campaign code"))
		code_field.name = "SeedLine"
		code_field.tooltip_text = UiTip.fold(tr("Share this code: Start from code on the new campaign screen starts this campaign again."))
		code_field.field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		code_field.copy_button.tooltip_auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.add_child(code_field)
		_menu.add_child(row)
	# ANIM-R5 P4: as tall as what it shows (the box stood 520 px tall round ~200 px of lines,
	# hiding the city behind it); Options and the Codex grow it up to MENU_SIZE.
	_host.minimum_size_changed.connect(_fit_height)
	_fit_height()


## ANIM-R5 P4: the menu's height: its glass's own (title, margins) plus what it holds, never
## over MENU_SIZE.y nor past the screen's bottom less FIT_MARGIN (it scrolls inside then).
func _fit_height() -> void:
	if _panel == null or _host == null:
		return
	# M14 12Q-MENUS (QA matrix P3: at 2.0 "PAUSED // HQ // SOLACE BIOSYSTEMS" wrapped): as wide as the header's
	# words need, about the same centre (the hosts place the menu by MENU_SIZE).
	var w := menu_width() if is_inside_tree() else MENU_SIZE.x  # (its header's words are styled in the tree)
	custom_minimum_size.x = w
	size.x = w
	var want := _panel.get_combined_minimum_size().y + _room.get_combined_minimum_size().y
	var most := MENU_SIZE.y
	if is_inside_tree():
		most = minf(most, get_viewport_rect().size.y - global_position.y - FIT_MARGIN)
	want = _fit_notes(want, most)
	var h := clampf(ceilf(want), minf(FIT_MIN_H, most), most)
	custom_minimum_size = Vector2(w, h)
	size = custom_minimum_size
	if is_inside_tree() and not is_equal_approx(size.x, _placed_w):
		position.x -= (size.x - _placed_w) * 0.5
		_placed_w = size.x


## M14 12Q-MENUS: the width the menu was placed at (the hosts centre MENU_SIZE); a wider menu keeps that centre.
var _placed_w: float = MENU_SIZE.x


## M14 12Q-MENUS: the menu's width (px): MENU_SIZE.x, or wider so the header's words stand on one line, never past
## the screen less FIT_MARGIN a side.
func menu_width() -> float:
	var head := _panel.find_child("TerminalTitle", true, false) as Label if _panel != null else null
	if head == null:
		return MENU_SIZE.x
	var words := head.get_theme_font(&"font").get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size(&"font_size")).x
	var bar := head.get_parent() as Control
	var chrome := bar.get_combined_minimum_size().x - head.get_combined_minimum_size().x + CrtWindow.PAD_H * 2.0 + HEADER_SLACK
	var most := (get_viewport_rect().size.x if is_inside_tree() else float(Settings.RESOLUTIONS[0].x)) - FIT_MARGIN * 2.0
	return clampf(ceilf(words + chrome), MENU_SIZE.x, maxf(MENU_SIZE.x, most))


## M14 12Q-MENUS: room kept beside the header's measured words (px; rounding, the label's own margins).
const HEADER_SLACK := 8.0


## The grease-pencil notes (designer 2026-10-05): Resume's sits BESIDE its sticker when the two columns
## still fit the menu's width; else BELOW its key hint; else (big text) every note drops. The abandon and quit
## notes sit below their stickers and drop with it. Returns the menu's wanted height with the notes as set.
func _fit_notes(want: float, most: float) -> float:
	var bare := want - _notes_extra_h(note_mode, _other_notes)
	var budget := maxf(MENU_SIZE.x, custom_minimum_size.x) - UiTheme.SP_XL - STICKER_ROOM * 2.0  # M14 12Q-MENUS: the width the header took
	var modes: Array = [[NoteMode.BESIDE, true], [NoteMode.BELOW, true], [NoteMode.NONE, false]]
	var pick: Array = modes[2]
	for m in modes:
		if _columns_width(m[0], m[1]) <= budget and bare + _notes_extra_h(m[0], m[1]) <= most:
			pick = m
			break
	note_mode = pick[0]
	_other_notes = pick[1]
	if _resume_beside != null:
		_resume_beside.visible = note_mode == NoteMode.BESIDE
		_resume_below.visible = note_mode == NoteMode.BELOW
	for n in _notes:
		if n != _resume_beside and n != _resume_below:
			n.visible = _other_notes
	return bare + _notes_extra_h(note_mode, _other_notes)


## The two columns' width (px) with Resume's note in `mode` and the other notes shown or not: the widest
## line of each column (Resume's sticker and note side by side count together), and the gap between.
func _columns_width(mode: NoteMode, others: bool) -> float:
	var total := float(_columns.get_theme_constant(&"separation"))
	for col in [_left, _right]:
		var w := 0.0
		for cell in (col as Control).get_children():
			for c in cell.get_children():
				var line := 0.0
				if c is HBoxContainer:  # Resume: the sticker and the note beside it
					for part in c.get_children():
						if part is PencilWords:
							line += (float(c.get_theme_constant(&"separation")) + (part as PencilWords).get_minimum_size().x) if mode == NoteMode.BESIDE else 0.0
						else:
							line += (part as Control).get_combined_minimum_size().x
				elif c is PencilWords:
					var is_resume := c == _resume_below
					if (is_resume and mode == NoteMode.BELOW) or (not is_resume and others):
						line = (c as PencilWords).get_minimum_size().x
				elif c is Label:
					line = 0.0
				else:
					line = (c as Control).get_combined_minimum_size().x
				w = maxf(w, line)
		total += w
	return total


## The height the notes add to the taller column (px) for Resume's note in `mode`.
func _notes_extra_h(mode: NoteMode, others: bool) -> float:
	var left := _resume_below.get_minimum_size().y if _resume_below != null and mode == NoteMode.BELOW else 0.0
	var right := 0.0
	if others:
		for n in _notes:
			if n != _resume_beside and n != _resume_below and not _left.is_ancestor_of(n):
				right += n.get_minimum_size().y
	return maxf(left, right)


## The least the menu is tall and the screen edge it keeps clear of (px).
const FIT_MIN_H := 120.0
const FIT_MARGIN := 12.0


## B5 (round 44 `pause.png`: `> PAUSED // NETRUN // MERIDIAN FREIGHT`): the window's header: PAUSED, where (NETRUN
## in a run, HQ in a campaign) and the corporation, translated.
static func header_text() -> String:
	var parts := PackedStringArray([TranslationServer.translate("PAUSED")])
	if RunManager.has_active_run():
		parts.append(TranslationServer.translate("NETRUN"))
	elif RunManager.has_campaign():
		parts.append(TranslationServer.translate("HQ"))
	if RunManager.corporation != null and (RunManager.has_active_run() or RunManager.has_campaign()):
		parts.append(TextDb.t(RunManager.corporation, "display_name"))
	return "  //  ".join(parts)


## The campaign's share code alone ("" without a campaign).
static func share_code() -> String:
	var c := RunManager.campaign
	if c == null or RunManager.corporation == null:
		return ""
	return CampaignCode.of(c, c.start_class_id)


## The words over the code field, in the player's language.
static func code_heading() -> String:
	return TranslationServer.translate("Campaign code (share it: it starts this campaign)") + (
		TranslationServer.translate(" (local: REBEL_CELL is built from your profile)") if RunManager.corporation != null and RunManager.corporation.generated_from_profile else "")


## The campaign's share code as a line (H24 S11), in the player's language; "" without a
## campaign.
static func code_line() -> String:
	var c := RunManager.campaign
	if c == null or RunManager.corporation == null:
		return ""
	return TranslationServer.translate("Campaign code (share it: it starts this campaign): %s%s") % [CampaignCode.of(c, c.start_class_id),
		TranslationServer.translate(" (local: REBEL_CELL is built from your profile)") if RunManager.corporation.generated_from_profile else ""]


## The menu's glass.
var _panel: CrtWindow = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_READY and _panel != null:
		if code_field != null:
			# The whole code shows in its field (the field's own least width is a seed's).
			var px := UiTheme.font_px(UiTheme.BODY)
			code_field.field.custom_minimum_size.x = ceilf(Palette.mono().get_string_size(code_field.value + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + UiTheme.SP_M
		_fit_height()
		# A wrapped line (the campaign code at 1.6) knows its height only once laid out at its
		# width: fitted again after the first layout.
		if not get_tree().process_frame.is_connected(_fit_height):
			get_tree().process_frame.connect(_fit_height, CONNECT_ONE_SHOT)
		# No entrance (docs/storyboards/transitions/P1_pause.md): the menu stands and works from its first frame.
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_READY:
		if is_visible_in_tree():
			_cover_screen.call_deferred()
			var owner := UiFocus.owner_of(self)
			if owner != null and not is_ancestor_of(owner):
				_return_focus = owner
			UiFocus.trap.call_deferred(self)
			UiFocus.focus_first(_menu)
		elif _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
			_return_focus.grab_focus.call_deferred()
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		if _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_inside_tree():
			_return_focus.grab_focus.call_deferred()


## The menu lies on the layer of the panels, which keeps the picture behind dark: its own backdrop only stops the clicks.
func lies_on_panels() -> void:
	_backdrop.self_modulate.a = 0.0


## Stretches the backdrop over the whole viewport, wherever the menu sits.
func _cover_screen() -> void:
	if _backdrop == null or not is_inside_tree():
		return
	_backdrop.size = get_viewport_rect().size
	_backdrop.global_position = Vector2.ZERO
	_place_sub_host()


## One column of the sticker grid.
func _column(p_name: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.name = p_name
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override(&"separation", UiTheme.SP_M)
	_columns.add_child(c)
	return c


## A sticker `p_name` in `col`: the word (caps), its colour `fill`, its press, and under it a
## grease-pencil note when given. Stickers always show their colour; the focused one lifts and curls (the peel-back; the one rainbow sweep is the queue's)
## (the one rainbow sweep belongs to StickerSweepQueue). Returns the sticker button.
func _cell(col: VBoxContainer, p_name: String, word: String, fill: int, px: int, on_pressed: Callable,
		note: String = "", ink: Color = Palette.PENCIL_PLAN, tilt: float = 0.0, beside: bool = false) -> HoloSticker:
	var cell := VBoxContainer.new()
	cell.name = p_name + "Cell"
	cell.add_theme_constant_override(&"separation", 0)
	col.add_child(cell)
	var b := HoloSticker.verb_word(word.to_upper(), fill, minf(Settings.text_scale, STICKER_SCALE_MAX), px)  # (it divides by the text scale itself)
	b.name = p_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(on_pressed)
	var row: Container = cell
	if beside:
		row = HBoxContainer.new()
		row.name = p_name + "Row"
		row.add_theme_constant_override(&"separation", UiTheme.SP_M)
		cell.add_child(row)
	row.add_child(b)
	_stickers.append(b)
	if note != "":
		var n := PencilWords.new(note, tilt)
		n.color = ink
		n.step = NOTE_STEP
		n.name = p_name + "Note"
		row.add_child(n)
		_notes.append(n)
	return b


## C6 (PB-PT-003b): the destructive row stands apart from the quit rows: a blank gap under its cell.
func _gap_under_abandon() -> void:
	if _right.get_child_count() == 0 or (abandon_run_button == null and abandon_campaign_button == null):
		return
	var gap := Control.new()
	gap.name = "AbandonGap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.y = UiTheme.SP_XXL  # at least a row high
	# W0 SCREENSFIX: a thin rule in the middle of the gap, so it reads as a divider and not a layout accident.
	var rule := ColorRect.new()
	rule.name = "AbandonRule"
	rule.color = Color(Palette.CELL_PINK, 0.5)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	rule.anchor_top = 0.5
	rule.anchor_bottom = 0.5
	rule.offset_top = 0.0
	rule.offset_bottom = 1.0
	gap.add_child(rule)
	_right.get_child(_right.get_child_count() - 1).add_child(gap)


## Left / Right cross the columns on the same row; Up / Down walk a column (focus order: the left
## column top-down, the right column top-down, then the code field).
func _link_columns() -> void:
	var l := _left.get_children().map(func(c: Node) -> Control: return c.get_child(0) as Control)
	var r := _right.get_children().map(func(c: Node) -> Control: return c.get_child(0) as Control)
	for i in l.size():
		if r.is_empty():
			break
		var other: Control = r[mini(i, r.size() - 1)]
		(l[i] as Control).focus_neighbor_right = (l[i] as Control).get_path_to(other)
	for i in r.size():
		var other: Control = l[mini(i, l.size() - 1)]
		(r[i] as Control).focus_neighbor_left = (r[i] as Control).get_path_to(other)


## Abandon run: the abandon dialog with the run's costs (RunManager.abandon_run_preview); BURN IT
## kills the operative (RunManager.abandon_run; the netrun scene shows the run's end).
func confirm_abandon_run() -> void:
	var p := RunManager.abandon_run_preview()
	if p.is_empty():
		return
	_open_exit(ExitDialogs.abandon_run(p), func() -> void:
		resumed.emit()
		RunManager.abandon_run())


## Abandon campaign: the abandon dialog with the campaign's costs; BURN IT ends it
## (RunManager.abandon_campaign) and HQ opens again on the campaign's end page.
func confirm_abandon_campaign() -> void:
	var p := RunManager.abandon_campaign_preview()
	if p.is_empty():
		return
	var corp := TextDb.t(RunManager.corporation, "display_name") if RunManager.corporation != null else String(p.get("corporation", ""))
	_open_exit(ExitDialogs.abandon_campaign(p, corp), func() -> void:
		resumed.emit()
		RunManager.abandon_campaign()
		if not (CityCampaignMap.is_on() and RunBridge.across(get_tree().current_scene, RunManager.HQ_SCENE)):
			RunManager.change_scene(RunManager.HQ_SCENE))


## Quit to desktop: the quit confirm (not destructive); QUIT saves and quits.
func confirm_quit() -> void:
	_open_exit(ExitDialogs.quit(RunManager.has_active_run()), func() -> void:
		if not RunManager.quit_game():
			_open_exit(ExitDialogs.not_saved(), RunManager.quit_game.bind(true)))


## Opens `d` over the menu, centred on the screen as its panel takes its size, `on_yes` on its
## confirm.
func _open_exit(d: ConfirmDialog, on_yes: Callable) -> void:
	if exit_dialog != null and is_instance_valid(exit_dialog):
		exit_dialog.queue_free()
	exit_dialog = d
	add_child(d)
	var centre := func() -> void:
		if is_instance_valid(d) and d.is_inside_tree():
			d.global_position = ((get_viewport_rect().size - d.size) * 0.5).floor()
	d.resized.connect(centre)
	centre.call()
	d.confirmed.connect(on_yes)


## W4-PROMPTS D-UX4: a click on the backdrop (outside the menu) closes the menu like Resume. Menus only: a
## confirm or an open page (Options, Codex) keeps it; a click inside the menu never reaches the backdrop.
func _on_backdrop_input(event: InputEvent) -> void:
	if outside_click_closes(event, exit_dialog != null and is_instance_valid(exit_dialog), settings_panel != null or codex_note != null):
		resumed.emit()
		accept_event()


## Whether `event` is a left click outside the menu that should close it: not while a confirm or a page is open.
static func outside_click_closes(event: InputEvent, dialog_open: bool, page_open: bool) -> bool:
	if dialog_open or page_open or not event is InputEventMouseButton:
		return false
	var mb := event as InputEventMouseButton
	return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT


## "Resume [Esc]" / "Resume [Start]": the hint follows the device and the binds (H20).
func _relabel() -> void:
	if resume_hint != null:
		resume_hint.text = InputPrompt.chip_text(&"open_settings")


## Parity OPT-01 / CODEX-01 (designer group ruling 2026-10-05): Options and the Codex open as
## their own pages centred over the blurred, dimmed screen (round 31 `> PAUSED // OPTIONS`: the
## terminal with its OPTIONS sticker; the Codex as the title's book), the sticker menu hidden
## behind them; closing one shows the menu again. The page keeps SUB_MARGIN off the screen's
## edges and scrolls inside past that.
const SUB_MARGIN := 24.0
## The box over the open page's room (top level: placed on the viewport wherever the menu
## sits; `_place_sub_host` centres the page in it) and the open page.
var _sub_host: Control = null
var _sub: Control = null


## The room an open page may take (px): the screen less SUB_MARGIN round it, from the menu's
## own top down.
func sub_rect() -> Rect2:
	var vp := get_viewport_rect().size if is_inside_tree() else Vector2(MENU_SIZE)
	# The top: where the screen put the menu itself (under its subtitles' band: SubtitleStrip.
	# top_below), and under the band as tall as a line is at this text size (a band registered
	# at another size is shorter than the bar), so a line said meanwhile never covers the page.
	var top := maxf(SUB_MARGIN, global_position.y if is_inside_tree() else 0.0)
	var bands: Array[Rect2] = [Dialogue.default_rect]
	if Dialogue.bar != null and Dialogue.bar.is_inside_tree():
		bands.append(Rect2(Dialogue.bar.global_position, Dialogue.bar.size))  # where the screen docked it
	for band in bands:
		if band.get_center().y < vp.y * 0.5:  # a band at the top (a foot band leaves the page be)
			top = maxf(top, band.position.y + maxf(band.size.y, Dialogue.band_height()) + SubtitleStrip.MODAL_GAP)
	return Rect2(Vector2(SUB_MARGIN, top), Vector2(vp.x - SUB_MARGIN * 2.0, maxf(FIT_MIN_H, vp.y - top - SUB_MARGIN)))


func sub_room() -> Vector2:
	return sub_rect().size


func show_options() -> void:
	_close_sub(false)
	settings_panel = SettingsPanel.new()
	settings_panel.closed.connect(_close_sub)
	settings_panel.trap_focus = true
	settings_panel.context = tr("PAUSED")
	settings_panel.max_height = sub_room().y - settings_panel.sticker_rise()
	settings_panel.max_width = sub_room().x
	_open_sub(settings_panel)
	settings_panel.show_section(settings_panel.section)


func show_codex() -> void:
	_close_sub(false)
	var box := VBoxContainer.new()
	box.name = "CodexSub"
	box.add_theme_constant_override("separation", UiTheme.SP_S)
	var room := sub_room()
	codex_note = CodexBook.new(Codex.entries(RunManager.lookup(), RunManager.profile), 0.0, room.x)
	codex_note.name = "Codex"
	box.add_child(codex_note)
	var back := Button.new()
	back.text = tr("Back")
	back.name = "CodexBack"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_close_sub)
	box.add_child(back)
	codex_note.max_height = room.y - back.get_combined_minimum_size().y - UiTheme.SP_S
	codex_note.section_shown.connect(func(_n: String) -> void: UiFocus.trap(box))
	_open_sub(box)
	back.grab_focus.call_deferred()


## Shows `page` centred over the scrim, the sticker menu hidden, focus held inside it.
func _open_sub(page: Control) -> void:
	if _sub_host == null or not is_instance_valid(_sub_host):
		_sub_host = Control.new()
		_sub_host.name = "SubHost"
		_sub_host.top_level = true
		_sub_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sub_host)
	_sub_host.visible = true
	_sub = page
	_sub_placed = sub_rect()
	_sub_host.add_child(page)
	page.minimum_size_changed.connect(_place_sub_host)
	_place_sub_host()
	_panel.visible = false
	UiWrap.fit(page)
	UiFocus.trap.call_deferred(page)
	UiFocus.focus_first(page)


## While a page is open its room follows the screen's subtitles' band (a screen docks it a frame
## or two after it opens; the band grows with the text size): checked each frame, placed again
## only when it moved.
func _process(_delta: float) -> void:
	if _sub == null or not is_instance_valid(_sub):
		set_process(false)
		return
	var r := sub_rect()
	if r != _sub_placed:
		_sub_placed = r
		# The page's height cap follows its room.
		if _sub is SettingsPanel:
			(_sub as SettingsPanel).max_height = r.size.y - (_sub as SettingsPanel).sticker_rise()
		elif codex_note != null and is_instance_valid(codex_note):
			var back := _sub.get_node_or_null("CodexBack") as Control
			codex_note.max_height = r.size.y - (back.get_combined_minimum_size().y if back != null else 0.0) - UiTheme.SP_S
		_place_sub_host()


## The room the open page was last fitted to.
var _sub_placed: Rect2 = Rect2()


## The open page's room (sub_rect) and its place in it: centred while it fits, else from the
## room's top (its OPTIONS sticker's rise kept inside the room), never above it.
func _place_sub_host() -> void:
	if _sub_host == null or not is_inside_tree():
		return
	var r := sub_rect()
	set_process(true)
	_sub_host.global_position = r.position
	_sub_host.size = r.size
	if _sub == null or not is_instance_valid(_sub):
		return
	var s := _sub.get_combined_minimum_size()
	var rise := (_sub as SettingsPanel).sticker_rise() if _sub is SettingsPanel else 0.0
	_sub.size = s
	_sub.position = Vector2(maxf(0.0, (r.size.x - s.x) * 0.5), maxf(rise, (r.size.y - s.y + rise) * 0.5)).floor()


## Closes the open page (Options or the Codex) and, unless another opens (`back_to_menu`
## false), shows the sticker menu again with its focus.
func _close_sub(back_to_menu: bool = true) -> void:
	if settings_panel != null and is_instance_valid(settings_panel):
		settings_panel.queue_free()
	settings_panel = null
	if _sub != null and is_instance_valid(_sub):
		if _sub.get_parent() != null:
			_sub.get_parent().remove_child(_sub)
		_sub.queue_free()
	_sub = null
	codex_note = null
	if not back_to_menu:
		return
	if _sub_host != null and is_instance_valid(_sub_host):
		_sub_host.visible = false
	if _panel != null:
		_panel.visible = true
	UiFocus.trap.call_deferred(self)
	UiFocus.focus_first(_menu)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if codex_note != null and event.is_action_pressed("ui_cancel"):
		_close_sub()  # Esc in the Codex returns to the menu, like Esc in Options
		get_viewport().set_input_as_handled()
		return
	if settings_panel == null and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_settings")):
		resumed.emit()
		get_viewport().set_input_as_handled()
		return
	# While the menu is open no hotkey reaches the game behind it (Space ending a turn,
	# 1-9 entering a map node): it is the last child, so it sees unhandled input first.
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
