class_name PanelOffer
extends Control
## One of the things to choose from: its sticker, and its name and words on a post-it. Under the pointer a corner of the sticker comes off
## and it lifts a little; a press takes it.

signal taken

const SIZE := Vector2(490, 176)
const STICKER_AT := Vector2(68, 78)
const STICKER_R := 56.0
const NOTE := Rect2(92, 14, 396, 142)
const NOTE_PAD := Vector2(44, 27)
## The small ones that come with it, under the note.
const SMALL_AT := Vector2(160, 173)
const SMALL_STEP := 168.0
const SMALL_R := 14.0
const LIFT := 6.0

## The name's room beside a small one.
const SMALL_ROOM := 122.0

var thing: Dictionary
var n := 0
## Its sticker is in the hand: only its place is left on the note.
var lifted := false:
	set(on):
		lifted = on
		queue_redraw()
var _over := false


func _init(p_thing: Dictionary, p_n: int = 0) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	thing = p_thing
	n = p_n
	name = "Offer"
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))


## Whether its note holds all its words.
func says_all() -> bool:
	var words := String(thing["says"])
	return NotebookKit.shown(words, NOTE, NOTE_PAD) == words


## Where the small one number `i` is, name and all.
static func small_rect(i: int) -> Rect2:
	return Rect2(SMALL_AT + Vector2(i * SMALL_STEP - SMALL_R, -SMALL_R), Vector2(SMALL_STEP - 8.0, SMALL_R * 2.0))


func _hover(on: bool) -> void:
	_over = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		taken.emit()


func _draw() -> void:
	NotebookKit.note(self, NOTE, n, [-1.0, 0.8, -0.6][n % 3], String(thing["name"]), String(thing["says"]), NOTE_PAD)
	NotebookKit.tape(self, Vector2(NOTE.position.x + NOTE.size.x * 0.55, NOTE.position.y), -4.0)
	var small: Array = thing.get("minors", [])
	for i in small.size():
		var at := SMALL_AT + Vector2(i * SMALL_STEP, 0)
		NotebookKit.scrap(self, small[i], at, SMALL_R)
		NotebookKit.pen_fit(self, String(small[i]["name"]), at + Vector2(SMALL_R + 8.0, 6), SMALL_ROOM, 16)
	var up := Vector2(0, -LIFT if _over else 0.0)
	var at := STICKER_AT + up
	if lifted:
		ChoiceMark.round_slot(self, STICKER_AT, STICKER_R * 0.8)
		return
	if String(thing["sign"].get("of", "")) in ["root", "talent"]:
		NotebookKit.scrap(self, thing, at, STICKER_R)
	else:
		PanelKit.sign(self, thing["sign"], at, STICKER_R * 0.86)
	if _over:
		NotebookKit.peel(self, at + Vector2(0.72, -0.72) * STICKER_R, 20.0, Vector2(1, -1).normalized())
