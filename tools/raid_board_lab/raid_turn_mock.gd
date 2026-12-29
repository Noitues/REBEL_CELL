extends Control
## Mock of one whole turn of the slow-burn raid in its art styles, on the real raid board: a FOAM sticker is carried to
## a street (and refused on the way), CAR FIRE beside it, START, the column walks, the FOAM is sprung, then the fire:
## FLASHOVER. The raid is a real one of the browser build (fixtures/raid_turn.json); only the timing, the pointer and
## the camera's push are staged here.
##   godot --path . res://tools/raid_board_lab/raid_turn_mock.tscn
## Film: tools/run_windowed.py ... -- --resolution 1920x1080 --fixed-fps 30 --write-movie <x.avi> <scene>
## Stills: -- --stills=<dir>. Half of it: -- --part=plan (to START) or --part=run (from there).

const DIR := "res://tools/raid_board_lab/fixtures/"
const PLANNED := 2
const FOAM_LAID := 3
const FIRE_LAID := 4
const STARTED := 5
const SPRUNG := 11
const WALKED_IN := 12
const FLASHOVER := 13
const LAST := 17
const FOAM_AT := 81
const FIRE_AT := 70
const REFUSED_AT := 102
const CLOSE_GROW := Vector2(40, 90)
const ARROW := [Vector2(0, 0), Vector2(0, 26), Vector2(6, 20), Vector2(11, 30), Vector2(16, 28), Vector2(11, 18), Vector2(19, 18)]

var _view := RaidBoardView.new()
var _pointer := Control.new()
var _at := Vector2(820, 520)
var _stills := ""
var _shot := 0
var _part := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--stills="):
			_stills = a.trim_prefix("--stills=")
		elif a.begins_with("--part="):
			_part = a.trim_prefix("--part=")
	for c: Control in [_view, _pointer]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	await get_tree().process_frame
	_view.open(RaidBoardModel.read(DIR + "raid_turn.json", RaidBoardCity.read(DIR + "city.json")), STARTED if _part == "run" else PLANNED)
	if _part != "run":
		await _plan()
	if _part != "plan":
		await _run()
	print("MOCK DONE")
	get_tree().quit()


func _draw_pointer() -> void:
	var p := PackedVector2Array()
	for v: Vector2 in ARROW:
		p.append(_at + v)
	RaidBoardGlyphs.outline(_pointer, p, Palette.VINYL_INK, 4.0)
	_pointer.draw_colored_polygon(p, Palette.STICKER_DIE_CUT)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _still(tag: String) -> void:
	if _stills == "":
		return
	await RenderingServer.frame_post_draw
	_shot += 1
	get_viewport().get_texture().get_image().save_png(_stills.path_join("%02d_%s.png" % [_shot, tag]))


## The pointer goes to `to` in `seconds`, with what it holds.
func _go(to: Vector2, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(p: Vector2) -> void:
		_at = p
		_pointer.queue_redraw()
		if _view.marks.held != "":
			_view.carry(p), _at, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _card(kind: String) -> Vector2:
	var c: Control = _view.cards[kind]
	return c.global_position + c.size * 0.5


func _corner(n: int) -> Vector2:
	return _view.stage.pixel(_view.model.corners[n])


func _push(area: Rect2, from: float, to: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(s: float) -> void: _view.stage.push(area, s), from, to, _view.look.zoom_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _plan() -> void:
	await _wait(0.9)
	await _still("plan")
	await _go(_card("FOAM"), 0.6)
	_view._hold("FOAM")
	await _wait(0.2)
	await _go(_corner(REFUSED_AT), 0.8)
	await _wait(0.7)
	await _still("refused")
	await _go(_corner(FOAM_AT), 0.6)
	await _wait(0.6)
	await _still("aim")
	_view.show_frame(FOAM_LAID)
	_view._hold("")
	await _wait(0.5)
	await _go(_card("FIRE"), 0.6)
	_view._hold("FIRE")
	await _go(_corner(FIRE_AT), 0.8)
	await _wait(0.45)
	_view.show_frame(FIRE_LAID)
	_view._hold("")
	await _wait(0.4)
	await _go(_view.go.global_position + _view.go.size * 0.5, 0.6)
	await _wait(0.15)
	_view.show_frame(STARTED)


func _run() -> void:
	await _wait(0.3)
	_pointer.hide()
	for i in range(STARTED + 1, SPRUNG):
		_view.show_frame(i)
		await _wait(0.62)
	await _still("walk")
	var pts := PackedVector2Array()
	for n: float in _view.model.frames[SPRUNG]["foams"][0]["area"]:
		pts.append(_view.model.corners[int(n)])
	var box := PencilShapes.bounds(pts)
	var area := Rect2(box.position - CLOSE_GROW, box.size + CLOSE_GROW * 2.0)
	await _push(area, 0.0, 1.0)
	await _wait(0.15)
	_view.show_frame(SPRUNG)
	await _wait(0.2)
	await _still("peel")
	await _wait(1.4)
	await _still("foam")
	_view.show_frame(WALKED_IN)
	await _wait(1.1)
	await _still("walked_in")
	_view.show_frame(FLASHOVER)
	await _wait(0.45)
	await _still("fire_runs")
	await _wait(0.75)
	await _still("flashover")
	await _wait(1.3)
	_view.show_frame(FLASHOVER + 1)
	await _wait(0.9)
	await _still("burning")
	await _push(area, 1.0, 0.0)
	for i in range(FLASHOVER + 2, LAST):
		_view.show_frame(i)
		await _wait(0.7)
	await _wait(0.5)
	await _still("after")
