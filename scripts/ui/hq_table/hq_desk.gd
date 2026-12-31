class_name HqDesk
extends Control
## The desk under the notebooks of HQ (docs/storyboards/HQ_TABLE.md): dark boards tagged edge to edge with the covers' own words and stickers, and
## grease pen. Several hundred pieces: `baked` draws it once into a picture, darkened and washed out as the look file says.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const WASH := preload("res://shaders/hq_desk.gdshader")
## Seeds of the tags, and the frames the lettering needs before it can be drawn (NbFontWarm).
const SEED := 41
const WARM_FRAMES := 4
const BOARD := 82.0
const TILE := Vector2(300, 400)
const STEP := Vector2(285, 330)
## Pictures with a face on them: no people, eyes or skulls on what is new.
const FACES: PackedStringArray = ["drone_eye", "binary_eye", "eye", "skull", "cyborg_skull", "rig_skull", "gargoyle_bot", "robot", "mech", "goggles",
	"astro_helmet", "wanted_poster", "spray_stencil"]


## The desk as one picture of `area` px, drawn once: the one the look file names.
static func baked(area: Vector2) -> TextureRect:
	if LOOK.desk != HqTableLook.Desk.TAGGED:
		return _real(area)
	var port := SubViewport.new()
	port.name = "Bake"
	port.size = Vector2i(area)
	port.disable_3d = true
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var desk := HqDesk.new()
	desk.size = area
	port.add_child(desk)
	var out := TextureRect.new()
	out.name = "Desk"
	out.size = area
	out.mouse_filter = MOUSE_FILTER_STOP
	out.add_child(port)
	out.texture = port.get_texture()
	var wash := ShaderMaterial.new()
	wash.shader = WASH
	for of: Array in [[&"colour", LOOK.desk_colour], [&"light", LOOK.desk_light], [&"wash", LOOK.desk_wash], [&"corners", LOOK.desk_corners],
			[&"near_white", LOOK.desk_near_white], [&"lamp_at", LOOK.lamp_at], [&"lamp_size", LOOK.lamp_size], [&"lamp_dark", LOOK.lamp_dark], [&"lamp", LOOK.lamp]]:
		wash.set_shader_parameter(of[0], of[1])
	out.material = wash
	desk.rest.connect(func() -> void: port.render_target_update_mode = SubViewport.UPDATE_ONCE)
	return out


## Wood or steel. Its picture is finer than the 1280 x 720 the screen is laid out in: grain and streaks are thin.
static func _real(area: Vector2) -> TextureRect:
	var port := SubViewport.new()
	port.name = "Bake"
	port.size = Vector2i(area * LOOK.top_fine)
	port.size_2d_override = Vector2i(area)
	port.size_2d_override_stretch = true
	port.disable_3d = true
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var top := HqSurface.new(LOOK.desk == HqTableLook.Desk.STEEL, area)
	port.add_child(top)
	var out := TextureRect.new()
	out.name = "Desk"
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.size = area
	out.mouse_filter = MOUSE_FILTER_STOP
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


## The lettering is ready and the desk drawn: nothing changes on it any more.
signal rest

var _warm := 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	NbFontWarm.attach(self)


func _process(_delta: float) -> void:
	_warm += 1
	if _warm == WARM_FRAMES:
		queue_redraw()
		rest.emit()
		set_process(false)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LOOK.desk_gap)
	for i in ceili(size.y / BOARD):
		draw_rect(Rect2(0, i * BOARD, size.x, BOARD - 2.0), LOOK.desk_boards[0].lerp(LOOK.desk_boards[1], 0.5 + 0.5 * sin(i * 2.3)))
	for layer in 2:
		for ix in range(-1, ceili(size.x / STEP.x)):
			for iy in range(-1, ceili(size.y / STEP.y)):
				var at := Vector2(ix, iy) * STEP + Vector2(150, 190) * layer + Vector2(20 * sin(ix * 3.0 + iy), 14 * cos(iy * 2.0 + ix))
				for e in NotebookCover.layout(SEED + ix * 7 + iy * 31 + layer * 101, TILE, true, 1.0):
					if faceless(e):
						NotebookCover._paint_element(self, e, at, TILE.x / NotebookCover.DESIGN_SIZE.x)
				draw_set_transform_matrix(Transform2D.IDENTITY)
	_pen_marks()


## Tallies, two rings and an arrow in grease pen, near the edges where no book lies.
func _pen_marks() -> void:
	for t: Array in [[Vector2(70, 640), 5], [Vector2(1130, 130), 5], [Vector2(1010, 668), 3]]:
		for k: int in t[1]:
			var a: Vector2 = t[0] + Vector2(k * 12, 0)
			draw_line(a, a + (Vector2(-3, 34) if k < 4 else Vector2(-52, 30)), LOOK.pen, LOOK.pen_px, true)
	draw_arc(Vector2(118, 200), 58, 0.3, TAU + 0.6, 40, LOOK.pen, LOOK.pen_px, true)
	draw_arc(Vector2(1176, 540), 66, 1.0, TAU + 1.4, 40, LOOK.pen, LOOK.pen_px, true)
	draw_polyline(PackedVector2Array([Vector2(168, 236), Vector2(214, 300), Vector2(206, 272), Vector2(214, 300), Vector2(188, 290)]), LOOK.pen, LOOK.pen_px, true)
