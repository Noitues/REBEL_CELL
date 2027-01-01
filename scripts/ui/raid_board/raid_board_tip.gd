class_name RaidBoardTip
extends PanelContainer
## What the thing pointed at is and does, on a post-it. One at a time, beside the thing, inside the screen.

const GAP := 10.0
## Seconds the pointer rests on something of the map before it is explained.
const REST := 0.35

## What is further left than this share of the screen is a row of the crew: its tip stands beside the list, never over the row above.
const LIST := 0.2
## So many letters a line of the note has, and how large they are (px at 1080).
const COLUMNS := 34
const WORDS_PX := 21
const TITLE_PX := 25
const PAD := Vector2(16, 12)
## The corner that curls up (px at 1080).
const CURL := 16.0
const NOTE: PauseLook = preload(PauseLook.PATH)

var title := ""
## What no tip lies over (screen px): the evidence.
var clear := Rect2()
## The same for PAUSE, HQ and CREW.
var signs := Rect2()
## What a tip keeps off while there is another place beside the thing: the places they come for, their names and hearts (screen px).
var off: Array[Rect2] = []
var _words := ""
var _age := INF
var _on := Rect2()


func _init() -> void:
	name = "Tip"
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
	add_child(_written(words, p_title))
	_age = 0.0 if rest else REST
	_process(0.0)


func _written(words: String, p_title: String) -> Control:
	var k := (get_parent() as Control).size.y / 1080.0 if get_parent() is Control else 1.0
	var pad := StyleBoxEmpty.new()
	pad.set_content_margin_all(PAD.y * k)
	pad.content_margin_left = PAD.x * k
	pad.content_margin_right = PAD.x * k
	add_theme_stylebox_override(&"panel", pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", roundi(2 * k))
	for line: Array in [[p_title.to_upper(), Palette.display(), TITLE_PX], [UiTip.fold_to(words, COLUMNS), Palette.body_medium(), WORDS_PX]]:
		if line[0] == "":
			continue
		var l := Label.new()
		l.text = line[0]
		l.add_theme_font_override(&"font", line[1])
		l.add_theme_font_size_override(&"font_size", roundi(line[2] * k))
		l.add_theme_color_override(&"font_color", NOTE.note_ink)
		l.add_theme_color_override(&"font_shadow_color", Palette.CLEAR)
		l.add_theme_constant_override(&"outline_size", 0)
		box.add_child(l)
	return box


func _draw() -> void:
	var c := CURL * size.y / maxf(size.y, CURL * 3.0)
	var sheet := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y - c), Vector2(size.x - c, size.y), Vector2(0, size.y)])
	draw_colored_polygon(Transform2D(0.0, NOTE.note_shadow_by * 0.6) * sheet, NOTE.note_shadow)
	draw_colored_polygon(sheet, NOTE.note_paper)
	draw_colored_polygon(PackedVector2Array([Vector2(size.x - c, size.y), Vector2(size.x, size.y - c), size - Vector2(c, c)]), NOTE.note_paper.lightened(0.35))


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
	if _on.position.y > room.y * 0.6 and size.x < room.x * 0.6 and _on.position.x > room.x * LIST:
		at.y = _on.position.y - size.y - GAP  # low on the screen: over it, so its neighbours stay in sight
		at.x = clampf(_on.get_center().x - size.x * 0.5, GAP, room.x - size.x - GAP)
	for taken: Rect2 in [clear, signs]:
		if Rect2(at, size).grow(GAP * 0.5).intersects(taken):
			at.y = taken.end.y + GAP
	position = _free(at)


## `at`, or the first place round the thing where the tip lies on nothing it keeps off; if there is none, where it lies on least of it.
func _free(at: Vector2) -> Vector2:
	var most := ((get_parent() as Control).size - size - Vector2.ONE * GAP).max(Vector2.ONE * GAP)
	var mid := _on.get_center() - size * 0.5
	var left := _on.position.x - size.x - GAP
	var right := _on.end.x + GAP
	var over := _on.position.y - size.y - GAP
	var under := _on.end.y + GAP
	var best := at.clamp(Vector2.ONE * GAP, most)
	var least := INF
	for q: Vector2 in [at, Vector2(right, _on.position.y), Vector2(left, _on.position.y), Vector2(mid.x, over), Vector2(mid.x, under), Vector2(right, over),
			Vector2(left, over), Vector2(right, under), Vector2(left, under)]:
		var box := Rect2(q.clamp(Vector2.ONE * GAP, most), size)
		var on := 0.0
		for r: Rect2 in off + ([clear, signs, _on] as Array[Rect2]):
			on += box.intersection(r).get_area()
		if on < least:
			least = on
			best = box.position
	return best
