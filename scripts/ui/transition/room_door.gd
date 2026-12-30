class_name RoomDoor
extends Control
## A room's back door over the page behind it (storyboard group "rooms"): the street's picture of the shut door, cut along its
## opening and slid away, so the page shows in the hole. `RoomPassage` drives it; it has no clock of its own and takes the mouse
## while it is there (nothing behind a door can be pressed), except in the top bar's band.

enum Kind { NONE, LEAVES, SHUTTER }

const SHADER := preload("res://shaders/transition/room_door.gdshader")

## Px at the top of the screen the door leaves free (the top bar's band).
var top_px := 0.0
## How far it is open (0 = shut, 1 = out of the picture).
var open := 0.0

var _mat: ShaderMaterial = null


func _init() -> void:
	name = "RoomDoor"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	visible = false


## The door of `kind` as the street view shows it now, lit from behind in `light`. `boost` = the street picture's own gain
## (`StreetRouteView.passage_boost`), so the door does not change its tone when it takes over from the street.
func show_from(view: StreetRouteView, kind: int, light: Color, boost: float) -> void:
	_mat.set_shader_parameter(&"street", view.rig.view.get_texture())
	_mat.set_shader_parameter(&"kind", kind)
	_mat.set_shader_parameter(&"light_col", light)
	_mat.set_shader_parameter(&"boost", boost)
	visible = kind != Kind.NONE
	queue_redraw()


## Leaves `px` at the top of the screen free (the page's top bar; 0 = the page has none).
func free_top(px: float) -> void:
	top_px = px
	queue_redraw()


## Opens it by `k` (0..1); the light of the page rakes over the leaves as soon as there is a crack.
func set_open(k: float, travel: float, zoom: float, light: float) -> void:
	open = clampf(k, 0.0, 1.0)
	_mat.set_shader_parameter(&"open", open)
	_mat.set_shader_parameter(&"travel", travel * zoom)
	_mat.set_shader_parameter(&"zoom", zoom)
	_mat.set_shader_parameter(&"light_k", light)


## The elite's heartbeat: the picture falls to `level` and the red slit with the crown stands in the seam by `slit`.
func set_dark(level: float, slit: float, colour: Color) -> void:
	_mat.set_shader_parameter(&"level", level)
	_mat.set_shader_parameter(&"slit_k", slit)
	_mat.set_shader_parameter(&"slit_col", colour)


func _has_point(point: Vector2) -> bool:
	return point.y >= top_px and Rect2(Vector2.ZERO, size).has_point(point)


func _draw() -> void:
	_mat.set_shader_parameter(&"top", top_px / maxf(size.y, 1.0))
	_mat.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Palette.NO_TINT)
