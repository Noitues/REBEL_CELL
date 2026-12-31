class_name RaidBoardPage
extends Control
## The page of combo stickers. It starts blank: a sticker comes down on its place the first time you land that combo, and only then
## does the page say what it is (designer 2026-12-29: no hints in the raid).

signal closed

const COLUMNS := 4
const GAP := Vector2(20, 18)
const TILTS := [-2.0, 1.4, -0.8, 1.9, -1.5, 0.7, 2.1, -1.2]
const CAPTION := "COMBOS" # TR
const FOOT_HIGH := 76.0
const SLAP_NEXT := 0.35
## The way out lies where STEP does: so far from the lower right corner (px).
const BACK := "BACK"
const BACK_AT := Vector2(48, 48)

var stickers: Dictionary = {}  # id -> RaidComboSticker
var told := ""  # the combo whose words stand at the foot
var _look: RaidBoardLookData
var _back := ColorRect.new()
var _liner: LinerPanel
var _foot: Label
var back := RaidSticker.new(BACK, UiTheme.DISPLAY, RaidSticker.YELLOW, -2.0)


func _init(look: RaidBoardLookData) -> void:
	_look = look
	name = "Page"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.is_pressed():
			closed.emit())
	add_child(_back)
	back.name = "Back"
	back.pressed.connect(closed.emit)
	add_child(back)
	hide()


func clear() -> void:
	hide()
	if _liner != null:
		_liner.queue_free()
	_liner = null
	stickers.clear()
	told = ""


## Opens the page with the combos `known`; those in `fresh` come down now. `carried` upgrades make some of them stronger.
func open(book: RaidBoardBook, known: Array, fresh: Array, carried: Array, jump: bool) -> void:
	clear()
	show()
	_back.color = Color(_look.sky, _look.panel_shade)
	_liner = LinerPanel.new(tr(CAPTION), "%d / %d" % [known.size(), book.combos.size()])
	_liner.body.add_theme_constant_override("separation", 14)
	add_child(_liner)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", int(GAP.x))
	grid.add_theme_constant_override("v_separation", int(GAP.y))
	_liner.body.add_child(grid)
	_liner.slots_host = grid
	var n := 0
	for i in book.combos.size():
		var id: String = book.combos[i]["id"]
		if not known.has(id):
			var blank := Control.new()
			blank.custom_minimum_size = RaidComboSticker.SIZE
			blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(blank)
			continue
		var s := RaidComboSticker.new(_look, book, id)
		s.rotation_degrees = TILTS[i % TILTS.size()]
		s.mouse_entered.connect(_tell.bind(id, book, carried))
		stickers[id] = s
		grid.add_child(s)
		if fresh.has(id) and not jump and not Settings.reduce_motion:
			s.slap(0.25 + SLAP_NEXT * n)
			n += 1
	_foot = Label.new()
	_foot.custom_minimum_size = Vector2(RaidComboSticker.SIZE.x * COLUMNS + GAP.x * (COLUMNS - 1), FOOT_HIGH)
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_foot.add_theme_font_override("font", Palette.body_medium())
	_foot.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	_foot.add_theme_color_override("font_color", Palette.LINER_NAME_INK)
	_liner.body.add_child(_foot)
	if not fresh.is_empty():
		_tell(fresh.back(), book, carried)
	_liner.reset_size()
	_liner.position = (size - _liner.size) * 0.5
	back.reset_size()
	back.position = size - back.size - BACK_AT


func _tell(id: String, book: RaidBoardBook, carried: Array) -> void:
	told = id
	_foot.text = book.combo_words(id, carried)
