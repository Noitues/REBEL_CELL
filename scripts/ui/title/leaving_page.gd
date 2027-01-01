class_name LeavingPage
extends Node
## A page that is left: nothing on it can be pressed any more, and in a moment it is gone. Any press that ends another motion ends this too.

var _page: Control
var _seconds := 0.0
var _t := 0.0


## `page` goes within `seconds`.
static func start(page: Control, seconds: float) -> LeavingPage:
	var l := LeavingPage.new()
	l._page = page
	l._seconds = seconds
	page.propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	page.add_child(l)
	MotionSkip.register_passive(l)
	if not Motion.animating():
		l.complete_motion()
	return l


## MotionSkip: it can still be seen.
func motion_running() -> bool:
	return _page.visible


## MotionSkip: gone at once.
func complete_motion() -> void:
	_page.hide()


func _process(delta: float) -> void:
	_t += delta
	_page.modulate.a = 1.0 - clampf(_t / _seconds, 0.0, 1.0)
	if _t >= _seconds:
		complete_motion()
