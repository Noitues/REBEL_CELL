class_name RaidBoardTip
extends PanelContainer
## What the thing pointed at is and does, in the game's own tip. One at a time, beside the thing, inside the screen.

const GAP := 10.0
## Seconds the pointer rests on something of the map before it is explained.
const REST := 0.35

var title := ""
var _words := ""
var _age := INF
var _on := Rect2()


func _init() -> void:
	name = "Tip"
	theme_type_variation = &"TooltipPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Explains what is at `on` (screen px): `p_title` and `words`; `rest` waits until the pointer rests on it.
func tell(on: Rect2, p_title: String, words: String, rest: bool = false) -> void:
	if p_title == title and words == _words:
		_on = on
		if visible:
			_place()
		return
	drop()
	if words == "":
		return
	title = p_title
	_words = words
	_on = on
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(UiTip.make(words, p_title))
	_age = 0.0 if rest else REST
	_process(0.0)


func drop() -> void:
	title = ""
	_age = INF
	hide()


func _process(delta: float) -> void:
	if _age == INF:
		return
	_age += delta
	if _age >= REST:
		_age = INF
		show()
		_place()


func _place() -> void:
	reset_size()
	var room := (get_parent() as Control).size
	var at := Vector2(_on.position.x - size.x - GAP, _on.position.y) if _on.get_center().x > room.x * 0.5 else Vector2(_on.end.x + GAP, _on.position.y)
	if _on.position.y > room.y * 0.6 and size.x < room.x * 0.6:
		at.y = _on.position.y - size.y - GAP  # low on the screen: over it, so its neighbours stay in sight
		at.x = clampf(_on.get_center().x - size.x * 0.5, GAP, room.x - size.x - GAP)
	position = at.clamp(Vector2.ONE * GAP, (room - size - Vector2.ONE * GAP).max(Vector2.ONE * GAP))
