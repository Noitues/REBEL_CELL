class_name PauseLook
extends Resource
## Look of PAUSE, a spread of the cell's notebook (docs/storyboards/PORT_PANELS.md). Pixels of a 1280 x 720 screen, places inside a page.

const PATH := "res://content/config/pause_look.tres"

@export_group("Left page")
@export var resume_at := Vector2(40, 92)
@export var resume_px := 92.0
@export var resume_tilt := -2.0
@export var motto_at := Vector2(62, 344)
@export var options_at := Vector2(44, 240)
@export var codex_at := Vector2(270, 240)
@export var place_px := 46.0
## The last places taken: the head, where their tickets lie, how many places are kept.
@export var taken_at := Vector2(56, 424)
@export var taken := Rect2(44, 478, 446, 116)
@export var taken_places := 4

@export_group("Right page")
## The two heads, the rows under each and how far apart the rows are.
@export var again_at := Vector2(56, 18)
@export var again_rows := Vector2(44, 74)
@export var leave_at := Vector2(56, 186)
@export var leave_rows := Vector2(44, 242)
@export var row_step := 84.0
@export var row_px := 31.0
@export var row_tilt := -1.0
## The cell's people along the foot of the page: the head, where the photos start, one's width at most and the gap, how askew they hang.
@export var crew_at := Vector2(56, 424)
@export var crew_photos := Vector2(48, 474)
@export var crew_photo := 92.0
@export var crew_gap := 14.0
@export var crew_tilts: Array[float] = [-2.0, 1.4, -0.8, 2.2]

@export_group("Pen")
@export var head_px := 26
@export var pen_px := 24
@export var aside_px := 17
## The key beside a sticker, in marker.
@export var warn_px := 20
@export var key_px := 28
@export var key_gap := 8.0
@export var key_ink: Color
## Where the words beside a key and the red warning under a row stand, the warning from the sticker's corner.
@export var aside_gap := 12.0
@export var warn_at := Vector2(12, 62)
## The red stroke under what cannot be taken back: how far it reaches out, how far under the sticker, how thick, how much it bends.
@export var stroke_out := 6.0
@export var stroke_down := 5.0
@export var stroke_px := 3.5
@export var stroke_bend := 4.0

@export_group("Options and codex")
@export var back_px := 31.0
@export var back_at := Vector2(320, 580)
@export var reset_at := Vector2(44, 580)
@export var options_rows := Vector2(28, 66)
@export var options_px := 25
@export var options_step := 46.0
@export var options_aside := 16.0
@export var options_gap := 14.0
@export var keys_y := 272.0
@export var keys_step := 25.5
@export var keys_px := 19
@export var keys_x := 290.0
## An answer: the row's height, where the answers start, their letters, the room round each, the marker's edge and the line under one pointed at.
@export var choice_h := 36.0
@export var choice_x := 186.0
@export var choice_px := 21
@export var choice_pad := 8.0
@export var choice_mark := 4.0
@export var choice_under := 4.0
@export var choice_line := 1.6
@export_range(0.0, 1.0) var choice_rest := 0.6
@export var slider_w := 216.0
@export var slider_steps := 20
## Every how many strokes a long one stands.
@export var slider_long := 5
@export var codex_px := 17
@export var codex_step := 32.0
@export var codex_rows := 17
@export var codex_wheel_x := 210.0
@export var codex_column := 150.0
@export var codex_entry_at := Vector2(60, 40)
@export var codex_sign_px := 34.0
@export var codex_sign_h := 76.0
@export var codex_title_px := 44
@export var codex_text_px := 25
@export var codex_text_w := 410.0

@export_group("Note with a question")
## The note, its paper, its tape and what is written on it.
@export var note_w := 470.0
@export var note_pad := Vector2(34, 40)
@export var note_paper: Color
@export var note_shadow: Color
@export var note_shadow_by := Vector2(5, 8)
@export var note_tape: Color
@export var note_tape_size := Vector2(120, 26)
@export var note_ink: Color
@export var note_warn: Color
@export var note_px := 30
@export var note_body_px := 21
@export var note_sticker_px := 27.0
@export var note_curl := 30.0
@export_range(-10.0, 10.0) var note_tilt := -1.5
