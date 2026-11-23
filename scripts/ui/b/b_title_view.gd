extends Control
## Campaign B title (S8a; TITLE1: the locked round 33 option A): the neon REBEL_CELL sign with its NEVER SLEEP tag, three
## numbered verb stickers on the pencil rail (BREACH = continue the save; OVERTHROW = a new campaign, with its seed;
## the tutorial verb is dropped, designer 2026-11-19), each a sticker alone (the save line under BREACH); the MORE list with key hints, the PROFILE of
## the saved campaign, the ON AIR ticker, all over the blurred lit 3D city. Calls the game root's menu functions; never
## touches a session itself. Solace only; mouse and keyboard.

## CO2-b6: the save line chip's padding (px).
const LINE_PAD := 5.0
const LOOK := preload("res://content/config/b_title_look.tres")
const DEFAULT_SEED := 1
const VERB_BREACH := &"breach"
const VERB_OVERTHROW := &"overthrow"
## Layout, px at 1280 x 720 (the kit's title scene numbers).
const PAGE_MARGIN := Vector2(40, 22)
const GAP_SIGN := 4
const MORE_W := 300.0
const PROFILE_W := 290.0
const MORE_STEP := UiTheme.BODY
const MORE_ROW_SEP := -4
const HINT_GAP := 12.0
const KEY_HINT_OFFSET := -8
const FOOT_GAP := 6.0
const PROFILE_H_GAP := 28
const PROFILE_V_GAP := 4
const PLAN_SEPARATION := 8
const VERB_PX := 36.0
const VERB_TILTS: Array[float] = [-2.0, -1.0]
const MOTTO_TILT := 3.0
## How dark the page lies over the city when the 3D city cannot be drawn (headless, no renderer).
const CITY_DIM := 0.58

var game: BGame = null
var seed_edit: LineEdit = null
## The saved campaign's summary (BTitleSummary; {} = none this build reads).
var summary: Dictionary = {}
var backdrop: BlurredCityBackdrop = null
var ticker: OnAirTicker = null
var verbs: Dictionary = {}
## MORE row id -> its button; a row with no screen behind it is disabled.
var more_rows: Dictionary = {}
var page: Control = null
var _overlay: Control = null
var _confirm: ConfirmDialog = null
## PERF2: the seed OVERTHROW offers (from the clock when the title opens; its city is prefetched).
var next_seed: int = DEFAULT_SEED


## Builds the title for game root `g`.
func setup(g: BGame) -> void:
	game = g
	UiTheme.apply(self)
	summary = BTitleSummary.of_file(game.save_path)
	next_seed = _fresh_seed()
	game.prefetch_city(next_seed)  # PERF2: the campaign's city builds on worker threads while the title shows
	if not summary.is_empty():
		game.prefetch_city(int(summary["seed"]))
	_build_backdrop()
	ticker = OnAirTicker.new(_ticker_words())
	ticker.anchor_left = 0.0
	ticker.anchor_right = 1.0
	ticker.anchor_top = 1.0
	ticker.anchor_bottom = 1.0
	ticker.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(PAGE_MARGIN.x))
	margin.add_theme_constant_override("margin_right", int(PAGE_MARGIN.x))
	margin.add_theme_constant_override("margin_top", int(PAGE_MARGIN.y))
	margin.add_theme_constant_override("margin_bottom", int(ticker.get_combined_minimum_size().y))
	add_child(margin)
	add_child(ticker)
	page = _build_page()
	margin.add_child(page)
	PressDip.attach(page)


## OVERTHROW: opens the kit's confirm with the seed in its field (shown, editable: the same seed replays the same
## campaign); START begins the campaign (a bad number falls back to the default seed), CANCEL closes it.
func press_new() -> void:
	if _overlay != null or confirm_visible():
		return
	seed_edit = LineEdit.new()
	seed_edit.name = "Seed"
	seed_edit.text = str(next_seed)
	seed_edit.select_all_on_focus = true
	var d := ConfirmDialog.new(tr("SEED"), "START", "CANCEL", "NEW CAMPAIGN")
	d.add_field(seed_edit)
	d.resized.connect(func() -> void: d.position = ((size - d.size) * 0.5).floor())
	d.position = ((size - d.custom_minimum_size) * 0.5).floor()
	d.confirmed.connect(_start_new)
	d.cancelled.connect(func() -> void: _confirm = null)
	_confirm = d
	add_child(d)


## START in the open new-campaign dialog (the same answer as its sticker).
func confirm_new() -> void:
	if confirm_visible():
		_confirm.accept()


func _start_new() -> void:
	var t: String = seed_edit.text.strip_edges()
	_confirm = null
	game.new_campaign(int(t) if t.is_valid_int() else DEFAULT_SEED)


## BREACH: continues the save (false when there is none to read).
func press_continue() -> bool:
	return not summary.is_empty() and game.load_game()


## The MORE row ids a player can use now (the others show disabled).
func live_more_rows() -> PackedStringArray:
	var out := PackedStringArray()
	for id in more_rows:
		if not (more_rows[id] as Button).disabled:
			out.append(String(id))
	return out


func _build_backdrop() -> void:
	backdrop = BlurredCityBackdrop.new(LOOK.city_look, LOOK.city_corp)
	add_child(backdrop)
	if not BlurredCityBackdrop.takes(LOOK.city_look, Settings.city_quality, CityView3D.can_render()):
		var dim := ColorRect.new()
		dim.name = "CityDim"
		dim.color = Color(Palette.NET_BG_OUTER, CITY_DIM)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dim)


## The ON AIR words: the radio's tag, then the first lines of its voice set (flavor from content, Solace's pirate radio).
func _ticker_words() -> PackedStringArray:
	var words := PackedStringArray([tr(LOOK.ticker_tag)])
	var set := load(LOOK.ticker_set) as LineSetData
	if set != null:
		for i in mini(LOOK.ticker_lines, set.lines.size()):
			words.append(Dialogue.voice_text(set.lines[i]))
	return words


func _build_page() -> Control:
	var pg := Control.new()
	pg.name = "MainPage"
	pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := VBoxContainer.new()
	left.name = "LeftColumn"
	left.add_theme_constant_override("separation", GAP_SIGN)
	pg.add_child(left)
	var sign := NeonSign.new()
	sign.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(sign)
	# The motto in grease pencil across the sign's lower right corner (round 33); it takes no room of its own.
	var motto := PencilWords.new(tr("NEVER SLEEP"), MOTTO_TILT, true, PencilWords.MOTTO_ART)
	motto.name = "Motto"
	motto.position = PencilWords.motto_at()
	motto.size = motto.get_combined_minimum_size()
	pg.add_child(motto)
	var plan := HBoxContainer.new()
	plan.name = "Plan"
	plan.add_theme_constant_override("separation", PLAN_SEPARATION)
	var rows := VBoxContainer.new()
	rows.name = "Verbs"
	rows.add_theme_constant_override("separation", 0)  # the concept's row pitch (PencilPlan.row_pitch)
	var numbers := PencilPlan.new(rows)
	numbers.clip_contents = true  # the plate's art numbers three rows; two verbs show 1. and 2. only
	plan.add_child(numbers)
	plan.add_child(rows)
	left.add_child(plan)
	_build_verbs(rows)
	var more := _more_window()
	var foot := _foot()
	pg.add_child(more)
	pg.add_child(foot)
	_place_bottom(foot, false, true)
	_place_bottom(more, false)
	more.offset_bottom = -foot.get_combined_minimum_size().y - FOOT_GAP
	if not summary.is_empty():
		var profile := _profile_window()
		pg.add_child(profile)
		_place_bottom(profile, true)
		profile.offset_bottom = -foot.get_combined_minimum_size().y - FOOT_GAP
	return pg


func _build_verbs(rows: Control) -> void:
	var has_save: bool = not summary.is_empty()
	var cont_line: String = _continue_line() if has_save else ""
	var breach := _verb(rows, VERB_BREACH, VerbSticker.Fill.PINK, -1, cont_line,
		(func() -> void: press_continue()) if has_save else Callable(),
		tr("Pick up the saved campaign.") if has_save else tr("No campaign is saved yet: OVERTHROW starts one."))
	breach.name = "Breach"
	var over := _verb(rows, VERB_OVERTHROW, VerbSticker.Fill.BLUE, LOOK.verb_word(VERB_OVERTHROW).length() - 2,
		"", press_new, tr("Start a new campaign: the seed is asked first."))
	over.name = "Overthrow"
	# Every sticker slot takes the widest sticker's size, so the rows line up; rows keep the concept's pitch.
	var w := 0.0
	var h := PencilPlan.row_pitch()
	for id in verbs:
		w = maxf(w, (verbs[id] as VerbSticker).get_combined_minimum_size().x)
	for id in verbs:
		var v := verbs[id] as VerbSticker
		var slot := v.get_parent() as Control
		slot.custom_minimum_size = Vector2(w, h)
		v.position = Vector2(0, (h - v.size.y) * 0.5)
		var sl := slot.get_node_or_null("SaveLine") as Label
		if sl != null:
			# beside the sticker, centered on its row: the rows keep the plate's pitch, so a line under it would sit on OVERTHROW
			sl.position = Vector2(w + UiTheme.SP_M, (h - sl.get_combined_minimum_size().y) * 0.5)


## The save line under BREACH: "slot 1 // Solace // 3 fights // Heat 40" (the save's own digest; one save file = slot 1).
func _continue_line() -> String:
	var corp := String((load("res://content/config/b_city_config.tres") as BCityConfigData).corp)
	return " // ".join(PackedStringArray([tr("slot 1"), corp, tr("fights %d") % int(summary["fights"]), tr("Heat %d") % int(summary["heat"])]))


## One numbered verb row: the sticker alone (it takes focus). `line` is the small save line under it ("" = none).
func _verb(rows: Control, id: StringName, fill: int, fist: int, line: String, on_pressed: Callable, tip: String) -> VerbSticker:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var live: bool = on_pressed.is_valid()
	# A disabled verb is the kit's grey vinyl (no baked art, so no glitch burst); a live one takes its configured baked art.
	var word: String = LOOK.verb_word(id)
	var art: String = String(LOOK.verb_art.get(id, "")) if live else ""
	var s := VerbSticker.new(tr(word), fill, VERB_PX, VERB_TILTS[verbs.size()], art)
	s.pre_translated = true
	s.fist_at = fist if live else -1
	s.tooltip_text = UiTip.fold(tip)
	if live:
		s.pressed.connect(on_pressed)
	else:
		s.disabled = true
	var slot := Control.new()
	slot.name = "StickerSlot"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(s)
	if line != "":
		var l := Label.new()
		l.name = "SaveLine"
		l.text = line
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override("font", Palette.body())
		l.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		l.add_theme_color_override("font_color", Palette.TEXT_HI)
		var plate: GlassPanel = BHqLook.glass(BHqLook.cyan(), GlassPanel.FILL, LINE_PAD)  # CO2-b6: a kit chip, not a floating plain line
		l.add_theme_stylebox_override("normal", plate)
		slot.add_child(l)
	row.add_child(slot)
	rows.add_child(row)
	verbs[id] = s
	return s


## MORE: the rest of the menu with its key hints. A row with no screen behind it in Campaign B shows disabled, with no hint.
func _more_window() -> CrtWindow:
	var more := CrtWindow.new(tr("MORE"))
	more.name = "More"
	more.tag_label.text = "v%s" % ProjectSettings.get_setting("application/config/version", "dev")
	more.tag_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	more.custom_minimum_size.x = MORE_W
	var box := more.body
	box.name = "MoreList"
	box.add_theme_constant_override("separation", MORE_ROW_SEP)
	_row(box, &"slots", tr("Campaign slots"), Callable(), "", "")
	_row(box, &"codex", tr("Codex"), Callable(), "", "")
	_row(box, &"stats", tr("Stats"), Callable(), "", "")
	_row(box, &"options", tr("Options"), show_options, "O", tr("Text size, sound, controls, subtitles."))
	_row(box, &"quit", tr("Quit"), confirm_quit, tr("ESC"), tr("Leave REBEL_CELL (asks first)."))
	MenuMotion.attach(box)
	return more


## One MORE line: CAPS words, the key hint at the right. No `on_pressed` = disabled, and no hint.
func _row(box: Control, id: StringName, text: String, on_pressed: Callable, hint: String, tip: String) -> void:
	var b := Button.new()
	b.name = String(id).capitalize()
	b.text = text.to_upper()
	b.custom_minimum_size = Vector2(MORE_W * 0.5, 0)
	b.theme_type_variation = &"MenuItem"
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())  # A-217: focus is the peel curl only, no lime box
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override(&"font", Chrome.caps_font(MORE_STEP))
	b.add_theme_font_size_override(&"font_size", Chrome.px(MORE_STEP))
	b.add_theme_color_override(&"font_color", Palette.TEXT_HI)
	b.add_theme_color_override(&"font_hover_color", Palette.TEXT_HI)
	b.add_theme_color_override(&"font_focus_color", Palette.TEXT_HI)
	b.add_theme_color_override(&"font_disabled_color", Palette.TEXT_LO)
	b.add_theme_icon_override(&"icon", ImageTexture.new())
	b.set_meta(UiFocus.META_NO_SCALE, true)
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
		b.tooltip_text = UiTip.fold(tip)
		var h: Control = InputPrompt.make_plate("[%s]" % hint)  # CO2-b7: the HUD's bordered key chip
		h.name = "KeyHint"
		h.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
		h.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		h.offset_right = KEY_HINT_OFFSET
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		# The line keeps room for its key hint: the words never run under it.
		var f := b.get_theme_font(&"font")
		var sb := b.get_theme_stylebox(&"normal")
		var words := f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Chrome.px(MORE_STEP)).x
		b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, ceilf(words + sb.get_margin(SIDE_LEFT) + h.get_combined_minimum_size().x + HINT_GAP - h.offset_right))
	else:
		b.disabled = true
	box.add_child(b)
	more_rows[id] = b


## The saved campaign at a glance: numbers read from the save's digest, in the terminal mono. Shown only with a save.
func _profile_window() -> CrtWindow:
	var win := CrtWindow.new(tr("PROFILE // THE CELL"))
	win.name = "ProfileTags"
	win.custom_minimum_size.x = PROFILE_W
	var grid := GridContainer.new()
	grid.name = "Tags"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", PROFILE_H_GAP)
	grid.add_theme_constant_override("v_separation", PROFILE_V_GAP)
	var items := [[tr("SEED"), str(int(summary["seed"]))], [tr("CLAIMED"), str(int(summary["claimed"]))],
		[tr("FIGHTS"), str(int(summary["fights"]))], [tr("RAIDS"), str(int(summary["raids"]))],
		[tr("CREW"), str(int(summary["crew"]))], [tr("HQ"), "%d / %d" % [int(summary["hq"]), int(summary["hq_max"])]]]
	for it in items:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var cap := Chrome.caps_label(String(it[0]), UiTheme.CAPTION, Palette.TEXT_MID)
		cap.name = "Caption"
		cell.add_child(cap)
		var value := Chrome.caps_label(String(it[1]), UiTheme.TITLE, Palette.TEXT_HI)
		value.name = "Value"
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cell.add_child(value)
		grid.add_child(cell)
	win.body.add_child(grid)
	return win


## The page's foot: the build line.
func _foot() -> HBoxContainer:
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var build := Chrome.caps_label(tr("REBEL_CELL v%s // cell uplink") % ProjectSettings.get_setting("application/config/version", "dev"), UiTheme.CAPTION, Palette.TEXT_LO)
	build.name = "Build"
	Chrome.keyline(build)  # the foot line sits over the world: the ink keyline
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(build)
	return foot


## Pins `c` to the page's bottom (right when `right`), growing up (and left).
func _place_bottom(c: Control, right: bool, full_width: bool = false) -> void:
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if full_width:
		c.anchor_left = 0.0
		c.anchor_right = 1.0
	elif right:
		c.anchor_left = 1.0
		c.anchor_right = 1.0
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN


## ENTER takes the title's main verb (BREACH with a saved campaign, else OVERTHROW): a keybind, no UI focus (A-219.2).
func press_default_verb() -> void:
	var first := (verbs[VERB_BREACH] if not summary.is_empty() else verbs[VERB_OVERTHROW]) as VerbSticker
	if first.is_inside_tree() and first.is_visible_in_tree() and not first.disabled:
		first.pressed.emit()


# --- MORE actions ------------------------------------------------------------------------------

## Options over the title (the kit's settings panel); closing it brings the title back.
func show_options() -> void:
	if _overlay != null or confirm_visible():
		return
	var box := MarginContainer.new()
	box.name = "OptionsPage"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(centre)
	var panel := SettingsPanel.new()
	panel.context = tr("TITLE")
	box.add_theme_constant_override("margin_top", ceili(panel.sticker_rise()))
	panel.max_height = size.y - panel.sticker_rise() - PAGE_MARGIN.y * 2.0
	panel.max_width = size.x - PAGE_MARGIN.x * 2.0
	panel.show_section(panel.section)
	panel.closed.connect(close_options)
	centre.add_child(panel)
	page.get_parent().visible = false
	ticker.visible = false
	_overlay = box
	add_child(box)


func close_options() -> void:
	if _overlay == null:
		return
	_overlay.queue_free()
	_overlay = null
	page.get_parent().visible = true
	ticker.visible = true


## Quit asks first (the title has nothing running to lose, but a quit by a stray key is not wanted).
func confirm_quit() -> void:
	if _overlay != null or confirm_visible():
		return
	var d := ConfirmDialog.new(tr("Quit REBEL_CELL?"), "QUIT", "KEEP GOING", "QUIT", "", false, "", "")  # TR
	d.resized.connect(func() -> void: d.position = ((size - d.size) * 0.5).floor())
	d.position = ((size - d.custom_minimum_size) * 0.5).floor()
	d.confirmed.connect(func() -> void: get_tree().quit())
	d.cancelled.connect(func() -> void: _confirm = null)
	_confirm = d
	add_child(d)


func confirm_visible() -> bool:
	return _confirm != null and is_instance_valid(_confirm) and _confirm.is_inside_tree()


func _unhandled_input(event: InputEvent) -> void:
	if confirm_visible() or not (event is InputEventKey) or not event.pressed or (event as InputEventKey).echo:
		return
	if _overlay != null:
		if event.is_action_pressed("ui_cancel"):
			close_options()
			get_viewport().set_input_as_handled()
		return
	match (event as InputEventKey).keycode:
		KEY_O:
			show_options()
		KEY_ENTER, KEY_KP_ENTER:
			press_default_verb()
		KEY_ESCAPE:
			confirm_quit()
		_:
			return
	get_viewport().set_input_as_handled()


## A seed for the field from the clock (the player sees it and may type another; the rules never read the clock).
func _fresh_seed() -> int:
	return 1 + int(Time.get_unix_time_from_system()) % BCampaignSession.SITE_SEED_SPAN
