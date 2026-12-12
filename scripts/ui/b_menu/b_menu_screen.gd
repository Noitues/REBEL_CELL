class_name BMenuScreen
extends Control
## Campaign B menu (slice S8b): a new campaign with its seed shown (and a seeded restart of the campaign), the seeded
## restart of the current fight or raid, save / load through BCampaignSave (a refused save says why in words), resume
## and quit. It never changes a session: a new or loaded session is handed up (`loaded`), the flow mounts it.
## Contract: docs/handoff/STATE_screens_s8b.md.

## Start a new campaign from this seed.
signal new_campaign(seed: int)
## A session to continue with: a loaded save, or the current fight / raid restarted from its first move.
signal loaded(session: BCampaignSession)
## Back to the game (resume).
signal closed()
## The player quits the game.
signal quit_requested()
## Unused here (the menu has no campaign move); kept so every S8b screen has the same signal contract.
@warning_ignore("unused_signal")
signal intent(move: String)

const SEED_MAX := 999999999
const DEFAULT_SAVE := "user://campaign_b.save"
const PANEL_W := 420.0
## The title MORE list's row spacing, and the RESUME sticker's lettering (px at 1280 x 720).
const MORE_ROW_SEP := 4
const RESUME_PX := 36.0

var gs: BCampaignSession = null
## Where save / load write and read (one slot; tests point it elsewhere).
var save_path: String = DEFAULT_SAVE
var note: String = ""
var note_refused: bool = false
var seed_box: SpinBox = null
var buttons: Dictionary = {}
var _options: Control = null


## Call Down: the running campaign, or null at the title (no resume, no save, no restart).
func setup(session: BCampaignSession) -> void:
	gs = session
	refresh()


func _ready() -> void:
	theme = UiTheme.build(1.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	refresh()


## Writes the save of the running campaign; false (with the reason in `note`) when there is none or the file fails.
func save_game() -> bool:
	if gs == null:
		return _say(tr("No campaign is running: nothing to save."), true)
	if not BSaveFile.write_atomic(save_path, BCampaignSave.to_text(BCampaignSave.save(gs))):
		return _say(BHqWhy.tr_fmt(TextDb.mark("The save could not be written (%s)."), [error_string(FileAccess.get_open_error())]), true)
	return not _say(BHqWhy.tr_fmt(TextDb.mark("Saved: seed %d, move %d."), [gs.c.seed, gs.c.moves]), false)


## Reads the save; a session it holds is handed up (`loaded`), a refused one leaves its reason in `note`.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return _say(tr("No save found."), true)
	var d: Variant = BCampaignSave.from_text(FileAccess.get_file_as_string(save_path))
	var r: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker())
	if r is BCampaignSession:
		_say(tr("Save loaded."), false)
		loaded.emit(r)
		return true
	return _say(BHqWhy.text(r as Dictionary) if r is Dictionary else tr("The save could not be read."), true)


## The current fight or raid from its first move (BCampaignSession.restart), handed up; else the reason in `note`.
## SAVE2: shows the session log folder in the OS file browser (the logs a tester sends). The folder's OS path.
func open_log_folder() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BSessionLog.DIR))
	var p: String = ProjectSettings.globalize_path(BSessionLog.DIR)
	if DisplayServer.get_name() != "headless":
		OS.shell_open(p)
	return p


## The current fight or raid from its first move (BCampaignSession.restart), handed up; else the reason in `note`.
func restart_fight() -> bool:
	if gs == null:
		return _say(tr("No campaign is running."), true)
	var r: Variant = gs.restart()
	if r is BCampaignSession:
		loaded.emit(r)
		return true
	return _say(BHqWhy.text(r as Dictionary), true)


func _say(text: String, refused: bool) -> bool:
	note = text
	note_refused = refused
	refresh()
	return false


## Rebuilds the menu (CO2-b5: on the title's kit, as its MORE panel: a CRT window of MenuItem rows and a RESUME verb sticker).
func refresh() -> void:
	BView.clear(self)
	buttons.clear()
	# CO2-b7 (A-221): the menu sits over the dimmed, blurred screen it was opened from (the workshop pages' glass scrim),
	# not a black void; a second 3D city for the title's backdrop would overrun the shader instance buffer beside the
	# map's own, so the screen under it is the picture
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BHqLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := CrtWindow.new(tr("MENU"))
	panel.name = "MenuWindow"
	if gs != null:
		panel.tag_label.text = BHqWhy.tr_fmt(TextDb.mark("SEED %d"), [gs.c.seed])
		panel.tag_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	panel.custom_minimum_size.x = PANEL_W
	center.add_child(panel)
	var v := panel.body
	v.name = "MenuList"
	v.add_theme_constant_override("separation", MORE_ROW_SEP)
	if gs != null:
		var res := BVerb.sticker(tr("RESUME"), VerbSticker.Fill.PINK, RESUME_PX)
		res.name = "Resume"
		res.pressed.connect(func() -> void: closed.emit())
		buttons["resume"] = res
		var slot := CenterContainer.new()
		slot.add_child(res)
		slot.custom_minimum_size = res.size + Vector2(0, UiTheme.SP_S)
		v.add_child(slot)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	v.add_child(h)
	var sl := Chrome.caps_label(tr("SEED"), UiTheme.BODY, Palette.TEXT_MID)  # PTFIX1 B5: one seed, the campaign's (the header chip and this field read the same number)
	h.add_child(sl)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = SEED_MAX
	seed_box.value = gs.c.seed if gs != null else 1
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(seed_box)
	_row(v, "new", tr("NEW CAMPAIGN"), func() -> void: new_campaign.emit(int(seed_box.value)))
	if gs != null:
		_row(v, "replay", tr("RESTART THE CAMPAIGN (SAME SEED)"), func() -> void: new_campaign.emit(gs.c.seed))
		if gs.restart_at >= 0:
			_row(v, "restart", tr("RESTART THIS FIGHT / RAID"), func() -> void: restart_fight())
		_row(v, "save", tr("SAVE"), func() -> void: save_game())
	_row(v, "load", tr("LOAD"), func() -> void: load_game())
	_row(v, "logs", tr("OPEN LOG FOLDER"), open_log_folder)
	_row(v, "options", tr("OPTIONS"), show_options)
	_row(v, "quit", tr("QUIT"), func() -> void: quit_requested.emit())
	if note != "":
		var nl := Chrome.caps_label(note, UiTheme.CAPTION, Palette.TEXT_MID if note_refused else Palette.GAIN)
		nl.name = "Note"
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD
		nl.custom_minimum_size.x = PANEL_W - UiTheme.SP_XL
		v.add_child(nl)


## CO2-b6: one kit row, a MenuChip (the terminal button: navy glass, the `>` caret on hover, the peel focus of the kit),
## full width; a chevron text list before.
func _row(parent: Control, id: String, text: String, f: Callable) -> void:
	var b := MenuChip.new(text)
	b.pre_translated = true
	b.name = id.capitalize()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.refit()
	b.pressed.connect(f)
	buttons[id] = b
	parent.add_child(b)


## Options over the menu (the kit's settings panel, as the title's); closing it brings the menu back.
func show_options() -> void:
	if _options != null:
		return
	var box := MarginContainer.new()
	box.name = "OptionsPage"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(centre)
	var sp := SettingsPanel.new(true)
	sp.context = tr("MENU")
	box.add_theme_constant_override("margin_top", ceili(sp.sticker_rise()))
	sp.max_height = size.y - sp.sticker_rise() - UiTheme.SP_XL * 2.0
	sp.max_width = size.x - UiTheme.SP_XL * 2.0
	sp.show_section(sp.section)
	sp.closed.connect(close_options)
	centre.add_child(sp)
	_options = box
	add_child(box)


func close_options() -> void:
	if _options == null:
		return
	_options.queue_free()
	_options = null
