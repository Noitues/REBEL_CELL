class_name HqSurface
extends Control
## The table top of HQ: old wood (hq_surface.gdshader), and over it what the years left: our signs cut in with a knife (`HqCarving`), scratches, stains of
## glasses, a few of our words and stickers near the edges. Drawn once by HqDesk. View only.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const SURFACE := preload("res://shaders/hq_surface.gdshader")
const SEED := 4117
const CUTS := 26
const TAG := Vector2(300, 400)
## Frames its lettering needs before it can be drawn (NbFontWarm).
const WARM_FRAMES := 4

## Its lettering is ready and drawn.
signal rest

## Raids we held off: a stroke each.
var held: int
var _warm := 0


func _init(area: Vector2, p_held: int) -> void:
	held = p_held
	size = area
	mouse_filter = MOUSE_FILTER_IGNORE
	var top := ColorRect.new()
	top.size = area
	top.show_behind_parent = true
	top.mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = SURFACE
	for of: Array in [[&"area", area], [&"tones", LOOK.wood_tones], [&"ink", LOOK.wood_ink], [&"mark_a", LOOK.wood_burn[0]], [&"mark_b", LOOK.wood_burn[1]],
			[&"corners", LOOK.top_corners]]:
		paint.set_shader_parameter(of[0], of[1])
	top.material = paint
	add_child(top)


func _ready() -> void:
	NbFontWarm.attach(self)


func _process(_delta: float) -> void:
	_warm += 1
	if _warm == WARM_FRAMES:
		queue_redraw()
		rest.emit()
		set_process(false)


func _draw() -> void:
	_stains()
	_cuts()
	HqCarving.paint(self, held)
	_tags()


## Where glasses stood: only pieces of the ring are left.
func _stains() -> void:
	var c := LOOK.wood_stain
	for s: Array in [[Vector2(1176, 556), 46.0, 0.4, 2.1], [Vector2(1176, 556), 46.0, 3.0, 3.9], [Vector2(92, 470), 40.0, 3.6, 5.5], [Vector2(92, 470), 40.0, 0.2, 0.9], [Vector2(858, 74), 38.0, 1.2, 2.9]]:
		draw_arc(s[0], s[1], s[2], s[3], 24, c, 5.0, true)
		draw_arc(s[0], float(s[1]) - 5.0, float(s[2]) + 0.2, float(s[3]) - 0.1, 24, Color(c, c.a * 0.5), 2.0, true)


## A few of the covers' words and stickers, out where no book lies.
func _tags() -> void:
	for i in LOOK.tags_at.size():
		var some := NotebookCover.layout(SEED + i * 13, TAG, true, 1.0).filter(HqDesk.faceless)
		for k in mini(LOOK.tags_each, some.size()):
			NotebookCover._paint_element(self, some[k * 3 % some.size()], LOOK.tags_at[i], TAG.x / NotebookCover.DESIGN_SIZE.x)
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Cuts and scratches: a dark line and the light edge beside it.
func _cuts() -> void:
	var dark := LOOK.wood_ink
	var light := LOOK.wood_tones[3]
	for i in CUTS:
		var at := Vector2(_n(i, 1) * size.x, _n(i, 2) * size.y)
		var way := Vector2.RIGHT.rotated((_n(i, 3) - 0.5) * 2.0) * lerpf(18.0, 120.0, _n(i, 4) * _n(i, 5))
		var mid := at + way * 0.5 + way.orthogonal() * (_n(i, 6) - 0.5) * 0.08
		draw_polyline(PackedVector2Array([at + Vector2(0.8, 1.4), mid + Vector2(0.8, 1.4), at + way + Vector2(0.8, 1.4)]), Color(light, 0.75), 1.3, true)
		draw_polyline(PackedVector2Array([at, mid, at + way]), Color(dark, 0.75), 1.7, true)


## A number from 0 to 1 that is always the same for `i` and `k`.
static func _n(i: int, k: int) -> float:
	return fposmod(sin(i * 127.1 + k * 311.7) * 43758.547, 1.0)
