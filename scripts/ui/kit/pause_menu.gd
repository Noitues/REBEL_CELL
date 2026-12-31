class_name PauseMenu
extends Control
## PAUSE: a spread of the cell's notebook, the same book as CREW and HQ (designer 31 Dec 2026; docs/storyboards/PORT_PANELS.md). Left page: RESUME,
## OPTIONS, CODEX. Right page: RESTART THE CAMPAIGN where there is one, QUIT TO MAIN MENU, QUIT TO DESKTOP. Every sticker has its key in marker
## beside it. It never changes the game itself: it asks the campaign to be saved, and sends signals. Look: PauseLook.

signal resumed
signal quit_to_title
## The second press on RESTART THE CAMPAIGN (`offer_restart`).
signal restart_campaign_pressed

## `func() -> bool`: saves the campaign before the player leaves for the title or the desktop (PanelPlace.save).
var save_first := Callable()
var look: PauseLook = load(PauseLook.PATH)

## OPTIONS open from the menu, or null.
var settings_panel: OptionsSpread = null
## The Codex open from the menu, or null.
var codex_note: CodexSpread = null
var exit_dialog: ConfirmDialog = null
var resume_button: VerbSticker
## The key beside RESUME.
var resume_hint: Label
## The book, and every sticker in it.
var _panel: NotebookBook
var _stickers: Array[VerbSticker] = []
## Full-screen, click-eating backdrop behind the menu: no click reaches the game (H17).
var _backdrop: GlassScrim

## Round a sticker (px): its corner peels over the edge.
const PEEL_ROOM := 5.0


## The spread is as large as CREW's.
static func book_size() -> Vector2:
	return NotebookLook.shared().book_rect.size

## The two ways out, under START AGAIN when there is that.
var _leave: Control


func _init() -> void:
	custom_minimum_size = book_size()
	size = custom_minimum_size
	# ANIM-R3 A2: motion helpers leave presses to an open pause menu (MotionSkip.pause_open).
	add_to_group(MotionSkip.PAUSE_GROUP)
	_backdrop = GlassScrim.new()  # PAUSE-01: the page behind blurred and dimmed (SCRIM)
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.focus_mode = Control.FOCUS_NONE
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)
	item_rect_changed.connect(_cover_screen)
	_panel = NotebookPieces.book(Vector2.ZERO, book_size().y, true)
	add_child(_panel)
	var left := _panel.left_page
	var right := _panel.right_page
	PauseSpread.head(left, "PAUSED", BRosterBook.PAGE_PAD, look.head_px)
	resume_button = _row(left, "Resume", "RESUME", VerbSticker.Fill.YELLOW, look.resume_px, look.resume_at, KEY_NONE, resumed.emit)
	resume_button.tilt = look.resume_tilt
	resume_button.sweep_primary = true
	resume_hint = resume_button.get_node(KeyBind.HINT_NAME) as Label
	_relabel()
	Settings.hints_changed.connect(_relabel)
	PauseSpread.pen(left, "Down with the Oligarchy!", look.motto_at, look.pen_px)
	_row(left, "Options", "OPTIONS", VerbSticker.Fill.WHITE, look.place_px, look.options_at, KEY_O, show_options)
	_row(left, "Codex", "CODEX", VerbSticker.Fill.WHITE, look.place_px, look.codex_at, KEY_X, show_codex)
	_leave = Control.new()
	_leave.name = "Leave"
	_leave.size = right.size
	_leave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leave.position = look.again_at - look.leave_at  # on top of the page until something can be started again
	right.add_child(_leave)
	PauseSpread.pen(_leave, "LEAVE", look.leave_at, look.head_px)  # one marker a spread, on PAUSED
	_row(_leave, "QuitMain", "QUIT TO MAIN MENU", VerbSticker.Fill.WHITE, look.row_px, look.leave_rows, KEY_M, quit_to_main)
	var quit := _row(_leave, "Quit", "QUIT TO DESKTOP", VerbSticker.Fill.WHITE, look.row_px, look.leave_rows + Vector2(0, look.row_step), KEY_Q, confirm_quit)
	_aside(quit, "Come back soon")


func _notification(what: int) -> void:
	# No entrance (docs/storyboards/transitions/P1_pause.md): the menu stands and works from its first frame.
	if (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_READY) and is_visible_in_tree():
		_cover_screen.call_deferred()


## The menu lies on the layer of the panels, which keeps the picture behind dark: its own backdrop only stops the clicks.
func lies_on_panels() -> void:
	_backdrop.self_modulate.a = 0.0


## Stretches the backdrop over the whole viewport, wherever the menu sits.
func _cover_screen() -> void:
	if _backdrop == null or not is_inside_tree():
		return
	_backdrop.size = get_viewport_rect().size
	_backdrop.global_position = Vector2.ZERO


# --- the page ----------------------------------------------------------------------------------

## A sticker with its key in marker beside it. The keys rest while a question or a page of the menu is open.
func _row(page: Control, p_name: String, word: String, fill: VerbSticker.Fill, px: float, at: Vector2, key: Key, on_press: Callable) -> VerbSticker:
	var b := PauseSpread.put_sticker(page, p_name, word, px, at, fill, look.row_tilt)
	if key != KEY_NONE:
		KeyBind.attach(self, b, key).active = _idle
	b.pressed.connect(on_press)
	_stickers.append(b)
	return b


## A few words in pen to the right of a sticker's key.
func _aside(b: VerbSticker, words: String, ink: Color = Palette.NO_TINT) -> void:
	var key := b.get_node(KeyBind.HINT_NAME) as Label
	var room := key.get_combined_minimum_size()
	var l := NotebookPieces.pen(words, look.aside_px, 0.0, ink)
	key.add_child(l)
	l.position = Vector2(room.x + look.aside_gap, (room.y - l.size.y) * 0.5)


func _idle() -> bool:
	return (exit_dialog == null or not is_instance_valid(exit_dialog)) and settings_panel == null and codex_note == null


## The key of RESUME follows the binds (H20).
func _relabel() -> void:
	resume_hint.text = "[%s]" % InputPrompt.chip_text(&"open_settings").trim_prefix("[").trim_suffix("]")


# --- starting again ----------------------------------------------------------------------------

## The red warning under the row; it shows after the first press.
var _restart_note: Label
## What the row does and what it costs, until then.
var _restart_says: Label


## Puts RESTART THE CAMPAIGN on top of the right page. It wants two presses: the first shows its red note.
func offer_restart() -> void:
	_leave.position = Vector2.ZERO
	PauseSpread.pen(_panel.right_page, "START AGAIN", look.again_at, look.head_px)
	var b := _row(_panel.right_page, "RestartCampaign", "RESTART THE CAMPAIGN", VerbSticker.Fill.WHITE, look.row_px, look.again_rows, KEY_S, _press_restart)
	var under := Control.new()  # the one sticker here that cannot be taken back
	under.name = "RedStroke"
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.position = b.position + Vector2(-look.stroke_out, b.size.y + look.stroke_down)
	under.draw.connect(func() -> void:
		var wide := b.size.x + look.stroke_out * 2.0
		var line := PackedVector2Array()
		for i in 13:
			line.append(Vector2(wide * i / 12.0, sin(i * 0.55) * look.stroke_bend - look.stroke_bend * i / 12.0))
		under.draw_polyline(line, NotebookLook.shared().red_pen, look.stroke_px, true))
	_panel.right_page.add_child(under)
	_restart_note = NotebookPieces.pen("Press again: this campaign is lost.", look.warn_px, 0.0, NotebookLook.shared().red_pen)
	_restart_note.name = "RestartCampaignNote"
	_restart_note.position = b.position + look.warn_at
	_restart_note.visible = false
	_panel.right_page.add_child(_restart_note)
	_restart_says = PauseSpread.pen(_panel.right_page, "Same seed, from the start. This campaign is lost.", _restart_note.position + Vector2(0, look.stroke_down), look.aside_px)
	_restart_says.name = "RestartCampaignSays"


## Tapes the photos of `crew` ([{"cls", "cs"}]) along the foot of the right page.
func put_crew(crew: Array[Dictionary]) -> void:
	if crew.is_empty():
		return
	var page := _panel.right_page
	PauseSpread.pen(page, "OUR CELL", look.crew_at, look.head_px)
	var wide := minf(look.crew_photo, (page.size.x - look.crew_photos.x * 2.0 + look.crew_gap) / crew.size() - look.crew_gap)
	for i in crew.size():
		var cs := String(crew[i]["cs"])
		var ph := NotebookPieces.photo(String(crew[i]["cls"]), cs, cs.to_upper(), wide, i, look.crew_tilts[i % look.crew_tilts.size()])
		ph.name = "Crew%d" % i
		ph.position = look.crew_photos + Vector2(i * (wide + look.crew_gap), 0)
		page.add_child(ph)


## Call Down: the last places the cell took (TakenTicket.taken), along the foot of the left page, across from our people.
func put_taken(taken: Array[Dictionary]) -> void:
	PauseSpread.pen(_panel.left_page, "TAKEN SO FAR", look.taken_at, look.head_px)
	TakenTicket.lay(_panel.left_page, taken, look.taken, look.taken_places)


func _press_restart() -> void:
	if _restart_note.visible:
		restart_campaign_pressed.emit()
	_restart_note.visible = true
	_restart_says.visible = false


# --- leaving -----------------------------------------------------------------------------------

## Quit to Main Menu: saves the campaign, then asks the screen for the title (its sticker's press, and GA1's `act`).
func quit_to_main() -> void:
	if _saved():
		quit_to_title.emit()
	else:
		_open_exit(ExitDialogs.not_saved(), quit_to_title.emit)


## The campaign of the place that opened the menu is safe, or there is none.
func _saved() -> bool:
	return not save_first.is_valid() or bool(save_first.call())


## Quit to desktop: the quit confirm (not destructive); QUIT saves and quits.
func confirm_quit() -> void:
	_open_exit(ExitDialogs.quit(false), func() -> void:
		if not _saved() or not RunManager.quit_game():  # not saved: it says so and asks again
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


# --- OPTIONS and CODEX -------------------------------------------------------------------------

func show_options() -> void:
	_drop_sub()
	settings_panel = OptionsSpread.new()
	_turn_to(settings_panel)


func show_codex() -> void:
	_drop_sub()
	codex_note = CodexSpread.new()
	_turn_to(codex_note)


## The book turns to `page`; PAUSE waits under it.
func _turn_to(page: PauseSpread) -> void:
	page.closed.connect(_close_sub)
	_turned(&"page_turn", -1, func() -> void:
		_panel.visible = false
		add_child(page))


## Back to PAUSE.
func _close_sub() -> void:
	_turned(&"sheet_back", 1, func() -> void:
		_drop_sub()
		_panel.visible = true)


func _drop_sub() -> void:
	var page: PauseSpread = settings_panel if settings_panel != null else codex_note
	settings_panel = null
	codex_note = null
	if page != null:
		remove_child(page)
		page.queue_free()


## Runs `change` under the turn of a page, as in CREW's book.
func _turned(ev: StringName, dir: int, change: Callable) -> void:
	var old := FxESeams.still(self)
	change.call()
	if old != null:
		var pages := FxESeams.page_rects(self, _panel)
		FxESeams.turn(self, ev, dir, old, pages[0], pages[1])


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (codex_note != null or settings_panel != null) and event.is_action_pressed("ui_cancel"):
		_close_sub()
		get_viewport().set_input_as_handled()
		return
	if settings_panel == null and codex_note == null and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_settings")):
		get_viewport().set_input_as_handled()  # first: who hears it may take the menu out of the tree
		resumed.emit()
		return
	# While the menu is open no hotkey reaches the game behind it (Space ending a turn,
	# 1-9 entering a map node): it is the last child, so it sees unhandled input first.
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
