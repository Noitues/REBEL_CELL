class_name RaidBoardPageTab
extends Button
## The page of combos in small: a sheet with a place for each, yellow where one has been landed. It opens the page.

const SIZE := Vector2(86, 64)
const COLUMNS := 4
## It jumps as a new combo lands: how large, how long, and how it comes to rest.
const JUMP := 1.35
const JUMP_SECONDS := 0.35
const JUMP_TRANS := Tween.TRANS_BACK
const JUMP_EASE := Tween.EASE_OUT
## Longer than its motion: a skip steps this far.
const SKIP := 10.0

var _of := 0
var _known := 0
var _fresh := 0
var _tween: Tween


func _init() -> void:
	name = "PageTab"
	MotionSkip.register_passive(self)
	accessibility_name = String(RaidBoardPage.CAPTION)
	flat = true
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * 0.5
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)


## `known` of `of` combos are on the page, the last `fresh` of them since it was looked at. A new one makes it jump.
func show_count(known: int, of: int, fresh: int, jump: bool) -> void:
	var more := known > _known
	_known = known
	_of = of
	_fresh = fresh
	visible = known > 0  # an empty page says nothing
	queue_redraw()
	if more and not jump and not Settings.reduce_motion:
		scale = Vector2.ONE * JUMP
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector2.ONE, JUMP_SECONDS).set_trans(JUMP_TRANS).set_ease(JUMP_EASE)


## MotionSkip: true while it jumps.
func motion_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## MotionSkip: it is there at once.
func complete_motion() -> void:
	if motion_running():
		_tween.custom_step(SKIP)
	_tween = null



func _draw() -> void:
	if _of == 0:
		return
	var up := -3.0 if is_hovered() or has_focus() else 0.0
	var box := Rect2(Vector2(0, up), SIZE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER_ALT
	sb.set_corner_radius_all(5)
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, box)
	var rows := ceili(_of / float(COLUMNS))
	var cell := Vector2((SIZE.x - 14.0) / COLUMNS, (SIZE.y - 14.0) / rows)
	for i in _of:
		var r := Rect2(box.position + Vector2(7, 7) + Vector2(i % COLUMNS, i / COLUMNS) * cell, cell).grow(-2.0)
		if i < _known:
			draw_rect(r, Palette.STICKER_FILL_YELLOW[0] if i < _known - _fresh else Palette.CELL_PINK)
			draw_rect(r, Palette.VINYL_INK, false, 1.5)
		else:
			draw_rect(r, Palette.LINER_KISS_CUT, false, 1.2)
