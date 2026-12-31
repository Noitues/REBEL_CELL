class_name LabHand
extends CanvasLayer
## Lab: a scripted hand with a pointer that is seen, its own clock, and stills of chosen seconds. For films of what a player does.

## How long the hand takes from one place to the next, and how long it waits there.
const REACH := 0.45
const REST := 0.3

var clock := 0.0
var word := "HAND"
var _pointer := Control.new()


## Stands at `at` over `under`'s highest layer `p_layer`.
func _init(p_layer: int, at: Vector2) -> void:
	layer = p_layer
	process_mode = PROCESS_MODE_ALWAYS
	add_child(_pointer)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_pointer.position = at


func _process(dt: float) -> void:
	clock += dt


## PNGs at `times` (seconds, as text) into `out`, while everything goes on.
func film_stills(times: Array, out: String) -> void:
	clock = 0.0
	for s: String in times:
		while clock < s.to_float():
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(out)
		get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % s))


func wait(seconds: float) -> void:
	var until := clock + seconds
	while clock < until:
		await get_tree().process_frame


func go(to: Vector2) -> void:
	var from := _pointer.position
	var start := clock
	while clock < start + REACH:
		await get_tree().process_frame
		_pointer.position = to if clock >= start + REACH else from.lerp(to, smoothstep(0.0, 1.0, (clock - start) / REACH))
		var m := InputEventMouseMotion.new()
		m.position = _pointer.position
		m.global_position = m.position
		get_viewport().push_input(m, true)
	await wait(REST)


func press(what: String) -> void:
	say(what)
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = _pointer.position
		b.global_position = b.position
		get_viewport().push_input(b, true)


func say(what: String) -> void:
	print("%s %.2f frame %d: %s" % [word, clock, Engine.get_process_frames(), what])


func _draw_pointer() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(0, 22), Vector2(5, 17), Vector2(9, 25), Vector2(13, 23), Vector2(9, 15), Vector2(16, 15)])
	_pointer.draw_colored_polygon(pts, Palette.TEXT_HI)
	pts.append(pts[0])
	_pointer.draw_polyline(pts, Palette.VINYL_EXTRUDE, 2.0, true)
