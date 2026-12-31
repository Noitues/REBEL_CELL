class_name BTitleView
extends Control
## The title (round 33, option A) in our own city: the neon sign with its NEVER SLEEP tag, BREACH (go on with the campaign saved last) and OVERTHROW (a new
## one), the MORE list, the PROFILE of that campaign, the ON AIR ticker, over the World under the Core (`TitleCity`). It leaves by a flight only: to the
## city view, down into the street of the run that is open, over to the Core for a new campaign. It touches no session itself; `BGame` does.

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
const FOOT_GAP := 6.0
const PROFILE_H_GAP := 14
const MORE_LIES := 4411
const PROFILE_LIES := 4417
## What each sticker does, in plain words.
const SAYS := {&"breach": "CONTINUE", &"overthrow": "NEW CAMPAIGN"}
const SAYS_PX := 24
const SAYS_GAP := -4
const PLAN_SEPARATION := 8
const PAGE_BOX_GAP := 6
const VERB_PX := 36.0
const VERB_TILTS: Array[float] = [-2.0, -1.0]
const TITLE_STICKER_PX := 30.0
const TITLE_STICKER_TILT := -3.0
const MOTTO_TILT := 3.0
## From the concept's place for the motto: under the sign, clear of what the first sticker says.
const MOTTO_BY := Vector2(70, 4)
## The menu goes so fast (seconds) when the camera leaves the title.
const LEAVE_SECONDS := 0.15
## A city that has been on the page for so long is built in advance.
const SEED_RESTS := 0.6

## The campaigns that could not be taken up, slot -> why: their paper says it.
var refused: Dictionary[int, String] = {}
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
## The page of choices is still to open: it does once, though both its time and the end of the flight ask for it.
var _choices_due := false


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
		game.loader.made.connect(_ready_street)
		_ready_street(game.loader.ask_saved(_path(slot)))  # BREACH does not wait for it
	if city != null and (Motion.animating() or _bridge != null and _bridge.again >= 0):
		_after_city()


## The street of the run that BREACH goes down into is built while the player looks at the title: otherwise the camera has to wait over the roofs for it.
func _ready_street(key: String) -> void:
	var bridge := RunBridge.under_way()
	if bridge != null and bridge.is_inside_tree() and page_name != FLIGHT:  # the street it comes from goes first
		bridge.tree_exited.connect(_ready_street.bind(key), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var gs := game.loader.look_at(key)
	if city == null or gs == null or page_name == FLIGHT or not gs.c.screen in BCampaignSession.STREET_SCREENS or not is_inside_tree():
		return
	var run := RunOnStreet.of(gs)
	if RunBridge.takes(run):
		RunWorld.route(run, get_viewport_rect().size)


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
	if not _busy():
		_open_slots()


func _open_slots() -> void:
	var old := game.slots.take_over()
	var all := SlotsPage.new(game.slots, old == BSaveSlots.Old.WAITS, refused)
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
	box.add_child(_title_sticker(word))
	box.add_child(content)
	return box


func _title_sticker(word: String) -> VerbSticker:
	var s := VerbSticker.new(word, VerbSticker.Fill.YELLOW, TITLE_STICKER_PX, TITLE_STICKER_TILT, VerbSticker.title_art(word))
	s.pre_translated = true
	s.name = "TitleSticker"
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return s


## Asks, then the campaign in `which` is gone for good.
func confirm_delete(which: int) -> void:
	if _busy():
		return
	var d := NoteConfirm.new("Delete the campaign in slot %d?" % which, "DELETE", "KEEP IT", "It cannot be brought back.", true)
	_ask(d, func() -> void:
		game.slots.delete(which)
		refused.erase(which)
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


# --- Practice ------------------------------------------------------------------------------------

## Home into our own room for one fight that counts for nothing (`BPracticePage`), and back to the menu.
func press_practice() -> void:
	if _busy() or city == null:
		return
	var from := (more_rows[&"practice"] as Control).get_global_rect().get_center()
	_leave()
	var practice := BPracticePage.new()
	add_child(practice)
	practice.over.connect(func() -> void:
		practice.queue_free()
		show_main()
		SlappedOn.play([verbs[VERB_BREACH], verbs[VERB_OVERTHROW]] as Array[VerbSticker]))
	practice.start(city, from)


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
	_choices_due = true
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
	if _for < 0 or not _choices_due:
		return
	_choices_due = false
	choices = CampaignPage.new(game.fresh_seed(), _first_ever())
	choices.start_pressed.connect(func(plan: Dictionary) -> void: start_campaign(int(plan["seed"])))
	choices.back_pressed.connect(show_main)
	var rests := Timer.new()  # a city that is only leafed past is not built
	rests.one_shot = true
	rests.wait_time = SEED_RESTS
	rests.timeout.connect(_ask_chosen)
	choices.add_child(rests)
	choices.city_seed.changed.connect(func(_i: int) -> void: rests.start())
	choices.add_child(_title_sticker("NEW CAMPAIGN"))
	_set_page(choices, NEW)
	choices.enter()
	_ask_chosen()


func _ask_chosen() -> void:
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
	if why != "" and which > 0:
		refused[which] = why
		_open_slots()
		return
	if why != "":
		show_main()
		game.show_refusal(why)
		return
	_set_off(from, fresh)


## Whoever plays here has no other campaign than the one that begins.
func _first_ever() -> bool:
	return range(1, BSaveSlots.COUNT + 1).all(func(i: int) -> bool: return i == _for or game.slots.is_free(i))


func _set_off(from: Vector2, fresh: bool) -> void:
	FirstNight.forget()
	if city == null:
		game.refresh()
		return
	if fresh and FirstNight.is_on():
		FirstNight.expect(_first_ever())
		if city.ending == TitleCity.Ending.NONE and RunBridge.first_night(self, city, BCityPage.facts_of(game.gs).model, _first_ever(), game.refresh):
			return
	city.begins = true
	BCityPage.remember(game.gs)
	var run := RunOnStreet.of(game.gs) if game.gs.c.screen in BCampaignSession.STREET_SCREENS else null
	if run != null and RunBridge.down(self, city, from, run, game.refresh, game.stage.is_ready):
		return
	city.world.drop_street()  # one that was made ready for another campaign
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
	var starts := page_name == NEW and page == choices
	_scrim.hide()  # its shadows go with it
	page_name = FLIGHT
	ticker.visible = false
	if starts:
		choices.leave()
	else:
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
	motto.position = PencilWords.motto_at() + MOTTO_BY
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
		var says := slot.get_node("Says") as Control  # beside it: the rows keep the plate's pitch, so words under it would lie on the next sticker
		says.position = Vector2(w + UiTheme.SP_M, (h - says.get_combined_minimum_size().y) * 0.5)


## Where the campaign lies that BREACH goes on with; THE CELL says the rest of it.
func _continue_line() -> String:
	return "slot %d" % slot if slot > 0 else ""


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
	slot.add_child(_says(id, line, live))
	row.add_child(slot)
	rows.add_child(row)
	verbs[id] = s
	return s


## What the sticker does, in marker beside it, and `line` small under it ("": nothing).
func _says(id: StringName, line: String, live: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "Says"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", SAYS_GAP)
	var ink := Palette.PAPER if live else Palette.TEXT_LO
	for it: Array in [[SAYS[id], SAYS_PX, "Word"], [line, TitlePaper.SMALL_PX, "SaveLine"]]:
		if it[0] == "":
			continue
		var l := NotebookPieces.pen(it[0], it[1], 0.0, ink)
		l.name = it[2]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		Chrome.keyline(l)
		box.add_child(l)
	return box


## MORE: the rest of the menu on a page of the notebook, each line with its key.
func _more_window() -> TitlePaper:
	var more := TitlePaper.new("MORE", MORE_W, MORE_LIES)
	more.name = "More"
	more.body.name = "MoreList"
	if not game.own_file():
		_row(more.body, &"slots", "Campaign slots", show_slots, "C", "The three campaigns: start, load or delete.")
	if city != null and PracticeFlight.is_on():
		_row(more.body, &"practice", "Practice", press_practice, "P", "One guided fight at home. Nothing is saved, earned or lost.")
	_row(more.body, &"logs", "Open log folder", open_logs, "L", "The session logs, one file for each campaign.")
	_row(more.body, &"options", "Options", show_options, "O", "Video, sound, keys, effects.")
	_row(more.body, &"quit", "Quit", confirm_quit, "ESC", "Leave REBEL_CELL (asks first).")
	return more


func _row(box: Control, id: StringName, text: String, on_pressed: Callable, key: String, tip: String) -> void:
	var b := TitlePaper.line(text, key)
	b.name = String(id).capitalize()
	b.pressed.connect(on_pressed)
	UiTip.note(b, UiTip.fold(tip))
	box.add_child(b)
	more_rows[id] = b


## The saved campaign at a glance, out of the save's own digest. Only with a save.
func _profile_window() -> TitlePaper:
	var win := TitlePaper.new("THE CELL", PROFILE_W, PROFILE_LIES)
	win.name = "ProfileTags"
	var grid := GridContainer.new()
	grid.name = "Tags"
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", PROFILE_H_GAP)
	grid.add_theme_constant_override("v_separation", 0)
	for it: Array in [["Seed", summary["seed"]], ["Sites", summary["claimed"]], ["Fights", summary["fights"]], ["Raids", summary["raids"]],
			["Crew", summary["crew"]], ["HQ", "%d / %d" % [int(summary["hq"]), int(summary["hq_max"])]]]:
		grid.add_child(TitlePaper.pen(it[0], TitlePaper.SMALL_PX, true))
		grid.add_child(TitlePaper.pen(it[1] if it[1] is String else str(int(it[1])), TitlePaper.WORD_PX))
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

## Options over the title: the same spread of the notebook that PAUSE opens. Closing it brings the title back.
func show_options() -> void:
	if _busy():
		return
	var box := CenterContainer.new()
	box.name = "OptionsPage"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spread := OptionsSpread.new()
	spread.closed.connect(close_options)
	box.add_child(spread)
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
		_ask(NoteConfirm.new("Quit REBEL_CELL?", "QUIT", "KEEP GOING", "", false), game.leave_program)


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
		KEY_P:
			if not more_rows.has(&"practice"):
				return
			press_practice()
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
