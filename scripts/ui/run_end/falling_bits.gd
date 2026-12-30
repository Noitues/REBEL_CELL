class_name FallingBits
extends Control
<<<<<<< HEAD
## A picture that comes apart into binary bits and falls (storyboard D3): the lost runner's face out of its photo, and the lost
=======
## A picture that comes apart into binary bits and falls (storyboard D3): the lost
>>>>>>> origin/claude/great-hopper-hlkzqz
## fight's wheels and cards. Driven by `set_k` alone, so it can be shown at any moment. View only.

const SHADER := preload("res://shaders/run_end/falling_bits.gdshader")
const ATLAS := preload("res://shaders/kit/bits_atlas.png")

var _mat: ShaderMaterial = null


## Shows `picture` at `at` (local px) with room to fall down to `floor_y` (local px), in cells of `cell_px`.
func setup(picture: Texture2D, at: Rect2, floor_y: float, cell_px: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = at.position
	size = Vector2(at.size.x, maxf(at.size.y, floor_y - at.position.y))
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"src", picture)
	_mat.set_shader_parameter(&"atlas", ATLAS)
	_mat.set_shader_parameter(&"src_rect", Vector4(0.0, 0.0, 1.0, at.size.y / size.y))
	_mat.set_shader_parameter(&"cells", (at.size / cell_px).round().max(Vector2.ONE))
	material = _mat
	set_k(0.0)
	queue_redraw()


## 0: the picture is whole; 1: nothing is left of it.
func set_k(k: float) -> void:
	visible = k < 1.0
	if _mat != null:
		_mat.set_shader_parameter(&"k", k)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.WHITE_HOT)
