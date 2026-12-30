class_name LightsOut
extends Node
## The end of the game over a living city (P4_quit.md): the lights go out from the Core to our feet, ours last, SAVED stands beside them; then `done`,
## once. Any press ends it at once. It is shown by `show_dark(share)`, 0 every light, 1 none.

var _show := Callable()
var _done := Callable()
var _seconds := 0.0
var _t := 0.0


## Runs as a child of `screen`.
static func start(screen: Control, seconds: float, says_at: Vector2, show_dark: Callable, done: Callable) -> LightsOut:
	var l := LightsOut.new()
	l._show = show_dark
	l._done = done
	l._seconds = seconds
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	screen.add_child(l)
	var says := Label.new()
	says.name = "Saved"
	says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	says.text = "> SAVED"
	says.add_theme_font_override(&"font", Palette.mono())
	says.add_theme_font_size_override(&"font_size", EdgeLayer.LOOK.said_px)
	says.add_theme_color_override(&"font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	says.position = screen.size * says_at
	screen.add_child(says)
	MotionSkip.register(l)
	screen.get_tree().create_timer(EdgeLayer.LOOK.quit_most, true, false, true).timeout.connect(l.complete_motion)  # a slow machine closes too
	return l


## MotionSkip: true until it is dark.
func motion_running() -> bool:
	return _done.is_valid()


## Dark at once.
func complete_motion() -> void:
	if not _done.is_valid():
		return
	var done := _done
	_done = Callable()
	_show.call(1.0)
	done.call()


func _process(delta: float) -> void:
	if not _done.is_valid():
		return
	_t += minf(delta, EdgeLayer.LOOK.longest_step)
	if _t >= _seconds:
		complete_motion()
	else:
		_show.call(_t / _seconds)


func _input(event: InputEvent) -> void:
	if _done.is_valid():
		MotionSkip.handle(event, self)
