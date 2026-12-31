class_name TitlePaper
extends MarginContainer
## A page of the cell's notebook, taped up over the city: what the title says besides its stickers is written on one (the rest of the menu, the campaign
## saved last, the choices of a new one). The pen is cobalt; what the pointer is on gets a swipe of the highlighter.

const PAD := Vector2(22.0, 14.0)
const TOP := 20.0
const HEAD_PX := 24
const WORD_PX := 21
const SMALL_PX := 16
const SOFT := 0.72
const LINES := 28.0
const LINE_INK := Color(Palette.COST_PEN_COBALT, 0.16)
const MARGIN_INK := Color(Palette.PENCIL_THREAT, 0.35)
const MARGIN_AT := 14.0
const TAPE := Vector2(74.0, 20.0)
const TAPE_IN := 0.24
const TAPE_TILT := 3.0
const SWIPE_IN := Vector2(4.0, 5.0)

var body := VBoxContainer.new()


## `head`: what the page is about; `wide`: the least it is wide; `lie`: which way it hangs (`PaperLie`).
func _init(head: String, wide: float, lie: int) -> void:
	custom_minimum_size.x = wide
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"margin_left", int(PAD.x))
	add_theme_constant_override(&"margin_right", int(PAD.x))
	add_theme_constant_override(&"margin_top", int(TOP))
	add_theme_constant_override(&"margin_bottom", int(PAD.y))
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 0)
	add_child(body)
	var h := pen(head, HEAD_PX)
	h.name = "Head"
	body.add_child(h)
	sort_children.connect(_lie.bind(lie))
	resized.connect(queue_redraw)


## `words` in the pen of the page; `soft`: said beside something else.
static func pen(words: String, px: int, soft: bool = false) -> Label:
	var l := NotebookPieces.pen(words, px, 0.0, Color(NotebookPieces.PEN, SOFT) if soft else NotebookPieces.PEN)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


## A line that can be pressed, with its key at the right ("" : none).
static func line(words: String, key: String = "", px: int = WORD_PX) -> Button:
	var b := Button.new()
	b.text = words
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.set_meta(UiFocus.META_NO_SCALE, true)
	as_line(b, px)
	if key != "":
		var k := pen(key, SMALL_PX, true)
		k.name = "KeyHint"
		k.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
		k.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.add_child(k)
		b.custom_minimum_size.x = b.get_combined_minimum_size().x + k.get_combined_minimum_size().x + UiTheme.SP_L
	return b


## Makes `b` words of the page.
static func as_line(b: Button, px: int = WORD_PX) -> void:
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
		b.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	b.add_theme_font_override(&"font", Palette.hand())
	b.add_theme_font_size_override(&"font_size", px)
	for ink: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		b.add_theme_color_override(ink, NotebookPieces.PEN)
	b.add_theme_color_override(&"font_disabled_color", Color(NotebookPieces.PEN, 0.4))
	var swipe := NotebookPieces.highlight(Vector2.ONE)
	swipe.show_behind_parent = true
	swipe.hide()
	b.add_child(swipe)
	var show := func() -> void:
		swipe.position = SWIPE_IN * Vector2(-1.0, 1.0)
		swipe.size = b.size - Vector2(-2.0 * SWIPE_IN.x, 2.0 * SWIPE_IN.y)
		swipe.pivot_offset = swipe.size * 0.5
		swipe.visible = not b.disabled
	b.mouse_entered.connect(show)
	b.focus_entered.connect(show)
	b.mouse_exited.connect(swipe.hide)
	b.focus_exited.connect(swipe.hide)


func _lie(seed: int) -> void:
	pivot_offset = size * 0.5
	rotation_degrees = PaperLie.tilt_deg(seed)


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	PaperLie.draw_contact_shadow(self, all, get_viewport_rect().size.y)
	draw_rect(all, Palette.PAPER)
	var y := TOP + LINES
	while y < size.y - 4.0:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), LINE_INK, 1.0)
		y += LINES
	draw_line(Vector2(MARGIN_AT, 0.0), Vector2(MARGIN_AT, size.y), MARGIN_INK, 1.0)
	for at: float in [TAPE_IN, 1.0 - TAPE_IN]:
		draw_set_transform(Vector2(size.x * at, 0.0), deg_to_rad(TAPE_TILT * signf(0.5 - at)))
		draw_rect(Rect2(-TAPE * 0.5, TAPE), NotebookLook.shared().photo_tape)
	draw_set_transform(Vector2.ZERO)
