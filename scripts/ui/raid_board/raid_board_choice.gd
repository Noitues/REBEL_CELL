class_name RaidBoardChoice
extends Control
## They stand at the site and something is left: does the one who holds it get out, or stay and burn more? Two stickers beside
## the site, no words about what comes of it: pointing at STAY sets the sheets it burns alight on the bar and strikes the person out.

signal chosen(yes: bool)
signal weighed(yes: bool)

const LEAVE := "GET OUT" # TR
const STAY := "STAY" # TR
const GAP := 14.0

var leave: RaidSticker
var stay: RaidSticker


func _init() -> void:
	name = "Choice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	for b: RaidSticker in [leave, stay]:
		if b != null:
			b.queue_free()
	leave = null
	stay = null


## Asks beside screen pixel `at`, the two under each other, their right edge there.
func open(at: Vector2) -> void:
	clear()
	leave = _sticker(LEAVE, RaidSticker.YELLOW, false)
	stay = _sticker(STAY, RaidSticker.PINK, true)
	leave.position = at - Vector2(leave.size.x, leave.size.y + GAP * 0.5)
	stay.position = at - Vector2(stay.size.x, -GAP * 0.5)
	leave.slap()
	stay.slap()


func _sticker(word: String, fill: StringName, yes: bool) -> RaidSticker:
	var b := RaidSticker.new(word, UiTheme.DISPLAY, fill, 3.0 if yes else -3.0)
	b.pressed.connect(func() -> void: chosen.emit(yes))
	for s: Signal in [b.mouse_entered, b.focus_entered]:
		s.connect(func() -> void: weighed.emit(yes))
	for s: Signal in [b.mouse_exited, b.focus_exited]:
		s.connect(func() -> void: weighed.emit(false))
	add_child(b)
	b.reset_size()
	return b
