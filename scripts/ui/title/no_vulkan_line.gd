class_name NoVulkanLine
extends Label
## One quiet line on the title for a computer whose graphics driver has no Vulkan: the city is drawn in a simpler way there (`GlLight`). It goes with the
## first key or click and does not come back in this session.

const TEXT := "No Vulkan on this graphics driver: the city is drawn in a simpler way.\nA driver update may help."
const WIDE := 520.0
## Between the title's two lower panels, over the ON AIR line.
const UP := 46.0
const GROUND := 0.8
const PAD := Vector2(10, 5)

static var _seen := false


## True when it has something to say: OpenGL runs and nobody has pressed anything yet.
static func due() -> bool:
	return GlLight.on() and not _seen


func _init() -> void:
	name = "NoVulkan"
	text = TEXT
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", UiTheme.CAPTION)
	add_theme_color_override("font_color", Palette.TEXT_HI)
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color(Palette.NET_BG_OUTER, GROUND)
	ground.set_content_margin_all(PAD.y)
	ground.content_margin_left = PAD.x
	ground.content_margin_right = PAD.x
	add_theme_stylebox_override("normal", ground)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -WIDE * 0.5
	offset_right = WIDE * 0.5
	offset_top = -UP
	offset_bottom = -UP


func _input(event: InputEvent) -> void:
	if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton):
		_seen = true
		queue_free()
