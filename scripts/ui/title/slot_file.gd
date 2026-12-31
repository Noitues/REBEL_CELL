class_name SlotFile
extends VBoxContainer
## One of the three campaigns as the cell's own case file (round 44 `campaign_slots.png`): a manila folder with what the save says of itself, the cell's
## stamp, and the stickers LOAD and DELETE under it. A free slot is a dashed outline. It only shows and asks.

signal load_pressed(slot: int)
signal delete_pressed(slot: int)
signal new_pressed(slot: int)

const WIDE := 300.0
const TAB := Vector2(174.0, 24.0)
const TAB_CUT := 12.0
const INNER := 12
const HIGH := 236.0
const COLUMN := 82.0
const DASH := 8.0
const LOAD_PX := 30.0
const DELETE_PX := 21.0
const TILT := 2.0
const EDGE := Color(Palette.END_MANILA_EDGE, 0.6)
const STAMPS := "res://assets/ui/menus/stamps/cell_stamp_%s.png"
const STAMP_WIDE := 104.0
const STAMP_AT := Vector2(188.0, 150.0)
const STAMP_TILT := -6.0
const TILT_SEED := 4400

var slot := 0
var summary: Dictionary
## LOAD and DELETE, or NEW CAMPAIGN: the ones there are.
var load_button: VerbSticker
var delete_button: VerbSticker
var new_button: Button
var _folder := MarginContainer.new()
var _rows := VBoxContainer.new()
var _stamp: Texture2D


## `p_summary`: `BSaveSlots.summary`.
func _init(p_slot: int, p_summary: Dictionary) -> void:
	slot = p_slot
	summary = p_summary
	name = "Slot%d" % slot
	add_theme_constant_override(&"separation", UiTheme.SP_S)
	_folder.name = "Folder"
	_folder.custom_minimum_size = Vector2(WIDE, HIGH)
	_folder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right", &"margin_bottom"]:
		_folder.add_theme_constant_override(side, INNER)
	_folder.add_theme_constant_override(&"margin_top", int(TAB.y) + INNER)
	_folder.draw.connect(_draw_folder)
	add_child(_folder)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override(&"separation", UiTheme.SP_XS)
	_folder.add_child(_rows)
	var foot := HBoxContainer.new()
	foot.name = "Actions"
	foot.add_theme_constant_override(&"separation", UiTheme.SP_M)
	add_child(foot)
	if summary.is_empty():
		_say("NO CAMPAIGN FILED HERE YET.", Palette.TEXT_MID)
		new_button = Button.new()
		new_button.name = "New"
		new_button.text = "NEW CAMPAIGN"
		new_button.theme_type_variation = &"MenuItem"
		new_button.pressed.connect(func() -> void: new_pressed.emit(slot))
		foot.add_child(new_button)
		return
	if summary.has("unreadable"):
		_say(String(summary["unreadable"]), PaperInk.text(Palette.MANILA_INK))
	else:
		_facts()
		_stamp = load(STAMPS % state().to_lower().replace(" ", "_")) as Texture2D
		load_button = _sticker(foot, "LOAD", VerbSticker.Fill.PINK, LOAD_PX, -TILT)
		load_button.pressed.connect(func() -> void: load_pressed.emit(slot))
	delete_button = _sticker(foot, "DELETE", VerbSticker.Fill.WHITE, DELETE_PX, TILT)
	delete_button.pressed.connect(func() -> void: delete_pressed.emit(slot))


func _ready() -> void:
	sort_children.connect(_lie)


## What the stamp says: ACTIVE, IN A RUN, WON, LOST.
func state() -> String:
	match String(summary.get("result", "")):
		"won":
			return "WON"
		"":
			return "IN A RUN" if summary.get("in_run", false) else "ACTIVE"
	return "LOST"


func _lie() -> void:
	_folder.pivot_offset = _folder.size * 0.5
	_folder.rotation_degrees = PaperLie.tilt_deg(TILT_SEED + slot)


func _facts() -> void:
	var day := Time.get_date_string_from_unix_time(int(summary["saved_at"]))
	for row: Array in [["SEED", summary["seed"]], ["HEAT", summary["heat"]], ["HQ", "%d / %d" % [summary["hq"], summary["hq_max"]]], ["SITES", summary["claimed"]],
			["FIGHTS", summary["fights"]], ["RAIDS", summary["raids"]], ["CREW", summary["crew"]], ["FILED", day]]:
		var line := HBoxContainer.new()
		line.name = String(row[0]).capitalize()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var what := _word(String(row[0]), UiTheme.CAPTION, PaperInk.text(Palette.MANILA_FIELD_INK))
		what.custom_minimum_size.x = COLUMN
		line.add_child(what)
		line.add_child(_word(str(row[1]), UiTheme.BODY, PaperInk.text(Palette.MANILA_INK)))
		_rows.add_child(line)


func _say(words: String, ink: Color) -> void:
	var l := _word(words, UiTheme.BODY, ink)
	l.name = "Says"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE - 2.0 * INNER
	_rows.add_child(l)


func _word(words: String, step: int, ink: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override(&"font", Palette.mono())
	l.add_theme_font_size_override(&"font_size", UiTheme.font_px(step))
	l.add_theme_color_override(&"font_color", ink)
	return l


func _sticker(foot: Container, word: String, fill: VerbSticker.Fill, px: float, tilt: float) -> VerbSticker:
	var s := VerbSticker.new(word, fill, px, tilt)
	s.name = word.capitalize()
	s.pre_translated = true
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(s)
	return s


func _draw_folder() -> void:
	var body := Rect2(0.0, TAB.y, _folder.size.x, _folder.size.y - TAB.y)
	var words := "SLOT %d" % slot
	var at := Vector2(INNER, TAB.y * 0.72)
	var px := UiTheme.font_px(UiTheme.CAPTION)
	if summary.is_empty():
		_dashed(body)
		_dashed(Rect2(Vector2.ZERO, TAB))
		_folder.draw_string(Palette.mono(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT_HI)
		return
	PaperLie.draw_contact_shadow(_folder, body, _folder.get_viewport_rect().size.y)
	var tab := PackedVector2Array([Vector2(0.0, TAB.y), Vector2.ZERO, Vector2(TAB.x - TAB_CUT, 0.0), TAB])
	var stock := _manila()
	var uv := PackedVector2Array()
	for p in tab:
		uv.append(p / stock.get_size())
	_folder.draw_texture_rect_region(stock, body, Rect2(Vector2.ZERO, body.size.min(stock.get_size())))
	_folder.draw_colored_polygon(tab, Palette.NO_TINT, uv, stock)
	_folder.draw_polyline(tab, EDGE, 1.0)
	_folder.draw_rect(body, EDGE, false, 1.0)
	_folder.draw_string(Palette.mono(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PaperInk.text(Palette.MANILA_INK))
	if _stamp != null:
		var high := STAMP_WIDE * _stamp.get_height() / _stamp.get_width()
		_folder.draw_set_transform(STAMP_AT, deg_to_rad(STAMP_TILT + 2.0 * slot))
		_folder.draw_texture_rect(_stamp, Rect2(-STAMP_WIDE * 0.5, -high * 0.5, STAMP_WIDE, high), false)
		_folder.draw_set_transform(Vector2.ZERO)


func _dashed(r: Rect2) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		_folder.draw_dashed_line(corners[i], corners[i + 1], Palette.TEXT_MID, 1.0, DASH)


static func _manila() -> Texture2D:
	if _paper == null:
		_paper = load(AuditDossier.MANILA_ART) as Texture2D
	return _paper


static var _paper: Texture2D  # held: one loaded in a draw is gone before the frame is on the screen
