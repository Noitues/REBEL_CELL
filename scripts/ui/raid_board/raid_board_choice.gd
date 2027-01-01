class_name RaidBoardChoice
extends Control
## They stand at the site and something is left: does the one who holds it get out, or stay and burn more? Two stickers beside
## the site, no words about what comes of it: pointing at STAY sets the sheets it burns alight on the bar and strikes the person out.

signal chosen(yes: bool)
signal weighed(yes: bool)

const LEAVE := "GET OUT"
const STAY := "STAY"
const GAP := 14.0
const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")

var leave: RaidSticker
var stay: RaidSticker
var _in := INF  # seconds until STAY comes


func _init() -> void:
	name = "Choice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	for b: RaidSticker in [leave, stay]:
		if b != null:
			b.queue_free()
	leave = null
	stay = null
	_in = INF


## Asks beside screen pixel `at`, the two under each other, their right edge there, or with `right` their left edge: on the side where
## nobody stands. STAY comes a moment after GET OUT, unless nothing moves.
func open(at: Vector2, right: bool = false) -> void:
	clear()
	leave = _sticker(LEAVE, RaidSticker.WHITE, false)  # the safe answer (ONE HAND)
	stay = _sticker(STAY, RaidSticker.PINK, true)
	leave.position = at - Vector2(0.0 if right else leave.size.x, leave.size.y + GAP * 0.5)
	stay.position = at - Vector2(0.0 if right else stay.size.x, -GAP * 0.5)
	if leave.slap() <= 0.0:
		stay.slap()
		return
	stay.hide()
	_in = LOOK.choice_next


func _process(delta: float) -> void:
	if _in == INF:
		return
	_in -= delta
	if _in <= 0.0:
		complete_motion()


func _enter_tree() -> void:
	MotionSkip.register_passive(self)


## MotionSkip: true until both are there.
func motion_running() -> bool:
	return _in != INF


## MotionSkip: both are there at once.
func complete_motion() -> void:
	if _in == INF:
		return
	_in = INF
	stay.show()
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
