class_name HqDesk
extends RefCounted
## The table under the notebooks of HQ (docs/storyboards/HQ_TABLE.md): old wood with our signs carved into it (`HqSurface`), drawn once into a picture.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
## Pictures with a face on them: no people, eyes or skulls on what is new.
const FACES: PackedStringArray = ["drone_eye", "binary_eye", "eye", "skull", "cyborg_skull", "rig_skull", "gargoyle_bot", "robot", "mech", "goggles",
	"astro_helmet", "wanted_poster", "spray_stencil"]


## The table as one picture of `area` px with a stroke for each of the `held` raids we held off. It is finer than the 1280 x 720 the screen is laid
## out in: grain and cuts are thin.
static func baked(area: Vector2, held: int = 0) -> TextureRect:
	var port := SubViewport.new()
	port.name = "Bake"
	port.size = Vector2i(area * LOOK.top_fine)
	port.size_2d_override = Vector2i(area)
	port.size_2d_override_stretch = true
	port.disable_3d = true
	port.msaa_2d = Viewport.MSAA_4X  # it is drawn once, and cuts are thin
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var top := HqSurface.new(area, held)
	port.add_child(top)
	var out := TextureRect.new()
	out.name = "Desk"
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.size = area
	out.mouse_filter = Control.MOUSE_FILTER_STOP
	out.add_child(port)
	out.texture = port.get_texture()
	top.rest.connect(func() -> void: port.render_target_update_mode = SubViewport.UPDATE_ONCE)
	return out


## Whether a piece of a cover may lie on something new.
static func faceless(e: Dictionary) -> bool:
	match e["kind"]:
		&"motif":
			return not FACES.has(NbMotifs.name_of(int(e["motif"])))
		&"word", &"stamp":
			return true
	return int(e.get("key", 0)) % 5 != 1
