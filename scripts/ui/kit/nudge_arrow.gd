class_name NudgeArrow
extends Control
## PTH1 CB25: one of the two big grease-pen arrows beside the wheel a NUDGE sticker is dropped on. The left arrow points
## down (the wheel turns counter-clockwise: `dir` -1), the right one points down too (clockwise: `dir` +1); a sticker dropped
## on one (or a click on it while the sticker is held) turns the wheel that way. It brightens while the carried sticker is
## over it. No +/- buttons. View only: it emits `chosen`, the fight view sends the move.

signal chosen(dir: int)

## The arrow's box, the line's width, its head's arms (px) and how far its shaft bows toward the outside (a share of the width).
const BOX := Vector2(84, 150)
const LINE_PX := 5.0
const HEAD_ARM := Vector2(16, 20)
const BOW := 0.9
const POINTS := 20
## The box's ring of room around the arrow in which a drop counts (px).
const DROP_PAD := 14.0
const REST_ALPHA := 0.8

## +1 clockwise (the right arrow), -1 counter-clockwise (the left one).
var dir: int = 1
var ink: Color = Palette.NO_TINT
## A carried sticker is over the arrow.
var hot: bool = false:
	set(v):
		if v != hot:
			hot = v
			queue_redraw()


func _init(p_dir: int = 1, p_ink: Color = Palette.NO_TINT) -> void:
	dir = p_dir
	ink = p_ink
	name = "Nudge_cw" if dir > 0 else "Nudge_ccw"
	size = BOX
	custom_minimum_size = BOX
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hot = true)
	mouse_exited.connect(func() -> void: hot = false)


## True when `p` (this control's parent px) is on the arrow or its ring of room: a sticker dropped there lands on it.
func takes(p: Vector2) -> bool:
	return Rect2(position, size).grow(DROP_PAD).has_point(p)


## The shaft's points (px in the arrow's box): top to foot, bowed outward (left for the left arrow, right for the right one).
func shaft() -> PackedVector2Array:
	var w: float = BOX.x
	var a := Vector2(w * 0.5, 8.0)
	var b := Vector2(w * 0.5, BOX.y - HEAD_ARM.y - 4.0)
	var out: float = -1.0 if dir < 0 else 1.0
	var ctrl := Vector2(w * 0.5 + out * w * BOW, BOX.y * 0.5)
	var pts := PackedVector2Array()
	for i in POINTS + 1:
		var t: float = float(i) / float(POINTS)
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return pts


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit(dir)


func _draw() -> void:
	var col := Color(ink, 1.0 if hot else REST_ALPHA)
	var line: PackedVector2Array = shaft()
	var px: float = LINE_PX * (1.4 if hot else 1.0)
	draw_polyline(line, col, px, true)
	var tip := Vector2(BOX.x * 0.5, BOX.y - 4.0)  # the head points straight down
	draw_polyline(PackedVector2Array([tip + Vector2(-HEAD_ARM.x, -HEAD_ARM.y), tip, tip + Vector2(HEAD_ARM.x, -HEAD_ARM.y)]), col, px, true)
	draw_line(line[line.size() - 1], tip, col, px, true)
