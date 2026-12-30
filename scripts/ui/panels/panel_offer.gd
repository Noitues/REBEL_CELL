class_name PanelOffer
extends Control
## One of the things to choose from: its sign, its name and its words on a card. The pointer lifts it, a press takes it.

signal taken

const SIZE := Vector2(200, 268)
const RADIUS := 12
const BORDER := 4
const BAND := 112.0
const PAD := 14.0
const NAME_PX := 26
const WORDS_PX := 16
const WORDS_LEAST := 12
const LIFT := 10.0

var thing: Dictionary
var _over := false


func _init(p_thing: Dictionary) -> void:
	thing = p_thing
	name = "Offer"
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))


func _hover(on: bool) -> void:
	_over = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		taken.emit()


func _draw() -> void:
	var up := Vector2(0, -LIFT if _over else 0.0)
	draw_set_transform(up)
	var tone := PanelKit.tone(thing["sign"])
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.VINYL_INK
	sb.border_color = Palette.CELL_ACID if _over else Palette.STICKER_DIE_CUT
	sb.set_border_width_all(BORDER)
	sb.set_corner_radius_all(RADIUS)
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 14 if _over else 6
	sb.shadow_offset = Vector2(0, 8 if _over else 3)
	draw_style_box(sb, Rect2(Vector2.ZERO, SIZE))
	draw_rect(Rect2(BORDER, BORDER + 6, SIZE.x - BORDER * 2.0, BAND - 6), tone.darkened(0.35))
	PanelKit.sign(self, thing["sign"], Vector2(SIZE.x * 0.5, BORDER + BAND * 0.5 + 3), 42)
	PanelKit.fit(self, tr(String(thing["name"])), Vector2(PAD, BAND + 38), SIZE.x - PAD * 2.0, NAME_PX, Palette.STICKER_FILL_YELLOW[0])
	var words := tr(String(thing["says"]))
	var px := WORDS_PX
	while px > WORDS_LEAST and Palette.body_medium().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - PAD * 2.0, px).y > SIZE.y - BAND - 62.0:
		px -= 1
	PanelKit.block(self, words, Vector2(PAD, BAND + 62), SIZE.x - PAD * 2.0, px, Palette.TEXT_HI)
	draw_set_transform(Vector2.ZERO)
