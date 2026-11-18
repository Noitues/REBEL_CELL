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
const PANEL_W := 520.0

var gs: BCampaignSession = null
## Where save / load write and read (one slot; tests point it elsewhere).
var save_path: String = DEFAULT_SAVE
var note: String = ""
var note_refused: bool = false
var seed_box: SpinBox = null
var buttons: Dictionary = {}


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


## Rebuilds the menu.
func refresh() -> void:
	BView.clear(self)
	buttons.clear()
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = PANEL_W
	panel.add_theme_stylebox_override("panel", GlassPanel.make(Palette.CLEAR, GlassPanel.FILL, UiTheme.SP_M))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_S)
	panel.add_child(v)
	var title := Label.new()
	title.text = tr("REBEL_CELL")
	title.add_theme_font_size_override("font_size", UiTheme.DISPLAY)
	title.add_theme_color_override("font_color", Palette.CELL_PINK)
	v.add_child(title)
	if gs != null:
		var cur := Label.new()
		cur.text = BHqWhy.tr_fmt(TextDb.mark("Campaign seed %d, move %d"), [gs.c.seed, gs.c.moves])
		v.add_child(cur)
		_button(v, "resume", tr("RESUME"), func() -> void: closed.emit())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	v.add_child(h)
	var sl := Label.new()
	sl.text = tr("Seed")
	h.add_child(sl)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = SEED_MAX
	seed_box.value = gs.c.seed + 1 if gs != null else 1
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(seed_box)
	_button(v, "new", tr("NEW CAMPAIGN"), func() -> void: new_campaign.emit(int(seed_box.value)))
	if gs != null:
		_button(v, "replay", tr("RESTART THE CAMPAIGN (SAME SEED)"), func() -> void: new_campaign.emit(gs.c.seed))
		if gs.restart_at >= 0:
			_button(v, "restart", tr("RESTART THIS FIGHT / RAID"), func() -> void: restart_fight())
		_button(v, "save", tr("SAVE"), func() -> void: save_game())
	_button(v, "load", tr("LOAD"), func() -> void: load_game())
	_button(v, "quit", tr("QUIT"), func() -> void: quit_requested.emit())
	var nl := Label.new()
	nl.text = note
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD
	nl.custom_minimum_size.x = PANEL_W - UiTheme.SP_XL
	nl.add_theme_color_override("font_color", Palette.CORP_REBEL_CELL if note_refused else Palette.CELL_ACID)
	v.add_child(nl)


func _button(parent: Control, id: String, text: String, f: Callable) -> void:
	var b := Button.new()
	b.text = text
	GlassPanel.style_chip(b)  # CO1: the one secondary button
	b.pressed.connect(f)
	buttons[id] = b
	parent.add_child(b)
