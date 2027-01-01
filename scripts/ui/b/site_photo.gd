class_name SitePhoto
extends Control
## The photo of the house just taken, clipped to the corporation's incident report: a grey print with our lime mark on it as its only
## colour. `picture` is the street itself, cut out where the house wears the mark; without one it is a street of the city, and the mark is
## sprayed over the print. View only.

const SHADER := preload("res://shaders/ui/site_photo.gdshader")
const FRAME := 7.0
const SHADOW_AT := Vector2(4.0, 6.0)
## The mark over a print that has none, as a share of the print's height.
const MARK := 0.8
## The binder clip at the top edge: its body, and the two wires (px).
## Where along the edge it sits: beside our mark, which is in the middle.
const CLIP_AT := 0.2
const CLIP := Vector2(46.0, 20.0)
const CLIP_WIRE := 13.0
const CLIP_PX := 2.5
## How much of the street the print shows, in marks: wide.
const MARKS_WIDE := 2.9


## A print `p_size` large. `picture` null: `elsewhere` stands in for it.
func _init(picture: Texture2D, elsewhere: Texture2D, p_size: Vector2) -> void:
	name = "SitePhoto"
	size = p_size
	pivot_offset = p_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var print := TextureRect.new()
	print.name = "Print"
	print.texture = picture if picture != null else elsewhere
	print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print.position = Vector2.ONE * FRAME
	print.size = p_size - Vector2.ONE * FRAME * 2.0
	print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"paint", Palette.CELL_ACID)
	mat.set_shader_parameter(&"paper", Palette.PAPER)
	mat.set_shader_parameter(&"ink", Palette.DESK_DARK)
	mat.set_shader_parameter(&"px", print.size)
	mat.set_shader_parameter(&"mark", 0.0 if picture != null else MARK)
	print.material = mat
	add_child(print)
	var clip := Control.new()
	clip.name = "Clip"
	clip.position = Vector2(p_size.x * CLIP_AT, 0.0)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.draw.connect(_draw_clip.bind(clip))
	add_child(clip)


## What of the free part `on` of the picture the print of `of` (its shape) shows, for a mark at `mark` (px).
static func cut(mark: Rect2, on: Rect2, of: Vector2) -> Rect2:
	var wide := minf(mark.size.x * MARKS_WIDE, on.size.x)
	var r := Rect2(Vector2.ZERO, Vector2(wide, wide * of.y / of.x))
	r.position = mark.get_center() - r.size * 0.5
	r.position = r.position.clamp(on.position, on.end - r.size)
	return r


func _draw() -> void:
	draw_rect(Rect2(SHADOW_AT, size), Color(Palette.SHADOW, 0.45))
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER.lightened(0.5))


func _draw_clip(c: Control) -> void:
	var w := CLIP.x * 0.5
	for side: float in [-1.0, 1.0]:
		c.draw_polyline(PackedVector2Array([Vector2(side * w * 0.3, -CLIP.y * 0.4), Vector2(side * w * 0.36, -CLIP.y * 0.4 - CLIP_WIRE), Vector2(0.0, -CLIP.y * 0.4 - CLIP_WIRE)]),
			Palette.DESK_METAL.lightened(0.5), CLIP_PX, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.72, -CLIP.y * 0.4), Vector2(w * 0.72, -CLIP.y * 0.4), Vector2(w, CLIP.y * 0.6), Vector2(-w, CLIP.y * 0.6)]), Palette.DESK_DARK)
	c.draw_line(Vector2(-w * 0.66, -CLIP.y * 0.2), Vector2(w * 0.66, -CLIP.y * 0.2), Palette.DESK_METAL.lightened(0.25), 1.5, true)
