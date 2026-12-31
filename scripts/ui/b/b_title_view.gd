class_name BTitleView
extends Control
## The title (round 33, option A) in our own city: the neon sign with its NEVER SLEEP tag, BREACH (go on with the campaign saved last) and OVERTHROW (a new
## one), the MORE list, the PROFILE of that campaign, the ON AIR ticker, over the World under the Core (`TitleCity`). It leaves by a flight only: to the
## city view, down into the street of the run that is open, over to the Core for a new campaign. It touches no session itself; `BGame` does.

const LINE_PAD := 5.0
const LOOK := preload("res://content/config/b_title_look.tres")
const VERB_BREACH := &"breach"
const VERB_OVERTHROW := &"overthrow"
## The pages; FLIGHT: none, the camera is on its way.
const MAIN := &"main"
const SLOTS := &"slots"
const NEW := &"new"
const FLIGHT := &"flight"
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
const PAGE_BOX_GAP := 6
const VERB_PX := 36.0
const VERB_TILTS: Array[float] = [-2.0, -1.0]
const TITLE_STICKER_PX := 30.0
const TITLE_STICKER_TILT := -3.0
const MOTTO_TILT := 3.0
## The menu goes so fast (seconds) when the camera leaves the title.
const LEAVE_SECONDS := 0.15
const SCRIM_PANELS: Array[String] = ["TerminalWindow"]

var game: BGame = null
## What BREACH goes on with (`BSaveSlots.summary`; {}: nothing).
var summary: Dictionary = {}
## The slot of it; 0: a file of its own (tests, jump starts).
var slot := 0
var city: TitleCity = null
var ticker: OnAirTicker = null
var verbs: Dictionary = {}
## MORE row id -> its button.
var more_rows: Dictionary = {}
var page: Control = null
var page_name: StringName = MAIN
## The choices of a new campaign, while they are open.
var choices: CampaignPage = null
var _margin := MarginContainer.new()
var _scrim: UiScrimPools = null
var _overlay: Control = null
var _confirm: ConfirmDialog = null
var _bridge: RunBridge = null
## The slot of the campaign that is chosen or taken up now (-1: none).
var _for := -1


## Builds the title for game root `g`.
func setup(g: BGame) -> void:
	game = g
	UiTheme.apply(self)
	_bridge = RunBridge.under_way()
	slot = game.running_slot()
	summary = game.slots.summary(slot) if slot > 0 else BTitleSummary.of_file(game.save_path) if game.own_file() else {}
	if summary.get("result", "") != "":
		summary = {}
	_open_city()
	_scrim = UiScrimPools.attach_after(get_child(0) as Control)
	ticker = OnAirTicker.new(_ticker_words())
	ticker.anchor_left = 0.0
	ticker.anchor_right = 1.0
	ticker.anchor_top = 1.0
	ticker.anchor_bottom = 1.0
	ticker.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_margin.name = "Margin"
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_theme_constant_override("margin_left", int(PAGE_MARGIN.x))
	_margin.add_theme_constant_override("margin_right", int(PAGE_MARGIN.x))
	_margin.add_theme_constant_override("margin_top", int(PAGE_MARGIN.y))
	_margin.add_theme_constant_override("margin_bottom", int(ticker.get_combined_minimum_size().y))
	add_child(_margin)
	add_child(ticker)
	add_to_group(Fx.LIGHTS)
	show_main()
	if not summary.is_empty():
		game.loader.ask_saved(_path(slot))  # BREACH does not wait for it
	if city != null and (Motion.animating() or _bridge != null and _bridge.again >= 0):
		_after_city()


func _open_city() -> void:
	var under := Control.new()  # what the panels' shadows fall on
	under.name = "Under"
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(under)
	if not TitleCity.takes():
		return
	city = TitleCity.new()
	city.ending = _bridge.ending if _bridge != null else ending_of(game)
	city.home_light = _bridge.last_light if _bridge != null else 0.0
	city.open(self, _bridge.model if _bridge != null else null, _bridge != null)
	if _bridge != null:
		_bridge.give(city)


## How the campaign played last ended: the city has the light it left, until another one is saved.
static func ending_of(g: BGame) -> TitleCity.Ending:
	var last := g.slots.latest()
	match String(g.slots.summary(last).get("result", "")) if last > 0 and not g.own_file() else "":
		"":
			return TitleCity.Ending.NONE
		"won":
			return TitleCity.Ending.WON
	return TitleCity.Ending.LOST


## The city stands before the title is shown on it, and on the way home the title waits for the camera.
func _after_city() -> void:
	_scrim.hide()
	for c: CanvasItem in [_margin, ticker]:
		c.modulate.a = 0.0
	var home := _bridge != null
	if home:
		var again := _bridge.again
		await _bridge.landed
		if again >= 0:  # NEW CAMPAIGN was pressed on the file: no menu between them
			page.hide()
			for c: CanvasItem in [_margin, ticker]:
				c.modulate.a = 1.0
			choose_campaign(again)
			return
	else:
		for i in 2:
			await RenderingServer.frame_post_draw
	_scrim.show()
	for c: CanvasItem in [_margin, ticker]:
		c.modulate.a = 1.0
	if home:
		SlappedOn.play([verbs[VERB_BREACH], verbs[VERB_OVERTHROW]] as Array[VerbSticker])


func _exit_tree() -> void:
	if city != null and RunBridge.under_way() == null and is_instance_valid(city.world):
		city.world.glow_front(true)  # a flight does it when it has landed


# --- The pages -----------------------------------------------------------------------------------

func _set_page(p: Control, called: StringName) -> void:
	if page != null:
		page.queue_free()
	page = p
	page_name = called
	_margin.add_child(p)
	ticker.visible = called == MAIN
	_scrim.show()
	UiScrimPools.mark_panels_in(p, SCRIM_PANELS, false)
	if called == SLOTS:
		UiScrimPools.mark_panel(p, true, false)
	UiSpillShadows.mark_verb_stickers_in(p)


## The menu. From the Core the camera flies home under it.
func show_main() -> void:
	_for = -1
	choices = null
	if city != null and not city.world.shown().same_as(city.title) and RunBridge.under_way() == null:
		CameraRun.start(self, city.to_title(), city.show_from)
	verbs.clear()
	more_rows.clear()
	_set_page(_build_page(), MAIN)
	PressDip.attach(page)


func show_slots() -> void:
	if _busy():
		return
	var old := game.slots.take_over()
	var all := SlotsPage.new(game.slots, old == BSaveSlots.Old.WAITS)
	all.load_pressed.connect(load_slot)
	all.delete_pressed.connect(confirm_delete)
	all.new_pressed.connect(choose_campaign)
	all.back_pressed.connect(show_main)
	_set_page(_titled("CAMPAIGN SLOTS", all), SLOTS)


## A page under its yellow sticker.
func _titled(word: String, content: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", PAGE_BOX_GAP)
	var s := VerbSticker.new(word, VerbSticker.Fill.YELLOW, TITLE_STICKER_PX, TITLE_STICKER_TILT, VerbSticker.title_art(word))
	s.pre_translated = true
	s.name = "TitleSticker"
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(s)
	box.add_child(content)
	return box


## Asks, then the campaign in `which` is gone for good.
func confirm_delete(which: int) -> void:
	if _busy():
		return
	var d := ConfirmDialog.new("Delete the campaign in slot %d?" % which, "DELETE", "KEEP IT", "DELETE SLOT", "It cannot be brought back.", true)
	_ask(d, func() -> void:
		game.slots.delete(which)
		if which == slot or slot == 0:
			slot = game.running_slot()
			summary = game.slots.summary(slot) if slot > 0 else {}
		show_slots())


func _ask(d: ConfirmDialog, yes: Callable) -> void:
	d.resized.connect(func() -> void: d.position = ((size - d.size) * 0.5).floor())
	d.position = ((size - d.custom_minimum_size) * 0.5).floor()
	d.confirmed.connect(func() -> void:
		_confirm = null
		yes.call())
	d.cancelled.connect(func() -> void: _confirm = null)
	_confirm = d
	add_child(d)


## True while something else has the player: a question, the options, a flight.
func _busy() -> bool:
	return _overlay != null or confirm_visible() or page_name == FLIGHT


# --- A new campaign ------------------------------------------------------------------------------

## OVERTHROW: a new campaign in the first free slot; the slots when there is none.
func press_new() -> void:
	if _busy():
		return
	var free := 0 if game.own_file() else game.slots.first_free()
	if free == 0 and not game.own_file():
		show_slots()
	else:
		choose_campaign(free)


## A new campaign in slot `which`: the menu goes, the camera flies to the one it is about, and the page of choices opens before it has landed.
func choose_campaign(which: int) -> void:
	if _busy():
		return
	_for = which
	if city == null:
		_open_choices()
		return
	if page_name == MAIN and page.visible:
		StickerUsed.play(self, verbs[VERB_OVERTHROW])
	_leave()
	var path := city.to_core()
	var run := CameraRun.start(self, path, city.show_from)
	run.ended.connect(func(_skipped: bool) -> void: _open_choices())
	if Motion.animating():
		get_tree().create_timer(maxf(0.0, path.seconds() - city.look.page_before)).timeout.connect(_open_choices)


func _open_choices() -> void:
	if _for < 0 or page_name == NEW:
		return
	choices = CampaignPage.new(game.fresh_seed())
	choices.start_pressed.connect(func(plan: Dictionary) -> void: start_campaign(int(plan["seed"])))
	choices.back_pressed.connect(show_main)
	choices.city_seed.changed.connect(func(_i: int) -> void: game.loader.ask_new(int(choices.plan()["seed"])))
	choices.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_set_page(_titled("NEW CAMPAIGN", choices), NEW)
	game.loader.ask_new(int(choices.plan()["seed"]))


## START: the campaign of `p_seed` begins in the slot that was chosen.
func start_campaign(p_seed: int) -> void:
	if page_name != NEW:
		return
	if city != null and city.ending == TitleCity.Ending.NONE:  # otherwise it goes with the camera
		city.world.drop_fronts(HqFacts.everywhere())  # the last light that ran through the city was the ended campaign's
	_begin(choices.start, _for, game.loader.ask_new(p_seed), true)


# --- Into a campaign -----------------------------------------------------------------------------

## BREACH: goes on with the campaign saved last (false when there is none to read).
func press_continue() -> bool:
	if summary.is_empty() or _busy():
		return false
	return load_slot(slot)


## Goes on with the campaign in slot `which` (0: the game's own file).
func load_slot(which: int) -> bool:
	var key := game.loader.ask_saved(_path(which))
	if key == "" or _busy():
		return false
	_begin(verbs[VERB_BREACH] if page_name == MAIN else null, which, key, false)
	return true


func _path(which: int) -> String:
	return game.slots.path_of(which) if which > 0 else game.save_path


## The page goes, `verb` is used up, and as soon as the campaign `key` is there the camera sets off.
func _begin(verb: VerbSticker, which: int, key: String, fresh: bool) -> void:
	var from := verb.get_global_rect().get_center() if verb != null else size * 0.5
	if verb != null and city != null:
		StickerUsed.play(self, verb)
	_leave()
	while not game.loader.has(key):
		await game.loader.made
	var why := game.take_campaign(game.loader.take(key), _path(which), fresh)
	if why != "":
		show_main()
		game.show_refusal(why)
		return
	_set_off(from)


func _set_off(from: Vector2) -> void:
	if city == null:
		game.refresh()
		return
	city.begins = true
	BCityPage.remember(game.gs)
	var run := RunOnStreet.of(game.gs) if game.gs.c.screen in BCampaignSession.STREET_SCREENS else null
	if run != null and RunBridge.down(self, city, from, run, game.refresh, game.stage.is_ready):
		return
	if game.gs.c.screen == BCampaignState.SCREEN_END:
		if RunBridge.across(self, _open_end):
			return
	elif RunBridge.to_city(self, city, BCityPage.facts_of(game.gs).model, game.refresh):
		return
	game.refresh()


## The end of this campaign is put up in the light it has left.
func _open_end() -> void:
	var bridge := RunBridge.under_way()
	bridge.ending = city.ending
	bridge.last_light = city.home_light
	game.refresh()


## The page is out of the way at once, and nothing on it can be pressed any more.
func _leave() -> void:
	_scrim.hide()  # its shadows go with it
	page_name = FLIGHT
	ticker.visible = false
	LeavingPage.start(page, LEAVE_SECONDS)


## The game ends (`Fx.lights_out`): it is the city that goes dark. False: no city here.
func put_out(done: Callable) -> bool:
	if city == null:
		return false
	_leave()
	LightsOut.start(self, city.look.quit_seconds, city.go_dark, done)
	return true


## The MORE row ids a player can use now (the others show disabled).
func live_more_rows() -> PackedStringArray:
	var out := PackedStringArray()
	for id in more_rows:
		if not (more_rows[id] as Button).disabled:
			out.append(String(id))
	return out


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
		"Pick up the campaign saved last." if has_save else "No campaign is running: OVERTHROW starts one.")
	breach.name = "Breach"
	var over := _verb(rows, VERB_OVERTHROW, VerbSticker.Fill.BLUE, LOOK.verb_word(VERB_OVERTHROW).length() - 2,
		"", press_new, "Start a new campaign.")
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


## The save line under BREACH: "SLOT 1 // Solace // FIGHTS 3 // HEAT 40" (the save's own digest).
func _continue_line() -> String:
	var corp := String((load("res://content/config/b_city_config.tres") as BCityConfigData).corp)
	return " // ".join(PackedStringArray(["slot %d" % maxi(1, slot), corp, "fights %d" % int(summary["fights"]), "Heat %d" % int(summary["heat"])]))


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
	UiTip.note(s, UiTip.fold(tip))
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
	if not game.own_file():
		_row(box, &"slots", "Campaign slots", show_slots, "C", "The three campaigns: start, load or delete.")
	_row(box, &"logs", "Open log folder", open_logs, "L", "The session logs, one file for each campaign.")
	_row(box, &"options", tr("Options"), show_options, "O", tr("Video, sound, keys, effects."))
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
		UiTip.note(b, UiTip.fold(tip))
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
	if _busy():
		return
	var box := MarginContainer.new()
	box.name = "OptionsPage"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(centre)
	var panel := SettingsPanel.new(true)
	panel.context = tr("TITLE")
	box.add_theme_constant_override("margin_top", ceili(panel.sticker_rise()))
	panel.max_height = size.y - panel.sticker_rise() - PAGE_MARGIN.y * 2.0
	panel.max_width = size.x - PAGE_MARGIN.x * 2.0
	panel.show_section(panel.section)
	panel.closed.connect(close_options)
	centre.add_child(panel)
	_margin.visible = false
	_scrim.hide()
	ticker.visible = false
	_overlay = box
	add_child(box)


func close_options() -> void:
	if _overlay == null:
		return
	_overlay.queue_free()
	_overlay = null
	_margin.visible = true
	_scrim.show()
	ticker.visible = page_name == MAIN


## Quit asks first (a quit by a stray key is not wanted).
func confirm_quit() -> void:
	if not _busy():
		_ask(ConfirmDialog.new(tr("Quit REBEL_CELL?"), "QUIT", "KEEP GOING", "QUIT", "", false, "", ""), game.leave_program)


## The folder of the session logs in the system's own file browser.
func open_logs() -> void:
	var at := game.log_folder()
	if DisplayServer.get_name() != "headless":
		OS.shell_open(at)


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
	var key := (event as InputEventKey).keycode
	if page_name == FLIGHT:
		return
	if page_name != MAIN:
		if key != KEY_ESCAPE:
			return
		show_main()
		get_viewport().set_input_as_handled()
		return
	match key:
		KEY_C:
			if game.own_file():
				return
			show_slots()
		KEY_L:
			open_logs()
		KEY_O:
			show_options()
		KEY_ENTER, KEY_KP_ENTER:
			press_default_verb()
		KEY_ESCAPE:
			confirm_quit()
		_:
			return
	get_viewport().set_input_as_handled()
