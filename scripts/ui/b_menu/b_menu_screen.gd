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
const MORE_ROW_SEP := -4
const RESUME_PX := 28.0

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
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return _say(BHqWhy.tr_fmt(TextDb.mark("The save could not be written (%s)."), [error_string(FileAccess.get_open_error())]), true)
	f.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
	f.close()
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
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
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
	var sl := Chrome.caps_label(tr("SEED"), UiTheme.BODY, Palette.TEXT_MID)
	h.add_child(sl)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = SEED_MAX
	seed_box.value = gs.c.seed + 1 if gs != null else 1
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(seed_box)
	_row(v, "new", tr("NEW CAMPAIGN"), func() -> void: new_campaign.emit(int(seed_box.value)))
	if gs != null:
		_row(v, "replay", tr("RESTART THE CAMPAIGN (SAME SEED)"), func() -> void: new_campaign.emit(gs.c.seed))
		if gs.restart_at >= 0:
			_row(v, "restart", tr("RESTART THIS FIGHT / RAID"), func() -> void: restart_fight())
		_row(v, "save", tr("SAVE"), func() -> void: save_game())
	_row(v, "load", tr("LOAD"), func() -> void: load_game())
	_row(v, "options", tr("OPTIONS"), show_options)
	_row(v, "quit", tr("QUIT"), func() -> void: quit_requested.emit())
	if note != "":
		var nl := Chrome.caps_label(note, UiTheme.CAPTION, Palette.TEXT_MID if note_refused else Palette.GAIN)
		nl.name = "Note"
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD
		nl.custom_minimum_size.x = PANEL_W - UiTheme.SP_XL
		v.add_child(nl)


## One MenuItem row (the title's MORE look): CAPS words, left aligned; the focus is the peel curl only (A-217).
func _row(parent: Control, id: String, text: String, f: Callable) -> void:
	var b := Button.new()
	b.name = id.capitalize()
	b.text = text
	b.theme_type_variation = &"MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	b.add_theme_font_override(&"font", Chrome.caps_font(UiTheme.BODY))
	b.add_theme_font_size_override(&"font_size", Chrome.px(UiTheme.BODY))
	b.add_theme_color_override(&"font_color", Palette.TEXT_HI)
	b.add_theme_color_override(&"font_hover_color", Palette.TEXT_HI)
	b.add_theme_color_override(&"font_focus_color", Palette.TEXT_HI)
	b.set_meta(UiFocus.META_NO_SCALE, true)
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
	var sp := SettingsPanel.new()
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
