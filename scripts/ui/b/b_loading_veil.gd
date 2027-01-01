class_name BLoadingVeil
extends Control
## PERF3 (designer 2026-11-23: "a start of a campaign loading screen ... like we are hacking the information in real time"): the
## veil a new campaign or a continue shows while its city is still being built on the worker threads (BGame.loading): the title
## dimmed to a navy blueprint, its street grid scrolling, a scan line sweeping across and one line of words. It moves every
## frame because nothing waits on the main thread meanwhile. A view: it changes no state; BGame frees it the frame the city lands.
## Placeholder look (ART review pending): the raid blueprint's navy and cyan.

## The blueprint's colors (palette tokens: the noir plate and the cool night light).
const PLATE_ALPHA := 0.86
const PLATE := Color(Palette.NOIR_PLATE_BG, PLATE_ALPHA)
const WIRE := Palette.NIGHT_LIGHT_COOL
## The grid: its cell (px at 1080 px of height), its line alpha and its scroll (cells a second).
const GRID_PX := 48.0
const GRID_ALPHA := 0.16
const GRID_SCROLL := 0.6
## The scan line: its sweep (seconds across), its width (px) and its glow alpha.
const SCAN_SEC := 1.6
const SCAN_W := 3.0
const SCAN_GLOW := 0.22
const SCAN_GLOW_W := 90.0
## The words (the display face, px at 1080 px of height) and how far below the centre they stand (share of the height).
const WORDS := "DECRYPTING THE CITY GRID"
const WORDS_PX := 40
const WORDS_Y := 0.5

var _t: float = 0.0
var _label: Label = null


func _init() -> void:
	name = "LoadingVeil"
	mouse_filter = Control.MOUSE_FILTER_STOP  # the title under it takes no press meanwhile
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label = BHqLook.text(String(WORDS), Palette.display(), WORDS_PX, WIRE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	resized.connect(_place)


func _ready() -> void:
	_place()


func _place() -> void:
	_label.size = Vector2(size.x, _label.get_minimum_size().y)
	_label.position = Vector2(0.0, size.y * WORDS_Y - _label.size.y * 0.5)


func _process(d: float) -> void:
	_t += d if not BlurredCityBackdrop.still() else 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PLATE)
	var k := size.y / 1080.0
	var cell := GRID_PX * k
	var off := fmod(_t * GRID_SCROLL * cell, cell)
	var gc := Color(WIRE, GRID_ALPHA)
	var x := -cell + off
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), gc, 1.0)
		x += cell
	var y := -cell + off
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), gc, 1.0)
		y += cell
	var sx := fmod(_t / SCAN_SEC, 1.0) * size.x
	draw_rect(Rect2(sx - SCAN_GLOW_W * k, 0.0, SCAN_GLOW_W * k, size.y), Color(WIRE, SCAN_GLOW))
	draw_rect(Rect2(sx, 0.0, SCAN_W * k, size.y), WIRE)
