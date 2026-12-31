extends Control
## Title / main menu (gap analysis 2.5): Continue, Campaigns (three save slots with a
## summary, new / load / delete with confirmation), Tutorial, Codex, Stats &
## achievements, Options, Quit. Every action goes through RunManager; the scene only
## displays state.
## ART-10 4C (ART_BIBLE v2 §4.13 title option A "the plan", D10; round 33 `title_screen.jpg`,
## `title_screen_alt_simulate.jpg`): the REBEL_CELL neon sign over the living night city;
## three numbered vinyl verbs on terminal chips (1. BREACH = Continue with the slot summary,
## default focus; 2. SIMULATE = Tutorial; 3. OVERTHROW = New campaign); the rest in a terminal
## MORE panel with key hints; the profile in a terminal panel; pad prompts; the ON AIR
## ticker. The sub-pages carry a yellow title sticker over a v2 terminal.

const SLOTS: Array[String] = ["1", "2", "3"]
## Subtitle lines the header band holds.
const HEADER_LINES := 2
## The verb stickers' lettering size (px at 1280x720, text scale 1.0) and tilts.
const VERB_PX := 36.0
const VERB_TILTS: Array[float] = [-2.0, 1.5, -1.0]
## The page's title sticker size and tilt.
const TITLE_STICKER_PX := 30.0
const TITLE_STICKER_TILT := -3.0
## The motto's tilt (degrees).
const MOTTO_TILT := 3.0
## Margins of the page (px): sides, top, bottom (the ticker's room is added).
const PAGE_MARGIN := Vector3(40, 22, 0)
## Gaps (px): sign to the verbs, between verb rows, a sticker to its chip.
const GAP_SIGN := 4
const GAP_ROWS := 4
const GAP_CHIP := 22
## The verbs' chips' least width (px at text scale 1.0).
const CHIP_MIN_W := 300.0
## The MORE panel's and the profile panel's least widths (px at text scale 1.0).
const MORE_W := 300.0
const PROFILE_W := 290.0
## From this text scale the MORE panel moves to the right column (the left one is full).
const MORE_RIGHT_FROM := 1.6
## The MORE lines' type step (round 33: five lines in 156 px of the board).
const MORE_STEP := UiTheme.BODY
## The least gap between a MORE line's words and its key hint (px).
const HINT_GAP := 12.0
## The gap between the bottom panels (MORE, PROFILE) and the foot row (px).
const FOOT_GAP := 6.0
## Parity TITLE-02 (concept 33 `title_screen.png`): the least gap from OVERTHROW's focus halo
## down to the MORE panel (px at 1280x720; at rest the sticker's die-cut sits ~10 px further
## up, the concept's ~25 px). MORE's lines keep the concept's pitch (five lines in ~125 px):
## each line's empty top and bottom padding overlaps its neighbour's by MORE_ROW_SEP (the
## words, the hover wash's lit rule and the focus brackets keep their size), so MORE sits
## lower and clear of the verbs.
const MORE_GAP := 20.0
const MORE_ROW_SEP := -4
## The city's dim behind the title (it reads as the backdrop, round 33's blurred city).
const CITY_DIM := 0.58
## B1a (review D19): the title's page parts that cast a drop shadow on the city (no pools: the
## title's city is already dimmed and blurred, the look the designer approved).
const SCRIM_PANELS: Array[String] = ["TerminalWindow", "CaseFileCard"]
## Parity fix TITLE-01: the blurred 3D city's framing, blur and darkening (round 33); the 2D
## city and CITY_DIM stay the fallback below its quality tier.
const CITY_LOOK := preload("res://content/config/title_city_backdrop.tres")
## Frames the slots page checks its panel's fit after it is laid out (SLOTS-04).
const SLOTS_TRIM_PASSES := 3
## The gap between a slot's lines and its buttons (px): the focus brackets reach above a button.
const SLOT_ROW_GAP := 8
## The ON AIR ticker's words (keys; round 33's ticker).
const TICKER_WORDS := ["PIRATE RADIO 88.1", "HALCYON RAISES FARES AGAIN"] # TR
## The confirm's caption under CANCEL (a key).
const CONFIRM_WORDS := ["keep going [B]"] # TR
## The verbs, their chips' labels and the page titles (keys, translated where they are shown).
const PAGE_WORDS := ["BREACH", "SIMULATE", "OVERTHROW", "Continue", "Tutorial", "New campaign", "CAMPAIGN SLOTS", "CODEX", "STATS"] # TR
## Least width of a plain menu button (px).
const BUTTON_MIN_W := 240
## The menu goes so fast (seconds) when the camera leaves the title.
const LEAVE_SECONDS := 0.15
## Right offset of a MORE line's key hint (px).
const KEY_HINT_OFFSET := -8
## Grid horizontal gap of the profile grid (px).
const PROFILE_H_GAP := 28
## Grid vertical gap of the profile grid (px).
const PROFILE_V_GAP := 4
## Separation of the pad prompts in the foot (px).
const FOOT_PROMPT_GAP := 22
## Separation of the sub-page box (px).
const PAGE_BOX_GAP := 6
## Row separation inside the plan's HBox (px).
const PLAN_SEPARATION := 8
## Subtitle strip's left anchor (fraction of the page width).
const SUBTITLE_ANCHOR_LEFT := 0.55
## Z-less pan-free overview zoom used by the --demo-overview capture.
const DEMO_OVERVIEW_ZOOM := 0.26
## Reference page width (px) for the overview capture's offsets.
const DEMO_OVERVIEW_W := 1280.0
## Reference page height (px) for the overview capture's offsets.
const DEMO_OVERVIEW_H := 720.0

var background: CyberdeckBackground
## B1a: the panels' shadows and the pink verb's light spill on the city (UiScrimPools).
var scrim: UiScrimPools
## The subtitles' band (H21 #11), top right, clear of every menu.
var subtitle_strip: SubtitleStrip
var margin: MarginContainer
var ticker: OnAirTicker
## B5 (D20): a sub-page's foot line and pad prompts, in the ticker's strip (the ticker shows on the main page only).
var sub_foot: HBoxContainer
var _panel_host: VBoxContainer
var _panel: Control = null
var panel_name: String = ""
var _confirm: ConfirmDialog = null
## The slot the Continue line offers ("" = the newest numbered slot, RunManager.latest_slot).
## H24 S13: the storyboard shows its own private slot, so its title matches its HQ.
var continue_slot: String = ""
var _bridge: RunBridge = null
## The three verb stickers on the main page (BREACH, SIMULATE, OVERTHROW), for tests.
var verbs: Array[VerbSticker] = []
## The city the title stands in (null: the old backdrop, where the city cannot be drawn).
var city: TitleCity = null
## The way home from practice, while it lasts (null: none).
var _flight: PracticeFlight = null
## The slot the page of choices is for, while the camera is on its way there ("" = none).
var _page_for: String = ""


func _ready() -> void:
	UiTheme.apply(self)
	Dialogue.say_awards()  # no city comes any more to say them after
	# Capture variants (ANIM-6): --demo-set / --demo-speed tune a copy of the motion table.
	MotionDemo.apply_args()
	Dialogue.dock_default()
	background = CyberdeckBackground.new()
	add_child(background)
	if TitleCity.takes() and not CyberdeckBackground.city_2d_demo(OS.get_cmdline_user_args()):
		city = TitleCity.new()
		_bridge = RunBridge.under_way()
		city.ending = _bridge.ending if _bridge != null else ending_now()
		city.home_light = _bridge.last_light if _bridge != null else 0.0
		city.open(self, _bridge.model if _bridge != null else null, _bridge != null)
		if _bridge != null:
			_bridge.give(city)
		if PracticeFlight.is_on():
			city.world.build_house().set_light(1.0)  # our own light, from the start
		background.visible = false
		background.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		background.use_blurred_city(CITY_LOOK, BlurredCityBackdrop.corp_of_slot(continue_slot))
	var dim := ColorRect.new()
	dim.name = "CityDim"
	dim.color = Color(Palette.NET_BG_OUTER, CITY_DIM)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = not background.on_blurred_city()  # the 3D city darkens itself
	dim.visible = dim.visible and city == null
	add_child(dim)
	scrim = UiScrimPools.attach_after(dim)
	ticker = OnAirTicker.new(PackedStringArray([tr(TICKER_WORDS[0]), tr(TICKER_WORDS[1])]))
	ticker.anchor_left = 0.0
	ticker.anchor_right = 1.0
	ticker.anchor_top = 1.0
	ticker.anchor_bottom = 1.0
	ticker.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(PAGE_MARGIN.x))
	margin.add_theme_constant_override("margin_right", int(PAGE_MARGIN.x))
	margin.add_theme_constant_override("margin_top", int(PAGE_MARGIN.y))
	margin.add_theme_constant_override("margin_bottom", int(PAGE_MARGIN.z + ticker.get_combined_minimum_size().y))
	add_child(margin)
	add_child(ticker)
	# B5 (review D20: the ON AIR line lives on the title and the HQ only): the sub-pages show their foot line and
	# pad prompts in the ticker's strip instead (round 44 B_menus).
	sub_foot = HBoxContainer.new()
	sub_foot.name = "SubFoot"
	sub_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_foot.anchor_left = 0.0
	sub_foot.anchor_right = 1.0
	sub_foot.anchor_top = 1.0
	sub_foot.anchor_bottom = 1.0
	sub_foot.offset_left = PAGE_MARGIN.x
	sub_foot.offset_right = -PAGE_MARGIN.x
	sub_foot.offset_top = -ticker.get_combined_minimum_size().y
	sub_foot.offset_bottom = 0.0
	sub_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN  # M14 12Q-MENUS: a wrapped foot line grows up, never off screen
	sub_foot.visible = false
	add_child(sub_foot)
	_panel_host = VBoxContainer.new()
	_panel_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_panel_host)
	# The subtitles' band, top right (H21 #11): no menu under it.
	subtitle_strip = SubtitleStrip.new(HEADER_LINES)
	subtitle_strip.anchor_left = SUBTITLE_ANCHOR_LEFT
	subtitle_strip.anchor_right = 1.0
	subtitle_strip.offset_right = -PAGE_MARGIN.x
	subtitle_strip.offset_top = PAGE_MARGIN.y
	add_child(subtitle_strip)
	AudioDirector.play_music("hq")
	var args := OS.get_cmdline_user_args()
	# The main menu drifts slowly over the whole city.
	background.city.pan = true
	for a in args:
		if a.begins_with("--demo-district="):
			background.city.pan = false
			background.set_district(StringName(a.trim_prefix("--demo-district=")))
		elif a.begins_with("--demo-ink="):
			background.city.ink_set = int(a.trim_prefix("--demo-ink="))
		elif a.begins_with("--demo-jitter="):
			var parts := a.trim_prefix("--demo-jitter=").split(",")
			(background.city.material as ShaderMaterial).set_shader_parameter("wobble", float(parts[0]))
			(background.city.material as ShaderMaterial).set_shader_parameter("jitter", float(parts[1]))
		elif a.begins_with("--demo-texture="):
			background.city.face_texture = int(a.trim_prefix("--demo-texture="))
		elif a == "--demo-cultures":
			background.city.cultures = {&"solace": "arabic", &"meridian": "chinese", &"halcyon": "egyptian", &"orbital": "english"}
			background.city.refresh()
		elif a.begins_with("--demo-bigoverview="):
			# Design review: the whole city at a given zoom in a big window.
			var city := background.city
			city.pan = false
			var z := float(a.trim_prefix("--demo-bigoverview="))
			city.territory_labels = true
			city.scale = Vector2(z, z)
			city.offset_right = get_viewport_rect().size.x * (1.0 / z - 1.0)
			city.offset_bottom = get_viewport_rect().size.y * (1.0 / z - 1.0)
			_hide_chrome()
		elif a == "--demo-nopan":
			background.city.pan = false
		elif a == "--demo-overview":
			# Design review: the whole city zoomed out, menus hidden.
			var city := background.city
			city.pan = false
			var z := DEMO_OVERVIEW_ZOOM
			city.territory_labels = true
			city.scale = Vector2(z, z)
			city.offset_right = DEMO_OVERVIEW_W * (1.0 / z - 1.0)
			city.offset_bottom = DEMO_OVERVIEW_H * (1.0 / z - 1.0)
			_hide_chrome()
	if args.has("--demo-options"):
		show_options()
	elif args.has("--demo-slots"):
		show_slots()
	elif args.has("--demo-codex"):
		show_codex()
	elif args.has("--demo-stats"):
		show_stats()
	else:
		show_main()
	if NoVulkanLine.due():
		add_child(NoVulkanLine.new())
	add_to_group(Fx.LIGHTS)
	FirstNight.waits = false
	if city != null:
		come_from_practice()
		_after_city()


## How the campaign played last ended: the city has the light it left, until another one is saved.
static func ending_now() -> TitleCity.Ending:
	var slot := RunManager.latest_slot()
	match RunManager.slot_summary(slot).get("state", "") if slot != "" else "":
		"won":
			return TitleCity.Ending.WON
		"lost", "abandoned":
			return TitleCity.Ending.LOST
	return TitleCity.Ending.NONE


## The city stands before the title is shown on it.
func _after_city() -> void:
	scrim.hide()
	for c: CanvasItem in [margin, ticker]:
		c.modulate.a = 0.0
	if _bridge != null:  # we are still on the way home from a run
		var again := _bridge.again
		await _bridge.landed
		if again != "":  # NEW CAMPAIGN was pressed on the file: no menu between them
			_panel.hide()
			for c: CanvasItem in [margin, ticker]:
				c.modulate.a = 1.0
			choose_campaign(again)
			return
	else:
		for i in 2:
			await RenderingServer.frame_post_draw
	if _flight != null and _flight.motion_running():
		await _flight.home
	scrim.show()
	for c: CanvasItem in [margin, ticker]:
		c.modulate.a = 1.0
	if _bridge != null:
		SlappedOn.play(verbs)  # BREACH first: that is where the run waits


func _hide_chrome() -> void:
	margin.visible = false
	ticker.visible = false
	(get_node("CityDim") as CanvasItem).visible = false


# --- Panels -----------------------------------------------------------------------------------

func _set_panel(p: Control, name: String) -> void:
	# ART-0 F (ported from art-pass W8a, ART_BIBLE v1 §10 rule 6): an open modal (a confirm)
	# closes before the page changes.
	if PageTransition.modal_open(self):
		PageTransition.after_modals(self, _set_panel.bind(p, name))
		return
	if _panel != null:
		_panel.queue_free()
	_panel = p
	# ANIM-6: each page enters (glass slides in, back to the main menu from the left; paper
	# drops); focus lands when it ends.
	var back := name == "main" and panel_name != ""
	panel_name = name
	# The sub-pages start under the subtitles' band (H21 #11); the main page keeps its top
	# left for the sign, which hangs from the top edge on its cables (the band sits top right).
	margin.add_theme_constant_override("margin_top", int(0.0 if name == "main" else SubtitleStrip.top_below(PAGE_MARGIN.y)))
	# H24 S4: the page shows its words as given (translated once where built).
	TextDb.shown_as_given(p)
	_panel_host.add_child(p)
	# B5 (D20): ON AIR on the main page only; a sub-page shows its own foot (line and pad prompts).
	ticker.visible = name == "main"
	_set_sub_foot(name)
	scrim.show()
	UiScrimPools.mark_panels_in(p, SCRIM_PANELS, false)
	if name != "main" and name != "new":  # beside a new campaign its target stands in full light
		# B5 (round 44 B_menus: every sub-page sits on the title's city dimmed to about 56 %, a soft pool under its
		# panel): the page pools the city under it (UiScrimPools, 0.55); the main page keeps the lit city (round 33).
		UiScrimPools.mark_panel(p, true, false)
	UiSpillShadows.mark_verb_stickers_in(p)
	Dialogue.enter_screen("title")
	UiWrap.fit(p)
	UiFocus.link_layout(p)
	if name == "slots":
		_link_slots(p)  # the case files' grid (SLOTS-01)
	var first := _default_focus(p)
	PageTransition.enter(p, PageTransition.look_of(p), _page_focus.bind(p, first), -1 if back else 1)


## B5 (round 44 B_menus): the sub-page's foot in the ticker's strip: a mono line at the left (the slots page names
## where its files sit) and the page's pad prompts at the right, each with the ink keyline (words over the world).
## Hidden on the main page (its own foot and the ON AIR ticker).
func _set_sub_foot(page_name: String) -> void:
	for c in sub_foot.get_children():
		sub_foot.remove_child(c)
		c.free()
	var prompts: Array = SUB_FOOT_PROMPTS.get(page_name, [])
	sub_foot.visible = page_name != "main" and not prompts.is_empty()
	if not sub_foot.visible:
		return
	var line := ""
	if page_name == "slots":
		line = tr("Files sit in %s  //  autosaved as you play") % SaveService.save_dir
	var l := Chrome.keyline(Chrome.caps_label(line, UiTheme.CAPTION, Palette.TEXT_MID))
	l.name = "FootLine"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# M14 12Q-MENUS (QA matrix P3: at 2.0 the slots' line pushed its pad prompts past the screen's right edge): the
	# line wraps at its words in the room the prompts leave.
	l.custom_minimum_size.x = 0.0
	UiWrap.whole_words(l)
	if line != "":
		l.set_meta(Fx.META_SAVED_AVOID, true)  # M14 12Q-MENUS: SAVED keeps off the line too
	sub_foot.add_child(l)
	var row := HBoxContainer.new()
	row.name = "Prompts"
	row.add_theme_constant_override("separation", roundi(PadPrompts.GAP * Settings.text_scale))
	for p in prompts:
		row.add_child(PadPrompts.make_pair(int(p[0]), tr(String(p[1]))))
	sub_foot.add_child(row)


## The sub-pages' pad prompts (round 44): [pad button, verb key].
const SUB_FOOT_PROMPTS := {
	"slots": [[JOY_BUTTON_A, "load"], [JOY_BUTTON_X, "delete"], [JOY_BUTTON_B, "back"]], # TR
	"codex": [[JOY_BUTTON_A, "select"], [JOY_BUTTON_B, "back"]], # TR
	"stats": [[JOY_BUTTON_B, "back"]], # TR
}


## The page's first focus once it has entered, unless a confirm opened meanwhile (it holds
## the focus: the page behind never takes it).
func _page_focus(p: Control, first: Control) -> void:
	if confirm_visible() or PageTransition.modal_open(self) or not is_instance_valid(p):
		return
	if first != null and is_instance_valid(first):
		first.grab_focus()
	else:
		UiFocus.focus_first(p)


## The control a page focuses first: BREACH (or the first live verb) on the main page, the
## pink LOAD on the slots page.
func _default_focus(p: Control) -> Control:
	if p != _panel:
		return null
	if panel_name == "new":
		return (p.find_child("CampaignPage", true, false) as CampaignPage).start
	if panel_name == "slots":
		# SLOTS-02: the page's one sticker verb (LOAD on the newest campaign) takes the focus.
		for c in p.find_children("Slot*", "CaseFileCard", true, false):
			if (c as CaseFileCard).primary:
				return (c as CaseFileCard).load_button
		return null
	if panel_name != "main":
		return null
	for v in verbs:
		if is_instance_valid(v) and not v.disabled:
			return v
	return null


func show_main() -> void:
	_page_for = ""
	if city != null and city.world.shown() != city.title and RunBridge.under_way() == null:
		CameraRun.start(self, city.to_title(), city.show_from)
	var page := Control.new()
	page.name = "MainPage"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := VBoxContainer.new()
	left.name = "LeftColumn"
	left.add_theme_constant_override("separation", GAP_SIGN)
	page.add_child(left)
	var sign := NeonSign.new()
	sign.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(sign)
	# The motto in grease pencil, written across the sign's lower right corner (round 33); it
	# takes no room of its own.
	var motto := PencilWords.new(tr("NEVER SLEEP"), MOTTO_TILT, true, PencilWords.MOTTO_ART)
	motto.name = "Motto"
	motto.position = PencilWords.motto_at()
	motto.size = motto.get_combined_minimum_size()
	page.add_child(motto)
	motto.visible = not big_text()  # big text: the chips take its room
	# The plan: three numbered verbs, each on its terminal chip.
	var plan := HBoxContainer.new()
	plan.name = "Plan"
	plan.add_theme_constant_override("separation", PLAN_SEPARATION)
	plan.custom_minimum_size.y = 0
	var rows := VBoxContainer.new()
	rows.name = "Verbs"
	rows.add_theme_constant_override("separation", 0)  # the concept's row pitch (PencilPlan.row_pitch)
	plan.add_child(PencilPlan.new(rows))
	plan.add_child(rows)
	left.add_child(plan)
	verbs.clear()
	var latest := continue_slot if continue_slot != "" else RunManager.latest_slot(true)
	var summary := RunManager.slot_summary(latest) if latest != "" else {}
	var cont_line := slot_text(latest, summary) if not summary.is_empty() else tr("no saved campaign yet") if RunManager.latest_slot() == "" else "no campaign is running"
	var breach := _verb(rows, "BREACH", VerbSticker.Fill.PINK, -1, "Continue", cont_line,
		(func() -> void: load_slot(latest)) if not summary.is_empty() else Callable(),
		"%s\n%s" % [tr("Pick up the campaign saved most recently."), slot_words(latest, summary)] if not summary.is_empty() else tr("No campaign is saved yet: OVERTHROW starts one.") if RunManager.latest_slot() == "" else "The last campaign is over: OVERTHROW starts another.")
	breach.name = "Breach"
	_verb(rows, "SIMULATE", VerbSticker.Fill.GLITCH, -1, "Tutorial", tr("a practice run in a simulated net"), start_tutorial,
		tr("A guided first fight in a simulated net.")).name = "Simulate"
	_verb(rows, "OVERTHROW", VerbSticker.Fill.BLUE, "OVERTHROW".length() - 2, "New campaign", tr("pick a corporation to bring down"), new_campaign,
		tr("Start a new campaign: pick the corporation to bring down.")).name = "Overthrow"
	_align_verbs(rows)
	# MORE: the rest of the menu, with key hints.
	var more := CrtWindow.new(tr("MORE"))
	more.name = "More"
	more.tag_label.text = "v%s" % ProjectSettings.get_setting("application/config/version", "dev")
	more.tag_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	more.custom_minimum_size.x = MORE_W * maxf(1.0, Settings.text_scale * 0.65)
	var box := more.body
	box.name = "MoreList"
	box.add_theme_constant_override("separation", MORE_ROW_SEP)  # TITLE-02: the concept's pitch
	_item(box, tr("Campaign slots"), show_slots, StatIcon.SLOTS, tr("The three campaign slots: start, load or delete."), "C")
	_item(box, tr("Codex"), show_codex, StatIcon.CODEX, tr("Everything the Cell knows: slices, cards, Firmware, Daemons, rules."), "X")
	# Big text: the line reads STATS (its page's title; the tooltip names the achievements) so
	# MORE fits beside the verbs at 2.0.
	_item(box, tr("Stats & achievements") if not big_text() else tr("STATS"), show_stats, StatIcon.STATS, tr("Your records, achievements and run history."), "S")
	_item(box, tr("Options"), show_options, StatIcon.SETTINGS, tr("Text size, sound, controls, subtitles."), "O")
	_item(box, tr("Quit"), confirm_quit, StatIcon.QUIT, tr("Leave REBEL_CELL (asks first)."), tr("ESC"))
	# ANIM-6: the highlight slides, the line types in, the caret blinks.
	MenuMotion.attach(box)
	var profile := _profile_panel()
	var foot := _foot()
	page.add_child(more)
	page.add_child(profile)
	# Big text: the right column is MORE; the profile is on the Stats page (it has the same tags).
	profile.visible = not big_text()
	page.add_child(foot)
	PressDip.attach(page)  # Plan 1 M10: a press on a menu line is acknowledged at once
	_place_bottom(profile, true)
	profile.offset_bottom = -foot.get_combined_minimum_size().y - FOOT_GAP  # above the pad prompts (round 33)
	_place_bottom(foot, false, true)
	if big_text():
		# Big text: the left column is full; MORE heads the right column.
		more.anchor_left = 1.0
		more.anchor_right = 1.0
		more.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		# Under the subtitles' band (H21 #11: no menu under it).
		more.offset_top = SubtitleStrip.top_below(PAGE_MARGIN.y)  # the main page starts at the top edge
	else:
		_place_bottom(more, false)
		more.offset_bottom = -foot.get_combined_minimum_size().y - FOOT_GAP
	_set_panel(page, "main")


## True at big text (MORE_RIGHT_FROM and up): MORE heads the right column, the chips drop
## their second line (it stays in the tooltip), the motto and the profile panel make room.
func big_text() -> bool:
	return Settings.text_scale >= MORE_RIGHT_FROM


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


## One numbered verb row: the sticker (it takes focus) and its terminal chip (the plain
## label and line; a click on it does the same). Returns the sticker.
func _verb(rows: Control, word: String, fill: int, fist: int, label: String, line: String, on_pressed: Callable, tip: String) -> VerbSticker:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP_CHIP)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	# The concept's own sticker art (round 33 title.py / menu33.py, baked): BREACH, SIMULATE, OVERTHROW.
	var s := VerbSticker.new(tr(word), fill, VERB_PX, VERB_TILTS[verbs.size()], word.to_lower())
	s.pre_translated = true
	s.fist_at = fist
	s.outlined = false  # designer, 2026-12-11: the corner peels, no outline
	s.tooltip_text = UiTip.fold(tip)
	# Big text (MORE_RIGHT_FROM): the chip keeps its label; its line moves into the tooltip.
	var chip := MenuChip.new(tr(label), line if not big_text() else "")
	chip.pre_translated = true
	chip.name = label.replace(" ", "")
	chip.focus_mode = Control.FOCUS_NONE
	chip.min_width = CHIP_MIN_W  # it grows with its label at big text
	if big_text():
		chip.label_step = UiTheme.BODY  # the right column is MORE: the chips stay narrower
		chip.min_width = 0.0  # as wide as its label: MORE needs the room
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.tooltip_text = s.tooltip_text
	if on_pressed.is_valid():
		s.pressed.connect(on_pressed)
		chip.pressed.connect(on_pressed)
	else:
		s.disabled = true
		chip.disabled = true
	# The chip lights with its sticker (one control for the pad: the sticker).
	s.focus_entered.connect(func() -> void: KitState.force(chip, KitState.HOVER))
	s.focus_exited.connect(func() -> void: KitState.clear_force(chip))
	s.mouse_entered.connect(func() -> void: KitState.force(chip, KitState.HOVER))
	s.mouse_exited.connect(func() -> void: if not s.has_focus(): KitState.clear_force(chip))
	var slot := Control.new()
	slot.name = "StickerSlot"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(s)
	row.add_child(slot)
	row.add_child(chip)
	rows.add_child(row)
	verbs.append(s)
	return s


## Gives every sticker slot the widest sticker's size, so the chips line up.
func _align_verbs(rows: Control) -> void:
	# The rows keep the concept's pitch (title.py: 112 px on the 1920 board) so the pencil's
	# numbers sit on them; a sticker (its focus halo, its shadow) may reach past its row.
	var w := 0.0
	var h := PencilPlan.row_pitch()
	for v in verbs:
		w = maxf(w, v.get_combined_minimum_size().x)
	for v in verbs:
		var slot := v.get_parent() as Control
		slot.custom_minimum_size = Vector2(w, h)
		v.position = Vector2(0, (h - v.size.y) * 0.5)
	rows = rows


## The profile at a glance (round 33 PROFILE // CELL-03): campaigns, won, best ICE, runs,
## raids held, badges; Stats has the rest. Live numbers in the terminal mono.
func _profile_panel() -> CrtWindow:
	var win := CrtWindow.new(tr("PROFILE // THE CELL"))
	win.name = "ProfileTags"
	win.custom_minimum_size.x = PROFILE_W * maxf(1.0, Settings.text_scale * 0.8)
	win.body.add_child(profile_grid(2))
	return win


## The profile's numbers as a grid of caption + value cells (`columns` wide): campaigns,
## won, best ICE, runs, raids held, badges.
static func profile_grid(columns: int) -> GridContainer:
	var p := RunManager.profile
	var grid := GridContainer.new()
	grid.name = "Tags"
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", PROFILE_H_GAP)
	grid.add_theme_constant_override("v_separation", PROFILE_V_GAP)
	var items := [[TranslationServer.translate("CAMPAIGNS"), str(p.campaigns_started), TranslationServer.translate("Campaigns started on this profile.")],
		[TranslationServer.translate("WON"), str(p.campaigns_won), TranslationServer.translate("Campaigns won.")],
		[TranslationServer.translate("BEST ICE"), HudStats.ice_value(p.best_ice), TranslationServer.translate("The highest ICE level cleared (— until you clear one). Each corporation keeps its own ladder.")],
		[TranslationServer.translate("RUNS"), str(p.runs_completed), TranslationServer.translate("Netruns completed.")],
		[TranslationServer.translate("RAIDS HELD"), str(p.raids_won), TranslationServer.translate("Clean defenses.")],
		[TranslationServer.translate("BADGES"), "%d/%d" % [p.achievements.size(), Achievements.DEFS.size()], TranslationServer.translate("Achievements earned (Stats & achievements lists them).")]]
	for it in items:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.tooltip_text = UiTip.fold(String(it[2]))
		var cap := Chrome.caps_label(String(it[0]), UiTheme.CAPTION, Palette.TEXT_MID)
		cap.name = "Caption"
		cell.add_child(cap)
		var value := Chrome.caps_label(String(it[1]), UiTheme.TITLE, Palette.TEXT_HI)
		value.name = "Value"
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		cell.add_child(value)
		grid.add_child(cell)
	return grid


## The page's foot: the build line (left) and the pad prompts (right).
func _foot() -> HBoxContainer:
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var build := Chrome.caps_label(tr("REBEL_CELL v%s // cell uplink") % ProjectSettings.get_setting("application/config/version", "dev"), UiTheme.CAPTION, Palette.TEXT_LO)
	build.name = "Build"
	Chrome.keyline(build)  # B5 (B1a b Q2): the foot line sits over the world: the ink keyline
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(build)
	var prompts := HBoxContainer.new()
	prompts.name = "Prompts"
	prompts.add_theme_constant_override("separation", FOOT_PROMPT_GAP)
	for p in [[JOY_BUTTON_A, tr("select")], [JOY_BUTTON_B, tr("back")], [JOY_BUTTON_Y, tr("codex")]]:
		prompts.add_child(PadPrompts.make_pair(int(p[0]), String(p[1])))
	foot.add_child(prompts)
	return foot


## A sub-page: its yellow title sticker over its terminal (round 33: screen titles are
## yellow stickers, §2.10).
func _page(title_word: String, content: Control, page_name: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = page_name
	box.add_theme_constant_override("separation", PAGE_BOX_GAP)
	var head := HBoxContainer.new()
	# B5c: the title sticker keeps the sticker safe margin from the screen's left edge (Fx.sticker_margin: past
	# the page's own margin at big text).
	var inset := Control.new()
	inset.name = "SafeInset"
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.custom_minimum_size.x = maxf(0.0, Fx.sticker_margin() - PAGE_MARGIN.x)
	inset.visible = inset.custom_minimum_size.x > 0.0
	head.add_child(inset)
	var sticker := VerbSticker.new(tr(title_word), VerbSticker.Fill.YELLOW, TITLE_STICKER_PX, TITLE_STICKER_TILT, VerbSticker.title_art(title_word))
	sticker.pre_translated = true
	sticker.name = "TitleSticker"
	sticker.focus_mode = Control.FOCUS_NONE
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sticker)
	box.add_child(head)
	box.add_child(content)
	# The page takes the room between the top and the ticker; its reference texts share it.
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return box


## Parity SLOTS-01..04 (designer 2026-10-05; ported from art-m13-final
## `scripts/ui/title_scene.gd` show_slots / slot_crew / slot_columns, reworked in v2): the
## CAMPAIGN SLOTS title sticker (SLOTS-03) over one terminal panel holding the three slots as
## case files in a row (CaseFileCard; fewer columns as the text grows), LOAD the page's one
## sticker verb on the newest campaign, DELETE a HARM terminal chip that asks first. The panel
## sizes to its cards up to the room above the Back line and the ticker, then scrolls inside
## (CrtWindow `max_body`: FitScroll + ScrollHint, SLOTS-04).
func show_slots() -> void:
	var latest := ""
	var best := -1.0
	for slot in SLOTS:
		var at := float(RunManager.slot_summary(slot).get("saved_at", -1.0))
		if at > best:
			best = at
			latest = slot
	var filed := 0
	for slot in SLOTS:
		filed += 0 if RunManager.slot_summary(slot).is_empty() else 1
	var win := CrtWindow.new(tr("Campaign slots  //  %d of %d filed") % [filed, SLOTS.size()])  # round 44's header
	win.name = "Slots"
	# SLOTS-04: the cards in a FitScroll (CrtWindow's `max_body`, set up here so the window
	# keeps its default, skinned Cell accent).
	var outer := win.body.get_parent()
	outer.remove_child(win.body)
	win.fit = FitScroll.new(win.body, page_room())
	outer.add_child(win.fit)
	# The view scrolls whole case files: no snap to the lines inside a card (it shrank the view
	# under a card's height at 1.6).
	win.fit.hint.snap_rows = false
	# M14 12Q-MENUS (QA matrix P2): scrolled to the last slot, the tag says the slots above it are there.
	win.fit.hint.show_above = true
	win.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = slot_columns()
	grid.add_theme_constant_override("h_separation", UiTheme.GUTTER)
	grid.add_theme_constant_override("v_separation", UiTheme.GUTTER)
	for slot in SLOTS:
		var summary := RunManager.slot_summary(slot)
		var card := CaseFileCard.new(slot, summary, slot_crew(slot) if not summary.is_empty() else [], slot == latest)
		card.load_pressed.connect(load_slot)
		card.delete_pressed.connect(confirm_delete)
		card.new_pressed.connect(choose_campaign)
		# M14 12Q-MENUS (QA matrix P2): an action taking the focus brings its whole case file into the view (its tab
		# and corporation, not only the action: walking up from slot 3 left slot 1's name above the view).
		for b in card.actions():
			b.focus_entered.connect(_show_card.bind(win, card, b), CONNECT_DEFERRED)
		# The slot in words on hover (a screen reader's line too).
		card.folder.tooltip_text = UiTip.fold("%s: %s" % [tr("SLOT %s") % slot, _describe(summary)])
		card.folder.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(card)
	win.body.add_child(grid)
	var box := VBoxContainer.new()
	box.name = "SlotsBox"
	box.add_theme_constant_override("separation", SLOT_ROW_GAP)  # room for the focus brackets over Back
	box.add_child(win)
	var back := _item(box, tr("Back"), show_main, StatIcon.BACK, tr("Back to the main menu."), "Esc", true)  # B5: a terminal line (round 44)
	back.name = "Back"
	var page := _page("CAMPAIGN SLOTS", box, "SlotsPage")
	# SLOTS-04: the panel wraps its cards (the city shows below), never the page's full height.
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	win.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# The cards' first cap: the page's room less the rows outside the scrolling view that are
	# known before layout (the sticker, Back, the panel's pads); _trim_slots then gives the
	# view exactly the room left once the page is laid out.
	var head := page.get_child(0) as Control
	win.fit.max_height = maxf(FitScroll.MIN_VIEW * Settings.text_scale, page_room() - head.get_combined_minimum_size().y
		- back.get_combined_minimum_size().y - SLOT_ROW_GAP - CrtWindow.PAD_TOP - CrtWindow.PAD_BOTTOM)
	_set_panel(page, "slots")
	_slots_trims = SLOTS_TRIM_PASSES
	if is_inside_tree() and not get_tree().process_frame.is_connected(_trim_slots):
		get_tree().process_frame.connect(_trim_slots, CONNECT_ONE_SHOT)


## M14 12Q-MENUS: brings `card` whole into the slots' view (when it fits), then its focused action `b`.
func _show_card(win: CrtWindow, card: CaseFileCard, b: Control) -> void:
	if not is_instance_valid(win) or not is_instance_valid(card) or win.fit == null or not b.has_focus():
		return
	win.fit.scroll.ensure_control_visible(card)
	win.fit.scroll.ensure_control_visible(b)


## The case file holding the focus on the slots page (null when none).
func focused_card() -> CaseFileCard:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	while f != null and not (f is CaseFileCard):
		f = f.get_parent() as Control
	return f as CaseFileCard


## The page's room under the subtitles' band and over the ticker (px).
func page_room() -> float:
	var foot := ticker.get_combined_minimum_size().y
	if sub_foot != null and sub_foot.visible:
		foot = maxf(foot, sub_foot.get_combined_minimum_size().y)  # M14 12Q-MENUS: a wrapped foot line's rows
	return get_viewport_rect().size.y - SubtitleStrip.top_below(PAGE_MARGIN.y) - PAGE_MARGIN.z - foot


## Frames the slots page still checks its fit (see _trim_slots).
var _slots_trims: int = 0


## SLOTS-04: once the slots page is laid out, the cards' view takes exactly the room left over
## the ticker: shorter when Back would run under the ticker, taller (up to its cards) when it
## scrolls with room to spare. Read from the page's own layout (its entrance may be moving it).
func _trim_slots() -> void:
	var page := _panel
	if panel_name != "slots" or page == null or not is_instance_valid(page) or not is_inside_tree():
		return
	var win := page.find_child("Slots", true, false) as CrtWindow
	var back := page.find_child("Back", true, false) as Control
	if win != null and win.fit != null and back != null:
		var bottom := _panel_host.global_position.y + (back.global_position.y - page.global_position.y) + back.size.y
		var spare := page_room() + SubtitleStrip.top_below(PAGE_MARGIN.y) - bottom
		if spare < -0.5 or (spare > 0.5 and win.fit.overflowing()):
			win.fit.max_height = maxf(FitScroll.MIN_VIEW * Settings.text_scale, win.fit.max_height + floorf(spare))
		# The focus may have landed while the view had no size yet: bring it into sight.
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and win.fit.scroll.is_ancestor_of(focused):
			# Its whole case file when it fits the view (tab to actions), then the action itself.
			var card := focused.get_parent()
			while card != null and not (card is CaseFileCard):
				card = card.get_parent()
			if card != null:
				win.fit.scroll.ensure_control_visible(card as Control)
			win.fit.scroll.ensure_control_visible(focused)
	_slots_trims -= 1
	if _slots_trims > 0 and not get_tree().process_frame.is_connected(_trim_slots):
		get_tree().process_frame.connect(_trim_slots, CONNECT_ONE_SHOT)


## Case files per row: 3 while three fit the screen, then 2, then 1 (ported from
## art-m13-final title_scene.gd slot_columns).
func slot_columns() -> int:
	var room := get_viewport_rect().size.x - PAGE_MARGIN.x * 2 - CrtWindow.PAD_H * 2
	var w := CaseFileCard.width() + UiTheme.GUTTER
	return clampi(int((room + UiTheme.GUTTER) / w), 1, SLOTS.size())


## The crew of the campaign in `slot` ([{id, name, class_id, alive}]; [] when unreadable).
## Read-only: the save file is read, never written (ported from art-m13-final).
static func slot_crew(slot: String) -> Array:
	var data := SaveService.load_dict(SaveService.campaign_path(slot))
	var out := []
	for od in (data.get("campaign", {}) as Dictionary).get("roster", []):
		if od is Dictionary:
			out.append({"id": String(od.get("id", "")), "name": String(od.get("name", "")), "class_id": String(od.get("class_id", "")),
				"alive": bool(od.get("alive", true))})
	return out


## The slots page's focus (the cards sit in a grid UiFocus cannot read): left / right walk
## the actions of a row of cards, up / down go to the card above / below (the same place in
## its actions, clamped), the last row down to Back and Back up to the last row.
func _link_slots(page: Control) -> void:
	var grid := page.find_child("Cards", true, false) as GridContainer
	var back := page.find_child("Back", true, false) as Control
	if grid == null:
		return
	var cards: Array[CaseFileCard] = []
	for c in grid.get_children():
		if c is CaseFileCard:
			cards.append(c)
	var cols := maxi(1, grid.columns)
	var rows := ceili(float(cards.size()) / cols)
	for k in cards.size():
		var r := k / cols
		var line: Array[Control] = []
		for j in range(r * cols, mini((r + 1) * cols, cards.size())):
			line.append_array(cards[j].actions())
		var own := cards[k].actions()
		for i in own.size():
			var c := own[i]
			var at := line.find(c)
			c.focus_neighbor_left = c.get_path_to(line[at - 1]) if at > 0 else NodePath()
			c.focus_neighbor_right = c.get_path_to(line[at + 1]) if at + 1 < line.size() else NodePath()
			c.focus_neighbor_top = NodePath()
			if r > 0:
				var up := cards[k - cols].actions()
				c.focus_neighbor_top = c.get_path_to(up[mini(i, up.size() - 1)])
			var below := k + cols
			if below >= cards.size() and r + 1 < rows:
				below = cards.size() - 1  # the last row is short: its last card
			if below < cards.size():
				var down := cards[below].actions()
				c.focus_neighbor_bottom = c.get_path_to(down[mini(i, down.size() - 1)])
			elif back != null:
				c.focus_neighbor_bottom = c.get_path_to(back)
	if back != null and not cards.is_empty():
		var last := cards[(rows - 1) * cols].actions()
		back.focus_neighbor_top = back.get_path_to(last[0])
		back.focus_neighbor_bottom = NodePath()
		back.focus_neighbor_left = NodePath()
		back.focus_neighbor_right = NodePath()


## Parity CODEX-01 (designer group ruling 2026-10-05; ported from art-m13-final
## `scripts/ui/title_scene.gd` show_codex, reworked in v2): the CODEX title sticker over the
## Codex as a book (CodexBook): the sections' tabs in rows, one paper page with glyphs, the
## page scrolling in the room left above Back and the ticker.
func show_codex() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SLOT_ROW_GAP)  # room for the focus brackets over Back
	var width := get_viewport_rect().size.x - PAGE_MARGIN.x * 2
	var book := CodexBook.new(Codex.entries(RunManager.lookup(), RunManager.profile), 0.0, width)
	book.name = "Codex"
	box.add_child(book)
	var back := _item(box, tr("Back"), show_main, StatIcon.BACK, tr("Back to the main menu."), "Esc", true)  # B5: a terminal line (round 44)
	back.name = "Back"
	var page := _page("CODEX", box, "CodexPage")
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# The book's room: the page's less the sticker and Back (the page scrolls inside it), taken
	# again once the sticker has its size in the tree (its art sizes it there).
	var head := page.get_child(0) as Control
	_codex_room(book, head, back, page)
	head.minimum_size_changed.connect(_codex_room.bind(book, head, back, page))
	book.section_shown.connect(func(_n: String) -> void: if _panel == page: UiFocus.link_layout(page))
	_set_panel(page, "codex")
	head.call_deferred(&"emit_signal", &"minimum_size_changed")  # asked of the sticker: when the page is gone by then, nothing is


## The codex book's height: the page's room less its title sticker, Back and their gaps.
func _codex_room(book: CodexBook, head: Control, back: Control, page: VBoxContainer) -> void:
	if not is_instance_valid(book) or not is_instance_valid(head) or not is_instance_valid(back):
		return
	var gaps := float(page.get_theme_constant(&"separation")) + float((book.get_parent() as VBoxContainer).get_theme_constant(&"separation"))
	book.max_height = page_room() - head.get_combined_minimum_size().y - back.get_combined_minimum_size().y - gaps


## Parity STATS-01 (designer group ruling 2026-10-05; ported from art-m13-final
## `scripts/ui/title_scene.gd` show_stats / stat_cells, reworked in v2): the STATS title sticker
## over one sheet that scrolls in the page's room: STATS // RECORDS as terminal tiles (StatTile:
## icon, number, name), the best ICE per corporation under them, ACHIEVEMENTS as round badges
## (earned pink, the rest locked) with the count on the window's tag, RUN HISTORY as paper run
## cards (RunReceipt). The tiles, badges and cards are focus stops in grids (the pad walks them;
## the sheet follows).
## B5 (review section c / f, round 44 `stats.png`): one terminal; the badges on a white liner strip (LinerPanel; earned
## = the die-cut sticker, unearned = its empty kiss-cut), the run history as terminal log rows (RunLogRow: an Anton
## sticker only for COMPLETED and FLATLINED), never paper.
func show_stats() -> void:
	var p := RunManager.profile
	var room_w := get_viewport_rect().size.x - PAGE_MARGIN.x * 2 - CrtWindow.PAD_H * 2
	var sheet := VBoxContainer.new()
	sheet.name = "Sheet"
	sheet.add_theme_constant_override("separation", UiTheme.GUTTER)
	var stats := CrtWindow.new(tr("STATS // RECORDS"))
	stats.name = "Stats"
	var tiles := _grid("StatGrid", StatTile.WIDTH * Settings.text_scale, room_w)
	for cell in stat_cells(p):
		tiles.add_child(StatTile.new(cell[0], String(cell[1]), tr(String(cell[2])), String(cell[3]) if cell.size() > 3 else ""))
	stats.body.add_child(tiles)
	var per_corp := Chrome.body_label(tr("Best ICE by corporation: %s.") % ", ".join(best_ice_by_corp(p)), UiTheme.BODY, Palette.TEXT_MID)
	per_corp.name = "BestIceByCorp"
	stats.body.add_child(per_corp)
	sheet.add_child(stats)
	# B5 (round 44 B_menus `stats.png`): one terminal; the achievements are die-cut stickers on a white liner strip
	# (the earned ones glossy, the rest an empty kiss-cut), the run history the Cell's terminal log rows.
	var got := 0
	for d in Achievements.DEFS:
		got += 1 if p.achievements.has(d["id"]) else 0
	var ach_head := Chrome.caps_label(tr("ACHIEVEMENTS  %d / %d  //  stickers you keep") % [got, Achievements.DEFS.size()], UiTheme.CAPTION, PaletteSkins.chrome(Palette.NET_CYAN))
	ach_head.name = "AchievementsHead"
	stats.body.add_child(ach_head)
	var liner := LinerPanel.new("", tr("REBEL_CELL // MERIT SHEET"))
	liner.name = "Achievements"
	var badges := _grid("Badges", AchievementBadge.side() * AchievementBadge.WIDTH_SHARE, room_w - LinerPanel.PAD.x * 2.0 * Settings.text_scale)
	for d in Achievements.DEFS:
		var b := AchievementBadge.new(StringName(String(d["id"])), tr(String(d["title"])), tr(String(d["text"])), p.achievements.has(d["id"]))
		b.on_liner = true
		badges.add_child(b)
	liner.body.add_child(badges)
	stats.body.add_child(liner)
	var hist_head := Chrome.caps_label(tr("RUN HISTORY  //  last %d") % p.run_history.size(), UiTheme.CAPTION, PaletteSkins.chrome(Palette.NET_CYAN))
	hist_head.name = "HistoryHead"
	stats.body.add_child(hist_head)
	var log_head := RunLogRow.header()
	log_head.custom_minimum_size.x = room_w
	stats.body.add_child(log_head)
	var cards := GridContainer.new()
	cards.name = "RunLog"
	cards.columns = 1
	cards.add_theme_constant_override("v_separation", 0)
	if p.run_history.is_empty():
		cards.add_child(RunLogRow.empty())
	var i := 0
	for r in p.run_history:
		var corp := RunManager.lookup().get_content(StringName(String(r.get("corporation", "")))) as CorporationData
		cards.add_child(RunLogRow.of_run(r, TextDb.t(corp, "display_name") if corp != null else String(r.get("corporation", "?")), i))
		i += 1
	for row in cards.get_children():
		(row as Control).custom_minimum_size.x = room_w  # a log line across the terminal
	stats.body.add_child(cards)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SLOT_ROW_GAP)  # room for the focus brackets over Back
	var fit := FitScroll.new(sheet)
	fit.name = "StatsScroll"
	box.add_child(fit)
	var back := _item(box, tr("Back"), show_main, StatIcon.BACK, tr("Back to the main menu."), "Esc", true)  # B5: a terminal line (round 44)
	back.name = "Back"
	var page := _page("STATS", box, "StatsPage")
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var head := page.get_child(0) as Control
	fit.max_height = maxf(FitScroll.MIN_VIEW * Settings.text_scale, page_room() - head.get_combined_minimum_size().y - back.get_combined_minimum_size().y - SLOT_ROW_GAP * 2)
	_set_panel(page, "stats")
	for g in [tiles, badges, cards]:
		link_grid(g as GridContainer, back)
	_start_fit_trims()


## Frames the codex / stats page still checks its fit (see _trim_fit): the book refits its own
## page over its frames too, so it gets a few more than the slots page.
const FIT_TRIM_PASSES := 6
var _fit_trims: int = 0


func _start_fit_trims() -> void:
	_fit_trims = FIT_TRIM_PASSES
	if is_inside_tree() and not get_tree().process_frame.is_connected(_trim_fit):
		get_tree().process_frame.connect(_trim_fit, CONNECT_ONE_SHOT)


## CODEX-01 / STATS-01: once the page is laid out, its scrolling view takes exactly the room
## left over the ticker with Back under it (the view's MORE BELOW room, the tabs' rows and the
## page's gaps are only known then), as the slots page does (SLOTS-04).
func _trim_fit() -> void:
	var page := _panel
	if not (panel_name in ["codex", "stats"]) or page == null or not is_instance_valid(page) or not is_inside_tree():
		return
	var back := page.find_child("Back", true, false) as Control
	var book := page.find_child("Codex", true, false) as CodexBook
	var fit := page.find_child("StatsScroll", true, false) as FitScroll
	if book != null:
		fit = book.fit
	if back != null and fit != null:
		var bottom := _panel_host.global_position.y + (back.global_position.y - page.global_position.y) + back.size.y
		var spare := page_room() + SubtitleStrip.top_below(PAGE_MARGIN.y) - bottom
		if spare < -0.5 or (spare > 0.5 and fit.overflowing()):
			if book != null:
				book.max_height = maxf(FitScroll.MIN_VIEW * Settings.text_scale, book.max_height + floorf(spare))
			else:
				fit.max_height = maxf(FitScroll.MIN_VIEW * Settings.text_scale, fit.max_height + floorf(spare))
	_fit_trims -= 1
	if _fit_trims > 0 and not get_tree().process_frame.is_connected(_trim_fit):
		get_tree().process_frame.connect(_trim_fit, CONNECT_ONE_SHOT)


## The profile's numbers as [StatIcon kind, value, name key, tooltip?] for the stats tiles (a
## number or "—", never "none"; ported from art-m13-final title_scene.gd stat_cells).
static func stat_cells(p: ProfileState) -> Array:
	var raids := "%d/%d" % [p.raids_won, p.raids_lost]
	var badges := "%d/%d" % [p.achievements.size(), Achievements.DEFS.size()]
	var per_corp := ", ".join(best_ice_by_corp(p))
	var perfects := str(int(p.stats.get(STAT_PERFECTS, 0)))
	var racks := str(int(p.stats.get(STAT_RACKS, 0)))
	var cycles := str(int(p.stats.get(STAT_CYCLES, 0)))
	var assisted := str(int(p.stats.get(STAT_ASSISTED, 0)))
	return [[StatIcon.CAMPAIGNS, str(p.campaigns_started), "Campaigns started"], [StatIcon.WON, str(p.campaigns_won), "Campaigns won"], # TR
		[StatIcon.CLOSE, str(p.campaigns_lost), "Campaigns lost"], [StatIcon.RUNS, str(p.runs_completed), "Runs completed"], # TR
		[StatIcon.CREW, str(p.operatives_lost), "Operatives lost"], [StatIcon.RAIDS, raids, "Raids won / lost"], # TR
		[StatIcon.ICE, HudStats.ice_value(p.best_ice), "Best ICE", per_corp], [StatIcon.CHECK, perfects, "Perfects"], # TR
		[StatIcon.RACK, racks, "Racks captured"], [StatIcon.CYCLES, cycles, "Cycles earned"], # TR
		[StatIcon.PLUS, assisted, "Assisted wins"], [StatIcon.BADGES, badges, "Achievements"]] # TR


## The profile stats' keys the tiles read.
const STAT_PERFECTS := "perfects"
const STAT_RACKS := "racks"
const STAT_CYCLES := "cycles"
const STAT_ASSISTED := "assisted_wins"


## "Corporation ICE" for every corporation the profile can see (REBEL_CELL once unlocked).
static func best_ice_by_corp(p: ProfileState) -> PackedStringArray:
	var out := PackedStringArray()
	for cid in RunManager.lookup().ids_of_class(&"CorporationData"):
		var corp := RunManager.lookup().get_content(cid) as CorporationData
		if corp != null and (not corp.generated_from_profile or CampaignRules.corporation_available(p, RunManager.lookup(), corp)):
			out.append("%s %s" % [TextDb.t(corp, "display_name"), HudStats.ice_value(p.best_ice_for(corp.id))])
	return out


## A grid of `cell_w` px cells, as many columns as fit `room` px.
static func _grid(p_name: String, cell_w: float, room: float) -> GridContainer:
	var g := GridContainer.new()
	g.name = p_name
	g.columns = maxi(1, int((room + UiTheme.GUTTER) / (cell_w + UiTheme.GUTTER)))
	g.add_theme_constant_override("h_separation", UiTheme.GUTTER)
	g.add_theme_constant_override("v_separation", UiTheme.GUTTER)
	return g


## The stats page's grids (UiFocus reads a GridContainer as a stack): left / right walk a row,
## up / down the cell above / below (clamped to the last row's last cell); the first row up and
## the last row down keep the page's links out of the grid (the block above, the block below or
## `fallback`).
static func link_grid(grid: GridContainer, fallback: Control) -> void:
	if grid == null or not grid.is_inside_tree():
		return
	var cells: Array[Control] = []
	for c in grid.get_children():
		if c is Control and (c as Control).focus_mode != Control.FOCUS_NONE:
			cells.append(c)
	if cells.is_empty():
		return
	var cols := maxi(1, grid.columns)
	var above := cells[0].focus_neighbor_top
	var above_node: Control = null
	if not above.is_empty():
		above_node = cells[0].get_node_or_null(above) as Control
	var below_node := cells[cells.size() - 1].get_node_or_null(cells[cells.size() - 1].focus_neighbor_bottom) as Control
	if below_node == null or grid.is_ancestor_of(below_node):
		below_node = fallback
	for k in cells.size():
		var c := cells[k]
		var r := k / cols
		var col := k % cols
		c.focus_neighbor_left = c.get_path_to(cells[k - 1]) if col > 0 else NodePath()
		c.focus_neighbor_right = c.get_path_to(cells[k + 1]) if col + 1 < cols and k + 1 < cells.size() else NodePath()
		if r > 0:
			c.focus_neighbor_top = c.get_path_to(cells[k - cols])
		elif above_node != null and not grid.is_ancestor_of(above_node):
			c.focus_neighbor_top = c.get_path_to(above_node)
		var down := k + cols
		if down >= cells.size() and r + 1 < ceili(float(cells.size()) / cols):
			down = cells.size() - 1
		if down < cells.size():
			c.focus_neighbor_bottom = c.get_path_to(cells[down])
		elif below_node != null:
			c.focus_neighbor_bottom = c.get_path_to(below_node)


## Parity OPT-01 (designer group ruling 2026-10-05: round 31's concept): the Options terminal
## centred in the page's room over the blurred, dimmed city, as wide as its columns (not the
## page), its OPTIONS sticker on its corner; past the room its section scrolls.
func show_options() -> void:
	var box := MarginContainer.new()
	box.name = "OptionsPage"
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(centre)
	var panel := SettingsPanel.new()
	panel.context = tr("TITLE")
	# The page's room (under the subtitles' band, over the ticker) less the sticker's rise
	# over the panel's top edge.
	box.add_theme_constant_override("margin_top", ceili(panel.sticker_rise()))
	panel.max_height = page_room() - panel.sticker_rise()
	panel.max_width = get_viewport_rect().size.x - PAGE_MARGIN.x * 2
	panel.show_section(panel.section)  # sized to that room
	panel.closed.connect(show_main)
	centre.add_child(panel)
	_set_panel(box, "options")


# --- Actions ---------------------------------------------------------------------------------

func new_in_slot(slot: String) -> void:
	if PageTransition.modal_open(self):
		PageTransition.after_modals(self, new_in_slot.bind(slot))
		return
	RunManager.save_slot = slot
	RunManager.reset()
	_to_hq(null)


## A campaign that is over: the page goes, the scene changes where the camera stands, and the file takes the camera on (`CampaignEndView`).
func _to_file() -> void:
	panel_name = "flight"
	ticker.visible = false
	sub_foot.visible = false
	if _leave(_panel).motion_running():
		await _panel.hidden
	if not RunBridge.across(self, RunManager.HQ_SCENE):
		RunManager.change_scene(RunManager.HQ_SCENE)
		return
	var bridge := RunBridge.under_way()
	if bridge != null:
		bridge.ending = city.ending
		bridge.last_light = city.home_light


## The HQ scene, without a word of loading: the page goes, `verb` (null: none) is used up, and what is left stands still until the HQ has drawn itself.
func _to_hq(verb: VerbSticker) -> void:
	var over_city := city != null and CityCampaignMap.is_on()
	if over_city and RunManager.campaign.is_over():
		_to_file()
		return
	if over_city:
		city.begins = true
	if over_city and RunBridge.to_city(self, city, CityCampaignMap.now().model):
		panel_name = "flight"
		if verb != null:
			StickerUsed.play(self, verb)
		ticker.visible = false
		sub_foot.visible = false
		_leave(_panel)
		return
	panel_name = "flight"
	var used := StickerUsed.play(self, verb) if verb != null else null
	ticker.visible = false
	sub_foot.visible = false
	var left := _leave(_panel)
	if used != null:
		await used.tree_exited
	elif left.motion_running():
		await _panel.hidden
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if HeldPicture.hold(self) == null:
		Fx.hold_saved(false)
	RunManager.change_scene(RunManager.HQ_SCENE)


## OVERTHROW: a new campaign in the first empty slot (the slots page when all three hold one).
func new_campaign() -> void:
	for slot in SLOTS:
		if RunManager.slot_summary(slot).is_empty():
			choose_campaign(slot)
			return
	show_slots()


## The game ends (Fx.lights_out): over the city it is the city that goes dark. False: no city here, the night closes as elsewhere.
func put_out(done: Callable) -> bool:
	if city == null:
		return false
	ticker.visible = false
	sub_foot.visible = false
	_leave(_panel)
	LightsOut.start(self, city.look.quit_seconds, city.go_dark, done)
	return true


## A new campaign in `slot`: the menu goes, the camera flies to the one it is about, and the page of choices opens before it has landed.
func choose_campaign(slot: String) -> void:
	if PageTransition.modal_open(self):
		PageTransition.after_modals(self, choose_campaign.bind(slot))
		return
	RunManager.save_slot = slot
	RunManager.reset()
	if panel_name == "main" and is_instance_valid(verbs[2]) and verbs[2].is_visible_in_tree():
		StickerUsed.play(self, verbs[2])
	if city == null:
		_page_for = slot
		_open_choices()
		return
	_page_for = slot
	panel_name = "flight"
	ticker.visible = false
	sub_foot.visible = false
	_leave(_panel)
	var path := city.to_core()
	var run := CameraRun.start(self, path, city.show_from)
	run.ended.connect(func(_skipped: bool) -> void: _open_choices())
	get_tree().create_timer(maxf(0.0, path.seconds() - city.look.page_before)).timeout.connect(_open_choices)


## The page that is left: out of the way at once, nothing on it can be pressed any more.
func _leave(p: Control) -> LeavingPage:
	scrim.hide()  # its shadows go with it
	var held := get_viewport().gui_get_focus_owner()
	if held != null:
		held.release_focus()
	return LeavingPage.start(p, LEAVE_SECONDS)


func _open_choices() -> void:
	if _page_for == "":
		return
	var slot := _page_for
	_page_for = ""
	var choices := CampaignPage.new()
	choices.start_pressed.connect(start_campaign)
	choices.all_pressed.connect(new_in_slot.bind(slot))
	choices.back_pressed.connect(show_main)
	var page := _page("NEW CAMPAIGN", choices, "NewPage")
	choices.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_set_panel(page, "new")
	RunManager.warm(RunManager.HQ_SCENE)


func _exit_tree() -> void:
	if city != null and RunBridge.under_way() == null and is_instance_valid(city.world):
		city.world.glow_front(true)  # a flight does it when it has landed


## The campaign of `plan` (CampaignPage.plan) begins, in the slot that was chosen.
func start_campaign(plan: Dictionary) -> void:
	if panel_name != "new":
		return
	FirstNight.expect(RunManager.profile.campaigns_started == 0)
	Fx.hold_saved(true)  # not into the picture that is held
	if city != null and city.ending == TitleCity.Ending.NONE:  # otherwise it goes with the camera
		city.world.drop_fronts(HqFacts.everywhere())  # the last light that ran through the city was the ended campaign's
	RunManager.new_campaign(plan["seed"], plan["corporation"], plan["ice"], plan["home"], plan["runner"])
	_to_hq((_panel.find_child("CampaignPage", true, false) as CampaignPage).start)


func load_slot(slot: String) -> void:
	if PageTransition.modal_open(self):
		PageTransition.after_modals(self, load_slot.bind(slot))
		return
	RunManager.save_slot = slot
	RunManager.reset()
	if RunManager.resume():
		if RunManager.has_active_run():
			if not _down_to_run():
				RunManager.go_to_netrun()
		else:
			_to_hq(verbs[0] if panel_name == "main" else null)
	else:
		show_slots()


## BREACH with a run open: one flight from here down into its street (`RunBridge`). False: this run is resumed the old way.
func _down_to_run() -> bool:
	if city == null:
		return false
	var verb: VerbSticker = verbs[0] if panel_name == "main" else null
	var from := verb.get_global_rect().get_center() if verb != null else size * 0.5
	city.begins = true
	if not RunBridge.down(self, city, from):
		return false
	panel_name = "flight"
	if verb != null:
		StickerUsed.play(self, verb)
	ticker.visible = false
	sub_foot.visible = false
	_leave(_panel)
	return true


## The delete-slot confirm: the round 33 abandon dialog (AbandonDialog) with the slot's costs.
func confirm_delete(slot: String) -> void:
	var summary := RunManager.slot_summary(slot)
	var costs: Array = []
	if not summary.is_empty():
		costs = [[TextDb.mark("Target"), corporation_name(String(summary.get("corporation", "")))], [TextDb.mark("Runs"), int(summary.get("runs", 0))],
			[TextDb.mark("Heat"), int(summary.get("heat", 0))], [TextDb.mark("ICE"), int(summary.get("ice", 0))]]
	var d := AbandonDialog.new(tr("Delete the campaign in slot %s?") % slot, TextDb.mark("DELETE"), TextDb.mark("DELETE SLOT"),
		tr("The campaign in slot %s is lost for good, with everything in it:") % slot, costs, "",
		tr("Your stats and achievements stay."), tr("erase slot %s [A]") % slot, TextDb.mark("keep going [B]"))
	_open_confirm(d, func() -> void:
		RunManager.delete_slot(slot)
		show_slots())


func confirm_quit() -> void:
	# B5 (review section c): the yellow KEEP GOING sticker and a cyan terminal QUIT (never two stickers).
	var d := ConfirmDialog.new(tr("Quit REBEL_CELL?"), "QUIT", "KEEP GOING", "QUIT", tr("Your campaign is autosaved."), false, "", "") # TR
	d.use_terminal_yes("QUIT", "[A]")
	_open_confirm(d, func() -> void:
		if not RunManager.quit_game():
			_open_confirm(ExitDialogs.not_saved(), RunManager.quit_game.bind(true)))


func start_tutorial() -> void:
	if PageTransition.modal_open(self):
		PageTransition.after_modals(self, start_tutorial)
		return
	if city != null and PracticeFlight.is_on():
		if panel_name == "main":
			_fly_to_practice()
		return
	RunManager.pending_tutorial = true
	RunManager.change_scene(RunManager.COMBAT_SCENE)


## SIMULATE over the city: the menu goes, its sticker comes along, and the practice fight begins when the camera stands before our ring.
func _fly_to_practice() -> void:
	panel_name = "flight"
	ticker.visible = false
	sub_foot.visible = false
	var flight := PracticeFlight.new()
	add_child(flight)
	verbs[1].reparent(flight)
	verbs[1].set_mouse_filter(Control.MOUSE_FILTER_IGNORE)
	_leave(_panel)
	flight.arrived.connect(func(_skipped: bool) -> void:
		PracticeFlight.away = true
		RunManager.pending_tutorial = true
		RunManager.change_scene(RunManager.COMBAT_SCENE))
	flight.go_in(city.world, city.title, verbs[1])


## Practice was left: the title begins before our ring and flies home; its menu waits for that.
func come_from_practice() -> void:
	var was := PracticeFlight.away
	PracticeFlight.away = false
	if not was or not PracticeFlight.is_on():
		return
	_flight = PracticeFlight.new()
	add_child(_flight)
	_flight.home.connect(func(_skipped: bool) -> void: _flight.queue_free())
	_flight.come_home(city.world, city.title)


## Opens the confirm: `verb` and `what` are keys (the dialog translates them), `question` and
## `detail` come translated.
func _ask(question: String, on_yes: Callable, verb: String = "Yes", detail: String = "", what: String = "", destructive: bool = false) -> void:
	# 2D's ConfirmDialog (the round 33 abandon dialog): `what` is its title, `detail` its body.
	_open_confirm(ConfirmDialog.new(question, verb, "CANCEL", what if what != "" else "ARE YOU SURE?", detail, destructive, "", "keep going [B]"), on_yes)


## Shows `d` centred on the page (it re-centres as its panel takes its size) with `on_yes` on
## its confirm.
func _open_confirm(d: ConfirmDialog, on_yes: Callable) -> void:
	if _confirm != null and is_instance_valid(_confirm):
		_confirm.queue_free()
	_confirm = d
	d.resized.connect(func() -> void: d.position = ((size - d.size) * 0.5).floor())
	d.position = ((size - d.custom_minimum_size) * 0.5).floor()
	d.confirmed.connect(on_yes)
	add_child(d)


func confirm_visible() -> bool:
	return _confirm != null and is_instance_valid(_confirm) and _confirm.is_inside_tree()


## Keys and pad shortcuts on the main page (round 33 MORE hints: C slots, X codex, S stats,
## O options, Esc quit; pad Y codex); B / Esc on a sub-page goes back.
func _unhandled_input(event: InputEvent) -> void:
	if PageTransition.modal_open(self) or confirm_visible():
		return
	if panel_name in ["slots", "codex", "stats", "new"] and event.is_action_pressed("ui_cancel"):
		show_main()
		get_viewport().set_input_as_handled()
		return
	if panel_name == "slots" and event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X:
		# B5 (round 44 slots: X delete): the focused case file's DELETE (it asks first).
		var card := focused_card()
		if card != null and card.delete_button != null:
			confirm_delete(card.slot)
			get_viewport().set_input_as_handled()
		return
	if panel_name != "main":
		return
	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		show_codex()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or (event as InputEventKey).echo:
		return
	match (event as InputEventKey).keycode:
		KEY_C:
			show_slots()
		KEY_X:
			show_codex()
		KEY_S:
			show_stats()
		KEY_O:
			show_options()
		KEY_ESCAPE:
			confirm_quit()
		_:
			return
	get_viewport().set_input_as_handled()


# --- Helpers ----------------------------------------------------------------------------------

func _describe(summary: Dictionary) -> String:
	if summary.is_empty():
		return tr("empty")
	return tr("%s, Heat %d, ICE %d, %d runs, %s%s") % [corporation_name(String(summary.get("corporation", ""))), int(summary.get("heat", 0)), int(summary.get("ice", 0)),
		int(summary.get("runs", 0)), tr(String(summary.get("state", "active"))), (tr(" (run in progress)") if summary.get("in_run", false) else "")]


## Campaign states as a slot summary words them (keys).
const STATE_WORDS := ["active", "won", "lost", "abandoned"] # TR


## The Continue chip's line (round 33: "slot 1 // Halcyon Civic // run 9 // Heat 58"): the
## slot, the corporation, the runs and the Heat, and "in a run" while a run is in progress.
func slot_text(slot: String, summary: Dictionary) -> String:
	var parts := PackedStringArray()
	if slot in SLOTS:
		parts.append(tr("slot %s") % slot)
	parts.append(corporation_name(String(summary.get("corporation", ""))))
	parts.append(tr("run %d") % (int(summary.get("runs", 0)) + 1))
	parts.append(tr("Heat %d") % int(summary.get("heat", 0)))
	if bool(summary.get("in_run", false)):
		parts.append(tr("in a run"))
	elif String(summary.get("state", "active")) != "active":
		parts.append(tr(String(summary.get("state", "active"))))
	return " // ".join(parts)


## The saved campaign in words (the Continue tooltip).
func slot_words(slot: String, summary: Dictionary) -> String:
	return tr("Slot %s: %s. Heat %d, ICE %d, %d runs completed. Campaign %s%s.") % [slot, corporation_name(String(summary.get("corporation", ""))),
		int(summary.get("heat", 0)), int(summary.get("ice", 0)), int(summary.get("runs", 0)), tr(String(summary.get("state", "active"))),
		tr(", a run in progress") if summary.get("in_run", false) else ""]


## A corporation's display name from its id (H21 #21: the Continue line showed "solace").
static func corporation_name(corporation_id: String) -> String:
	var corp := RunManager.lookup().get_content(StringName(corporation_id)) as CorporationData if corporation_id != "" else null
	return TextDb.t(corp, "display_name") if corp != null else (corporation_id if corporation_id != "" else "?")


## A terminal menu line (`> ITEM`, CAPS) with a tooltip and an optional key hint at its
## right, added to `box`. The v2 MORE list shows the words and the key hint only (round
## 33); the other pages' buttons keep their icon.
func _item(box: Control, text: String, on_pressed: Callable, kind: StringName, tip: String, hint: String = "", as_line: bool = false) -> Button:
	var b := _button(text, on_pressed)
	b.tooltip_text = UiTip.fold(tip)
	box.add_child(b)
	if box.name == "MoreList" or as_line:
		b.text = text.to_upper()
		b.theme_type_variation = &"MenuItem"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override(&"font", Chrome.caps_font(MORE_STEP))
		b.add_theme_font_size_override(&"font_size", Chrome.px(MORE_STEP))
		b.add_theme_color_override(&"font_color", Palette.TEXT_HI)
		b.add_theme_color_override(&"font_hover_color", Palette.TEXT_HI)
		b.add_theme_color_override(&"font_focus_color", Palette.TEXT_HI)
		b.add_theme_icon_override(&"icon", ImageTexture.new())
		b.set_meta(UiFocus.META_NO_SCALE, true)
		if hint != "":
			var h := Chrome.caps_label("[%s]" % hint, UiTheme.CAPTION, Palette.TEXT_LO)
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
		if as_line:
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # a line of its own, not the page's width
	else:
		IconMark.attach(b, kind)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # a terminal chip, not a full-width bar
	return b


func _button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(BUTTON_MIN_W, 0)
	b.pressed.connect(on_pressed)
	return b
